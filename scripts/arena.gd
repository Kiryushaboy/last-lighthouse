class_name Arena
extends Node2D
## Арена: ночное море (шейдер), остров неправильной формы, маяк, домик смотрителя, причал с лодкой.
## Подача: тёмные тела и светящиеся неоновые линии, тёплый свет маяка, тени ложатся от него.
## Герой ходит только по суше и причалу; маяк, домик, камни, ящики и разбитая лодка — препятствия.

const RECT := Rect2(-1400, -1400, 2800, 2800)
const ISLAND_RADIUS := 440.0
const START := Vector2(0, 140)  ## где герой начинает ночь: у подножия маяка
const PIER_W := 64.0  ## ширина причала
const PIER_LEN := 190.0
const SOLID_LAYER := 4  ## слой препятствий и берега; герой с ним сталкивается
const LIGHTHOUSE_R := 70.0
const GLOW := preload("res://art/fx/glow.tres")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const GOLD := Color(1.0, 0.78, 0.4)
const HUT := Vector2(-170, 60)
const PIER_ANGLE := 0.95

## Препятствия для врагов и героя: {p, r} — круги. Заполняет _ready арены.
static var obstacles: Array[Dictionary] = []

var theme: Dictionary  ## цвета главы (Nights.CHAPTERS[].theme)
var _rocks: Array[Dictionary] = []  ## p — место, r — радиус, pts — контур
var _crates := Vector2.ZERO  ## ящики и бочки у причала
var _wreck := Vector2.ZERO  ## разбитая лодка на берегу
var _wreck_angle := 0.0
var _bits: Array = []  ## мелочь на земле: [место, вид 0..1, размер 0..1, угол]
var _ground: Node2D  ## неподвижное: рисуется один раз
var _live: Node2D  ## кромка прибоя, маяк, буйки
var _shadows: Node2D
var _props: Node2D  ## камни, ящики, домик, причал, лодки — отдельные объёмные спрайты поверх острова
var _tex := {}  ## id -> [тело, неон] из art/props
var _lights: Node2D
var _body: Color  ## тёмное тело камней и построек
var _warm: Color  ## земля в свете маяка
var _light := 1.0  ## сила тёплого света: на светлом острове (льды) слабее, иначе пересвет


## Радиус берега в направлении a. Та же формула в shaders/water.gdshader.
## Крупные волны дают мысы и бухты, мелкие — неровную кромку.
static func coast(a: float) -> float:
	return ISLAND_RADIUS + 58.0 * sin(2.0 * a + 0.5) + 42.0 * sin(3.0 * a + 2.3) + 20.0 * sin(5.0 * a + 4.0) \
			+ 8.0 * sin(9.0 * a + 1.0) + 4.0 * sin(15.0 * a)


static func pier_dir() -> Vector2:
	return Vector2.RIGHT.rotated(PIER_ANGLE)


## Где причал начинается: чуть в глубине суши, чтобы с берега на него можно было зайти.
static func pier_start() -> float:
	return coast(PIER_ANGLE) - 40.0


## Точка в координатах причала: x — вдоль от начала, y — поперёк.
static func _pier_local(p: Vector2) -> Vector2:
	return (p - pier_dir() * pier_start()).rotated(-PIER_ANGLE)


## Суша или причал. margin — отступ от края (радиус того, кто стоит).
static func on_land(p: Vector2, margin := 0.0) -> bool:
	if p.length() <= coast(p.angle()) - margin:
		return true
	return Rect2(0.0, -PIER_W / 2.0, PIER_LEN, PIER_W).grow(-margin).has_point(_pier_local(p))


## Ближайшее к p место на суше (по лучу от маяка): сюда волны выносят опыт из воды.
static func shore_point(p: Vector2, margin := 24.0) -> Vector2:
	if p == Vector2.ZERO:
		return p
	return p.normalized() * minf(p.length(), coast(p.angle()) - margin)


## Враг не заходит в препятствия: выталкивает наружу и подталкивает вбок, к цели, чтобы обходил.
static func push_out(p: Vector2, r: float, goal: Vector2, step: float) -> Vector2:
	var to_goal := goal - p
	for o in obstacles:
		var c: Vector2 = o.p
		var orr: float = o.r
		var d := p - c
		var l := d.length()
		if l < 0.01:
			continue
		var n := d / l
		var t := n.orthogonal()
		if t.dot(to_goal) < 0.0:
			t = -t
		# Заранее: препятствие впереди по пути к цели — уходит вбок, огибая его по дуге.
		var near := orr + r + 45.0
		if l < near and to_goal.dot(-n) > 0.0 and to_goal.length() > l * 0.5:
			p += t * step * (1.0 - (l - orr - r) / 45.0) * 0.9
		# Не залезает на препятствие: выталкивает к краю.
		var min_d := orr + r * 0.9
		if l < min_d:
			p = c + n * min_d + t * step * 0.4
	return p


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
	_place_props()
	_build_walls()
	_ground = _layer(_draw_ground, 0)
	_live = _layer(_draw_live, 0)
	_shadows = _layer(_draw_shadows, 6)  # над лучом, под героями
	_props = _layer(_draw_props, 7)  # предметы стоят поверх земли и луча, под героями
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


## Камни, ящики, лодка на берегу, мелочь на земле: одни и те же каждую ночь.
## Между препятствиями всегда остаётся проход, шире героя.
func _place_props() -> void:
	obstacles.clear()
	_rocks.clear()
	_bits.clear()
	obstacles.append({"p": Vector2.ZERO, "r": LIGHTHOUSE_R})
	obstacles.append({"p": HUT, "r": 40.0})
	var dir := pier_dir()
	# Ящики и бочки — сбоку от тропы у начала причала.
	_crates = dir * (pier_start() - 60.0) + dir.orthogonal() * 78.0
	obstacles.append({"p": _crates, "r": 30.0})
	# Разбитая лодка выброшена на берег с другой стороны острова.
	var wa := PIER_ANGLE + 2.6
	_wreck = Vector2.RIGHT.rotated(wa) * (coast(wa) - 40.0)
	_wreck_angle = wa + PI / 2.0 + 0.3
	obstacles.append({"p": _wreck, "r": 36.0})
	# Лодка у причала стоит в воде: герою туда не попасть, но мобы её обплывают.
	obstacles.append({"p": _boat_pos(), "r": 34.0})
	# Камни — природные гряды и глыбы с россыпью мелких, а не одиночки по всему острову.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var kinds := ["ridge", "ridge", "cluster", "cluster", "cluster", "pair", "cluster"]
	var tries := 0
	var made := 0
	while made < kinds.size() and tries < 4000:
		tries += 1
		var group := _formation(kinds[made], rng)
		var ok := true
		for g in group:
			if not _free_spot(g.p, g.r):
				ok = false
				break
		if not ok:
			continue
		for g in group:
			g["v"] = rng.randi() % 6
			_rocks.append(g)
		for g in group:
			obstacles.append({"p": g.p, "r": (g.r as float) * 0.88})
		made += 1
	rng.seed = 5
	for i in 330:
		var a := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * (coast(a) - 30.0)
		_bits.append([Vector2(cos(a), sin(a)) * dist, rng.randf(), rng.randf(), rng.randf() * TAU])


## Гряда: 4–5 глыб внахлёст по дуге (сплошная стена); глыба: большая и 2–3 мелких у подножия; пара — две средних.
func _formation(kind: String, rng: RandomNumberGenerator) -> Array:
	var a := rng.randf() * TAU
	var dist := rng.randf_range(LIGHTHOUSE_R + 130.0, coast(a) - 110.0)
	var c := Vector2.RIGHT.rotated(a) * dist
	var out := []
	match kind:
		"ridge":
			var ang := rng.randf() * TAU
			var bend := rng.randf_range(-0.35, 0.35)
			var p := c
			for i in rng.randi_range(4, 5):
				var r := rng.randf_range(24.0, 38.0)
				out.append({"p": p, "r": r})
				ang += bend
				p += Vector2.RIGHT.rotated(ang) * r * 1.35
		"cluster":
			var big := rng.randf_range(36.0, 46.0)
			out.append({"p": c, "r": big})
			var side := rng.randf() * TAU
			for i in rng.randi_range(2, 3):
				var r := rng.randf_range(11.0, 19.0)
				var d := side + (i - 1) * 0.75
				out.append({"p": c + Vector2.RIGHT.rotated(d) * (big + r * 0.6), "r": r})
		_:
			var r1 := rng.randf_range(26.0, 32.0)
			var r2 := rng.randf_range(20.0, 28.0)
			var d := Vector2.RIGHT.rotated(rng.randf() * TAU)
			out.append({"p": c, "r": r1})
			out.append({"p": c + d * (r1 + r2) * 0.8, "r": r2})
	return out


func _boat_pos() -> Vector2:
	return pier_dir() * (pier_start() + PIER_LEN - 40.0) + pier_dir().orthogonal() * -(PIER_W / 2.0 + 30.0)


## Место для камня свободно: не на тропе к причалу, не у старта героя, проход до соседей не меньше 80.
func _free_spot(p: Vector2, r: float) -> bool:
	if p.length() > coast(p.angle()) - r - 45.0:
		return false
	if p.distance_to(START) < r + 80.0:
		return false
	var dir := pier_dir()
	var along := p.dot(dir)
	if along > 0.0 and along < pier_start() + 20.0 and absf(p.dot(dir.orthogonal())) < r + 60.0:
		return false
	for o in obstacles:
		if p.distance_to(o.p) < r + (o.r as float) + 80.0:
			return false
	return true


## Невидимые стены для героя: кромка берега с проёмом под причал, борта причала, препятствия.
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = SOLID_LAYER
	body.collision_mask = 0
	add_child(body)
	for o in obstacles:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = o.r
		cs.shape = circle
		cs.position = o.p
		body.add_child(cs)
	var segs := PackedVector2Array()
	const N := 240
	var prev := Vector2.RIGHT * coast(0.0)
	for i in range(1, N + 1):
		var a := TAU * i / N
		var q := Vector2.RIGHT.rotated(a) * coast(a)
		if not (_in_pier_mouth(prev) or _in_pier_mouth(q)):
			segs.append(prev)
			segs.append(q)
		prev = q
	# Борта причала: от кромки воды до конца, и торец.
	var dir := pier_dir()
	var side := dir.orthogonal()
	var base := dir * pier_start()
	for s: float in [-1.0, 1.0]:
		var x := 0.0
		while x < PIER_LEN and (base + dir * x + side * s * PIER_W / 2.0).length() <= coast((base + dir * x + side * s * PIER_W / 2.0).angle()):
			x += 2.0
		segs.append(base + dir * maxf(x - 6.0, 0.0) + side * s * PIER_W / 2.0)
		segs.append(base + dir * PIER_LEN + side * s * PIER_W / 2.0)
	segs.append(base + dir * PIER_LEN + side * PIER_W / 2.0)
	segs.append(base + dir * PIER_LEN - side * PIER_W / 2.0)
	var shape := ConcavePolygonShape2D.new()
	shape.segments = segs
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.add_child(cs)


## Точка берега попадает в проём причала.
func _in_pier_mouth(q: Vector2) -> bool:
	var l := _pier_local(q)
	return absf(l.y) < PIER_W / 2.0 and l.x > -40.0 and l.x < PIER_LEN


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
	const R := ISLAND_RADIUS
	_ring(c, 0.0, R, (theme.island as Color).lerp(rim, 0.25), (theme.island as Color).lerp(rim, 0.25))
	_ring(c, 0.0, R - 14.0, theme.island, theme.island)
	_ring(c, 240.0, R - 28.0, top.lerp(_warm, 0.3), top.lightened(0.04))
	_ring(c, 0.0, 240.0, top.lerp(_warm, 0.95), top.lerp(_warm, 0.3))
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
	_draw_bases(c)
	# Тропинка из плит к причалу: объёмные плиты (art/props/tile).
	var dir := pier_dir()
	for i in int((pier_start() - 78.0) / 23.0):
		var p := dir * (78.0 + i * 23.0) + dir.orthogonal() * sin(i * 1.9) * 6.0
		_prop(c, "tile", p, dir.angle() + sin(i * 3.1) * 0.3, 1.0, GOLD)
	c.draw_set_transform(Vector2.ZERO)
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
	for i in 40:
		var a := TAU * i / 40.0
		var p := Vector2.RIGHT.rotated(a) * (coast(a) + 300.0)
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
	_shadow(_crates, 24.0, 0.4)
	_shadow(_wreck, 26.0, 0.35)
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
	c.draw_texture_rect(GLOW, Rect2(-420, -420, 840, 840), false, Color(1.0, 0.72, 0.38, 0.26 * _light))
	c.draw_texture_rect(GLOW, Rect2(-150 * pulse, -150 * pulse, 300 * pulse, 300 * pulse), false, Color(1.0, 0.85, 0.45, 0.4 * pulse * maxf(_light, 0.5)))
	# Окно домика и огни причала.
	c.draw_texture_rect(GLOW, Rect2(HUT + Vector2(0, 32).rotated(HUT.angle()) - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.8, 0.4, 0.4))
	var dir := pier_dir()
	for s: float in [-1.0, 1.0]:
		var p := dir * (pier_start() + PIER_LEN - 8.0) + dir.orthogonal() * PIER_W / 2.0 * s
		var k := 0.8 + 0.2 * sin(t * 3.0 + s)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(30, 30), Vector2(60, 60)), false, Color(1.0, 0.7, 0.35, 0.55 * k))
		c.draw_circle(p, 3.0, Color(1.0, 0.9, 0.7))
	# Светлячки над островом.
	for i in 30:
		var p := Vector2(sin(i * 12.9 + t * 0.21) * 400.0, cos(i * 7.3 + t * 0.17) * 400.0)
		var a := 0.5 + 0.5 * sin(t * 2.0 + i * 1.7)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(9, 9), Vector2(18, 18)), false, Color(theme.rim, 0.5 * a))


## Объёмные спрайты предметов печёт tools/prop_art/make.js: тело серое (красится под главу), неон белый.
## Свет на них нарисован слева, поэтому предмет поворачивают так, чтобы левый бок смотрел на маяк.
const PROP_PX := 3.0
const PROP_OX := {"pier": 6.0}  ## у причала начало слева, у остальных центр


func _prop(c: CanvasItem, id: String, at: Vector2, rot: float, k: float, neon: Color) -> void:
	if not _tex.has(id):
		_tex[id] = [load("res://art/props/%s_b.png" % id), load("res://art/props/%s_n.png" % id)]
	var b: Texture2D = _tex[id][0]
	var size := b.get_size() / PROP_PX
	var ox: float = PROP_OX.get(id, size.x / 2.0)
	var r := Rect2(Vector2(-ox, -size.y / 2.0), size)
	c.draw_set_transform(at, rot, Vector2(k, k))
	c.draw_texture_rect(b, r, false, (theme.rock as Color).lightened(0.22))
	c.draw_texture_rect(_tex[id][1], r, false, Color(neon, 0.9))


func _draw_props() -> void:
	var c := _props
	var rim: Color = theme.rim
	var dir := pier_dir()
	_prop(c, "pier", dir * pier_start(), dir.angle(), 1.0, GOLD)
	_prop(c, "boat", _boat_pos(), dir.angle() + 0.12, 1.0, GOLD)
	_prop(c, "hut", HUT, HUT.angle(), 1.0, GOLD)
	_prop(c, "crates", _crates, _crates.angle(), 1.0, GOLD)
	_prop(c, "wreck", _wreck, _wreck.angle() + 0.25, 1.0, rim.lerp(GOLD, 0.4))
	for i in _rocks.size():
		var rk: Dictionary = _rocks[i]
		_prop(c, "rock%d" % rk.v, rk.p, (rk.p as Vector2).angle() + (rk.v - 2.5) * 0.15, rk.r / 40.0, rim)
	c.draw_set_transform(Vector2.ZERO)


## Предметы врастают в землю: тёмная тень у основания, осыпь мелких камней и трава у камней,
## песчаный нанос и доски у разбитой лодки, моток верёвки у ящиков, каменный цоколь у домика.
func _draw_bases(c: CanvasItem) -> void:
	var rim: Color = theme.rim
	var top: Color = theme.island_top
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for rk in _rocks:
		var p: Vector2 = rk.p
		var r: float = rk.r
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(r, r) * 1.7, Vector2(r, r) * 3.4), false, Color(0, 0, 0, 0.55))
		for k in int(3 + r / 8.0):
			var q := p + Vector2.RIGHT.rotated(rng.randf() * TAU) * r * rng.randf_range(1.0, 1.6)
			var pr := rng.randf_range(1.8, 4.5)
			c.draw_circle(q + Vector2(1, 1.5), pr, Color(0, 0, 0, 0.35))
			c.draw_circle(q, pr, (theme.rock as Color).lerp(top, 0.3))
			c.draw_circle(q - Vector2(pr, pr) * 0.3, pr * 0.45, Color((theme.rock as Color).lightened(0.25), 0.7))
		for k in 3:
			var q := p + Vector2.RIGHT.rotated(rng.randf() * TAU) * r * rng.randf_range(0.95, 1.15)
			for j in 3:
				c.draw_line(q, q + Vector2.UP.rotated((j - 1) * 0.55) * rng.randf_range(6.0, 10.0), Color(rim, 0.55), 1.6, true)
	# Разбитая лодка: светлый песчаный нанос и раскиданные доски.
	var sand := top.lerp(Color(0.75, 0.65, 0.5), 0.25)
	c.draw_set_transform(_wreck, _wreck.angle(), Vector2(1.5, 1.0))
	c.draw_circle(Vector2.ZERO, 44.0, Color(sand, 0.5))
	c.draw_circle(Vector2(-8, 0), 32.0, Color(sand.lightened(0.08), 0.4))
	c.draw_set_transform(Vector2.ZERO)
	for k in 4:
		var q := _wreck + Vector2.RIGHT.rotated(_wreck.angle() + PI + rng.randf_range(-1.3, 1.3)) * rng.randf_range(50.0, 80.0)
		c.draw_set_transform(q, rng.randf() * TAU)
		c.draw_rect(Rect2(-12, -2.5, 24, 5), Color(0, 0, 0, 0.35))
		c.draw_rect(Rect2(-13, -3.5, 24, 5), _body.lightened(0.12))
		c.draw_line(Vector2(-13, -3.5), Vector2(11, -3.5), Color(GOLD, 0.35), 1.0)
	c.draw_set_transform(Vector2.ZERO)
	# Ящики: тень, моток верёвки и сеть.
	c.draw_texture_rect(GLOW, Rect2(_crates - Vector2(60, 60), Vector2(120, 120)), false, Color(0, 0, 0, 0.5))
	var coil := _crates + Vector2(-46, 26).rotated(_crates.angle())
	for k in 4:
		c.draw_arc(coil, 5.0 + k * 2.2, 0, TAU, 20, Color(GOLD.darkened(0.3), 0.75), 1.6, true)
	c.draw_polyline(PackedVector2Array([coil + Vector2(13, 0), coil + Vector2(24, 8), coil + Vector2(30, 4)]), Color(GOLD.darkened(0.3), 0.75), 1.6, true)
	# Домик: тень и каменный цоколь по периметру.
	c.draw_texture_rect(GLOW, Rect2(HUT - Vector2(75, 75), Vector2(150, 150)), false, Color(0, 0, 0, 0.55))
	c.draw_set_transform(HUT, HUT.angle())
	for i in 14:
		var t := i / 14.0
		var q := Rect2(-42, -32, 84, 64)
		var pt := Vector2(lerpf(q.position.x, q.end.x, t), q.position.y) if i % 2 == 0 else Vector2(lerpf(q.position.x, q.end.x, t), q.end.y)
		c.draw_circle(pt, 4.0, (theme.rock as Color).lerp(top, 0.2))
	c.draw_set_transform(Vector2.ZERO)
