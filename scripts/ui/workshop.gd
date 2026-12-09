class_name Workshop
extends CanvasLayer
## Мастерская: три вкладки. «Бонусы» — вечные улучшения за ракушки (плитки из SaveData.PERKS),
## «Герои» — выбор и покупка героя (Heroes.LIST), «Сундук» — сундук дня за ролик. Покупок за деньги в игре нет.
## Всё собирается кодом.

signal closed
signal tab_requested(id: String)  ## нажата вкладка внизу («Маяк» — закрыть мастерскую)

const SHELL := preload("res://art/sprites/seashell.svg")
const GLOW := preload("res://art/fx/glow.tres")
const WEAPON_TEXT := {"harpoon": "Гарпуны", "lightning": "Цепная молния", "aura": "Огненный круг", "bats": "Летучие мыши", "wave": "Песня-волна"}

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


func _ready() -> void:
	_build()


func open(tab := "perks") -> void:
	_tab = tab
	_rebuild()
	_nav.set_dot("shop", Ads.chest_ready() and SaveData.tutorial_done)
	show()
	UiFx.pop_in(_root)
	_scroll.scroll_vertical = 0


## Переключиться на вкладку, не закрывая мастерскую.
func show_tab(tab: String) -> void:
	_switch(tab)


## В бою первая вкладка ведёт назад к итогам ночи, а не в главное меню.
func set_home_text(text: String) -> void:
	_nav.set_home_text(text)


func close() -> void:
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
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	# Шапка: название вкладки слева, ракушки справа.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 84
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
			close()
		else:
			_switch(id)
			tab_requested.emit(id))
	box.add_child(_nav)


func _switch(tab: String) -> void:
	if tab == _tab:
		return
	_tab = tab
	_rebuild()
	_scroll.scroll_vertical = 0
	UiFx.stagger(_content.get_children(), 0.04, 0.0)


func _rebuild() -> void:
	_shells.text = str(SaveData.shells)
	_nav.set_active(_tab)
	_title.text = {"perks": tr("Бонусы"), "heroes": tr("Герои"), "shop": tr("Сундук")}[_tab]
	_hint.text = {"perks": tr("Улучшения навсегда. Действуют каждую ночь."),
			"heroes": tr("У каждого героя своё оружие."), "shop": tr("Бесплатные ракушки каждый день.")}[_tab]
	# На невысоком экране подсказку под названием «Бонусы» прячем: место нужно кнопке.
	(_hint.get_parent() as Control).visible = _tab != "perks" or get_viewport().get_visible_rect().size.y >= 1420.0
	if _content:
		_content.queue_free()
	if _tab == "perks":
		_content = _make_perks()
	elif _tab == "heroes":
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 16)
		for h in Heroes.LIST:
			list.add_child(_make_hero(h))
		_content = list
	else:
		_content = _make_shop()
	if _tab != "perks":
		_tiles = _content
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		WatchUi.set_cta(buy, tr("Улучшить · %d") % cost, tr("ракушек хватает"))
	else:
		var missing := cost - SaveData.shells
		var nights := ceili(float(missing) / NIGHT_INCOME)
		var sub := tr("не хватает %d") % missing
		if nights <= 5:
			sub += " · " + tr("примерно %d %s") % [nights, WatchUi.plural(nights, tr("ночь"), tr("ночи"), tr("ночей"))]
		WatchUi.set_cta(buy, tr("Улучшить · %d") % cost, sub, false)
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
			custom_minimum_size.y = 208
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
		name_l.offset_top = 118 if compact else 148
		name_l.offset_bottom = 170 if compact else 206
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(name_l)

	func _draw() -> void:
		var lvl := SaveData.level_of(perk.id)
		var max_lvl: int = perk.costs.size()
		var cost := SaveData.next_cost(perk.id)
		var maxed := cost < 0
		var can := not maxed and cost <= SaveData.shells
		var col := WatchUi.GOLD if maxed else UpgradeIcon.color_of(perk.id).lightened(0.1)
		var c := Vector2(size.x / 2.0, 62.0 if compact else 76.0)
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
		var y := 196.0 if compact else 236.0
		if maxed:
			var w := font.get_string_size(max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, Vector2(c.x - w / 2.0, y), max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, WatchUi.GOLD)
		else:
			var text := str(cost)
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			var x := c.x - (w + 36.0) / 2.0
			draw_texture_rect(WatchUi.SHELL, Rect2(x, y - 26.0, 30, 30), false, Color(1, 1, 1, 1.0 if can else 0.45))
			draw_string(font, Vector2(x + 36.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
					Color.WHITE if can else Color(0.44, 0.51, 0.66))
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


func _make_hero(h: Dictionary) -> Control:
	var owned: bool = SaveData.hero_owned(h.id)
	var chosen: bool = SaveData.hero == h.id
	var neon: Color = h.neon
	var card := _tile(neon, chosen)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	# Портрет: свечение цвета героя и сам герой, закрытый — тёмным силуэтом.
	var portrait := Control.new()
	var tall: bool = h.has("portrait") and HeroPortrait.has(h.portrait)
	portrait.custom_minimum_size = Vector2(236, 352) if tall else Vector2(170, 170)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var glow := _picture(GLOW, 0)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(neon, 0.3 if tall else (0.55 if owned else 0.15))
	portrait.add_child(glow)
	if tall:
		# Герой в полный рост с живой анимацией. Закрытых показываем во всей красе: так их хочется купить.
		var figure := HeroPortrait.new()
		figure.hero = h.portrait
		figure.set_anchors_preset(Control.PRESET_FULL_RECT)
		portrait.add_child(figure)
	else:
		var sprite := _picture(load(h.sprite), 0)
		sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
		sprite.modulate = Color.WHITE if owned else Color(0.16, 0.18, 0.26)
		portrait.add_child(sprite)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var name_label := _label(h.title, 34, neon.lightened(0.4))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.theme_type_variation = &"TitleLabel"
	text.add_child(name_label)
	var weapon := _label("%s  ·  ♥ %d" % [tr(h.get("weapon_text", WEAPON_TEXT.get(h.weapon, ""))), h.hp], 22, Color(0.6, 1.0, 0.82))
	weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(weapon)
	var desc := _label(h.desc, 20, Color(1, 1, 1, 0.75))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(desc)

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 76)
	if chosen:
		btn.text = tr("Выбран")
		btn.disabled = true
	elif owned:
		btn.text = tr("Выбрать")
		btn.theme_type_variation = &"PrimaryButton"
	else:
		btn.theme_type_variation = &"PrimaryButton"
		btn.disabled = SaveData.shells < Heroes.price()
		_price(btn, Heroes.price())
	btn.pressed.connect(_choose.bind(h.id))
	text.add_child(btn)
	return card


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
	if not SaveData.hero_owned(id):
		_confirm_hero(id)
		return
	_take_hero(id)


## Перед покупкой предупредить: остальные герои после неё подорожают.
func _confirm_hero(id: String) -> void:
	var h := Heroes.get_hero(id)
	var cost := Heroes.price()
	var text := tr("Цена: %d ракушек.") % cost
	if Heroes.others_locked(id) > 0:
		text += "\n" + tr("После покупки остальные герои подорожают до %d ракушек.") % Heroes.price_after(Heroes.bought_count() + 1)
	var dlg := UiDialog.new()
	add_child(dlg)
	dlg.setup(tr("Открыть героя «%s»?") % tr(h.title), text, Color(h.neon).lightened(0.4))
	dlg.add_choice(tr("Купить за %d") % cost, true, _take_hero.bind(id))
	dlg.add_choice(tr("Отмена"), false, func() -> void: pass)
	dlg.open()


func _take_hero(id: String) -> void:
	var bought: bool = not SaveData.hero_owned(id)
	var price := Heroes.price()
	if not SaveData.choose_hero(id, price):
		return
	if bought:
		Analytics.design("Economy:Hero:%s" % id.capitalize().replace(" ", ""), price)
	Sound.play("levelup" if bought else "shell", -4.0)
	var index := Heroes.LIST.map(func(h): return h.id).find(id)
	_rebuild_keep_scroll(index)


# --- Сундук ---------------------------------------------------------------

func _make_shop() -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)

	# Сундуки за рекламу: до трёх в день, каждый следующий реже (обычный, редкий, золотой).
	var ready := Ads.chest_ready()
	var tier := Ads.chest_tier()
	var r := Ads.chest_range(tier)
	var left := Ads.CHESTS_PER_DAY - Ads.chests_today()
	var chest_btn := tr("Новые сундуки завтра")
	if ready:
		chest_btn = tr("▶  Открыть за рекламу")
	var desc := tr("Сегодня осталось: %d из %d. Внутри %d–%d ракушек.") % [left, Ads.CHESTS_PER_DAY, r.x, r.y] if ready \
			else tr("Все три сундука на сегодня открыты.")
	list.add_child(_offer(load("res://art/chest/%s_icon.svg" % ChestOpening.TIER_FILE[tier]), ChestOpening.TIER_COLOR[tier],
			tr(ChestOpening.TIER_NAME[tier]), desc, chest_btn, ready, not ready, _open_chest))

	var note := _label(tr("Реклама в игре только по вашему желанию: за ролик — награда. Ракушки зарабатываются в ночах, заданиях дня и сундуке."), 20, Color(1, 1, 1, 0.55))
	list.add_child(note)
	return list


## Плитка магазина: значок слева, название, описание и кнопка.
func _offer(icon: Texture2D, col: Color, title: String, desc: String, btn_text: String,
		primary: bool, disabled: bool, action: Callable) -> Control:
	var card := _tile(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(120, 120)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(holder)
	var glow := _picture(GLOW, 0)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(col, 0.4)
	holder.add_child(glow)
	var pic := _picture(icon, 0)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 14
	pic.offset_top = 14
	pic.offset_right = -14
	pic.offset_bottom = -14
	holder.add_child(pic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	var t := _label(title, 30, col.lightened(0.4))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.theme_type_variation = &"TitleLabel"
	text.add_child(t)
	var d := _label(desc, 21, Color(1, 1, 1, 0.75))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(d)
	var b := Button.new()
	b.text = btn_text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.disabled = disabled
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	b.pressed.connect(func() -> void:
		if UiFx.tap_ok(_scroll):
			action.call())
	text.add_child(b)
	return card


func _open_chest() -> void:
	Ads.open_chest(func(result: Dictionary) -> void:
		if result.is_empty():
			return
		var show := ChestOpening.new()
		add_child(show)
		show.play(result, func() -> void:
			_rebuild_keep_scroll(-1)
			_nav.set_dot("shop", Ads.chest_ready() and SaveData.tutorial_done)))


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
