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
			Fx.ring(to, ORANGE, radius, 0.3, 5.0)
			Fx.burst(to, Color(1.0, 0.8, 0.4), 10, 240.0, 4.0)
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
