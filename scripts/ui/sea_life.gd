class_name SeaLife
extends Control
## Живая вода главного экрана: блики и лучи шейдером, светляки дрейфуют, пузырьки поднимаются,
## по столбу света маяка вниз струится «водопад света» до текущей ночи, а в варианте с рыбами
## воду пересекают стайки неоновых рыбок. Лежит в сцене главы под маяком, поверхность воды — y = 0.

const SHADER := preload("res://shaders/sea_light.gdshader")

var fish := false  ## стайки рыбок
var axis := 436.0  ## где столб света
var light := 0.0  ## докуда дошёл свет
var chest := Vector2(-1, -1)  ## откуда идут пузырьки сундука
var lite := Color(0.62, 0.85, 1.0)
var glow: Array[Color] = [Color("7ff5c8"), Color("4dd9ff"), Color("ffd56b")]

var _rays: ColorRect
var _mat: ShaderMaterial
var _motes: Array = []  ## [x, y, r, фаза, цвет]
var _bubbles: Array = []  ## [x, y, r, скорость, фаза]
var _sparks: Array = []  ## [доля пути, сдвиг, скорость, r]
var _schools: Array = []  ## [y, направление, скорость, сдвиг, цвет, размер, число]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays = ColorRect.new()
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rays.material = _mat
	add_child(_rays)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70:
		_motes.append([rng.randf_range(0, 720), rng.randf_range(20, 1150), rng.randf_range(1.0, 2.6), rng.randf_range(0, TAU), i % 3])
	for i in 14:
		_bubbles.append([rng.randf_range(20, 700), rng.randf_range(0, 1200), rng.randf_range(2.0, 5.0), rng.randf_range(30, 70), rng.randf_range(0, TAU)])
	for i in 64:
		_sparks.append([rng.randf(), rng.randf_range(-1.0, 1.0), rng.randf_range(0.18, 0.34), rng.randf_range(2.0, 4.2)])
	_schools = [[150.0, 1.0, 42.0, 0.0, 0, 1.4, 7], [400.0, -1.0, 32.0, 520.0, 1, 1.2, 6], [640.0, 1.0, 26.0, 900.0, 2, 1.5, 4]]


## Цвета главы: блики и светляки.
func set_colors(light_color: Color, colors: Array[Color]) -> void:
	lite = light_color
	glow = colors
	_mat.set_shader_parameter("tint", lite)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_rays.size = size
		_mat.set_shader_parameter("rect_size", size)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var h := size.y
	# Светляки: медленно плывут и мерцают, у дна их меньше видно.
	for m: Array in _motes:
		var y: float = fmod(m[1] - t * 6.0 + h, h)
		var x: float = m[0] + sin(t * 0.4 + m[3]) * 14.0
		var a := (0.35 + 0.35 * sin(t * 1.3 + m[3] * 3.0)) * clampf(1.2 - y / 1100.0, 0.15, 1.0)
		var c: Color = glow[m[4]]
		draw_circle(Vector2(x, y), m[2] * 2.6, Color(c, a * 0.12))
		draw_circle(Vector2(x, y), m[2], Color(c, a))
	# Пузырьки: поднимаются к поверхности, покачиваясь.
	for b: Array in _bubbles:
		var y: float = fmod(b[1] - t * b[3], 1200.0)
		if y < 0.0:
			y += 1200.0
		var x: float = b[0] + sin(t * 1.6 + b[4]) * 6.0
		var a := clampf(y / 80.0, 0.0, 1.0) * 0.55
		draw_arc(Vector2(x, y), b[2], 0.0, TAU, 16, Color(lite, a), 1.4, true)
		draw_circle(Vector2(x - b[2] * 0.35, y - b[2] * 0.35), b[2] * 0.25, Color(1, 1, 1, a))
	# Пузырьки от сундука: тонкая цепочка вверх.
	if chest.y > 0.0:
		for i in 6:
			var k := fmod(t * 0.45 + i / 6.0, 1.0)
			var p := chest + Vector2(sin(t * 2.0 + i * 1.7) * 5.0, -k * 140.0)
			draw_arc(p, 2.0 + k * 2.5, 0.0, TAU, 12, Color(lite, 0.6 * (1.0 - k)), 1.3, true)
	# Водопад света: искры струятся по столбу света вниз и гаснут там, куда он дошёл.
	if light > 10.0:
		for s: Array in _sparks:
			var k: float = fmod(s[0] + t * s[2] * (300.0 / maxf(light, 120.0)), 1.0)
			var y: float = k * light
			var w := 10.0 + y * 0.09
			var x: float = axis + s[1] * w + sin(t * 2.0 + s[0] * 20.0) * 2.0
			var a := sin(k * PI) * 0.9
			draw_circle(Vector2(x, y), s[3] * 2.4, Color(1.0, 0.86, 0.5, a * 0.18))
			draw_circle(Vector2(x, y), s[3], Color(1.0, 0.97, 0.85, a))
		# Брызги внизу, где струя света упирается в глубину.
		for i in 3:
			var k := fmod(t * 0.7 + i / 3.0, 1.0)
			draw_arc(Vector2(axis, light), 8.0 + k * 46.0, PI * 1.05, PI * 1.95, 24, Color(1.0, 0.9, 0.6, 0.5 * (1.0 - k)), 2.0, true)
	if fish:
		for sc: Array in _schools:
			_school(sc, t)


## Стайка рыбок: идут строем и чуть волной, уплывают за край и возвращаются с другой стороны.
func _school(sc: Array, t: float) -> void:
	var dir: float = sc[1]
	var span := 720.0 + 400.0
	var head: float = fmod(sc[3] + t * sc[2], span) - 200.0
	if dir < 0.0:
		head = 720.0 - head
	var c: Color = glow[sc[4]]
	for i in int(sc[6]):
		var row := i % 3
		var col := i / 3
		var off := Vector2(-dir * (col * 34.0 + row * 12.0), (row - 1) * 18.0 + sin(t * 1.5 + i) * 4.0)
		var p: Vector2 = Vector2(head, sc[0] + sin(t * 0.6 + sc[3]) * 16.0) + off * sc[5]
		_fish(p, dir, 14.0 * sc[5], c, t * 9.0 + i * 1.3)


## Рыбка в подаче игры: тёмное тело, неоновая кромка, светлый глаз, хвост машет.
func _fish(p: Vector2, dir: float, s: float, c: Color, wag: float) -> void:
	var body := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		body.append(p + Vector2(cos(a) * s * dir, sin(a) * s * 0.42))
	var tail_x := p.x - dir * s * 0.95
	var sway := sin(wag) * s * 0.18
	var tail := PackedVector2Array([Vector2(tail_x, p.y), Vector2(tail_x - dir * s * 0.6, p.y - s * 0.42 + sway), Vector2(tail_x - dir * s * 0.6, p.y + s * 0.42 + sway)])
	draw_colored_polygon(tail, Color(0.02, 0.04, 0.1, 0.95))
	draw_colored_polygon(body, Color(0.02, 0.04, 0.1, 0.95))
	var rim := body.duplicate()
	rim.append(body[0])
	draw_polyline(rim, Color(c, 0.22), 8.0, true)
	draw_polyline(rim, c, 2.2, true)
	var tr2 := tail.duplicate()
	tr2.append(tail[0])
	draw_polyline(tr2, c, 1.4, true)
	draw_circle(p + Vector2(dir * s * 0.5, -s * 0.08), s * 0.11, Color(1, 1, 1, 0.95))
