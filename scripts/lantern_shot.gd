class_name LanternShot
extends Node2D
## Фонарь Фонарщицы: летит дугой в точку, разбивается и разливается пятном жгучего света.
## Пятно сразу ранит всех внутри и потом жжёт каждые TICK секунд, пока не погаснет.

const GLOW := preload("res://art/fx/glow.tres")
const FLY_TIME := 0.36
const POOL_TIME := 2.6
const TICK := 0.55
const LIME := Color(0.71, 1.0, 0.35)
const ORANGE := Color(1.0, 0.63, 0.19)

var from := Vector2.ZERO
var to := Vector2.ZERO
var radius := 80.0
var damage := 1
var crit_chance := 0.0
## Облик: "" — фонарь Фонарщицы; lamp — Фонарь смотрителя, coil — Катушка Механика, potion — Зелье Ведьмы.
## Числа те же, меняется только рисунок.
var look := ""

const LOOKS := {
	"lamp": {"main": Color(1.0, 0.8, 0.35), "second": Color(1.0, 0.95, 0.75), "glow": Color(1.0, 0.78, 0.3)},
	"coil": {"main": Color(0.44, 0.85, 1.0), "second": Color(0.85, 0.97, 1.0), "glow": Color(0.35, 0.75, 1.0)},
	"potion": {"main": Color(0.78, 0.45, 1.0), "second": Color(1.0, 0.35, 0.78), "glow": Color(0.7, 0.35, 1.0)},
}

var _t := 0.0
var _landed := false
var _tick := 0.0


func _ready() -> void:
	global_position = to
	z_index = -1


func _physics_process(delta: float) -> void:
	_t += delta
	if not _landed:
		if _t >= FLY_TIME:
			_landed = true
			_t = 0.0
			_tick = TICK
			Sound.play("slam", -16.0)
			Fx.ring(to, LOOKS[look].main if LOOKS.has(look) else ORANGE, radius, 0.3, 5.0)
			Fx.burst(to, LOOKS[look].second if LOOKS.has(look) else Color(1.0, 0.8, 0.4), 10, 240.0, 4.0)
			_burn()
	else:
		_tick -= delta
		if _tick <= 0.0 and _t < POOL_TIME:
			_tick += TICK
			_burn()
		if _t >= POOL_TIME + 0.3:
			queue_free()
	queue_redraw()


func _burn() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en and not en._dead and to.distance_to(en.global_position) <= radius + en.radius:
			en.hit(damage * (2 if randf() < crit_chance else 1))


func _draw() -> void:
	if LOOKS.has(look):
		_draw_look(LOOKS[look])
		return
	if not _landed:
		var k := _t / FLY_TIME
		var at := (from - to) * (1.0 - k)
		var hgt := sin(k * PI)
		draw_circle(at + Vector2(0, 6), 7.0 - 3.0 * hgt, Color(0, 0, 0, 0.3))
		at.y -= 46.0 * hgt
		for q in range(1, 5):
			var kk := maxf(0.0, k - q * 0.07)
			var p := (from - to) * (1.0 - kk) - Vector2(0, 46.0 * sin(kk * PI))
			draw_circle(p, 5.5 - q, Color(ORANGE, 0.5 - q * 0.1))
		var s := 1.0 + 0.45 * hgt
		draw_texture_rect(GLOW, Rect2(at - Vector2(34, 34) * s, Vector2(68, 68) * s), false, Color(1.0, 0.72, 0.3, 0.85))
		draw_circle(at, 8.0 * s, Color(0.23, 0.11, 0.01))
		draw_arc(at, 8.0 * s, 0.0, TAU, 20, ORANGE, 2.4, true)
		draw_circle(at, 4.0 * s, Color(1.0, 0.95, 0.78))
		return
	var grow := minf(1.0, _t / 0.16)
	var al := clampf((POOL_TIME + 0.3 - _t) / 0.7, 0.0, 1.0)
	var r := radius * grow
	var pulse := 0.85 + 0.15 * sin(_t * 7.0)
	draw_texture_rect(GLOW, Rect2(-r * 1.5, -r * 1.5, r * 3.0, r * 3.0), false, Color(1.0, 0.66, 0.22, 0.55 * al * pulse))
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.75, 0.3, 0.10 * al))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(ORANGE, 0.9 * al), 3.0, true)
	for i in 14:
		var a := TAU * i / 14.0 + _t * 0.5
		draw_arc(Vector2.ZERO, r * 0.62, a, a + TAU / 28.0, 4, Color(LIME, 0.6 * al), 1.8, true)
	if _t < 0.2:
		draw_circle(Vector2.ZERO, 14.0 + 50.0 * _t / 0.2, Color(1.0, 0.95, 0.78, 0.7 * (1.0 - _t / 0.2)))
	# Язычки пламени: стоят по пятну и плавно колышутся.
	for i in 9:
		var a := i * 0.898 + 0.4
		var rr := r * (0.3 + 0.62 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0))
		var p := Vector2(cos(a), sin(a) * 0.9) * rr
		var h := (11.0 + 6.0 * sin(_t * 9.0 + i * 2.1) + 3.0 * sin(_t * 17.0 + i)) * al
		if h < 2.0:
			continue
		var lean := 2.5 * sin(_t * 5.0 + i * 1.3)
		var col := Color(ORANGE if i % 2 == 1 else Color(1.0, 0.85, 0.54), al)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(-4.5 + lean * 0.5, -h * 0.5), p + Vector2(lean, -h), p + Vector2(4.5 + lean * 0.5, -h * 0.5), p + Vector2(4, 0)]), col)
		draw_circle(p + Vector2(0, -2), 2.2, Color(1.0, 0.97, 0.85, al))


## Свои облики: летит вещь героя, на земле остаётся она же в круге своего цвета.
func _draw_look(c: Dictionary) -> void:
	var main: Color = c.main
	var second: Color = c.second
	if not _landed:
		var k := _t / FLY_TIME
		var at := (from - to) * (1.0 - k)
		var hgt := sin(k * PI)
		draw_circle(at + Vector2(0, 6), 7.0 - 3.0 * hgt, Color(0, 0, 0, 0.3))
		at.y -= 46.0 * hgt
		for q in range(1, 5):
			var kk := maxf(0.0, k - q * 0.07)
			var p := (from - to) * (1.0 - kk) - Vector2(0, 46.0 * sin(kk * PI))
			draw_circle(p, 5.5 - q, Color(main, 0.5 - q * 0.1))
		var s := 1.0 + 0.45 * hgt
		draw_texture_rect(GLOW, Rect2(at - Vector2(34, 34) * s, Vector2(68, 68) * s), false, Color(c.glow, 0.8))
		_draw_thing(at, s, 1.0, main, second)
		return
	var grow := minf(1.0, _t / 0.16)
	var al := clampf((POOL_TIME + 0.3 - _t) / 0.7, 0.0, 1.0)
	var r := radius * grow
	var pulse := 0.85 + 0.15 * sin(_t * 7.0)
	draw_texture_rect(GLOW, Rect2(-r * 1.5, -r * 1.5, r * 3.0, r * 3.0), false, Color(c.glow, 0.5 * al * pulse))
	draw_circle(Vector2.ZERO, r, Color(main, 0.10 * al))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(main, 0.9 * al), 3.0, true)
	if _t < 0.2:
		draw_circle(Vector2.ZERO, 14.0 + 50.0 * _t / 0.2, Color(second, 0.7 * (1.0 - _t / 0.2)))
	match look:
		"lamp":
			# Лучи от фонаря медленно вращаются, по кругу мерцают искры света.
			for i in 8:
				var a := TAU * i / 8.0 + _t * 0.6
				var d := Vector2.RIGHT.rotated(a)
				draw_line(d * 20.0, d * r * (0.78 + 0.08 * sin(_t * 6.0 + i)), Color(second, 0.32 * al), 2.0, true)
			for i in 10:
				var a := i * 0.63 + _t * 0.35
				var rr := r * (0.35 + 0.55 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0))
				var b := 0.5 + 0.5 * sin(_t * 8.0 + i * 1.7)
				draw_circle(Vector2(cos(a), sin(a)) * rr, 1.6 + 1.4 * b, Color(second, (0.35 + 0.5 * b) * al))
		"coil":
			# Ломаные разряды бьют от катушки к краю круга и каждый миг меняются.
			var step := int(_t * 14.0)
			for i in 5:
				var a := TAU * fposmod(sin((i + step * 7) * 12.9898) * 43758.5453, 1.0)
				var pts := PackedVector2Array([Vector2.RIGHT.rotated(a) * 14.0])
				for j in range(1, 5):
					var jit := (fposmod(sin((i * 5 + j + step * 3) * 78.233) * 43758.5453, 1.0) - 0.5) * 0.5
					pts.append(Vector2.RIGHT.rotated(a + jit) * (14.0 + (r - 14.0) * j / 4.0))
				draw_polyline(pts, Color(main, 0.75 * al), 2.2, true)
				draw_polyline(pts, Color(second, 0.6 * al), 1.0, true)
				draw_circle(pts[4], 3.0, Color(second, 0.8 * al))
			draw_arc(Vector2.ZERO, r * 0.6, _t * 2.0, _t * 2.0 + PI * 0.7, 12, Color(main, 0.45 * al), 1.6, true)
			draw_arc(Vector2.ZERO, r * 0.6, _t * 2.0 + PI, _t * 2.0 + PI * 1.7, 12, Color(main, 0.45 * al), 1.6, true)
		"potion":
			# Лужа с неровным краем, в ней поднимаются и лопаются пузыри.
			var blob := PackedVector2Array()
			for i in 33:
				var a := TAU * i / 32.0
				blob.append(Vector2.RIGHT.rotated(a) * r * (0.72 + 0.06 * sin(a * 5.0 + _t * 2.0) + 0.04 * sin(a * 3.0 - _t * 3.0)))
			draw_colored_polygon(blob.slice(0, 32), Color(main, 0.16 * al))
			draw_polyline(blob, Color(second, 0.55 * al), 2.0, true)
			for i in 11:
				var a := i * 0.898 + 0.4
				var rr := r * (0.12 + 0.56 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0))
				var ph := fposmod(_t * (0.9 + 0.13 * i) + i * 0.37, 1.0)
				var p := Vector2(cos(a), sin(a) * 0.9) * rr - Vector2(0, 10.0 * ph)
				var br := (2.0 + 5.0 * ph) * (1.0 if ph < 0.85 else (1.0 - ph) / 0.15)
				draw_arc(p, br, 0.0, TAU, 14, Color(second if i % 3 == 0 else main.lightened(0.3), (1.0 - 0.5 * ph) * al), 1.6, true)
	if look != "potion":
		_draw_thing(Vector2.ZERO, 1.25, al, main, second)


## Вещь героя сверху: фонарь, катушка или склянка.
func _draw_thing(at: Vector2, s: float, al: float, main: Color, second: Color) -> void:
	var dark := Color(0.03, 0.06, 0.1, al)
	match look:
		"lamp":
			draw_circle(at, 10.0 * s, dark)
			draw_arc(at, 10.0 * s, 0.0, TAU, 24, Color(main, al), 2.4, true)
			for i in 4:
				var d := Vector2.RIGHT.rotated(TAU * i / 4.0 + PI / 4.0)
				draw_line(at + d * 5.0 * s, at + d * 10.0 * s, Color(main, 0.8 * al), 1.6, true)
			draw_circle(at, 4.5 * s, Color(second, al))
		"coil":
			draw_circle(at, 11.0 * s, dark)
			for k in 3:
				draw_arc(at, (4.0 + 3.2 * k) * s, 0.0, TAU, 24, Color(main, (1.0 - 0.2 * k) * al), 1.8, true)
			draw_circle(at, 2.6 * s, Color(1.0, 0.6, 0.29, al))
		"potion":
			draw_circle(at, 8.0 * s, dark)
			draw_arc(at, 8.0 * s, 0.0, TAU, 20, Color(main, al), 2.2, true)
			draw_rect(Rect2(at + Vector2(-3, -13) * s, Vector2(6, 6) * s), dark)
			draw_rect(Rect2(at + Vector2(-3, -13) * s, Vector2(6, 6) * s), Color(main, al), false, 1.8)
			draw_circle(at + Vector2(0, 1) * s, 4.0 * s, Color(second, 0.9 * al))
