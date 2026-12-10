class_name Workshop
extends CanvasLayer
## Магазин: три вкладки сверху. «Улучшения» — вечные бонусы за ракушки (SaveData.PERKS),
## «Герои» — выбор и покупка героя (Heroes.LIST), «Сундуки» — сундук дня за ролик. Покупок за деньги в игре нет.
## Внизу общая панель «Маяк · Магазин».
## Всё собирается кодом.

signal closed

const SHELL := preload("res://art/sprites/seashell.svg")
const GLOW := preload("res://art/fx/glow.tres")
const WEAPON_TEXT := {"harpoon": "Гарпуны", "lightning": "Цепная молния", "lantern": "Фонари с жгучим светом", "bats": "Летучие мыши", "wave": "Песня-волна"}

var _tab := "perks"
var _shells: Label
var _scroll: ScrollContainer
var _content: Control
var _root: Control
var _title: Label
var _hint: Label
var _nav: NavBar
var _tiles: Control  ## откуда брать плитку, чтобы подсветить её после покупки
var _perk := ""  ## выбранный бонус на вкладке «Бонусы»
var _hero_shown := ""  ## герой на сцене вкладки «Герои»
var _stage: HeroStage
var _seg_pill: TabPill
var _closing := false
var _seg_tab := ""
var _parts: Array[Control] = []  ## всё, кроме нижней панели: появляется при открытии
var _chest: ChestStage
var _seg := {}  ## кнопки вкладок Магазина по id

const TABS := ["perks", "heroes", "chest"]
const TAB_INFO := {"perks": ["Улучшения", "res://art/menu/icon_bonus.png"], "heroes": ["Герои", "res://art/menu/icon_hero.png"],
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
	bg.texture = load("res://art/menu/bg_ch%d.jpg" % clampi(UiTheme.chapter, 0, 9))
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
	_hint = _label("", 23, WatchUi.MUTED)
	_hint.add_theme_constant_override("outline_size", 0)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var hint_box := MarginContainer.new()
	hint_box.add_theme_constant_override("margin_left", 20)
	hint_box.add_child(_hint)
	box.add_child(hint_box)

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
	_hint.text = tr("Улучшения навсегда. Действуют каждую ночь.")
	_paint_seg()
	# На невысоком экране подсказку под названием «Бонусы» прячем: место нужно кнопке.
	(_hint.get_parent() as Control).visible = _tab == "perks" and get_viewport().get_visible_rect().size.y >= 1420.0
	if _content:
		_content.queue_free()
	if _tab == "perks":
		_content = _make_perks()
	elif _tab == "heroes":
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


# --- Бонусы --------------------------------------------------------------

const NIGHT_INCOME := 60  ## примерно столько ракушек приносит одна ночь: для подсказки «ещё N ночей»


## Вкладка «Бонусы»: девять медальонов без рамок, под ними выбранный бонус и одна золотая кнопка.
func _make_perks() -> Control:
	var ids := SaveData.PERKS.map(func(p: Dictionary) -> String: return p.id)
	# Самый дешёвый из доступных — «выгодно»; он же выбран, пока игрок не нажал на другой.
	var best := ""
	for p in SaveData.PERKS:
		var c := SaveData.next_cost(p.id)
		if c >= 0 and c <= SaveData.shells and (best == "" or c < SaveData.next_cost(best)):
			best = p.id
	if not ids.has(_perk):
		_perk = best
		if _perk == "":
			var open := SaveData.PERKS.filter(func(p: Dictionary) -> bool: return SaveData.next_cost(p.id) >= 0)
			_perk = (open[0] if not open.is_empty() else SaveData.PERKS[0]).id

	var compact := get_viewport().get_visible_rect().size.y < 1420.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6 if compact else 14)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0 if compact else 6)
	for p in SaveData.PERKS:
		var m := PerkMedal.new()
		m.perk = p
		m.selected = p.id == _perk
		m.best = p.id == best and not SaveData.test_mode
		m.best_text = tr("ВЫГОДНО")
		m.max_text = tr("Макс.").to_upper()
		m.compact = compact
		m.pressed.connect(func() -> void:
			if not UiFx.tap_ok(_scroll) or _perk == p.id:
				return
			_perk = p.id
			Sound.play("shell", -8.0)
			var pos := _scroll.scroll_vertical
			_rebuild()
			await get_tree().process_frame
			_scroll.scroll_vertical = pos)
		grid.add_child(m)
	_tiles = grid
	box.add_child(grid)
	box.add_child(WatchUi.line())
	box.add_child(_make_perk_detail(SaveData.perk(_perk)))
	return box


## Выбранный бонус: название, уровень, что он даёт сейчас и после покупки, кнопка.
func _make_perk_detail(p: Dictionary) -> Control:
	var lvl := SaveData.level_of(p.id)
	var cost := SaveData.next_cost(p.id)
	var max_lvl: int = p.costs.size()
	var col := UpgradeIcon.color_of(p.id).lightened(0.15)
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 24)
	wrap.add_theme_constant_override("margin_right", 24)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	wrap.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := WatchUi.title(p.title, 36, col)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var level := WatchUi.caption(tr("ур. %d из %d") % [lvl, max_lvl], 19, WatchUi.MUTED)
	level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(level)

	# «Урон: +2 → +3»: подпись спокойная, числа ярко.
	var parts := _change_text(p.id, lvl, cost < 0).split(": ", true, 1)
	var change := RichTextLabel.new()
	change.bbcode_enabled = true
	change.fit_content = true
	change.scroll_active = false
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change.add_theme_font_size_override("normal_font_size", 29)
	change.add_theme_color_override("default_color", WatchUi.SOFT)
	change.add_theme_constant_override("outline_size", 0)
	change.text = parts[0] if parts.size() < 2 else "%s  [color=#%s]%s[/color]" % [parts[0], WatchUi.MINT.to_html(false), parts[1]]
	box.add_child(change)

	var pips := Pips.new()
	pips.bars = true
	pips.level = lvl
	pips.max_level = max_lvl
	pips.color = col
	box.add_child(pips)
	if get_viewport().get_visible_rect().size.y >= 1420.0:
		box.add_child(WatchUi.spacer(10))

	if SaveData.test_mode:
		# Тестовый режим: уровень бонуса можно свободно убавлять и прибавлять.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		for step in [-1, 1]:
			var b := Button.new()
			b.text = "−" if step < 0 else "+"
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 96)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.theme_type_variation = &"PrimaryButton" if step > 0 else &""
			b.disabled = (lvl <= 0) if step < 0 else (lvl >= max_lvl)
			b.pressed.connect(_shift.bind(p.id, step))
			row.add_child(b)
		box.add_child(row)
		return wrap

	var buy := WatchUi.cta("")
	if cost < 0:
		WatchUi.set_cta(buy, tr("Прокачано до конца"), "", false)
	elif SaveData.shells >= cost:
		WatchUi.set_cta(buy, tr("Улучшить за %d") % cost, tr("ракушек хватает"), true, true)
	else:
		var missing := cost - SaveData.shells
		var nights := ceili(float(missing) / NIGHT_INCOME)
		var sub := tr("не хватает %d") % missing
		if nights <= 5:
			sub += " · " + tr("примерно %d %s") % [nights, WatchUi.plural(nights, tr("ночь"), tr("ночи"), tr("ночей"))]
		WatchUi.set_cta(buy, tr("Улучшить за %d") % cost, sub, false, true)
	buy.pressed.connect(_buy.bind(p.id))
	box.add_child(buy)
	return wrap


## Медальон бонуса: значок в кольце (кольцо показывает купленные уровни), название и цена.
class PerkMedal extends Button:
	var perk: Dictionary
	var selected := false
	var best := false
	var best_text := ""
	var max_text := ""
	var compact := false  ## невысокий экран: медальоны меньше, чтобы кнопка осталась на виду
	var _tex: Texture2D

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(0, 250)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		UiFx.add_press_feedback(self)

	func _ready() -> void:
		if compact:
			custom_minimum_size.y = 196
		_tex = UpgradeIcon.texture_of(perk.id)
		var name_l := Label.new()
		name_l.text = perk.title
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.add_theme_font_size_override("font_size", 22)
		name_l.add_theme_constant_override("outline_size", 0)
		name_l.add_theme_constant_override("line_spacing", -3)
		name_l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		name_l.offset_left = 4
		name_l.offset_right = -4
		name_l.offset_top = 112 if compact else 148
		name_l.offset_bottom = 162 if compact else 206
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(name_l)

	func _draw() -> void:
		var lvl := SaveData.level_of(perk.id)
		var max_lvl: int = perk.costs.size()
		var cost := SaveData.next_cost(perk.id)
		var maxed := cost < 0
		var can := not maxed and cost <= SaveData.shells
		var col := WatchUi.GOLD if maxed else UpgradeIcon.color_of(perk.id).lightened(0.1)
		var c := Vector2(size.x / 2.0, 58.0 if compact else 76.0)
		var r := 50.0 if compact else 62.0
		if selected or maxed:
			draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(110, 110), Vector2(220, 220)), false,
					Color(col, 0.38 if selected else 0.2))
		draw_circle(c, r + 4.0, Color(0.03, 0.065, 0.14, 0.94))
		draw_arc(c, r, 0.0, TAU, 64, Color(1, 1, 1, 0.11), 8.0, true)
		if lvl > 0:
			var to := -PI / 2.0 + TAU * float(lvl) / max_lvl
			draw_arc(c, r, -PI / 2.0, to, 64, Color(col, 0.25), 14.0, true)
			draw_arc(c, r, -PI / 2.0, to, 64, col, 8.0, true)
		if selected:
			draw_arc(c, r + 10.0, 0.0, TAU, 64, Color.WHITE, 4.0, true)
		if _tex:
			var s := 68.0 if compact else 84.0
			draw_texture_rect(_tex, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false,
					Color(1, 1, 1, 1.0 if lvl > 0 or can else 0.55))
		var font := ThemeDB.get_project_theme().default_font
		var y := 188.0 if compact else 236.0
		if maxed:
			var w := font.get_string_size(max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, Vector2(c.x - w / 2.0, y), max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, WatchUi.GOLD)
		else:
			var text := str(cost)
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			# Ракушка ростом с цифру и вплотную к числу, пара стоит по центру медальона.
			var x := c.x - (w + 6.0 + ShellMark.width_for(font, 26)) / 2.0
			draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
					Color.WHITE if can else Color(0.44, 0.51, 0.66))
			draw_texture_rect(WatchUi.SHELL, ShellMark.rect_at(x + w + 6.0, y, font, 26), false,
					Color(1, 1, 1, 1.0 if can else 0.45))
		if best:
			var bw := font.get_string_size(best_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22.0
			var st := StyleBoxFlat.new()
			st.bg_color = WatchUi.MINT
			st.set_corner_radius_all(13)
			st.shadow_color = Color(0.31, 0.89, 0.69, 0.5)
			st.shadow_size = 8
			var rect := Rect2(c.x + r - bw * 0.62, 2.0, bw, 26.0)
			draw_style_box(st, rect)
			draw_string(font, rect.position + Vector2(11, 19), best_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("03271c"))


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


## Что именно даст следующий уровень, в цифрах.
func _change_text(id: String, lvl: int, maxed: bool) -> String:
	var now := ""
	var next := ""
	match id:
		"hp":
			return (tr("Сердец: %d") % (5 + lvl)) if maxed else tr("Сердец: %d → %d") % [5 + lvl, 6 + lvl]
		"power":
			return (tr("Урон: +%d") % lvl) if maxed else tr("Урон: +%d → +%d") % [lvl, lvl + 1]
		"crit":
			now = "%d%%" % (lvl * 8); next = "%d%%" % ((lvl + 1) * 8)
			return (tr("Двойной урон: %s") % now) if maxed else tr("Двойной урон: %s → %s") % [now, next]
		"speed":
			now = "+%d%%" % (lvl * 5); next = "+%d%%" % ((lvl + 1) * 5)
			return (tr("Скорость: %s") % now) if maxed else tr("Скорость: %s → %s") % [now, next]
		"start":
			return (tr("Улучшений сразу: %d") % lvl) if maxed else tr("Улучшений сразу: %d → %d") % [lvl, lvl + 1]
		"bubble":
			return tr("Щит уже на старте") if maxed else tr("Щит с первой секунды")
		"regen":
			if maxed:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[lvl]
			if lvl == 0:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[1]
			return tr("Сердце раз в %d → %d с") % [SaveData.REGEN_EVERY[lvl], SaveData.REGEN_EVERY[lvl + 1]]
		"pull":
			now = "+%d%%" % (lvl * 15); next = "+%d%%" % ((lvl + 1) * 15)
			return (tr("Радиус сбора: %s") % now) if maxed else tr("Радиус сбора: %s → %s") % [now, next]
		"luck":
			now = "+%d%%" % (lvl * 10); next = "+%d%%" % ((lvl + 1) * 10)
			return (tr("Ракушек: %s") % now) if maxed else tr("Ракушек: %s → %s") % [now, next]
	return ""


func _buy(id: String) -> void:
	if not UiFx.tap_ok(_scroll) or not SaveData.buy(id):
		return
	Analytics.design("Economy:Perk:%s:L%d" % [id.capitalize().replace(" ", ""), SaveData.level_of(id)])
	Sound.play("levelup", -4.0)
	Settings.vibrate(50, 0.6)
	var index := SaveData.PERKS.map(func(p): return p.id).find(id)
	_rebuild_keep_scroll(index)


func _shift(id: String, step: int) -> void:
	if not UiFx.tap_ok(_scroll):
		return
	SaveData.shift_level(id, step)
	Sound.play("levelup" if step > 0 else "shell", -6.0)
	_rebuild_keep_scroll(SaveData.PERKS.map(func(p): return p.id).find(id))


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
		return
	if bought:
		Analytics.design("Economy:Hero:%s" % id.capitalize().replace(" ", ""), price)
	Sound.play("levelup" if bought else "shell", -4.0)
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


## Пересобрать вкладку, не сбивая прокрутку, и подсветить изменившуюся плитку.
func _rebuild_keep_scroll(index: int) -> void:
	var pos := _scroll.scroll_vertical
	_rebuild()
	UiFx.bump(_shells, 1.3)
	await get_tree().process_frame
	_scroll.scroll_vertical = pos
	if index >= 0 and index < _tiles.get_child_count():
		var tile := _tiles.get_child(index) as Control
		tile.pivot_offset = tile.size / 2.0
		tile.modulate = Color(1.8, 1.6, 1.2)
		tile.scale = Vector2(1.06, 1.06)
		var tw := tile.create_tween().set_ignore_time_scale().set_parallel()
		tw.tween_property(tile, "modulate", Color.WHITE, 0.5)
		tw.tween_property(tile, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
