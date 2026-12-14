class_name SortieIsland
extends Node2D
## Остров «Причал» для вылазки: три зоны снизу вверх — Берег, Глубь острова, Маяк.
## Форма — три слитых волнистых пятна (расстояние до берега считает sdf, та же формула в шейдере воды).
## Ставится вместо обычной арены (Arena._ready), когда SortieIsland.active. Старые 60 ночей его не видят.

const GLOW := preload("res://art/fx/glow.tres")
const GOLD := Color(1.0, 0.78, 0.4)
const RIM := Color(0.3, 0.9, 1.0)
const ROCK := Color(0.17, 0.2, 0.29)
const TOP := Color(0.12, 0.14, 0.21)
const PROP_PX := 3.0
const C_M := Vector2(0, 0)  ## зона маяка
const C_G := Vector2(105, 1155)  ## глубь острова
const C_B := Vector2(-75, 2340)  ## берег
const R_M := 570.0
const R_G := 660.0
const R_B := 630.0
const PIER_A := 1.25
const PIER_W := 64.0
const PIER_LEN := 190.0
const CAMP1 := Vector2(-15, 1755)  ## привал между Берегом и Глубью
const CAMP2 := Vector2(68, 562)  ## привал перед маяком
const RECT := Rect2(-1250, -1000, 2500, 4600)  ## границы камеры и мира
const GATE_Y := 1880.0  ## пока Краб-король жив, выше этой линии не пройти
const GATE2_Y := 690.0  ## пока жив Морской змей, выше этой линии (к маяку) не пройти
const NO_GATE := -1.0e6  ## проходов больше нет: весь остров открыт
const HERO_R := 18.0

## Идёт вылазка: статические функции Arena отвечают по этому острову.
static var active := false
## Стена тьмы стоит: выше линии gate_y пройти нельзя.
static var gate_closed := true
## Где сейчас стена тьмы: у прохода в Глубь, потом у прохода к маяку.
static var gate_y := GATE_Y
## Все препятствия острова: {p, r}. Arena.obstacles получает только ближние к герою (SortieRun).
static var all_obstacles: Array[Dictionary] = []
static var _pier_base := Vector2.INF

var rocks: Array = []
var bits: Array = []
var path: PackedVector2Array
var fires := [0.0, 0.0]  ## костры привалов: 0 — не горит, 1 — горит
var beacon := 0.0  ## маяк острова: 0 — погашен, 1 — горит (после третьей фазы Кракена)
var _tex := {}
var _ground: Node2D
var _shadows: Node2D
var _props: Node2D
var _lights: Node2D
var _mist: Node2D
var _gate_body: StaticBody2D
var water_mat: ShaderMaterial

const WATER := """shader_type canvas_item;
uniform vec4 deep : source_color = vec4(0.0, 0.02, 0.06, 1.0);
uniform vec4 shallow : source_color = vec4(0.02, 0.09, 0.17, 1.0);
uniform vec4 foam : source_color = vec4(0.3, 0.9, 1.0, 1.0);
varying vec2 world;
void vertex(){ world = VERTEX; }
float wav(float a, float ph){ return 1.5*(46.0*sin(2.0*a+0.5+ph) + 34.0*sin(3.0*a+2.3+ph*1.7) + 18.0*sin(5.0*a+4.0+ph) + 8.0*sin(9.0*a+1.0+ph*2.0) + 4.0*sin(15.0*a+ph)); }
float blob(vec2 p, vec2 c, float r, float ph){ vec2 q = p - c; return length(q) - (r + wav(atan(q.y, q.x), ph)); }
float smin(float a, float b, float k){ float h = clamp(0.5 + 0.5*(b-a)/k, 0.0, 1.0); return mix(b, a, h) - k*h*(1.0-h); }
float sdf(vec2 p){
	float d = blob(p, vec2(0.0, 0.0), 570.0, 0.0);
	d = smin(d, blob(p, vec2(105.0, 1155.0), 660.0, 1.9), 105.0);
	d = smin(d, blob(p, vec2(-75.0, 2340.0), 630.0, 4.1), 105.0);
	return d;
}
float ripple(vec2 p, float t){
	float v = sin(p.x*0.018 + t*0.9 + sin(p.y*0.011 + t*0.4)*2.0);
	v += sin(p.y*0.021 - t*0.7 + sin(p.x*0.013 - t*0.5)*2.0);
	v += 0.5*sin((p.x+p.y)*0.035 + t*1.3);
	return v/2.5;
}
float caust(vec2 p, float t){
	vec2 q = p*0.022; float c = 0.0;
	for(int i=0;i<3;i++){ q += vec2(sin(q.y*1.7+t*0.6+float(i)), cos(q.x*1.9-t*0.5+float(i)*2.0))*0.6; c += abs(sin(q.x)*cos(q.y)); }
	return pow(1.0 - c/3.0, 4.0);
}
void fragment(){
	float t = TIME;
	float d = sdf(world);
	float a = atan(world.y, world.x);
	vec3 col;
	if (d > 0.0) {
		float near = smoothstep(420.0, 0.0, d);
		col = mix(deep.rgb, shallow.rgb, near*0.85+0.15);
		float shelf1 = smoothstep(95.0, 80.0, d + 10.0*sin(a*5.0+t*0.3));
		float shelf2 = smoothstep(48.0, 38.0, d + 6.0*sin(a*9.0));
		col = mix(col, mix(shallow.rgb, foam.rgb, 0.22), shelf1*0.4);
		col = mix(col, mix(shallow.rgb, foam.rgb, 0.42), shelf2*0.45);
		float cs = caust(world, t);
		col += foam.rgb * cs * (0.04 + 0.22*shelf1);
		float r = ripple(world, t);
		col += foam.rgb * smoothstep(0.6, 0.95, r) * (0.05 + 0.1*near);
		col *= 0.9 + 0.1*r;
		float w1 = 14.0 + sin(t*1.4 + a*6.0)*6.0;
		float w2 = 34.0 + sin(t*1.1 + a*4.0 + 2.0)*8.0;
		col = mix(col, foam.rgb, smoothstep(5.0, 0.0, abs(d-w1))*0.7);
		col = mix(col, foam.rgb, smoothstep(3.0, 0.0, abs(d-w2))*0.25);
		col = mix(col, foam.rgb, smoothstep(10.0, -2.0, d)*0.5);
	} else {
		vec3 isl = vec3(0.09, 0.11, 0.17);
		vec3 top = vec3(0.12, 0.14, 0.21);
		// у каждой зоны свой оттенок земли: берег — тёплый песок, глубь — холодная, маяк — камень
		float wb = smoothstep(1500.0, 2025.0, world.y);
		float wm = smoothstep(780.0, 375.0, world.y);
		vec3 g = top;
		g = mix(g, vec3(0.20, 0.17, 0.17), wb*0.75);
		g = mix(g, vec3(0.07, 0.12, 0.15), (1.0-wb)*(1.0-wm)*0.8);
		g = mix(g, vec3(0.15, 0.14, 0.20), wm*0.8);
		float n = sin(world.x*0.05)*sin(world.y*0.043) * 0.5 + sin(world.x*0.013+world.y*0.017)*0.5;
		g *= 1.0 + 0.10*n;
		col = mix(mix(isl, foam.rgb, 0.25), isl, smoothstep(0.0, -14.0, d));
		col = mix(col, g, smoothstep(-14.0, -34.0, d));
		col = mix(col, g*1.12, smoothstep(-60.0, -200.0, d)*0.6);
	}
	float line = smoothstep(3.0, 0.0, abs(d)) * 0.9 + smoothstep(12.0, 0.0, abs(d)) * 0.25;
	col = mix(col, foam.rgb, clamp(line, 0.0, 1.0) * (0.8 + 0.2*sin(t*1.5)));
	COLOR = vec4(col, 1.0);
}"""


static func wav(a: float, ph: float) -> float:
	return 1.5 * (46.0 * sin(2.0 * a + 0.5 + ph) + 34.0 * sin(3.0 * a + 2.3 + ph * 1.7) + 18.0 * sin(5.0 * a + 4.0 + ph) \
			+ 8.0 * sin(9.0 * a + 1.0 + ph * 2.0) + 4.0 * sin(15.0 * a + ph))


static func blob(p: Vector2, c: Vector2, r: float, ph: float) -> float:
	var q := p - c
	return q.length() - (r + wav(q.angle(), ph))


static func smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


## Расстояние до берега: меньше нуля — суша, больше — вода.
static func sdf(p: Vector2) -> float:
	var d := blob(p, C_M, R_M, 0.0)
	d = smin(d, blob(p, C_G, R_G, 1.9), 105.0)
	d = smin(d, blob(p, C_B, R_B, 4.1), 105.0)
	return d


static func pier_dir() -> Vector2:
	return Vector2.RIGHT.rotated(PIER_A)


## Где причал начинается: чуть в глубине суши.
static func pier_base() -> Vector2:
	if _pier_base == Vector2.INF:
		var d := pier_dir()
		var x := 450.0
		while sdf(C_B + d * x) < 0.0:
			x += 4.0
		_pier_base = C_B + d * (x - 40.0)
	return _pier_base


static func _pier_local(p: Vector2) -> Vector2:
	return (p - pier_base()).rotated(-PIER_A)


## Герой начинает вылазку на причале.
static func start() -> Vector2:
	return pier_base() + pier_dir() * 70.0


static func on_land(p: Vector2, margin := 0.0) -> bool:
	if gate_closed and p.y < gate_y + margin and margin >= 0.0:
		return false
	if sdf(p) <= -margin:
		return true
	return Rect2(0.0, -PIER_W / 2.0, PIER_LEN, PIER_W).grow(-margin).has_point(_pier_local(p))


## Ближайшее к p место на суше: сюда волны выносят опыт из воды.
static func shore_point(p: Vector2, margin := 24.0) -> Vector2:
	for i in 6:
		var d := sdf(p)
		if d <= -margin:
			break
		var g := Vector2(sdf(p + Vector2(4, 0)) - d, sdf(p + Vector2(0, 4)) - d)
		if g.length() < 0.001:
			break
		p -= g.normalized() * (d + margin + 2.0)
	if gate_closed and p.y < gate_y + margin:
		p.y = gate_y + margin + 2.0
	return p


## Точка свободна для героя: на суше и не внутри препятствия.
static func walkable(p: Vector2, r := HERO_R) -> bool:
	if not on_land(p):
		return false
	for o in Arena.obstacles:
		if p.distance_to(o.p) < (o.r as float) + r:
			return false
	return true


func _layer(f: Callable, z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(f)
	add_child(n)
	return n


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # костёр и свет живут и на привале, когда бой на паузе
	RenderingServer.set_default_clear_color(Color(0.0, 0.01, 0.03))
	var water := Polygon2D.new()
	var r := RECT.grow(700.0)
	water.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var sh := Shader.new()
	sh.code = WATER
	water_mat = ShaderMaterial.new()
	water_mat.shader = sh
	water.material = water_mat
	add_child(water)
	_place()
	_build_walls()
	_ground = _layer(_draw_ground, 0)
	_shadows = _layer(_draw_shadows, 6)
	_props = _layer(_draw_props, 7)
	_mist = _layer(_draw_mist, 18)
	_lights = _layer(_draw_lights, 19)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = add


func _process(_delta: float) -> void:
	_shadows.queue_redraw()
	_lights.queue_redraw()
	if gate_closed:
		_mist.queue_redraw()


## Тьма сгущается: вода темнеет (0 — как обычно, 1 — почти чёрная).
func set_dark(d: float) -> void:
	water_mat.set_shader_parameter("deep", Color(0.0, 0.02, 0.06).darkened(0.6 * d))
	water_mat.set_shader_parameter("shallow", Color(0.02, 0.09, 0.17).darkened(0.55 * d))


## Новая вылазка: стена тьмы снова у прохода в Глубь.
static func reset() -> void:
	gate_closed = true
	gate_y = GATE_Y


## Вожак побеждён: стена тьмы уходит дальше, к линии y. NO_GATE — тьма расступилась совсем.
func set_gate(y: float) -> void:
	gate_y = y
	gate_closed = y > NO_GATE + 1.0
	if is_instance_valid(_gate_body):
		_gate_body.queue_free()
		_gate_body = null
	if gate_closed:
		_build_gate()
	_mist.queue_redraw()


func _build_gate() -> void:
	_gate_body = StaticBody2D.new()
	_gate_body.collision_layer = Arena.SOLID_LAYER
	_gate_body.collision_mask = 0
	var gs := CollisionShape2D.new()
	var seg := SegmentShape2D.new()
	seg.a = Vector2(-1000, gate_y)
	seg.b = Vector2(1000, gate_y)
	gs.shape = seg
	_gate_body.add_child(gs)
	add_child(_gate_body)


func _free(p: Vector2, r: float, gap := 70.0) -> bool:
	if sdf(p) > -(r + 46.0):
		return false
	if absf(p.y - GATE_Y) < r + 70.0 or p.distance_to(start()) < r + 220.0:
		return false
	for q in path:
		if p.distance_to(q) < r + 58.0:
			return false
	for o in rocks:
		if p.distance_to(o.p) < r + o.r + gap:
			return false
	for s in [CAMP1, CAMP2, C_M, hut1(), hut2(), hut3(), crates(), crates2(), wreck(), wreck2(), wreck3()]:
		if p.distance_to(s) < r + 95.0:
			return false
	return true


func hut1() -> Vector2: return C_B + Vector2(-320, -90)
func hut2() -> Vector2: return C_B + Vector2(285, -225)
func hut3() -> Vector2: return C_B + Vector2(-60, 330)
func crates() -> Vector2: return pier_base() + pier_dir().orthogonal() * 80.0 - pier_dir() * 30.0
func crates2() -> Vector2: return C_B + Vector2(-225, 225)
func wreck() -> Vector2: return C_G + Vector2(-375, 90)
func wreck2() -> Vector2: return C_G + Vector2(380, -280)
func wreck3() -> Vector2: return C_G + Vector2(120, 380)
func boat1() -> Vector2: return pier_base() + pier_dir() * 150.0 - pier_dir().orthogonal() * 62.0
func boat2() -> Vector2: return pier_base() + pier_dir() * 95.0 + pier_dir().orthogonal() * 66.0
func boat3() -> Vector2: return C_B + Vector2(-430, 250)


## Тропа, камни и мелочь на земле: одни и те же каждую вылазку. Между камнями всегда есть проход.
func _place() -> void:
	var pts := [pier_base(), C_B + Vector2(60, 220), C_B + Vector2(-170, 20), C_B + Vector2(40, -200), CAMP1 + Vector2(0, 70), CAMP1 + Vector2(10, -80),
		C_G + Vector2(-260, 330), C_G + Vector2(-60, 190), C_G + Vector2(250, 150), C_G + Vector2(230, -60), C_G + Vector2(-40, -90), C_G + Vector2(-270, -200), C_G + Vector2(-120, -400), C_G + Vector2(90, -450),
		CAMP2 + Vector2(0, 70), CAMP2 + Vector2(-10, -80), Vector2(-40, 300), Vector2(0, 95)]
	var curve := Curve2D.new()
	for i in pts.size():
		var p: Vector2 = pts[i]
		var prev: Vector2 = pts[maxi(i - 1, 0)]
		var next: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var tan := (next - prev) * 0.22
		curve.add_point(p, -tan, tan)
	curve.bake_interval = 23.0
	path = curve.get_baked_points()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	rocks.clear()
	# Берег: открыто, 9 камней. Глубь: тесно, 40 камней. Маяк: кольцо камней вокруг площадки.
	for spec in [[C_B, R_B, 9, 26.0, 42.0, 110.0], [C_G, R_G, 40, 26.0, 48.0, 62.0]]:
		var n := 0
		var tries := 0
		while n < int(spec[2]) and tries < 6000:
			tries += 1
			var a := rng.randf() * TAU
			var r := rng.randf_range(spec[3], spec[4])
			var p: Vector2 = (spec[0] as Vector2) + Vector2.RIGHT.rotated(a) * sqrt(rng.randf()) * (float(spec[1]) - 40.0)
			if not _free(p, r, spec[5]):
				continue
			rocks.append({"p": p, "r": r, "k": rng.randi() % 6})
			n += 1
	for i in 12:
		var a := TAU * i / 12.0 + 0.35
		if absf(angle_difference(a, PI / 2.0)) < 0.55:
			continue  # проход с юга, от привала
		var p := Vector2.RIGHT.rotated(a) * (R_M - 130.0 + 22.0 * sin(i * 2.3))
		if sdf(p) < -60.0:
			rocks.append({"p": p, "r": 30.0 + 10.0 * sin(i * 1.7), "k": i % 6})
	rng.seed = 5
	bits.clear()
	var made := 0
	while made < 2100:
		var p := Vector2(rng.randf_range(-850, 900), rng.randf_range(-700, 3100))
		if sdf(p) > -26.0 or p.length() < 80.0:
			continue
		bits.append([p, rng.randf(), rng.randf(), rng.randf() * TAU])
		made += 1
	all_obstacles.clear()
	all_obstacles.append({"p": C_M, "r": 70.0})
	for rk in rocks:
		all_obstacles.append({"p": rk.p, "r": rk.r})
	for h in [hut1(), hut2(), hut3()]:
		all_obstacles.append({"p": h, "r": 38.0})
	for c in [crates(), crates2()]:
		all_obstacles.append({"p": c, "r": 28.0})
	for w in [wreck(), wreck2(), wreck3(), boat3()]:
		all_obstacles.append({"p": w, "r": 34.0})
	for b in [boat1(), boat2()]:
		all_obstacles.append({"p": b, "r": 32.0})
	Arena.obstacles.assign(all_obstacles)


## Невидимые стены для героя: кромка берега (по сетке, где sdf меняет знак), борта причала, препятствия.
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Arena.SOLID_LAYER
	body.collision_mask = 0
	add_child(body)
	for o in all_obstacles:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = o.r
		cs.shape = circle
		cs.position = o.p
		body.add_child(cs)
	const CELL := 24.0
	var x0 := -960.0
	var y0 := -760.0
	var nx := 82
	var ny := 172
	var grid := PackedFloat32Array()
	grid.resize((nx + 1) * (ny + 1))
	for j in ny + 1:
		for i in nx + 1:
			grid[j * (nx + 1) + i] = sdf(Vector2(x0 + i * CELL, y0 + j * CELL))
	var segs := PackedVector2Array()
	for j in ny:
		for i in nx:
			var a := grid[j * (nx + 1) + i]
			var b := grid[j * (nx + 1) + i + 1]
			var c := grid[(j + 1) * (nx + 1) + i + 1]
			var d := grid[(j + 1) * (nx + 1) + i]
			var pa := Vector2(x0 + i * CELL, y0 + j * CELL)
			var pb := pa + Vector2(CELL, 0)
			var pc := pa + Vector2(CELL, CELL)
			var pd := pa + Vector2(0, CELL)
			var cut := PackedVector2Array()
			if (a < 0.0) != (b < 0.0):
				cut.append(pa.lerp(pb, a / (a - b)))
			if (b < 0.0) != (c < 0.0):
				cut.append(pb.lerp(pc, b / (b - c)))
			if (c < 0.0) != (d < 0.0):
				cut.append(pc.lerp(pd, c / (c - d)))
			if (d < 0.0) != (a < 0.0):
				cut.append(pd.lerp(pa, d / (d - a)))
			var k := 0
			while k + 1 < cut.size():
				if not (_in_pier_mouth(cut[k]) or _in_pier_mouth(cut[k + 1])):
					segs.append(cut[k])
					segs.append(cut[k + 1])
				k += 2
	var dir := pier_dir()
	var side := dir.orthogonal()
	var base := pier_base()
	for s: float in [-1.0, 1.0]:
		var x := 0.0
		while x < PIER_LEN and sdf(base + dir * x + side * s * PIER_W / 2.0) <= 0.0:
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
	if gate_closed:
		_build_gate()


func _in_pier_mouth(q: Vector2) -> bool:
	var l := _pier_local(q)
	return absf(l.y) < PIER_W / 2.0 and l.x > -40.0 and l.x < PIER_LEN


func _prop(c: CanvasItem, id: String, at: Vector2, rot: float, k: float, neon: Color, body := ROCK) -> void:
	if not _tex.has(id):
		_tex[id] = [load("res://art/props/%s_b.png" % id), load("res://art/props/%s_n.png" % id)]
	var b: Texture2D = _tex[id][0]
	var size := b.get_size() / PROP_PX
	var ox: float = 6.0 if id == "pier" else size.x / 2.0
	var r := Rect2(Vector2(-ox, -size.y / 2.0), size)
	c.draw_set_transform(at, rot, Vector2(k, k))
	c.draw_texture_rect(b, r, false, body.lightened(0.22))
	c.draw_texture_rect(_tex[id][1], r, false, Color(neon, 0.9))


func _draw_ground() -> void:
	var c := _ground
	for b in bits:
		var p: Vector2 = b[0]
		var kind: float = b[1]
		var size: float = b[2]
		var deep := p.y > 495.0 and p.y < 1800.0
		if kind < (0.35 if deep else 0.55):
			c.draw_circle(p + Vector2(1, 2), 2.0 + size * 3.0, Color(0, 0, 0, 0.25))
			c.draw_circle(p, 2.0 + size * 3.0, ROCK.lerp(TOP, 0.5 + size * 0.4))
		elif kind < (0.5 if deep else 0.75):
			var q := p
			var ang: float = b[3]
			var line := PackedVector2Array([q])
			for k in 4:
				ang += (fposmod(size * 7.0 * (k + 1), 1.0) - 0.5) * 1.6
				q += Vector2.RIGHT.rotated(ang) * 9.0
				line.append(q)
			c.draw_polyline(line, Color(0, 0, 0, 0.3), 2.0, true)
		elif kind < 0.975:
			# светящаяся трава: в глуби её больше и она выше
			var h := 1.5 if deep else 1.0
			for k in 3:
				c.draw_line(p, p + Vector2.UP.rotated((k - 1) * 0.5) * (7.0 + size * 5.0) * h, Color(RIM, 0.45), 2.0, true)
			c.draw_texture_rect(GLOW, Rect2(p - Vector2(14, 16), Vector2(28, 28)), false, Color(RIM, 0.12))
		else:
			c.draw_set_transform(p, b[3], Vector2(1.2, 0.8))
			c.draw_circle(Vector2.ZERO, 13.0, Color(0.02, 0.09, 0.17).lerp(RIM, 0.25))
			c.draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Color(RIM, 0.5), 1.5, true)
			c.draw_set_transform(Vector2.ZERO)
	for i in path.size():
		var p := path[i]
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if p.length() < 78.0:
			continue
		_prop(c, "tile", p + d.orthogonal() * sin(i * 1.9) * 6.0, d.angle() + sin(i * 3.1) * 0.3, 1.0, GOLD)
	c.draw_set_transform(Vector2.ZERO)
	# Каменное основание маяка и площадка-арена вокруг него.
	c.draw_arc(Vector2.ZERO, 300.0, 0, TAU, 96, Color(GOLD, 0.10), 26.0, true)
	c.draw_arc(Vector2.ZERO, 314.0, 0, TAU, 96, Color(GOLD, 0.28), 1.5, true)
	c.draw_arc(Vector2.ZERO, 286.0, 0, TAU, 96, Color(GOLD, 0.2), 1.2, true)
	for i in 36:
		var a := TAU * i / 36.0
		c.draw_line(Vector2.RIGHT.rotated(a) * 286.0, Vector2.RIGHT.rotated(a) * 314.0, Color(GOLD, 0.2), 1.2)
	c.draw_circle(Vector2(5, 8), 72.0, Color(0, 0, 0, 0.3))
	c.draw_circle(Vector2.ZERO, 70.0, Color(0.06, 0.07, 0.1))
	for i in 12:
		var a := TAU * i / 12.0
		c.draw_line(Vector2.RIGHT.rotated(a) * 54.0, Vector2.RIGHT.rotated(a) * 70.0, Color(GOLD, 0.3), 1.2)
	c.draw_arc(Vector2.ZERO, 70.0, 0, TAU, 48, Color(GOLD, 0.6), 1.5, true)
	# Маяк погашен: башня и тёмный фонарь.
	c.draw_circle(Vector2.ZERO, 54.0, Color(0.06, 0.07, 0.11))
	c.draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 48, Color(GOLD, 0.7), 4.0, true)
	c.draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 48, Color(GOLD, 0.3), 2.0, true)
	for i in 8:
		var a := TAU * i / 8.0
		c.draw_line(Vector2.RIGHT.rotated(a) * 40.0, Vector2.RIGHT.rotated(a) * 54.0, Color(GOLD, 0.4), 2.0)
	c.draw_circle(Vector2.ZERO, 20.0, Color(0.03, 0.04, 0.08))
	c.draw_arc(Vector2.ZERO, 20.0, 0, TAU, 32, Color(0.4, 0.34, 0.22, 0.9), 1.4, true)
	c.draw_arc(Vector2.ZERO, 9.0, 0, TAU, 24, Color(0.35, 0.3, 0.2, 0.7), 1.0, true)



func _shadow(p: Vector2, r: float, alpha := 0.4) -> void:
	_shadows.draw_set_transform(p + Vector2(r * 0.85, r * 0.45), 0.45, Vector2(1.7, 0.8))
	_shadows.draw_circle(Vector2.ZERO, r, Color(0.0, 0.0, 0.03, alpha))


func _draw_shadows() -> void:
	var view := Rect2()
	if is_instance_valid(GameCamera.current):
		view = GameCamera.current.world_view().grow(120.0)
	for r in rocks:
		if view.has_point(r.p):
			_shadow(r.p, r.r * 0.9, 0.45)
	for p in [hut1(), hut2(), hut3()]:
		_shadow(p, 30.0)
	for p in [crates(), crates2()]:
		_shadow(p, 24.0)
	for p in [wreck(), wreck2(), wreck3(), boat3()]:
		_shadow(p, 26.0, 0.35)
	_shadow(C_M, 58.0, 0.45)
	var world := get_parent().get_parent() if get_parent() else null
	var enemies := world.get_node_or_null("Enemies") if world else null
	if enemies:
		for e in enemies.get_children():
			if e is Enemy:
				_shadow(to_local((e as Enemy).global_position), (e as Enemy).radius * 1.05)
	var player := world.get_node_or_null("Player") as Node2D if world else null
	if player:
		_shadow(to_local(player.global_position), 15.0, 0.45)
	_shadows.draw_set_transform(Vector2.ZERO)


func _camp(c: CanvasItem, p: Vector2) -> void:
	# Привал: круг камней, внутри кострище.
	for i in 7:
		var q := p + Vector2.RIGHT.rotated(TAU * i / 7.0) * 30.0
		c.draw_circle(q + Vector2(2, 3), 7.0, Color(0, 0, 0, 0.35))
		c.draw_circle(q, 7.0, ROCK.lightened(0.15))
		c.draw_arc(q, 7.0, 0, TAU, 12, Color(GOLD, 0.7), 1.2, true)
	c.draw_circle(p, 9.0, Color(0.05, 0.05, 0.08))
	for i in 3:
		c.draw_set_transform(p, TAU * i / 3.0 + 0.4, Vector2.ONE)
		c.draw_rect(Rect2(-13, -2.5, 26, 5), Color(0.16, 0.11, 0.09))
		c.draw_rect(Rect2(-13, -2.5, 26, 5), Color(GOLD, 0.45), false, 1.0)
	c.draw_set_transform(Vector2.ZERO)


func _draw_props() -> void:
	var c := _props
	var dir := pier_dir()
	_prop(c, "pier", pier_base(), dir.angle(), 1.0, GOLD)
	_prop(c, "boat", boat1(), dir.angle() + 0.12, 1.0, GOLD)
	_prop(c, "boat", boat2(), dir.angle() - 0.2, 0.9, GOLD)
	_prop(c, "boat", boat3(), 0.6, 1.0, GOLD)
	_prop(c, "hut", hut1(), 0.5, 1.0, GOLD)
	_prop(c, "hut", hut2(), 2.4, 0.9, GOLD)
	_prop(c, "hut", hut3(), 1.2, 0.95, GOLD)
	_prop(c, "crates", crates(), 0.4, 1.0, GOLD)
	_prop(c, "crates", crates2(), 2.0, 0.85, GOLD)
	_prop(c, "wreck", wreck(), 0.9, 1.15, RIM.lerp(GOLD, 0.4))
	_prop(c, "wreck", wreck2(), 3.6, 0.95, RIM.lerp(GOLD, 0.4))
	_prop(c, "wreck", wreck3(), 2.2, 1.05, RIM.lerp(GOLD, 0.4))
	for rk in rocks:
		var deep: bool = rk.p.y > 495.0 and rk.p.y < 1800.0
		_prop(c, "rock%d" % rk.k, rk.p, 0.0, rk.r / 40.0, RIM if deep else RIM.lerp(GOLD, 0.55))
	c.draw_set_transform(Vector2.ZERO)
	_camp(c, CAMP1)
	_camp(c, CAMP2)


## Тьма закрывает проход в Глубь, пока жив Краб-король: клубящаяся стена с огоньками глаз.
func _draw_mist() -> void:
	if not gate_closed:
		return
	var c := _mist
	var t := Time.get_ticks_msec() / 1000.0
	c.draw_rect(Rect2(-1100, gate_y - 1500.0, 2200, 1440.0), Color(0.0, 0.0, 0.03, 0.96))
	for i in 34:
		var x := -800.0 + i * 48.0
		for k in 3:
			var y := gate_y - 70.0 + k * 34.0 + sin(t * 0.7 + i * 1.3 + k) * 12.0
			var s := 170.0 + 40.0 * sin(i * 2.1 + k * 1.7)
			c.draw_texture_rect(GLOW, Rect2(Vector2(x, y) - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(0.0, 0.0, 0.03, 0.75 - 0.2 * k))
	for i in 7:
		var p := Vector2(-420.0 + i * 140.0 + sin(i * 3.7) * 40.0, gate_y - 60.0 + cos(i * 2.9) * 26.0)
		var blink := clampf(sin(t * 0.9 + i * 2.3) * 3.0 + 2.2, 0.0, 1.0)
		for s: float in [-6.0, 6.0]:
			c.draw_circle(p + Vector2(s, 0), 2.6, Color(0.75, 0.35, 1.0, 0.8 * blink))


func _draw_lights() -> void:
	var c := _lights
	var t := Time.get_ticks_msec() / 1000.0
	for p in [CAMP1, CAMP2]:
		var on: float = fires[0] if p == CAMP1 else fires[1]
		if on <= 0.01:
			continue
		var fl := 0.85 + 0.15 * sin(t * 9.0) * sin(t * 5.3)
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(210, 210) * fl, Vector2(420, 420) * fl), false, Color(1.0, 0.62, 0.3, 0.5 * on))
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(44, 44), Vector2(88, 88)), false, Color(1.0, 0.85, 0.5, 0.95 * on))
		for k in 5:
			var a := t * (1.3 + k * 0.4) + k * 1.9
			var h := fposmod(t * (0.6 + 0.13 * k) + k * 0.37, 1.0)
			c.draw_circle(p + Vector2(sin(a) * 9.0, -6.0 - h * 46.0), 2.2 * (1.0 - h), Color(1.0, 0.75, 0.35, on * (1.0 - h)))
		for k in 3:
			var w := 7.0 - k * 2.0
			var hgt := (20.0 - k * 5.0) * (0.85 + 0.25 * sin(t * (11.0 + k * 3.0) + k))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 2), p + Vector2(sin(t * 7.0 + k) * 3.0, -hgt), p + Vector2(w, 2)]),
					Color(1.0, 0.55 + 0.2 * k, 0.2 + 0.25 * k, 0.9 * on))
	for p in [hut1() + Vector2(0, 30).rotated(0.5), hut2() + Vector2(0, 28).rotated(2.4), hut3() + Vector2(0, 28).rotated(1.2)]:
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(40, 40), Vector2(80, 80)), false, Color(1.0, 0.8, 0.4, 0.45))
	var dir := pier_dir()
	for s: float in [-1.0, 1.0]:
		var p := pier_base() + dir * 182.0 + dir.orthogonal() * 32.0 * s
		c.draw_texture_rect(GLOW, Rect2(p - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.7, 0.35, 0.6))
		c.draw_circle(p, 3.0, Color(1.0, 0.9, 0.7))
	# тёплый свет берега и холодное свечение глуби
	c.draw_texture_rect(GLOW, Rect2(C_B - Vector2(630, 630), Vector2(1260, 1260)), false, Color(1.0, 0.72, 0.38, 0.10))
	c.draw_texture_rect(GLOW, Rect2(C_G - Vector2(630, 630), Vector2(1260, 1260)), false, Color(0.2, 0.9, 0.8, 0.07))
	c.draw_texture_rect(GLOW, Rect2(C_M - Vector2(500, 500), Vector2(1000, 1000)), false, Color(0.6, 0.35, 1.0, 0.10 * (1.0 - beacon)))
	if beacon > 0.001:
		_draw_beacon(c, t)


## Маяк горит: тёплый свет на всю площадку, яркий фонарь на башне. Луча нет (решено 12 дек).
func _draw_beacon(c: CanvasItem, t: float) -> void:
	var b := beacon
	var pulse := 0.94 + 0.06 * sin(t * 2.2)
	for s: Array in [[1500.0, 0.16], [900.0, 0.22], [420.0, 0.35]]:
		var r: float = s[0] * (0.6 + 0.4 * b) * pulse
		c.draw_texture_rect(GLOW, Rect2(C_M - Vector2(r, r) / 2.0, Vector2(r, r)), false, Color(1.0, 0.78, 0.42, s[1] * b))
	c.draw_texture_rect(GLOW, Rect2(C_M - Vector2(90, 90), Vector2(180, 180)), false, Color(1.0, 0.9, 0.65, 0.9 * b))
	c.draw_circle(C_M, 20.0, Color(1.0, 0.86, 0.55, 0.9 * b))
	c.draw_circle(C_M, 10.0, Color(1.0, 0.97, 0.88, b))
	c.draw_arc(C_M, 40.0, 0.0, TAU, 48, Color(1.0, 0.8, 0.45, 0.8 * b), 3.0, true)
	c.draw_arc(C_M, 54.0, 0.0, TAU, 48, Color(1.0, 0.75, 0.4, 0.6 * b), 3.0, true)
	# Площадка-кольцо вокруг маяка вспыхивает золотом.
	c.draw_arc(C_M, 300.0, 0.0, TAU, 96, Color(1.0, 0.78, 0.4, 0.35 * b), 6.0, true)
