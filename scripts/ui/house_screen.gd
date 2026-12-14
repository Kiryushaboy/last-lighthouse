class_name HouseScreen
extends CanvasLayer
## «Домик · Мастерская»: улучшения за ракушки (SaveData.PERKS) одним списком без плиток (образец v2, вид Б).
## Открывается нажатием на домик в «Тихой гавани» и ссылкой «Мастерская» в итогах вылазки.
## Три раздела: перед вылазкой, в бою, на привале и добыча. В строке неоновый значок, название,
## «сейчас → станет», что делает, уровни и кнопка с ценой: нажали на цену — куплено. Внизу «Маяк · Магазин».

signal closed
signal shop_pressed  ## нажата вкладка «Магазин» нижней панели

const BACK_TINT := Color(0.55, 0.55, 0.6)
const ROW_H := 122.0
const LINE := Color(0.08, 0.14, 0.23)
const BUY_GOLD := Color("ffc23d")
const BUY_TEXT := Color("3a2200")

var _t := 0.0
var _back: Button
var _closing := false
var _shells: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _nav: NavBar
var _parts: Array[Control] = []
var _rows := {}  ## id улучшения -> строка (для вспышки после покупки)
var _focus := ""  ## какую строку подсветить: последнюю купленную или ту, с которой открыли


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  ## в бою итоги стоят на паузе
	layer = 25


func _ready() -> void:
	hide()
	_build()


func open(perk := "") -> void:
	_focus = perk if SaveData.perk(perk).size() > 0 else ""
	_nav.set_active("home", false)
	_refresh()
	_scroll.scroll_vertical = 0
	for p in _parts:
		p.modulate.a = 0.0
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 1.0, 0.2)
	show()
	UiFx.stagger(_list.get_children(), 0.03, 0.05)


func close() -> void:
	if _closing or not visible:
		return
	_closing = true
	for p in _parts:
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 0.0, 0.14)
	await get_tree().create_timer(0.16, true, false, true).timeout
	_closing = false
	hide()
	closed.emit()


## В бою первая вкладка ведёт назад к итогам, а не в главное меню.
func set_home_text(text: String) -> void:
	_nav.set_home_text(text)


## Есть ли улучшение, на которое уже хватает ракушек: тогда на домике горит красная точка.
static func can_buy_any() -> bool:
	for p in SaveData.PERKS:
		var c := SaveData.next_cost(p.id)
		if c >= 0 and c <= SaveData.shells:
			return true
	return false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_back.queue_redraw()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://art/menu/bg_ch0.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = BACK_TINT
	add_child(bg)
	WatchUi.dim(self, 0.84)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	SafeArea.apply_margin.call_deferred(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	# Шапка: кнопка назад, «Домик · МАСТЕРСКАЯ», ракушки.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 84
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	var back := _back_button()
	_back = back
	back.pressed.connect(close)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(back)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	var title := WatchUi.title(tr("Домик"), 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	names.add_child(title)
	var cap := WatchUi.caption(tr("Мастерская").to_upper(), 19, WatchUi.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	names.add_child(cap)
	var chip := WatchUi.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")

	# Список: на высоком телефоне помещается целиком, на низком листается пальцем.
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	_scroll.add_child(_list)

	_nav = NavBar.new()
	_nav.custom_minimum_size.y = NavBar.HEIGHT
	_nav.selected.connect(func(id: String) -> void:
		if id == "home":
			close()
		elif id == "shop":
			shop_pressed.emit())
	box.add_child(_nav)
	for c in box.get_children():
		if c != _nav:
			_parts.append(c)


func _refresh() -> void:
	_shells.text = str(SaveData.shells)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	for g in SaveData.GROUPS.size():
		var gh := WatchUi.caption(tr(SaveData.GROUPS[g]).to_upper(), 21, PerkIcon.GROUP_COLORS[g])
		gh.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		gh.custom_minimum_size.y = 52
		gh.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_list.add_child(gh)
		for p: Dictionary in SaveData.PERKS:
			if int(p.group) == g:
				var row := _make_row(p)
				_list.add_child(row)
				_rows[p.id] = row


## Строка улучшения: значок, название, «сейчас → станет», что делает, уровни и цена.
func _make_row(p: Dictionary) -> Control:
	var id: String = p.id
	var lvl := SaveData.level_of(id)
	var cost := SaveData.next_cost(id)
	var max_lvl: int = p.costs.size()
	var col := PerkIcon.color_of(id)
	var row := _Row.new()
	row.color = col
	row.lit = id == _focus
	row.custom_minimum_size.y = ROW_H

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 10
	hb.offset_right = -6
	hb.add_theme_constant_override("separation", 16)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hb)
	var icon := PerkIcon.new()
	icon.id = id
	icon.color = col
	icon.dim = lvl == 0 and (cost < 0 or cost > SaveData.shells)
	icon.custom_minimum_size = Vector2(70, 70)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(icon)

	var tx := VBoxContainer.new()
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.add_theme_constant_override("separation", 2)
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(tx)
	var name_l := WatchUi.title(tr(p.title), 29)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tx.add_child(name_l)
	var eff := RichTextLabel.new()
	eff.bbcode_enabled = true
	eff.fit_content = true
	eff.scroll_active = false
	eff.autowrap_mode = TextServer.AUTOWRAP_OFF
	eff.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eff.add_theme_font_size_override("normal_font_size", 22)
	eff.add_theme_color_override("default_color", WatchUi.MUTED)
	eff.text = _effect_text(p, lvl)
	tx.add_child(eff)
	var what := WatchUi.text(tr(p.desc), 18, Color(WatchUi.MUTED, 0.8))
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	what.add_theme_constant_override("outline_size", 0)
	tx.add_child(what)

	var rt := VBoxContainer.new()
	rt.alignment = BoxContainer.ALIGNMENT_CENTER
	rt.add_theme_constant_override("separation", 10)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(rt)
	var pips := _Pips.new()
	pips.level = lvl
	pips.max_level = max_lvl
	pips.color = col
	pips.size_flags_horizontal = Control.SIZE_SHRINK_END
	rt.add_child(pips)
	if SaveData.test_mode:
		# Тестовый режим: уровень свободно убавляется и прибавляется.
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 8)
		for step in [-1, 1]:
			var b := _price_button("−" if step < 0 else "+", step > 0, false)
			b.custom_minimum_size.x = 64
			b.disabled = (lvl <= 0) if step < 0 else (lvl >= max_lvl)
			b.pressed.connect(_shift.bind(id, step))
			pair.add_child(b)
		rt.add_child(pair)
	elif cost < 0:
		rt.add_child(_price_button(tr("Макс."), false, true))
	else:
		var b := _price_button(str(cost), cost <= SaveData.shells, false, true)
		b.pressed.connect(_buy.bind(id, b))
		rt.add_child(b)
	return row


## «+8% опыта → +16% опыта»: сейчас серым, следующий уровень мятным. До покупки — только что даст.
func _effect_text(p: Dictionary, lvl: int) -> String:
	var steps: Array = p.steps
	var mint := WatchUi.MINT.to_html(false)
	if lvl <= 0:
		return "[color=#%s]%s[/color]" % [mint, tr(steps[0])]
	if lvl >= steps.size():
		return "[color=#%s]%s[/color]" % [mint, tr(steps[-1])]
	return "%s  →  [color=#%s]%s[/color]" % [tr(steps[lvl - 1]), mint, tr(steps[lvl])]


## Кнопка цены: золотая, когда хватает ракушек, тёмная, когда нет, мятная рамка «Макс.».
func _price_button(text: String, can: bool, maxed: bool, shell := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(138, 58)
	b.add_theme_font_override("font", WatchUi.TITLE_FONT)
	b.add_theme_font_size_override("font_size", 27)
	var fc := BUY_TEXT if can else (WatchUi.MINT if maxed else WatchUi.MUTED)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(c, fc)
	b.add_theme_constant_override("outline_size", 0)
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(18)
	st.anti_aliasing_size = 1.5
	st.content_margin_left = 16
	st.content_margin_right = 16
	if can:
		st.bg_color = BUY_GOLD
		st.border_color = Color("ffe48a")
		st.border_width_top = 2
		st.shadow_color = Color(BUY_GOLD, 0.3)
		st.shadow_size = 10
	elif maxed:
		st.bg_color = Color(0, 0, 0, 0)
		st.border_color = Color(WatchUi.MINT, 0.4)
		st.set_border_width_all(2)
	else:
		st.bg_color = Color(0.06, 0.14, 0.25)
		st.border_color = Color(0.11, 0.24, 0.41)
		st.set_border_width_all(2)
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, st)
	if shell:
		b.icon = WatchUi.SHELL
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_constant_override("h_separation", 6)
		var ic := Color(1, 1, 1, 1.0 if can else 0.5)
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color", "icon_disabled_color"]:
			b.add_theme_color_override(c, ic)
	if maxed:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		UiFx.add_press_feedback(b)
	return b


func _buy(id: String, b: Button) -> void:
	if not SaveData.buy(id):
		# Не хватает ракушек: кнопка вздрагивает, покупки нет.
		UiFx.bump(b, 1.12)
		Sound.play("nope")  # мягкий глухой стук
		return
	Analytics.design("Economy:Perk:%s:L%d" % [id.capitalize().replace(" ", ""), SaveData.level_of(id)])
	Sound.play("buy")
	Settings.vibrate(50, 0.6)
	_after_change(id)


func _shift(id: String, step: int) -> void:
	SaveData.shift_level(id, step)
	Sound.play("levelup" if step > 0 else "shell", -6.0)
	_after_change(id)


func _after_change(id: String) -> void:
	var at := _scroll.scroll_vertical
	_focus = id
	_refresh()
	_scroll.set_deferred("scroll_vertical", at)
	UiFx.bump(_shells, 1.3)
	var row: Control = _rows.get(id)
	if row:
		row.modulate = Color(1.7, 1.5, 1.2)
		row.create_tween().set_ignore_time_scale().tween_property(row, "modulate", Color.WHITE, 0.5)


func _back_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(80, 80)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.12, 0.25, 0.85)
	st.border_color = Color(0.165, 0.29, 0.49)
	st.set_border_width_all(3)
	st.set_corner_radius_all(26)
	st.shadow_color = Color(WatchUi.CYAN, 0.16)
	st.shadow_size = 12
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.draw.connect(func() -> void:
		var c := b.size / 2.0 + Vector2(-(2.0 + sin(_t * 2.4) * 2.5), 0)
		var pts := PackedVector2Array([c + Vector2(7.0, -15.0), c + Vector2(-7.0, 0), c + Vector2(7.0, 15.0)])
		b.draw_polyline(pts, Color(WatchUi.CYAN, 0.25), 12.0, true)
		b.draw_polyline(pts, WatchUi.SKY, 5.5, true)
		for p in pts:
			b.draw_circle(p, 2.75, WatchUi.SKY))
	UiFx.add_press_feedback(b)
	return b


## Строка без плитки: тонкая линия снизу; последняя купленная — с полоской своего цвета слева.
class _Row extends Control:
	var color := Color.WHITE
	var lit := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), HouseScreen.LINE, 2.0)
		if lit:
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.06, 0.14, 0.25, 0.8)
			st.set_corner_radius_all(10)
			draw_style_box(st, Rect2(Vector2(0, 3), size - Vector2(0, 6)))
			draw_rect(Rect2(0, 6, 4, size.y - 12), color)


## Уровни улучшения короткими полосками; купленные светятся цветом раздела.
class _Pips extends Control:
	var level := 0
	var max_level := 1
	var color := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 10)

	func _ready() -> void:
		custom_minimum_size.x = max_level * 26.0 - 6.0

	func _draw() -> void:
		for i in max_level:
			var r := Rect2(i * 26.0, 1, 20, 8)
			if i < level:
				draw_rect(r.grow(3), Color(color, 0.2))
				draw_rect(r, color)
			else:
				draw_rect(r, Color(0.11, 0.17, 0.27))
