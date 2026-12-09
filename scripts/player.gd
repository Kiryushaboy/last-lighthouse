class_name Player
extends CharacterBody2D
## Смотритель маяка. Двигается по джойстику или клавиатуре
## и сам стреляет в ближайшего врага.

signal died
signal health_changed(hp: int, max_hp: int)

const GLOW := preload("res://art/fx/glow.tres")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")
var texture: Texture2D = preload("res://art/sprites/player.svg")  ## рисунок героя, задаёт Heroes.apply

# Характеристики. Улучшения меняют их во время забега.
@export var speed := 260.0
@export var max_hp := 5
@export var fire_interval := 0.45 ## секунд между выстрелами
@export var damage := 1
@export var projectiles := 1  ## сколько снарядов за выстрел
@export var pierce := 0  ## сколько врагов снаряд пробивает насквозь
@export var pickup_radius := 90.0  ## с какого расстояния притягивается опыт
@export var shoot_range := 520.0
@export var crit_chance := 0.0  ## шанс двойного урона, из мастерской
var weapon := "harpoon"  ## harpoon | lightning | aura | bats | wave — задаёт герой
var tint := Color.WHITE  ## окраска героя
var neon := Color(1.0, 0.75, 0.3)  ## цвет неонового контура

const AURA_RADIUS := 120.0
const CHAIN_RANGE := 150.0  ## на сколько перескакивает молния Механика
const BAT_TEXTURE := preload("res://art/sprites/bat.svg")
const BATS := 4  ## мышей в стае Ведьмы без улучшений
const BAT_ORBIT := 70.0
const BAT_HUNT := 320.0  ## как далеко от героя мыши замечают врагов
const BAT_SPEED := 640.0
const WAVE_RADIUS := 240.0
const WAVE_TIME := 0.45
const WAVE_PUSH := 320.0

var hp := 0
var joystick_vector := Vector2.ZERO  ## задаёт Main из виртуального джойстика
var arena_rect := Rect2(-900, -900, 1800, 1800)
var bullet_container: Node  ## куда добавлять снаряды, задаёт Main

var _recoil := 0.0
var _body: Node2D
var _facing := 0.0  ## куда смотрит: на цель при выстреле, иначе по ходу движения
var _aim_hold := 0.0
var _walk := 0.0
var _fire_cooldown := 0.0
var _invulnerable := 0.0  ## после удара пару мгновений неуязвим
var _shield_recharge := 0.0  ## 0 — щита нет; иначе секунд до восстановления
var _shield_timer := 0.0
var _shield_up := false
var _orbit := 0.0  ## угол стаи летучих мышей
var _bats: Array[Dictionary] = []  ## мыши: {pos, rest, target}
var _clock := 0.0
var _waves: Array[Dictionary] = []  ## идущие волны песни: {r, hit}


func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	_body = Node2D.new()
	_body.material = Enemy.neon_material(neon, 5.0)
	_body.draw.connect(_draw_sprite)
	add_child(_body)


func _physics_process(delta: float) -> void:
	# 1. Движение: джойстик важнее клавиатуры.
	var dir := joystick_vector
	if dir == Vector2.ZERO:
		dir = _keyboard_vector()
	velocity = dir.limit_length(1.0) * speed
	move_and_slide()
	position = position.clamp(arena_rect.position, arena_rect.end)

	# 2. Таймеры.
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_recoil = maxf(_recoil - delta * 8.0, 0.0)
	if _shield_recharge > 0.0 and not _shield_up:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_shield_up = true
			Fx.ring(global_position, Color(0.4, 0.9, 1.0), 50.0, 0.3, 4.0)
	_walk += velocity.length() * delta * 0.05
	# Поворот: после выстрела полсекунды смотрит на цель, потом — куда идёт.
	_aim_hold -= delta
	if _aim_hold <= 0.0 and velocity.length() > 10.0:
		_facing = lerp_angle(_facing, velocity.angle(), minf(1.0, delta * 10.0))
	_fire_cooldown -= delta

	# 3. Автострельба: у каждого героя своё оружие.
	_clock += delta
	if weapon == "bats":
		_update_bats(delta)
	elif weapon == "wave":
		_update_waves(delta)
	elif _fire_cooldown <= 0.0:
		match weapon:
			"aura":
				_burn_around()
				_fire_cooldown = fire_interval
			_:
				var target := _nearest_enemy()
				if target:
					if weapon == "lightning":
						_zap(target)
					else:
						_shoot_at(target)
					_fire_cooldown = fire_interval

	queue_redraw()


## Щит из улучшения: гасит один удар, потом восстанавливается за recharge секунд.
func set_shield(recharge: float) -> void:
	var first := _shield_recharge == 0.0
	_shield_recharge = recharge
	if first:
		_shield_up = true


func take_damage(amount: int) -> void:
	if _invulnerable > 0.0 or hp <= 0:
		return
	if _shield_up:
		_shield_up = false
		_shield_timer = _shield_recharge
		_invulnerable = 0.5
		Sound.play("slam", -8.0)
		Fx.ring(global_position, Color(0.4, 0.9, 1.0), 90.0, 0.35, 8.0)
		Fx.burst(global_position, Color(0.4, 0.9, 1.0), 16, 300.0, 5.0)
		Fx.shake(0.15)
		return
	hp -= amount
	_invulnerable = 0.7
	Sound.play("hurt")
	Fx.flash(Color(1, 0.1, 0.15, 0.45), 0.45)
	Fx.shake(0.4)
	Fx.hitstop(0.07)
	Fx.burst(global_position, Color(1, 0.35, 0.3), 12, 260.0, 5.0)
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		died.emit()


func heal(amount: int) -> void:
	hp = mini(hp + amount, max_hp)
	health_changed.emit(hp, max_hp)


func _keyboard_vector() -> Vector2:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	return v.limit_length(1.0)


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_dist := shoot_range * shoot_range
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		var d := global_position.distance_squared_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _shoot_at(target: Node2D) -> void:
	Sound.play("shoot", -10.0)
	_recoil = 1.0
	var base_dir := global_position.direction_to(target.global_position)
	_facing = base_dir.angle()
	_aim_hold = 0.5
	var spread := deg_to_rad(12.0)
	for i in projectiles:
		# Первый гарпун всегда точно в цель, остальные по очереди слева и справа от него.
		var side := 1.0 if i % 2 == 1 else -1.0
		var offset := side * ((i + 1) / 2) * spread
		var bullet := BULLET_SCENE.instantiate() as Bullet
		bullet.direction = base_dir.rotated(offset)
		bullet.damage = damage * (2 if randf() < crit_chance else 1)
		bullet.pierce = pierce
		bullet_container.add_child(bullet)
		bullet.global_position = global_position + base_dir * 28.0  # из ствола ружья


## Радиус огненного круга Фонарщицы: «Большой фонарь» (multishot) расширяет его.
func aura_radius() -> float:
	return AURA_RADIUS * (1.0 + 0.2 * (projectiles - 1))


func _hit_damage() -> int:
	return damage * (2 if randf() < crit_chance else 1)


## Молния Механика: бьёт цель мгновенно и перескакивает на ближайших врагов рядом.
func _zap(first: Node2D) -> void:
	Sound.play("shoot", -12.0)
	_facing = global_position.direction_to(first.global_position).angle()
	_aim_hold = 0.5
	var points := PackedVector2Array([global_position])
	var hit := {}
	var current: Node2D = first
	var jumps := 2 + (projectiles - 1)
	var last: Node2D = null
	for i in jumps + 1:
		if current == null:
			# Перескочить не на кого (одиночная цель, босс): разряд бьёт по ней ещё раз.
			if is_instance_valid(last) and not (last as Enemy)._dead and i > 0:
				points.append(last.global_position + Vector2(randf_range(-14, 14), randf_range(-14, 14)))
				(last as Enemy).hit(_hit_damage())
			break
		hit[current] = true
		points.append(current.global_position)
		(current as Enemy).hit(_hit_damage())
		last = current
		current = _nearest_from(current.global_position, CHAIN_RANGE, hit)
	Fx.bolt(points, Color(0.6, 0.85, 1.0))


func _nearest_from(from: Vector2, max_dist: float, skip: Dictionary) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if skip.has(e) or not is_instance_valid(e) or (e as Enemy)._dead:
			continue
		var d := from.distance_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func bat_count() -> int:
	return BATS + projectiles - 1


## Место мыши номер i в хороводе вокруг героя, когда ей некого кусать.
func _bat_home(i: int) -> Vector2:
	return global_position + Vector2.RIGHT.rotated(_orbit + TAU * i / bat_count()) * BAT_ORBIT


## Летучие мыши Ведьмы: кружат вокруг, а заметив врага рядом, бросаются на него, кусают и летят к следующему.
## fire_interval — сколько мышь отдыхает после укуса.
func _update_bats(delta: float) -> void:
	_orbit += delta * 2.2
	while _bats.size() < bat_count():
		_bats.append({"pos": global_position, "rest": 0.0, "target": null})
	var taken := {}
	for b in _bats:
		if is_instance_valid(b.target) and not (b.target as Enemy)._dead:
			taken[b.target] = true
		else:
			b.target = null
	for i in _bats.size():
		var b: Dictionary = _bats[i]
		b.rest = maxf(b.rest - delta, 0.0)
		var pos: Vector2 = b.pos
		if b.target == null and b.rest <= 0.0:
			b.target = _nearest_from(global_position, BAT_HUNT, taken)
			if b.target:
				taken[b.target] = true
		var goal := _bat_home(i)
		var en := b.target as Enemy
		if en:
			# Цель убежала из охотничьего круга — мышь возвращается.
			if global_position.distance_to(en.global_position) > BAT_HUNT + 80.0:
				b.target = null
			else:
				goal = en.global_position
		b.pos = pos.move_toward(goal, BAT_SPEED * delta)
		if en and b.target and (b.pos as Vector2).distance_to(en.global_position) <= en.radius + 8.0:
			en.hit(_hit_damage())
			Sound.play("shoot", -18.0)
			b.rest = fire_interval
			b.target = null


func wave_radius() -> float:
	return WAVE_RADIUS * (1.0 + 0.2 * (projectiles - 1))


## Песня Сирены: кольцо расходится от героя, ранит и отбрасывает каждого врага один раз.
func _update_waves(delta: float) -> void:
	if _fire_cooldown <= 0.0 and _nearest_from(global_position, wave_radius() + 80.0, {}) != null:
		_fire_cooldown = fire_interval
		_waves.append({"r": 20.0, "hit": {}})
		Sound.play("shoot", -8.0)
		_recoil = 1.0
	var top := wave_radius()
	for w in _waves:
		w.r += top / WAVE_TIME * delta
		for e in get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en == null or en._dead or w.hit.has(en):
				continue
			var d := global_position.distance_to(en.global_position)
			if d <= w.r + en.radius:
				w.hit[en] = true
				en.hit(_hit_damage())
				if not en._dead and not en is Boss:
					en._knock = global_position.direction_to(en.global_position) * WAVE_PUSH
	_waves = _waves.filter(func(w): return w.r < top)


## Огненный круг Фонарщицы: жжёт всех врагов рядом.
func _burn_around() -> void:
	var r := aura_radius()
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en and not en._dead and global_position.distance_to(en.global_position) <= r + en.radius:
			en.hit(_hit_damage())
			any = true
	if any:
		Sound.play("shoot", -16.0)
	Fx.ring(global_position, Color(1.0, 0.5, 0.2, 0.6), r, 0.3, 5.0)


func _draw() -> void:
	if weapon == "aura":
		var t := Time.get_ticks_msec() / 1000.0
		var r := aura_radius()
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.45, 0.15, 0.08 + 0.03 * sin(t * 6.0)))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(1.0, 0.55, 0.2, 0.45), 3.0)
	for w in _waves:
		var k: float = 1.0 - w.r / wave_radius()
		draw_arc(Vector2.ZERO, w.r, 0.0, TAU, 72, Color(0.5, 1.0, 0.9, 0.75 * k + 0.1), 7.0, true)
		draw_arc(Vector2.ZERO, w.r * 0.86, 0.0, TAU, 72, Color(0.5, 1.0, 0.9, 0.35 * k), 4.0, true)
	if weapon == "bats":
		for i in _bats.size():
			var at: Vector2 = _bats[i].pos - global_position
			var flap := 0.75 + 0.25 * sin(_clock * 24.0 + i)
			var sz := Vector2(46.0, 34.0 * flap)
			draw_texture_rect(GLOW, Rect2(at - Vector2(30, 30), Vector2(60, 60)), false, Color(0.7, 0.4, 1.0, 0.45))
			draw_set_transform(at, 0.0, Vector2.ONE)
			draw_texture_rect(BAT_TEXTURE, Rect2(-sz / 2.0, sz), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Фонарь смотрителя: тёплый круг света под ногами.
	draw_texture_rect(GLOW, Rect2(-120, -120, 240, 240), false, Color(1.0, 0.8, 0.45, 0.28))
	draw_arc(Vector2.ZERO, pickup_radius, 0.0, TAU, 48, Color(0.5, 1, 0.8, 0.06), 2.0)
	if _shield_up:
		var t := Time.get_ticks_msec() / 1000.0
		draw_circle(Vector2.ZERO, 40.0, Color(0.4, 0.9, 1.0, 0.1))
		draw_arc(Vector2.ZERO, 40.0 + sin(t * 4.0) * 1.5, 0.0, TAU, 40, Color(0.5, 0.95, 1.0, 0.8), 3.0)
	elif _shield_recharge > 0.0:
		# Щит заряжается: тонкая неяркая дуга прогресса, чтобы не отвлекать от боя.
		var k := 1.0 - _shield_timer / _shield_recharge
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 48, Color(0.5, 0.95, 1.0, 0.07), 2.0, true)
		draw_arc(Vector2.ZERO, 44.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, Color(0.5, 0.95, 1.0, 0.22 + 0.18 * k), 3.0, true)
	var moving := velocity.length() > 10.0
	var bob := absf(sin(_walk)) * 4.0 if moving else 0.0
	var sq := 1.0 + _recoil * 0.08
	_body.position = Vector2(0, -bob)
	_body.rotation = _facing + (sin(_walk) * 0.08 if moving else 0.0)
	_body.scale = Vector2(sq, 1.0 / sq)
	_body.queue_redraw()


## Сам смотритель — на дочернем узле с золотым неоновым контуром. Мигает, пока неуязвим.
func _draw_sprite() -> void:
	var blink := _invulnerable > 0.0 and int(_invulnerable * 20.0) % 2 == 0
	var size := texture.get_size() / Enemy.SVG_SCALE * 0.6
	_body.draw_texture_rect(texture, Rect2(-size / 2.0, size), false, Color(tint, 0.35 if blink else 1.0))
