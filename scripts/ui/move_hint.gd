class_name MoveHint
extends CanvasLayer
## Подсказка первой вылазки: как ходить. Бой не останавливает, висит под героем
## и гаснет, как только герой прошёл несколько шагов.

const GOAL := 160.0  ## сколько пройти, чтобы подсказка ушла
const CYAN := Color(0.37, 0.9, 1.0)

var player: Node2D
var _walked := 0.0
var _last := Vector2.ZERO
var _root: Control
var _gone := false


func _ready() -> void:
	layer = 5
	var screen := get_viewport().get_visible_rect().size
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var trace := _Trace.new()
	trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trace.position = Vector2(screen.x / 2.0 - 150.0, screen.y * 0.65)
	_root.add_child(trace)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	box.position = Vector2(50, screen.y * 0.65 + 165.0)
	box.size = Vector2(screen.x - 100.0, 0)
	_root.add_child(box)
	box.add_child(_label(tr("Ведите пальцем по экрану"), 36, Color.WHITE))
	box.add_child(_label(tr("Смотритель идёт следом и стреляет сам"), 27, Color(0.66, 0.74, 0.83)))
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.5).set_delay(0.6)
	if player:
		_last = player.global_position


func _process(_delta: float) -> void:
	if _gone or not is_instance_valid(player):
		return
	_walked += player.global_position.distance_to(_last)
	_last = player.global_position
	if _walked >= GOAL:
		_gone = true
		Analytics.design("Intro:Move:Done")
		var tw := create_tween()
		tw.tween_property(_root, "modulate:a", 0.0, 0.5)
		tw.tween_callback(queue_free)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 8)
	return l


## Пунктирный след пальца с бегущей точкой.
class _Trace extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 0.6, 1.0)
		queue_redraw()

	func _at(k: float) -> Vector2:
		var a := Vector2(40, 110)
		var b := Vector2(90, 30)
		var c := Vector2(170, 130)
		var d := Vector2(250, 50)
		return a.bezier_interpolate(b, c, d, k)

	func _draw() -> void:
		for i in 12:
			draw_circle(_at(i / 12.0), 3.0, Color(0.37, 0.9, 1.0, 0.7))
		var p := _at(ease(_t, -2.0))
		draw_circle(p, 24.0, Color(0.37, 0.9, 1.0, 0.14))
		draw_arc(p, 24.0, 0.0, TAU, 32, Color(0.37, 0.9, 1.0), 4.0, true)
		draw_circle(p, 9.0, Color(0.37, 0.9, 1.0))
