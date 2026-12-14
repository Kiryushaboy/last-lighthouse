class_name Workshop
extends CanvasLayer
## Магазин: две вкладки сверху. «Герои» — выбор и покупка героя (Heroes.LIST),
## «Сундуки» — сундук дня за ролик. Покупок за деньги в игре нет.
## Вечные улучшения за ракушки живут отдельно, в домике: scripts/ui/house_screen.gd.
## Внизу общая панель «Маяк · Магазин».
## Всё собирается кодом.

signal closed

const SHELL := preload("res://art/sprites/seashell.svg")
const GLOW := preload("res://art/fx/glow.tres")
const WEAPON_TEXT := {"harpoon": "Гарпуны", "lightning": "Цепная молния", "lantern": "Фонари с жгучим светом", "bats": "Летучие мыши", "wave": "Песня-волна"}

var _tab := "heroes"
var _shells: Label
var _scroll: ScrollContainer
var _content: Control
var _root: Control
var _title: Label
var _nav: NavBar
var _hero_shown := ""  ## герой на сцене вкладки «Герои»
var _stage: HeroStage
var _seg_pill: TabPill
var _closing := false
var _seg_tab := ""
var _parts: Array[Control] = []  ## всё, кроме нижней панели: появляется при открытии
var _chest: ChestStage
var _seg := {}  ## кнопки вкладок Магазина по id

const TABS := ["heroes", "chest"]
const TAB_INFO := {"heroes": ["Герои", "res://art/menu/icon_hero.png"],
	"chest": ["Сундуки", "res://art/menu/icon_chest_gold.png"]}


func _ready() -> void:
	_build()


## tab пустой — Магазин открывается на вкладке, где игрок был в прошлый раз.
func open(tab := "") -> void:
	if TABS.has(tab):
		_tab = tab
	_hero_shown = SaveData.hero
	# Нижняя панель стоит на месте, как в меню: по ней плашка переезжает с «Маяка» на «Магазин».
	# Появляется только содержимое над ней.
	_nav.set_active("home", false)
	_rebuild()
	_nav.set_dot("shop", Ads.chest_ready() and SaveData.tutorial_done)
	for p in _parts:
		p.modulate.a = 0.0
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 1.0, 0.2)
	_scroll.scroll_vertical = 0
	show()
	await get_tree().process_frame  # панель должна успеть разложиться, иначе плашке неоткуда ехать
	_nav.set_active("shop")
	_scroll.scroll_vertical = 0


## Переключиться на вкладку, не закрывая мастерскую.
func show_tab(tab: String) -> void:
	_switch(tab)


## В бою первая вкладка ведёт назад к итогам ночи, а не в главное меню.
func set_home_text(text: String) -> void:
	_nav.set_home_text(text)


func close() -> void:
	if _closing:
		return
	# Сначала плашка нижней панели уезжает на «Маяк», содержимое гаснет, потом открывается меню.
	_closing = true
	_nav.set_active("home")
	for p in _parts:
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 0.0, 0.14)
	await get_tree().create_timer(0.16, true, false, true).timeout
	_closing = false
	hide()
	closed.emit()


func _build() -> void:
	# Сцена главы остаётся под окном: тёмная и приглушённая, как в «Каждый день».
	var bg := TextureRect.new()
	bg.texture = load("res://art/menu/bg_ch0.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.6)
	add_child(bg)
	WatchUi.dim(self, 0.8)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	_root = margin
	SafeArea.apply_margin.call_deferred(margin)
	var box := VBoxContainer.new()
	var low := get_viewport().get_visible_rect().size.y < 1420.0  # невысокий экран: шапка и вкладки плотнее
	box.add_theme_constant_override("separation", 6 if low else 12)
	margin.add_child(box)

	# Шапка: название вкладки слева, ракушки справа.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 70 if low else 84
	box.add_child(head)
	head.add_child(WatchUi.spacer(0, 20))
	_title = WatchUi.title("", 52)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	var chip := WatchUi.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")
	box.add_child(_make_seg(56 if low else 70))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_scroll)

	_nav = NavBar.new()
	_nav.custom_minimum_size.y = NavBar.HEIGHT
	_nav.selected.connect(func(id: String) -> void:
		if id == "home":
			close())
	box.add_child(_nav)
	for c in box.get_children():
		if c != _nav:
			_parts.append(c)


## Переключатель вкладок Магазина: тёмная плашка, выбранная вкладка светится голубым.
func _make_seg(height: int) -> Control:
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.027, 0.07, 0.14, 0.7)
	st.border_color = Color(1, 1, 1, 0.08)
	st.set_border_width_all(2)
	st.set_corner_radius_all(42)
	st.set_content_margin_all(7)
	st.anti_aliasing_size = 1.5
	panel.add_theme_stylebox_override("panel", st)
	_seg_pill = TabPill.make(35)
	panel.add_child(TabPill.layer(_seg_pill))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	panel.add_child(row)
	for id in TABS:
		var none := StyleBoxEmpty.new()
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, height)
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(s, none)
		var inner := HBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 8)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		var pic := WatchUi.picture(load(TAB_INFO[id][1]), 36)
		inner.add_child(pic)
		var l := WatchUi.text(tr(TAB_INFO[id][0]), 25)
		inner.add_child(l)
		b.set_meta("pic", pic)
		b.set_meta("label", l)
		b.pressed.connect(func() -> void:
			if _tab != id:
				Sound.play("shell", -10.0)
			_switch(id))
		UiFx.add_press_feedback(b)
		var dot := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = Color(1, 0.23, 0.36)
		ds.set_corner_radius_all(9)
		ds.shadow_color = Color(1, 0.23, 0.36, 0.6)
		ds.shadow_size = 6
		dot.add_theme_stylebox_override("panel", ds)
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -30
		dot.offset_right = -12
		dot.offset_top = 4
		dot.offset_bottom = 22
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = false
		b.add_child(dot)
		b.set_meta("dot", dot)
		row.add_child(b)
		_seg[id] = b
	return panel


func _paint_seg() -> void:
	var animate := _seg_tab != "" and _seg_tab != _tab and visible
	_seg_tab = _tab
	for id in _seg:
		var b: Button = _seg[id]
		var on: bool = id == _tab
		TabPill.tint(b.get_meta("label"), b.get_meta("pic"), on, 0.6, animate)
		if on:
			_seg_pill.go(b, animate)
		(b.get_meta("dot") as Control).visible = id == "chest" and not on and Ads.chest_ready() and SaveData.tutorial_done


func _switch(tab: String) -> void:
	if tab == _tab:
		return
	_tab = tab
	_rebuild()
	_scroll.scroll_vertical = 0
	UiFx.stagger(_content.get_children(), 0.04, 0.0)


func _rebuild() -> void:
	_shells.text = str(SaveData.shells)
	_title.text = tr("Магазин")
	_paint_seg()
	if _content:
		_content.queue_free()
	if _tab == "heroes":
		_content = _make_heroes()
		_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		_content = _make_shop()
		_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# На вкладке сундука прокрутки нет: не обрезаем свечение кнопки по краям.
	_scroll.clip_contents = _tab != "chest"
	_scroll.add_child(_content)
	UiFx.touch_scroll(_scroll)


## Стеклянная плитка. strong — выбранный герой: кромка ярче, в его цвете.
func _tile(col: Color, strong := false) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UiTheme.glass(30, 0.6, 16)
	if strong:
		style.border_color = Color(col, 0.85)
		style.shadow_color = Color(col, 0.3)
		style.shadow_size = 18
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


## Кнопка цены в стекле: янтарная кромка и прозрачная янтарная заливка.
func _outline_price(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(32)
		box.set_border_width_all(2)
		box.anti_aliasing_size = 1.5
		box.bg_color = Color(1, 0.78, 0.35, 0.22 if st.begins_with("pressed") or st == "hover_pressed" else 0.13)
		box.border_color = Color(1, 0.78, 0.35, 0.7)
		if st == "disabled":
			box.bg_color = Color(1, 1, 1, 0.03)
			box.border_color = Color(1, 1, 1, 0.12)
		b.add_theme_stylebox_override(st, box)
	b.set_meta("outline", true)


## Цена на кнопке: ракушка и число рядом, вместе по центру.
func _price(button: Button, cost: int) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = 0 if button.has_meta("outline") else -6
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate.a = 0.6 if button.disabled else 1.0
	button.add_child(row)
	row.add_child(_picture(SHELL, 30 if button.has_meta("outline") else 36))
	var num := Label.new()
	num.text = str(cost)
	# Обычный шрифт без обводки и с разрядкой: тёмные цифры на жёлтой кнопке не слипаются.
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 2
	num.add_theme_font_override("font", font)
	num.add_theme_font_size_override("font_size", 28 if button.has_meta("outline") else 34)
	num.add_theme_constant_override("outline_size", 0)
	# На неактивной (тёмной) кнопке тёмные цифры не видны — делаем их светлыми.
	var num_col := button.get_theme_color("font_color", "PrimaryButton")
	if button.has_meta("outline"):
		num_col = Color(1, 0.8, 0.4)
	num.add_theme_color_override("font_color", Color(1, 1, 1, 0.8) if button.disabled else num_col)
	row.add_child(num)


## Вкладка «Герои»: сцена с одним героем в полный рост (scripts/ui/hero_stage.gd).
func _make_heroes() -> Control:
	var stage := HeroStage.new()
	if Heroes.get_hero(_hero_shown).id != _hero_shown:
		_hero_shown = SaveData.hero
	stage.hero_id = _hero_shown
	stage.shown.connect(func(id: String) -> void: _hero_shown = id)
	stage.act.connect(_choose)
	_stage = stage
	return stage


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		tr.custom_minimum_size = Vector2(side, side)
	return tr


func _label(t: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _choose(id: String) -> void:
	if not UiFx.tap_ok(_scroll):
		return
	# Покупка в два касания: первое меняет кнопку на «Купить за N» и предупреждает о цене остальных.
	if not SaveData.hero_owned(id) and _stage and is_instance_valid(_stage) and not _stage.confirm:
		_stage.confirm = true
		_stage.refresh()
		Sound.play("shell", -8.0)
		return
	_take_hero(id)


func _take_hero(id: String) -> void:
	var bought: bool = not SaveData.hero_owned(id)
	var price := Heroes.price()
	if not SaveData.choose_hero(id, price):
		if bought:
			Sound.play("nope")  # ракушек не хватает
		return
	if bought:
		Analytics.design("Economy:Hero:%s" % id.capitalize().replace(" ", ""), price)
	Sound.play("buy" if bought else "shell", 0.0 if bought else -4.0)
	_hero_shown = id
	_shells.text = str(SaveData.shells)
	UiFx.bump(_shells, 1.3)
	if _stage and is_instance_valid(_stage):
		_stage.refresh()
		_stage.flash()


# --- Сундук ---------------------------------------------------------------

func _make_shop() -> Control:
	# Сундук дня стоит на сцене во весь экран (ChestStage), как герой на вкладке «Герои».
	_chest = ChestStage.new()
	_chest.host = self
	_chest.before = _root
	_chest.act.connect(func() -> void:
		if UiFx.tap_ok(_scroll):
			_open_chest())
	return _chest


func _open_chest() -> void:
	Ads.open_chest(func(result: Dictionary) -> void:
		if not result.is_empty():
			_play_chest(result))


## Открытие начинается с сундука на сцене: тот же сундук, на том же месте.
func _play_chest(result: Dictionary) -> void:
	if _chest and is_instance_valid(_chest):
		_chest.hide_chest()
	var show := ChestOpening.new()
	add_child(show)
	show.play(result, func() -> void:
		_rebuild_keep_scroll(-1)
		_nav.set_dot("shop", Ads.chest_ready() and SaveData.tutorial_done)
		_paint_seg(), true)


## Пересобрать вкладку, не сбивая прокрутку.
func _rebuild_keep_scroll(_index: int) -> void:
	var pos := _scroll.scroll_vertical
	_rebuild()
	UiFx.bump(_shells, 1.3)
	await get_tree().process_frame
	_scroll.scroll_vertical = pos
