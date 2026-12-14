class_name StoryCard
extends CanvasLayer
## Табличка сюжета: экран темнеет, сверху тёплый огонёк фонаря, под ним пометка и строки сюжета.
## Закрывается только касанием (сама не исчезает), но не раньше MIN_TIME секунд, как таблички врагов.
## key — что запомнить в SaveData.seen_mobs, чтобы не показывать второй раз.

signal closed

const MIN_TIME := 0.9
const GOLD := Color(1.0, 0.84, 0.4)
const CYAN := Color(0.37, 0.9, 1.0)

var _t := 0.0
var _closing := false
var _pause := false
var _was_paused := false
var _root: Control
var _hint: Label


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS


## tag — пометка сверху («Журнал смотрителя · запись 3»), lines — строки сюжета (уже переведённые),
## go — надпись внизу вместо «Коснитесь, чтобы продолжить», pause — остановить бой, пока открыта.
func open(key: String, tag: String, lines: Array, go := "", pause := true) -> void:
	Sound.play("story")
	_pause = pause
	if pause:
		_was_paused = get_tree().paused
		get_tree().paused = true
	var screen := get_viewport().get_visible_rect().size
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.02, 0.045, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var flame := _Flame.new()
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(flame)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.position = Vector2(64, 0)
	box.size = Vector2(screen.x - 128.0, 0)
	_root.add_child(box)
	var tag_l := WatchUi.caption(tag, 23, CYAN)
	tag_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tag_l)
	box.add_child(_gap(34))
	for i in lines.size():
		if i > 0:
			box.add_child(_gap(22))
		box.add_child(_line(String(lines[i])))

	_hint = Label.new()
	_hint.text = go if go != "" else tr("Коснитесь, чтобы продолжить")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if go != "":
		_hint.theme_type_variation = &"TitleLabel"
		_hint.add_theme_font_size_override("font_size", 40)
		_hint.add_theme_color_override("font_color", GOLD)
	else:
		_hint.add_theme_font_size_override("font_size", 26)
		_hint.add_theme_color_override("font_color", Color(0.56, 0.65, 0.74))
	_hint.position = Vector2(0, screen.y - (170.0 if go != "" else 120.0))
	_hint.size.x = screen.x
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.modulate.a = 0.0
	_root.add_child(_hint)

	_root.modulate.a = 0.0
	_place.call_deferred(box, flame, screen)
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.35)
	var th := create_tween()
	th.tween_interval(MIN_TIME)
	th.tween_property(_hint, "modulate:a", 1.0, 0.3)
	if key != "":
		SaveData.mark_seen(key)
		Analytics.design("Story:%s" % key.capitalize().replace(" ", ""))


## Текст чуть выше середины, огонёк над ним. Высоту строк с переносом видно только после раскладки.
func _place(box: VBoxContainer, flame: Control, screen: Vector2) -> void:
	box.size.y = 0.0
	await get_tree().process_frame
	var h := box.size.y
	box.position.y = clampf(screen.y * 0.46 - h / 2.0, 260.0, screen.y - 260.0 - h)
	flame.position = Vector2(screen.x / 2.0, box.position.y - 120.0)


func _process(delta: float) -> void:
	_t += delta


func _input(event: InputEvent) -> void:
	if _t < MIN_TIME or _closing:
		return
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	if _pause:
		get_tree().paused = _was_paused
	# Сразу: следующая табличка (задание части) встаёт без щели, в которую успел бы начаться бой.
	closed.emit()
	var tw := create_tween()
	if _root:
		tw.tween_property(_root, "modulate:a", 0.0, 0.22)
	tw.tween_callback(queue_free)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Строка сюжета: светлая, с лёгким наклоном и золотой чертой слева (как строка истории у врага, крупнее).
func _line(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	var bar := ColorRect.new()
	bar.color = Color(GOLD, 0.6)
	bar.custom_minimum_size = Vector2(3, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
	l.add_theme_constant_override("line_spacing", 6)
	var f := FontVariation.new()
	f.base_font = l.get_theme_default_font()
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.16, 1), Vector2.ZERO)
	l.add_theme_font_override("font", f)
	row.add_child(l)
	return row


## Огонёк фонаря: тёплое мерцающее пятно и неоновый контур язычка.
class _Flame extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k := 1.0 + 0.06 * sin(_t * 7.0) + 0.04 * sin(_t * 11.3)
		for i in 6:
			var r := (120.0 - i * 18.0) * k
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.7, 0.3, 0.035 + i * 0.02))
		var tip := Vector2(1.5 * sin(_t * 5.0), -44.0 * k)
		var pts := PackedVector2Array()
		for i in 21:
			var a := PI * i / 20.0
			pts.append(Vector2(cos(a) * 16.0, sin(a) * 16.0 + 6.0))
		pts.append(tip)
		pts.append(pts[0])
		var body := pts.slice(0, pts.size() - 1)
		draw_colored_polygon(body, Color(0.07, 0.04, 0.02, 0.9))
		draw_polyline(pts, Color(1.0, 0.84, 0.4), 3.5, true)
		draw_circle(Vector2(0, 8), 5.0, Color(1.0, 0.95, 0.75))
