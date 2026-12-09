class_name Arena
extends Node2D
## Арена: ночное море (шейдер), остров с неровным берегом, маяк, домик смотрителя, причал с лодкой.
## Подача: тёмные тела и светящиеся неоновые линии, тёплый свет маяка, тени ложатся от него.

const RECT := Rect2(-900, -900, 1800, 1800)
const ISLAND_RADIUS := 300.0
const GLOW := preload("res://art/fx/glow.tres")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const GOLD := Color(1.0, 0.78, 0.4)
const HUT := Vector2(-92, 58)
const PIER_ANGLE := 0.95

var theme: Dictionary  ## цвета главы (Nights.CHAPTERS[].theme)
var _rocks: Array[Dictionary] = []  ## p — место, r — радиус, pts — контур
var _bits: Array = []  ## мелочь на земле: [место, вид 0..1, размер 0..1, угол]
var _ground: Node2D  ## неподвижное: рисуется один раз
var _live: Node2D  ## кромка прибоя, маяк, буйки
var _shadows: Node2D
var _lights: Node2D
var _body: Color  ## тёмное тело камней и построек
var _warm: Color  ## земля в свете маяка
var _light := 1.0  ## сила тёплого света: на светлом острове (льды) слабее, иначе пересвет


## Радиус берега в направлении a. Та же формула в shaders/water.gdshader.
static func coast(a: float) -> float:
	return ISLAND_RADIUS + 9.0 * sin(3.0 * a + 1.0) + 6.0 * sin(7.0 * a + 2.0) + 4.0 * sin(13.0 * a)


func _ready() -> void:
	theme = Nights.theme_of(SaveData.current_night)
	RenderingServer.set_default_clear_color(theme.bg)
	_body = (theme.island as Color).darkened(0.45)
	_warm = (theme.island_top as Color).lerp(Color(1.0, 0.72, 0.5), 0.28)
	_light = clampf(1.25 - (theme.island_top as Color).v * 1.2, 0.2, 1.0)
	# Море — отдельный прямоугольник под всем остальным, рисуется шейдером.
	var water := Polygon2D.new()
	water.polygon = PackedVector2Array([RECT.position, Vector2(RECT.end.x, RECT.position.y),
			RECT.end, Vector2(RECT.position.x, RECT.end.y)])
	water.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("arena_half", RECT.size / 2.0)
	mat.set_shader_parameter("island_radius", ISLAND_RADIUS)
	mat.set_shader_parameter("deep", theme.deep)
	mat.set_shader_parameter("shallow", theme.shallow)
	mat.set_shader_parameter("foam", theme.foam)
	water.material = mat
	add_child(water)
	# Камни и мелочь на острове: одни и те же каждую ночь.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 14:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(ISLAND_RADIUS * 0.45, ISLAND_RADIUS * 0.9)
		var r := rng.randf_range(8.0, 22.0)
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(Vector2.RIGHT.rotated(TAU * k / 8.0 + rng.randf() * 0.3) * r * rng.randf_range(0.8, 1.2))
		_rocks.append({"p": Vector2(cos(a), sin(a)) * dist, "r": r, "pts": pts})
	rng.seed = 5
	for i in 150:
		var a := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * 270.0
		_bits.append([Vector2(cos(a), sin(a)) * dist, rng.randf(), rng.randf(), rng.randf() * TAU])
	_ground = _layer(_draw_ground, 0)
	_live = _layer(_draw_live, 0)
	_shadows = _layer(_draw_shadows, 6)  # над лучом, под героями
	_lights = _layer(_draw_lights, 19)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = add
	# Виньетка: края экрана темнее, взгляд собирается к центру.
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	var v := ColorRect.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec2 u = UV - 0.5; float d = length(u * vec2(0.9, 1.25)); COLOR = vec4(0.0, 0.01, 0.04, smoothstep(0.38, 0.85, d) * 0.75); }"
	var vm := ShaderMaterial.new()
	vm.shader = sh
	v.material = vm
	cl.add_child(v)


func _layer(draw_func: Callable, z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(draw_func)
	add_child(n)
	return n


func _process(_delta: float) -> void:
	_live.queue_redraw()
	_shadows.queue_redraw()
	_lights.queue_redraw()


## Кольцо по форме берега с плавным переходом цвета от r0 к r1.
func _ring(c: CanvasItem, r0: float, r1: float, c0: Color, c1: Color) -> void:
	const N := 72
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		var k0 := coast(a0) / ISLAND_RADIUS
		var k1 := coast(a1) / ISLAND_RADIUS
		var d0 := Vector2.RIGHT.rotated(a0)
		var d1 := Vector2.RIGHT.rotated(a1)
		if r0 <= 0.0:
			c.draw_polygon(PackedVector2Array([Vector2.ZERO, d0 * r1 * k0, d1 * r1 * k1]), PackedColorArray([c0, c1, c1]))
		else:
			c.draw_polygon(PackedVector2Array([d0 * r0 * k0, d0 * r1 * k0, d1 * r1 * k1, d1 * r0 * k1]), PackedColorArray([c0, c1, c1, c0]))


func _neon_rect(c: CanvasItem, r: Rect2, col: Color) -> void:
	c.draw_rect(r, Color(col, 0.2), false, 6.0)
	c.draw_rect(r, Color(col, 0.95), false, 1.8)


func _neon_line(c: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	c.draw_polyline(pts, Color(col, 0.22), 6.0, true)
	c.draw_polyline(pts, Color(col, 0.95), 1.8, true)


func _draw_ground() -> void:
	var c := _ground
	var rim: Color = theme.rim
	var top: Color = theme.island_top
	# Берег: мокрая кромка, плато, к маяку земля теплее и светлее.
	_ring(c, 0.0, 300.0, (theme.island as Color).lerp(rim, 0.25), (theme.island as Color).lerp(rim, 0.25))
	_ring(c, 0.0, 286.0, theme.island, theme.island)
	_ring(c, 190.0, 272.0, top.lerp(_warm, 0.3), top.lightened(0.04))
	_ring(c, 0.0, 190.0, top.lerp(_warm, 0.95), top.lerp(_warm, 0.3))
	# Фактура: галька, трещины, светящаяся трава, лужицы после прилива.
	for b in _bits:
		var p: Vector2 = b[0]
		var kind: float = b[1]
		var size: float = b[2]
		if p.length() < 75.0:
			continue
		if kind < 0.55:
			c.draw_circle(p + Vector2(1, 2), 2.0 + size * 3.0, Color(0, 0, 0, 0.25))
			c.draw_circle(p, 2.0 + size * 3.0, (theme.rock as Color).lerp(top, 0.5 + size * 0.4))
		elif kind < 0.75:
			var q := p
			var ang: float = b[3]
			var line := PackedVector2Array([q])
			for k in 4:
				ang += (fposmod(size * 7.0 * (k + 1), 1.0) - 0.5) * 1.6
				q += Vector2.RIGHT.rotated(ang) * 9.0
				line.append(q)
			c.draw_polyline(line, Color(0, 0, 0, 0.3), 2.0, true)
		elif kind < 0.975:
			for k in 3:
				c.draw_line(p, p + Vector2.UP.rotated((k - 1) * 0.5) * (7.0 + size * 5.0), Color(rim, 0.45), 2.0, true)
			c.draw_texture_rect(GLOW, Rect2(p - Vector2(14, 16), Vector2(28, 28)), false, Color(rim, 0.12))
		else:
			c.draw_set_transform(p, b[3], Vector2(1.2, 0.8))
			c.draw_circle(Vector2.ZERO, 13.0, (theme.shallow as Color).lerp(rim, 0.25))
			c.draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Color(rim, 0.5), 1.5, true)
			c.draw_arc(Vector2(-2, -2), 7.0, 3.6, 4.8, 8, Color(1, 1, 1, 0.5), 1.5, true)
			c.draw_set_transform(Vector2.ZERO)
	# Тропинка из плит к причалу.
	var dir := Vector2.RIGHT.rotated(PIER_ANGLE)
	for i in 9:
		var p := dir * (78.0 + i * 23.0) + dir.orthogonal() * sin(i * 1.9) * 6.0
		c.draw_set_transform(p, dir.angle() + sin(i * 3.1) * 0.3)
		c.draw_rect(Rect2(-8, -11, 18, 24), Color(0, 0, 0, 0.3))
		c.draw_rect(Rect2(-9, -13, 18, 24), _body)
		c.draw_rect(Rect2(-9, -13, 18, 24), Color(GOLD, 0.5), false, 1.2)
	# Причал.
	c.draw_set_transform(dir * 270.0, dir.angle())
	c.draw_rect(Rect2(4, -12, 120, 30), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(0, -15, 120, 30), _body)
	for i in 10:
		c.draw_line(Vector2(i * 12.0, -15), Vector2(i * 12.0, 15), Color(GOLD, 0.3), 1.0)
	_neon_rect(c, Rect2(0, -15, 120, 30), GOLD)
	for s: float in [-1.0, 1.0]:
		for x: float in [10.0, 114.0]:
			c.draw_circle(Vector2(x, 15.0 * s), 4.5, _body.darkened(0.3))
	# Лодка у причала.
	c.draw_set_transform(dir * 345.0 + dir.orthogonal() * -40.0, dir.angle() + 0.12)
	var hull := PackedVector2Array([Vector2(-34, 0), Vector2(-26, -13), Vector2(14, -14), Vector2(38, 0), Vector2(14, 14), Vector2(-26, 13), Vector2(-34, 0)])
	var under := hull.duplicate()
	var inner := hull.duplicate()
	for i in hull.size():
		under[i] += Vector2(4, 6)
		inner[i] *= 0.74
	c.draw_colored_polygon(under.slice(0, 6), Color(0, 0, 0, 0.35))
	c.draw_colored_polygon(hull.slice(0, 6), _body)
	c.draw_colored_polygon(inner.slice(0, 6), _body.darkened(0.4))
	c.draw_polyline(inner, Color(GOLD, 0.45), 1.2, true)
	c.draw_line(Vector2(-12, -10), Vector2(-12, 10), Color(GOLD, 0.7), 1.5)
	c.draw_line(Vector2(8, -10), Vector2(8, 10), Color(GOLD, 0.7), 1.5)
	_neon_line(c, hull, GOLD)
	# Домик смотрителя с горящим окном.
	c.draw_set_transform(HUT, -0.35)
	c.draw_rect(Rect2(-30, -18, 68, 48), Color(0, 0, 0, 0.3))
	c.draw_rect(Rect2(-34, -24, 68, 48), _body)
	c.draw_rect(Rect2(-34, -24, 68, 24), _body.lightened(0.05))
	c.draw_line(Vector2(-34, 0), Vector2(34, 0), Color(GOLD, 0.7), 2.0)
	for i in 5:
		c.draw_line(Vector2(-24 + i * 12.0, -24), Vector2(-24 + i * 12.0, 24), Color(GOLD, 0.22), 1.0)
	_neon_rect(c, Rect2(-34, -24, 68, 48), GOLD)
	c.draw_rect(Rect2(14, -16, 9, 9), _body.darkened(0.4))
	c.draw_rect(Rect2(-6, 24, 12, 5), Color(1.0, 0.85, 0.5))
	c.draw_set_transform(Vector2.ZERO)
	# Камни: тёмное тело, неоновые грани.
	for r in _rocks:
		var p: Vector2 = r.p
		var pts: PackedVector2Array = r.pts
		var lit := -p.normalized()
		var a := pts.duplicate()
		var face := pts.duplicate()
		for i in a.size():
			a[i] += p
			face[i] = p + pts[i] * 0.62 + lit * r.r * 0.22 + Vector2(0, -r.r * 0.15)
		c.draw_colored_polygon(a, _body)
		c.draw_colored_polygon(face, (theme.rock as Color).darkened(0.25))
		for i: int in [0, 3, 5]:
			c.draw_line(a[i], face[i], Color(rim, 0.45), 1.2, true)
		a.append(a[0])
		face.append(face[0])
		c.draw_polyline(face, Color(rim, 0.45), 1.2, true)
		_neon_line(c, a, rim)
	# Каменное основание маяка.
	c.draw_circle(Vector2(5, 8), 72.0, Color(0, 0, 0, 0.3))
	c.draw_circle(Vector2.ZERO, 70.0, _body.lightened(0.04))
	for i in 12:
		var a := TAU * i / 12.0
		c.draw_line(Vector2.RIGHT.rotated(a) * 54.0, Vector2.RIGHT.rotated(a) * 70.0, Color(GOLD, 0.3), 1.2)
	c.draw_arc(Vector2.ZERO, 70.0, 0, TAU, 48, Color(GOLD, 0.6), 1.5, true)


func _draw_live() -> void:
	var c := _live
	var t := Time.get_ticks_msec() / 1000.0
	# Светящаяся кромка прибоя, дышит.
	var rim := 0.75 + 0.25 * sin(t * 1.5)
	var shore := PackedVector2Array()
	for i in 97:
		var a := TAU * i / 96.0
		shore.append(Vector2.RIGHT.rotated(a) * coast(a))
	c.draw_polyline(shore, Color(theme.rim, 0.25 * rim), 12.0, true)
	c.draw_polyline(shore, Color(theme.rim, 0.9 * rim), 3.0, true)
	# Маяк сверху: тёмная башня, золотые неоновые кольца, яркий фонарь.
	var pulse := 0.8 + 0.2 * sin(t * 2.0)
	c.draw_circle(Vector2.ZERO, 54.0, Color(0.06, 0.07, 0.11))
	c.draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 48, Color(GOLD, 0.9), 4.0, true)
	c.draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 48, Color(GOLD, 0.35), 2.0, true)
	for i in 8:
		var a := TAU * i / 8.0 + t * 0.2
		c.draw_line(Vector2.RIGHT.rotated(a) * 40.0, Vector2.RIGHT.rotated(a) * 54.0, Color(GOLD, 0.5), 2.0)
	c.draw_circle(Vector2.ZERO, 22.0 * pulse, Color(1.0, 0.92, 0.7))
	# Граница арены: светящиеся буйки вместо линии.
	for i in 36:
		var p := _perimeter_point(i / 36.0)
		var blink := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(22, 22), Vector2(44, 44)), false, Color(1.0, 0.35, 0.3, 0.25 + 0.35 * blink))
		c.draw_circle(p, 6.0, Color(1.0, 0.45, 0.35, 0.6 + 0.4 * blink))


## Тень ложится от маяка: чем дальше от него, тем длиннее и прозрачнее.
func _shadow(p: Vector2, r: float, alpha := 0.38) -> void:
	var d := p.length()
	if d < 60.0:
		return
	var dir := p / d
	var stretch := clampf(0.9 + d / 220.0, 1.0, 3.2)
	_shadows.draw_set_transform(p + dir * r * stretch * 0.75, dir.angle(), Vector2(stretch, 0.8))
	_shadows.draw_circle(Vector2.ZERO, r, Color(0.0, 0.0, 0.03, alpha * clampf(1.4 - d / 700.0, 0.35, 1.0)))


func _draw_shadows() -> void:
	for r in _rocks:
		_shadow(r.p, r.r * 0.9, 0.45)
	_shadow(HUT, 30.0, 0.4)
	var world := get_parent()
	var enemies := world.get_node_or_null("Enemies") if world else null
	if enemies:
		for e in enemies.get_children():
			if e is Node2D:
				_shadow(to_local((e as Node2D).global_position), 17.0)
	var player := world.get_node_or_null("Player") as Node2D if world else null
	if player:
		_shadow(to_local(player.global_position), 15.0, 0.45)
	_shadows.draw_set_transform(Vector2.ZERO)


func _draw_lights() -> void:
	var c := _lights
	var t := Time.get_ticks_msec() / 1000.0
	var pulse := 0.8 + 0.2 * sin(t * 2.0)
	# Тёплое пятно света вокруг маяка и ореол фонаря.
	c.draw_texture_rect(GLOW, Rect2(-330, -330, 660, 660), false, Color(1.0, 0.72, 0.38, 0.26 * _light))
	c.draw_texture_rect(GLOW, Rect2(-150 * pulse, -150 * pulse, 300 * pulse, 300 * pulse), false, Color(1.0, 0.85, 0.45, 0.4 * pulse * maxf(_light, 0.5)))
	# Окно домика и огни причала.
	c.draw_texture_rect(GLOW, Rect2(HUT + Vector2(10, 26).rotated(-0.35) - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.8, 0.4, 0.4))
	var dir := Vector2.RIGHT.rotated(PIER_ANGLE)
	for s: float in [-1.0, 1.0]:
		var p := dir * 384.0 + dir.orthogonal() * 15.0 * s
		var k := 0.8 + 0.2 * sin(t * 3.0 + s)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(30, 30), Vector2(60, 60)), false, Color(1.0, 0.7, 0.35, 0.55 * k))
		c.draw_circle(p, 3.0, Color(1.0, 0.9, 0.7))
	# Светлячки над островом.
	for i in 18:
		var p := Vector2(sin(i * 12.9 + t * 0.21) * 250.0, cos(i * 7.3 + t * 0.17) * 250.0)
		var a := 0.5 + 0.5 * sin(t * 2.0 + i * 1.7)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(9, 9), Vector2(18, 18)), false, Color(theme.rim, 0.5 * a))


func _perimeter_point(k: float) -> Vector2:
	var per := k * 4.0
	var side := int(per)
	var f := per - side
	var a := RECT.position
	var b := RECT.end
	match side:
		0: return Vector2(lerpf(a.x, b.x, f), a.y)
		1: return Vector2(b.x, lerpf(a.y, b.y, f))
		2: return Vector2(lerpf(b.x, a.x, f), b.y)
		_: return Vector2(a.x, lerpf(b.y, a.y, f))
