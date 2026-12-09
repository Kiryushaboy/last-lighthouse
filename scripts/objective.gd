class_name Objective
extends Node2D
## Особые цели ночи и события. mode: "lights" — зажечь 4 огня, "boat" — проводить лодку рыбака к причалу,
## "" — обычная оборона: в ней приходит вожак стаи с сундуком и один раз тонет лодка, которую можно спасти.

signal completed
signal failed

const GLOW := preload("res://art/fx/glow.tres")
const GOLD := Color(1.0, 0.82, 0.4)
const CYAN := Color(0.5, 0.9, 1.0)
const RED := Color(1.0, 0.45, 0.4)

# Огни.
const LANTERN_DIST := 540.0
const IGNITE_RADIUS := 120.0
const IGNITE_TIME := 12.0
const DOUSE_EVERY := 14.0  ## как часто стая идёт гасить огонь
const DOUSE_RATE := 0.035  ## доля пламени в секунду за каждого врага у фонаря
# Лодка рыбака.
const BOAT_FROM := Vector2(-820, 780)
const BOAT_SPEED := 12.5
const ESCORT_RADIUS := 300.0
const BOAT_HP := 100.0
const BITE_RATE := 2.0  ## урон лодке в секунду за каждого врага у борта
const BITE_EVERY := 10.0
# События обычной ночи.
const RESCUE_TIME := 26.0
const RESCUE_RADIUS := 85.0

var main: Node  ## main.gd
var mode := ""
var chapter := 0

var lanterns: Array[Dictionary] = []  ## p, lit, k (розжиг 0..1), flame (1..0), node (цель для врагов)
var boat_pos := BOAT_FROM
var boat_to := Vector2.ZERO
var boat_hp := BOAT_HP
var _boat_max := BOAT_HP
var boat_way := 0.0  ## 0..1
var _boat_node: Node2D
var _boat_hurt := 0.0
var _pack_t := 0.0
var _done := false
var _elite_at := -1.0
var _rescue_at := -1.0
var rescue_pos := Vector2.INF
var _rescue_left := 0.0
var _lights: Node2D
var _arrows: Control
var _font: Font


func _ready() -> void:
	z_index = -3
	_font = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	if _font == null:
		_font = ThemeDB.fallback_font
	_lights = Node2D.new()
	_lights.z_index = 12
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = add
	_lights.draw.connect(_draw_lights)
	add_child(_lights)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_arrows = Control.new()
	_arrows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrows.draw.connect(_draw_arrows)
	layer.add_child(_arrows)
	match mode:
		"lights":
			for i in 4:
				var p := Vector2.RIGHT.rotated(0.2 + i * PI / 2.0) * LANTERN_DIST
				var n := Node2D.new()
				n.position = p
				add_child(n)
				lanterns.append({"p": p, "lit": false, "k": 0.0, "flame": 0.0, "node": n})
			_pack_t = DOUSE_EVERY
		"boat":
			boat_to = Vector2.RIGHT.rotated(Arena.PIER_ANGLE) * 400.0 + Vector2.RIGHT.rotated(Arena.PIER_ANGLE).orthogonal() * 44.0
			boat_hp = BOAT_HP * (1.0 + 0.5 * chapter)
			_boat_max = boat_hp
			_boat_node = Node2D.new()
			_boat_node.position = boat_pos
			add_child(_boat_node)
			_pack_t = BITE_EVERY
		_:
			_elite_at = main.run_time * 0.42
			_rescue_at = main.run_time * randf_range(0.2, 0.33) if main.boss_at < 0.0 else -1.0


func special() -> bool:
	return mode == "lights" or mode == "boat"


## Что показывать вместо таймера.
func status() -> String:
	if mode == "lights":
		return tr("Огни %d/4") % lit_count()
	return tr("Путь %d%%") % int(boat_way * 100.0)


## Первая звезда ночи.
func goal_text() -> String:
	return tr("Зажечь все 4 огня") if mode == "lights" else tr("Довести лодку до причала")


func banner() -> String:
	if mode == "lights":
		return tr("Зажгите 4 огня вокруг острова: стойте у фонаря %d с. Враги гасят огни, но разожжённый заново уже не погаснет") % int(IGNITE_TIME)
	return tr("Рыбак плывёт к причалу, пока вы рядом. Не дайте потопить лодку")


func lit_count() -> int:
	var n := 0
	for l in lanterns:
		if l.lit:
			n += 1
	return n


## Куда идти боту из tests/balance_test.gd (Vector2.INF — некуда).
func bot_goal() -> Vector2:
	if mode == "boat":
		return boat_pos
	if mode == "lights":
		var me: Vector2 = main.player.global_position
		var best := Vector2.INF
		for l in lanterns:
			if not l.lit and (best == Vector2.INF or me.distance_to(l.p) < me.distance_to(best)):
				best = l.p
		return best
	return rescue_pos


func _process(delta: float) -> void:
	queue_redraw()
	_lights.queue_redraw()
	_arrows.queue_redraw()
	if _done or main._over or (main._tut and main._tut.hold):
		return
	var me: Vector2 = main.player.global_position
	match mode:
		"lights": _update_lights(delta, me)
		"boat": _update_boat(delta, me)
		_: _update_events(delta, me)


func _pack(target: Node2D, count: int, mark: String) -> void:
	var kind: String = main.night.enemies[0][0]
	var from := Vector2.RIGHT.rotated(randf() * TAU)
	for i in count:
		if main.enemies.get_child_count() >= main.MAX_ENEMIES:
			break
		var at: Vector2 = target.global_position + from.rotated(randf_range(-0.5, 0.5)) * randf_range(430.0, 520.0)
		main._spawn_enemy(main.elapsed, kind, at.clamp(main.ARENA.position, main.ARENA.end))
		var e := main.enemies.get_child(-1) as Enemy
		e.target = target
		e.set_meta(mark, target)
		if mark != "wave":
			# Стая, идущая на фонарь или лодку, слабее обычных врагов: её нужно успеть перебить.
			e.max_hp = maxi(1, e.max_hp / 2)
			e.hp = e.max_hp


func _update_lights(delta: float, me: Vector2) -> void:
	for l in lanterns:
		if l.lit:
			var n := 0
			for e in main.enemies.get_children():
				if e.has_meta("douser") and e.get_meta("douser") == l.node and (e as Node2D).global_position.distance_to(l.p) < 70.0:
					n += 1
			l.flame = clampf(l.flame - DOUSE_RATE * n * delta + (0.04 * delta if n == 0 else 0.0), 0.0, 1.0)
			if l.flame <= 0.0:
				l.lit = false
				l.k = 0.5  # погасший фонарь разжечь заново вдвое быстрее
				Fx.ring(l.p, RED, 200.0, 0.5, 8.0)
				Sound.play("warning")
				_release("douser", l.node)
		elif me.distance_to(l.p) < IGNITE_RADIUS:
			if l.k <= 0.0 or (l.k == 0.5 and not l.get("woke", false)):
				l["woke"] = true
				# Розжиг привлекает врагов: стая выходит из воды прямо на героя.
				_pack(main.player, 2 + chapter / 2, "wave")
			l.k += delta / IGNITE_TIME
			if l.k >= 1.0:
				l.lit = true
				l["hard"] = l.get("woke2", false)  # разожжённый заново огонь уже не погасить
				l["woke2"] = true
				l.flame = 1.0
				Fx.ring(l.p, GOLD, 320.0, 0.6, 10.0)
				Fx.burst(l.p, GOLD, 20, 340.0, 6.0)
				Fx.flash(Color(1, 0.85, 0.4, 0.35), 0.4)
				Sound.play("levelup")
		else:
			l.k = maxf(l.k - delta / 6.0, 0.0)
	if lit_count() == 4:
		_done = true
		completed.emit()
		return
	# Стая идёт гасить случайный горящий огонь.
	if lit_count() > 0:
		_pack_t -= delta
		if _pack_t <= 0.0:
			_pack_t = DOUSE_EVERY
			var lit := lanterns.filter(func(l: Dictionary) -> bool: return l.lit and not l.get("hard", false))
			if not lit.is_empty():
				_pack(lit.pick_random().node, 2 + chapter / 2, "douser")


## Цель пропала: стая идёт на героя.
func _release(mark: String, target: Node2D) -> void:
	for e in main.enemies.get_children():
		if e.has_meta(mark) and e.get_meta(mark) == target:
			e.remove_meta(mark)
			(e as Enemy).target = main.player


func _update_boat(delta: float, me: Vector2) -> void:
	var total := BOAT_FROM.distance_to(boat_to)
	if me.distance_to(boat_pos) < ESCORT_RADIUS:
		boat_pos = boat_pos.move_toward(boat_to, BOAT_SPEED * delta)
		_boat_node.position = boat_pos
	boat_way = 1.0 - boat_pos.distance_to(boat_to) / total
	var n := 0
	for e in main.enemies.get_children():
		if e.has_meta("biter") and (e as Node2D).global_position.distance_to(boat_pos) < 58.0:
			n += 1
	_boat_hurt = maxf(_boat_hurt - delta, 0.0)
	if n > 0:
		boat_hp -= BITE_RATE * mini(n, 3) * delta
		if _boat_hurt <= 0.0:
			_boat_hurt = 0.5
			Fx.burst(boat_pos, RED, 4, 160.0, 4.0)
	if boat_hp <= 0.0:
		_done = true
		Fx.ring(boat_pos, RED, 260.0, 0.6, 10.0)
		Fx.shake(0.4)
		failed.emit()
		return
	if boat_way >= 0.999:
		_done = true
		Fx.ring(boat_pos, GOLD, 320.0, 0.6, 10.0)
		completed.emit()
		return
	_pack_t -= delta
	if _pack_t <= 0.0:
		_pack_t = BITE_EVERY
		_pack(_boat_node, 2 + chapter / 3, "biter")


func _update_events(delta: float, me: Vector2) -> void:
	if _elite_at >= 0.0 and main.elapsed >= _elite_at and not is_instance_valid(main.boss):
		_elite_at = -1.0
		_spawn_elite()
	if _rescue_at >= 0.0 and main.elapsed >= _rescue_at:
		_rescue_at = -1.0
		rescue_pos = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(470.0, 620.0)
		_rescue_left = RESCUE_TIME
		main.hud.show_boss_banner(tr("Лодка тонет!"), tr("Доберитесь до рыбака, пока он на плаву"))
		Sound.play("warning")
	if rescue_pos != Vector2.INF:
		_rescue_left -= delta
		if me.distance_to(rescue_pos) < RESCUE_RADIUS:
			var at := rescue_pos
			rescue_pos = Vector2.INF
			for i in 4 + chapter:
				main._spawn_gem.call_deferred(at + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(10.0, 60.0), 1, true)
			main.player.heal(1)
			Fx.ring(at, GOLD, 260.0, 0.6, 10.0)
			Fx.text(at + Vector2(0, -50), tr("Спасён!"), GOLD, true)
			Sound.play("levelup")
			Analytics.design("Event:Rescue:Saved")
		elif _rescue_left <= 0.0:
			Fx.ring(rescue_pos, CYAN, 160.0, 0.6, 6.0)
			rescue_pos = Vector2.INF
			Analytics.design("Event:Rescue:Missed")


## Вожак стаи: крупный и живучий враг, после победы оставляет сундук ракушек.
func _spawn_elite() -> void:
	var kind: String = main.night.enemies[0][0]
	var at: Vector2 = main.player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 620.0
	main._spawn_enemy(main.elapsed, kind, at.clamp(main.ARENA.position, main.ARENA.end))
	var e := main.enemies.get_child(-1) as Enemy
	e.max_hp *= 14
	e.hp = e.max_hp
	e.speed *= 0.8
	e.xp_value *= 12
	e.texture_scale *= 1.9
	e.radius *= 1.9
	e.scale_shape(1.9)
	e.set_meta("elite", true)
	e.killed.connect(func(pos: Vector2, _xp: int) -> void:
		for i in 6 + chapter * 2:
			main._spawn_gem.call_deferred(pos + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(10.0, 70.0), 1, true)
		Fx.ring(pos, GOLD, 300.0, 0.6, 12.0)
		Fx.flash(Color(1, 0.85, 0.4, 0.4), 0.4)
		Fx.text(pos + Vector2(0, -60), tr("Сундук вожака!"), GOLD, true)
		Analytics.design("Event:Elite:Killed"))
	main.hud.show_boss_banner(tr("Вожак стаи!"), tr("Победите его — он несёт сундук ракушек"))
	Sound.play("warning")


# --- Рисование ---------------------------------------------------------------

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	match mode:
		"lights":
			for l in lanterns:
				_draw_lantern(l, t)
			for e in main.enemies.get_children():
				if e.has_meta("douser"):
					draw_arc((e as Node2D).global_position, 30.0, 0, TAU, 24, Color(RED, 0.8), 2.5, true)
		"boat":
			_draw_route()
			_draw_boat(boat_pos, boat_to - BOAT_FROM, CYAN, t)
			for e in main.enemies.get_children():
				if e.has_meta("biter"):
					draw_arc((e as Node2D).global_position, 30.0, 0, TAU, 24, Color(RED, 0.8), 2.5, true)
			# Запас прочности над лодкой.
			var k := clampf(boat_hp / _boat_max, 0.0, 1.0)
			draw_rect(Rect2(boat_pos + Vector2(-46, -74), Vector2(92, 9)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(boat_pos + Vector2(-46, -74), Vector2(92 * k, 9)), Color(0.4, 0.95, 0.7) if k > 0.35 else RED)
			draw_arc(boat_pos, ESCORT_RADIUS, 0, TAU, 96, Color(CYAN, 0.12), 3.0, true)
		_:
			for e in main.enemies.get_children():
				if e.has_meta("elite"):
					var p := (e as Node2D).global_position
					var r: float = (e as Enemy).radius + 14.0 + sin(t * 4.0) * 3.0
					draw_arc(p, r, 0, TAU, 40, Color(GOLD, 0.25), 9.0, true)
					draw_arc(p, r, 0, TAU, 40, Color(GOLD, 0.95), 2.5, true)
			if rescue_pos != Vector2.INF:
				var sink := 1.0 - clampf(_rescue_left / RESCUE_TIME, 0.0, 1.0)
				draw_set_transform(rescue_pos, 0.0, Vector2.ONE * (1.0 - sink * 0.35))
				_draw_boat(Vector2.ZERO, Vector2(1, -0.4), RED.lerp(GOLD, 0.5), t, 1.0 - sink * 0.6)
				draw_set_transform(Vector2.ZERO)
				draw_arc(rescue_pos, RESCUE_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - sink), 64, Color(GOLD, 0.9), 4.0, true)
				for i in 2:
					var rr := fmod(t * 40.0 + i * 45.0, 90.0)
					draw_arc(rescue_pos, 40.0 + rr, 0, TAU, 48, Color(CYAN, 0.35 * (1.0 - rr / 90.0)), 2.0, true)


## Фонарь на камне: тёмное тело, неоновые линии; кольцо показывает розжиг или остаток пламени.
func _draw_lantern(l: Dictionary, t: float) -> void:
	var p: Vector2 = l.p
	var body := Color(0.06, 0.08, 0.13)
	var col: Color = GOLD if l.lit else Color(0.55, 0.65, 0.8)
	draw_set_transform_matrix(Transform2D(0.0, Vector2(1.5, 1.5), 0.0, p - p * 1.5))
	# камень-островок
	var rock := PackedVector2Array()
	for i in 9:
		rock.append(p + Vector2.RIGHT.rotated(TAU * i / 8.0) * (44.0 + 7.0 * sin(i * 2.3 + p.x)))
	draw_colored_polygon(rock.slice(0, 8), body.lightened(0.05))
	draw_polyline(rock, Color(CYAN, 0.2), 6.0, true)
	draw_polyline(rock, Color(CYAN, 0.8), 1.8, true)
	# фонарь сверху: шестигранник со стеклом
	var hex := PackedVector2Array()
	for i in 7:
		hex.append(p + Vector2.RIGHT.rotated(TAU * i / 6.0 + PI / 6.0) * 22.0)
	draw_colored_polygon(hex.slice(0, 6), body)
	draw_polyline(hex, Color(col, 0.25), 7.0, true)
	draw_polyline(hex, Color(col, 1.0), 2.2, true)
	for i in 6:
		draw_line(p, hex[i], Color(col, 0.35), 1.2, true)
	if l.lit:
		draw_circle(p, 9.0 + sin(t * 9.0 + p.x) * 1.5, Color(1.0, 0.95, 0.75))
	else:
		draw_circle(p, 6.0, Color(0.2, 0.25, 0.33))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if l.lit:
		draw_arc(p, IGNITE_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * l.flame, 64, Color(GOLD, 0.85) if l.flame > 0.4 else RED, 4.0, true)
		if l.get("hard", false):
			draw_arc(p, IGNITE_RADIUS + 9.0, 0, TAU, 64, Color(GOLD, 0.5), 2.0, true)
	else:
		draw_arc(p, IGNITE_RADIUS, 0, TAU, 64, Color(1, 1, 1, 0.14), 3.0, true)
		if l.k > 0.0:
			draw_arc(p, IGNITE_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * l.k, 64, GOLD, 6.0, true)


func _draw_route() -> void:
	var n := 30
	for i in n:
		var a := BOAT_FROM.lerp(boat_to, float(i) / n)
		var b := BOAT_FROM.lerp(boat_to, (i + 0.5) / n)
		var ahead := float(i) / n > boat_way
		draw_line(a, b, Color(CYAN, 0.45 if ahead else 0.12), 3.0, true)


## Лодка сверху: тёмный корпус, неоновый контур, фонарик на носу.
func _draw_boat(p: Vector2, heading: Vector2, col: Color, t: float, alpha := 1.0) -> void:
	var a := heading.angle()
	var bob := Vector2(0, sin(t * 2.0) * 2.0)
	var hull := PackedVector2Array([Vector2(-40, 0), Vector2(-30, -16), Vector2(16, -17), Vector2(46, 0), Vector2(16, 17), Vector2(-30, 16), Vector2(-40, 0)])
	var inner := hull.duplicate()
	for i in hull.size():
		hull[i] = p + bob + (hull[i] * 1.4).rotated(a)
		inner[i] = p + bob + (inner[i] * 1.4 * 0.72).rotated(a)
	var flash := _boat_hurt > 0.25 and col == CYAN
	draw_colored_polygon(hull.slice(0, 6), Color(0.5, 0.12, 0.12, alpha) if flash else Color(0.07, 0.08, 0.13, alpha))
	draw_colored_polygon(inner.slice(0, 6), Color(0.03, 0.04, 0.07, alpha))
	draw_polyline(inner, Color(col, 0.4 * alpha), 1.2, true)
	draw_polyline(hull, Color(col, 0.22 * alpha), 7.0, true)
	draw_polyline(hull, Color(col, alpha), 2.2, true)
	draw_circle(p + bob + Vector2(-11, 0).rotated(a), 9.0, Color(1.0, 0.8, 0.5, alpha))  # рыбак
	draw_circle(p + bob + Vector2(42, 0).rotated(a), 5.0, Color(1.0, 0.95, 0.75, alpha))  # фонарик


func _draw_lights() -> void:
	for l in lanterns:
		if l.lit:
			var g: float = 190.0 * (0.6 + 0.4 * l.flame)
			_lights.draw_texture_rect(GLOW, Rect2(l.p - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(1.0, 0.78, 0.4, 0.5))
	if mode == "boat":
		_lights.draw_texture_rect(GLOW, Rect2(boat_pos - Vector2(90, 90), Vector2(180, 180)), false, Color(CYAN, 0.3))
	if rescue_pos != Vector2.INF:
		_lights.draw_texture_rect(GLOW, Rect2(rescue_pos - Vector2(110, 110), Vector2(220, 220)), false, Color(GOLD, 0.35))


## Стрелки у края экрана к целям за кадром.
func _draw_arrows() -> void:
	if main._over:
		return
	match mode:
		"lights":
			for l in lanterns:
				if not l.lit:
					_arrow(l.p, Color(0.7, 0.8, 0.95), "")
				elif l.flame < 0.6:
					_arrow(l.p, RED, tr("гаснет!"))
		"boat":
			_arrow(boat_pos, CYAN if boat_hp > _boat_max * 0.35 else RED, tr("лодка"))
		_:
			if rescue_pos != Vector2.INF:
				_arrow(rescue_pos, GOLD, "%d" % int(ceil(_rescue_left)))
			for e in main.enemies.get_children():
				if e.has_meta("elite"):
					_arrow((e as Node2D).global_position, GOLD, tr("вожак"))


func _arrow(world: Vector2, col: Color, label: String) -> void:
	var size := _arrows.size
	var screen: Vector2 = get_viewport().get_canvas_transform() * world
	if Rect2(Vector2(40, 120), size - Vector2(80, 240)).has_point(screen):
		return
	var c := size / 2.0
	var d := (screen - c).normalized()
	var at := c + d * minf(size.x / 2.0 - 56.0, 300.0)
	_arrows.draw_circle(at, 28.0, Color(0, 0, 0, 0.5))
	_arrows.draw_arc(at, 28.0, 0, TAU, 32, col, 3.0, true)
	_arrows.draw_colored_polygon(PackedVector2Array([at + d * 18.0, at + d.rotated(2.4) * 14.0, at + d.rotated(-2.4) * 14.0]), col)
	if label != "":
		var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_arrows.draw_string_outline(_font, at + Vector2(-w / 2.0, 52), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.7))
		_arrows.draw_string(_font, at + Vector2(-w / 2.0, 52), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
