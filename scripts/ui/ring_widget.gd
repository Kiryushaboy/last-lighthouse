class_name RingWidget
extends Button
## Круг «на сегодня» в главном меню: кольцо прогресса, значок или число внутри и две подписи снизу.
## Без рамок и плашек: только круг на фоне сцены.

const FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const D := 107.0  ## диаметр круга

var fraction := 0.0
var ring_color := Color("4dd9ff")
var icon_tex: Texture2D
var icon_dim := false
var center_text := ""  ## вместо значка, например «1/3» (часть после «/» рисуется тусклее)
var badge := 0  ## красная метка с числом: что-то можно забрать

var _title: Label
var _sub: Label


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(220, 190)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_title = _label(25, Color.WHITE, 120)
	_sub = _label(22, Color(0.56, 0.64, 0.78), 152)
	UiFx.add_press_feedback(self)


func _label(font_size: int, color: Color, top: float) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.offset_bottom = top + 32
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.1, 0.55))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func set_texts(title: String, sub: String, sub_color := Color(0.56, 0.64, 0.78)) -> void:
	_title.text = title
	_sub.text = sub
	_sub.add_theme_color_override("font_color", sub_color)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, D / 2.0 + 2.0)
	var r := D / 2.0 - 5.0
	draw_circle(c, r + 3.0, Color(0.03, 0.075, 0.15, 0.9))
	draw_arc(c, r, 0.0, TAU, 64, Color(1, 1, 1, 0.11), 7.0, true)
	if fraction > 0.0:
		var to := -PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0)
		draw_arc(c, r, -PI / 2.0, to, 64, Color(ring_color, 0.22), 13.0, true)
		draw_arc(c, r, -PI / 2.0, to, 64, ring_color, 7.0, true)
		if fraction < 1.0:
			# Скруглённые концы дуги.
			draw_circle(c + Vector2(0, -r), 3.5, ring_color)
			draw_circle(c + Vector2.from_angle(to) * r, 3.5, ring_color)
	if icon_tex:
		var s := 78.0
		draw_texture_rect(icon_tex, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(1, 1, 1, 0.35 if icon_dim else 1.0))
	elif center_text != "":
		var parts := center_text.split("/")
		var fs := 31
		var w0 := FONT.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var rest := "/" + parts[1] if parts.size() > 1 else ""
		var w1 := FONT.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := c.x - (w0 + w1) / 2.0
		draw_string(FONT, Vector2(x, c.y + fs * 0.36), parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		draw_string(FONT, Vector2(x + w0, c.y + fs * 0.36), rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.5, 0.56, 0.71))
	if badge > 0:
		var b := c + Vector2(r * 0.74, -r * 0.74)
		draw_circle(b, 21.0, Color(1.0, 0.23, 0.36, 0.3))
		draw_circle(b, 17.0, Color(0.03, 0.07, 0.17))
		draw_circle(b, 14.0, Color(1.0, 0.23, 0.36))
		var text := str(badge)
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(FONT, b + Vector2(-w / 2.0, 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
