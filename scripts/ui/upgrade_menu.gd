class_name UpgradeMenu
extends CanvasLayer
## Выбор 1 из 3 предметов: оружие (до 2) или амулет (до 3). Сверху полоска слотов:
## квадраты — оружие, круги — амулеты. Ниже три крупные строки без рамок, между ними
## тонкие линии. Строки выезжают по очереди; выбранная вспыхивает, остальные гаснут.

signal chosen(id: String)

var _dim: ColorRect
var _level: Label
var _title: Label
var _slots: HBoxContainer
var _choices: VBoxContainer

var _picking := false
var last_choices: Array = []  ## что предложено сейчас (читает бот проверки баланса)


func _ready() -> void:
	_dim = WatchUi.dim(self, 0.9)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 50
	box.offset_right = -44
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_slots = HBoxContainer.new()
	_slots.name = "Slots"
	_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots.add_theme_constant_override("separation", 14)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_slots)
	box.add_child(WatchUi.spacer(36))
	_level = WatchUi.caption(tr("Новый уровень!"), 22, WatchUi.GOLD)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_level)
	_title = WatchUi.title(tr("Выберите предмет"), 54)
	box.add_child(_title)
	box.add_child(WatchUi.spacer(44))
	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.add_theme_constant_override("separation", 0)
	box.add_child(_choices)
	box.add_child(WatchUi.spacer(60))


func show_choices(choices: Array, taken := {}, player: Player = null) -> void:
	_picking = false
	last_choices = choices
	for child in _choices.get_children():
		child.queue_free()
	_fill_slots(taken)
	for i in choices.size():
		_choices.add_child(_make_row(choices[i], taken.get(choices[i].id, 0), player, i < choices.size() - 1))
	show()
	_dim.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.2)
	UiFx.bump(_title, 1.1)
	var rows := _choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
	UiFx.stagger([_slots, _level, _title] + rows, 0.09, 0.0)


## Полоска слотов: сначала оружие (первое — героя), потом амулеты, пустые — тусклым контуром.
func _fill_slots(taken: Dictionary) -> void:
	for c in _slots.get_children():
		c.queue_free()
	var held := Upgrades.held(taken)
	for i in Upgrades.WEAPON_SLOTS:
		_slots.add_child(_slot(held[0][i] if i < held[0].size() else "", taken, true))
	_slots.add_child(WatchUi.spacer(10))
	for i in Upgrades.AMULET_SLOTS:
		_slots.add_child(_slot(held[1][i] if i < held[1].size() else "", taken, false))


func _slot(id: String, taken: Dictionary, weapon: bool) -> Control:
	var cell := Slot.new()
	cell.square = weapon
	cell.color = UpgradeIcon.color_of(id) if id != "" else WatchUi.MUTED
	cell.empty = id == ""
	if id != "":
		var icon := UpgradeIcon.new()
		icon.id = id
		icon.icon_size = 60.0
		icon.glow = false
		icon.position = Vector2(12, 12)
		cell.add_child(icon)
		var lvl := WatchUi.caption(str(taken.get(id, 0)), 18, WatchUi.GOLD)
		lvl.position = Vector2(62, 56)
		cell.add_child(lvl)
	return cell


func _make_row(upgrade: Dictionary, level: int, player: Player, with_line: bool) -> Button:
	var color := UpgradeIcon.color_of(upgrade.id)
	var row := Button.new()
	row.flat = true
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, 228)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		row.add_theme_stylebox_override(st, StyleBoxEmpty.new())

	# Медальон: значок в светящемся кольце цвета улучшения.
	var weapon := Upgrades.is_weapon(upgrade.id)
	var medal := Medal.new()
	medal.color = color
	medal.square = weapon
	medal.position = Vector2(0, 34)
	row.add_child(medal)
	var icon := UpgradeIcon.new()
	icon.id = upgrade.id
	icon.icon_size = 124.0
	icon.glow = false
	icon.position = Vector2(18, 18)
	medal.add_child(icon)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 190
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title := WatchUi.title(upgrade.title, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Длинное название уменьшаем, чтобы метка «НОВОЕ» оставалась в строке.
	var fs := 36
	var room := 220.0 if level == 0 and weapon else 300.0  # «НОВОЕ ОРУЖИЕ» длиннее «УР. 2»
	while fs > 24 and WatchUi.TITLE_FONT.get_string_size(upgrade.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 2
	title.add_theme_font_size_override("font_size", fs)
	head.add_child(title)
	var tag := tr("УР. %d") % (level + 1)
	if level == 0:
		tag = tr("НОВОЕ ОРУЖИЕ") if weapon else tr("АМУЛЕТ")
	head.add_child(_tag(tag, color))

	# «Урон: 1 → 2»: подпись тусклее, числа ярко.
	var parts := Upgrades.describe(upgrade.id, level, player).split(": ", true, 1)
	var stat := RichTextLabel.new()
	stat.bbcode_enabled = true
	stat.fit_content = true
	stat.scroll_active = false
	stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat.add_theme_font_size_override("normal_font_size", 26)
	stat.add_theme_font_size_override("bold_font_size", 26)
	stat.add_theme_color_override("default_color", WatchUi.SOFT)
	stat.add_theme_constant_override("outline_size", 0)
	stat.text = parts[0] if parts.size() < 2 else "%s  [color=#%s]%s[/color]" % [parts[0], WatchUi.GOLD.to_html(false), parts[1]]
	col.add_child(stat)

	col.add_child(WatchUi.spacer(4))
	var pips := Pips.new()
	pips.bars = true
	pips.level = level + 1
	pips.max_level = Upgrades.max_level(upgrade.id)
	pips.color = color.lightened(0.15)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pips.custom_minimum_size = Vector2(46.0 * pips.max_level, 8)
	col.add_child(pips)

	if with_line:
		var line := WatchUi.line()
		line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_left = -50
		line.offset_right = 44
		line.offset_top = -1
		line.offset_bottom = 1
		row.add_child(line)

	UiFx.add_press_feedback(row)
	row.pressed.connect(_pick.bind(upgrade.id, row))
	return row


## Маленькая метка «НОВОЕ ОРУЖИЕ» / «АМУЛЕТ» / «УР. 2» в цвет предмета.
func _tag(text: String, color: Color) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color, 0.2)
	st.set_corner_radius_all(16)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(WatchUi.caption(text, 17, color.lightened(0.3)))
	return p


func _unhandled_input(event: InputEvent) -> void:
	# Клавиши 1-3 на ноутбуке.
	if not visible or not event is InputEventKey or not event.pressed:
		return
	var index: int = (event as InputEventKey).keycode - KEY_1
	var buttons := _choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
	if index >= 0 and index < buttons.size():
		(buttons[index] as Button).pressed.emit()


func _pick(id: String, row: Button) -> void:
	if _picking:
		return
	_picking = true
	var tw := create_tween().set_ignore_time_scale().set_parallel()
	for other in _choices.get_children():
		if other != row:
			tw.tween_property(other, "modulate:a", 0.0, 0.15)
	row.pivot_offset = row.size / 2.0
	tw.tween_property(row, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_BACK)
	tw.tween_property(row, "modulate", Color(1.6, 1.4, 1.0), 0.12)
	tw.chain().tween_property(_dim, "modulate:a", 0.0, 0.12)
	tw.tween_property(row, "modulate:a", 0.0, 0.12)
	await tw.finished
	hide()
	chosen.emit(id)


## Светящееся кольцо под значком: у оружия скруглённый квадрат, у амулета круг.
class Medal extends Control:
	var color := Color.WHITE
	var square := false

	func _init() -> void:
		custom_minimum_size = Vector2(160, 160)
		size = Vector2(160, 160)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(120, 120), Vector2(240, 240)), false, Color(color, 0.3))
		if square:
			var r := Rect2(c - Vector2(70, 70), Vector2(140, 140))
			_round_rect(r, Color(0.03, 0.07, 0.14, 0.92), 0.0)
			_round_rect(r, Color(color, 0.14), 0.0)
			_round_rect(r, Color(color, 0.25), 9.0)
			_round_rect(r, color.lightened(0.15), 3.5)
			return
		draw_circle(c, 76.0, Color(0.03, 0.07, 0.14, 0.92))
		draw_circle(c, 76.0, Color(color, 0.14))
		draw_arc(c, 76.0, 0.0, TAU, 64, Color(color, 0.25), 9.0, true)
		draw_arc(c, 76.0, 0.0, TAU, 64, color.lightened(0.15), 3.5, true)

	func _round_rect(r: Rect2, col: Color, width: float) -> void:
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(30)
		st.anti_aliasing = true
		if width <= 0.0:
			st.bg_color = col
		else:
			st.draw_center = false
			st.border_color = col
			st.set_border_width_all(int(width))
		draw_style_box(st, r)


## Ячейка полоски слотов: квадрат для оружия, круг для амулета. Пустая — тусклый контур.
class Slot extends Control:
	var color := Color.WHITE
	var square := false
	var empty := true

	func _init() -> void:
		custom_minimum_size = Vector2(84, 84)
		size = Vector2(84, 84)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(20 if square else 42)
		st.anti_aliasing = true
		st.bg_color = Color(0.03, 0.07, 0.14, 0.5 if empty else 0.9)
		st.border_color = Color(color, 0.35 if empty else 0.9)
		st.set_border_width_all(2 if empty else 3)
		draw_style_box(st, Rect2(Vector2.ZERO, size))
