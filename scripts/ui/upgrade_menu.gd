class_name UpgradeMenu
extends CanvasLayer
## Выбор 1 из 3 улучшений: три крупные строки без рамок, между ними тонкие линии.
## Строки выезжают по очереди; выбранная вспыхивает, остальные гаснут.

signal chosen(id: String)

var _dim: ColorRect
var _level: Label
var _title: Label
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
	_level = WatchUi.caption(tr("Новый уровень!"), 22, WatchUi.GOLD)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_level)
	_title = WatchUi.title(tr("Выберите улучшение"), 54)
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
	for i in choices.size():
		_choices.add_child(_make_row(choices[i], taken.get(choices[i].id, 0), player, i < choices.size() - 1))
	show()
	_dim.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.2)
	UiFx.bump(_title, 1.1)
	var rows := _choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
	UiFx.stagger([_level, _title] + rows, 0.09, 0.0)


func _make_row(upgrade: Dictionary, level: int, player: Player, with_line: bool) -> Button:
	var color := UpgradeIcon.color_of(upgrade.id)
	var row := Button.new()
	row.flat = true
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, 228)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		row.add_theme_stylebox_override(st, StyleBoxEmpty.new())

	# Медальон: значок в светящемся кольце цвета улучшения.
	var medal := Medal.new()
	medal.color = color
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
	while fs > 26 and WatchUi.TITLE_FONT.get_string_size(upgrade.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 300.0:
		fs -= 2
	title.add_theme_font_size_override("font_size", fs)
	head.add_child(title)
	head.add_child(_tag(tr("НОВОЕ") if level == 0 else tr("УР. %d") % (level + 1), color))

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
	pips.max_level = Upgrades.MAX_LEVEL
	pips.color = color.lightened(0.15)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pips.custom_minimum_size = Vector2(46.0 * Upgrades.MAX_LEVEL, 8)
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


## Маленькая метка «НОВОЕ» / «УР. 2» в цвет улучшения.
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


## Светящееся кольцо под значком.
class Medal extends Control:
	var color := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(160, 160)
		size = Vector2(160, 160)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(120, 120), Vector2(240, 240)), false, Color(color, 0.3))
		draw_circle(c, 76.0, Color(0.03, 0.07, 0.14, 0.92))
		draw_circle(c, 76.0, Color(color, 0.14))
		draw_arc(c, 76.0, 0.0, TAU, 64, Color(color, 0.25), 9.0, true)
		draw_arc(c, 76.0, 0.0, TAU, 64, color.lightened(0.15), 3.5, true)
