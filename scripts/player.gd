class_name Player
extends CharacterBody2D
## Смотритель маяка. Двигается по джойстику или клавиатуре
## и сам стреляет в ближайшего врага.

signal died
signal health_changed(hp: int, max_hp: int)

const GLOW := preload("res://art/fx/glow.tres")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")
var texture: Texture2D = preload("res://art/sprites/player.svg")  ## рисунок героя, задаёт Heroes.apply

# Характеристики. Амулеты и мастерская меняют их во время забега.
@export var speed := 260.0
@export var max_hp := 5
@export var damage := 0  ## прибавка к урону всего оружия (мастерская, Точило)
@export var projectiles := 0  ## лишние снаряды у всего оружия (Рог)
@export var rate_mult := 1.0  ## множитель пауз всего оружия (Песочные часы)
@export var pickup_radius := 90.0  ## с какого расстояния притягивается опыт
@export var crit_chance := 0.0  ## шанс двойного урона, из мастерской
var weapon := "harpoon"  ## оружие героя: harpoon | lightning | lantern | bats | wave — задаёт герой
## Взятое оружие, не больше Upgrades.WEAPON_SLOTS. Первое — оружие героя.
## {id, level, damage, interval, projectiles, pierce, range, cooldown, hero}
var weapons: Array[Dictionary] = []
var tint := Color.WHITE  ## окраска героя
var neon := Color(1.0, 0.75, 0.3)  ## цвет неонового контура
var twin := false  ## Близняшки: вторая сестра зеркально от маяка, см. TwinSister
var orbit := ""  ## кто кружит рядом с героем: gulls | nuts | flies
var sheet: Texture2D  ## лист кадров героя (стоит, идёт, атакует); пусто — один рисунок texture

## Лист кадров: 5 столбцов по SHEET_CELL пикселей; 0–7 стоит, 8–19 один цикл шага, 20–24 атака стоя.
## Печётся из tools/hero_art (node tools/hero_art/make.js).
const SHEET_CELL := 256.0
const SHEET_DRAW := 160.0
const ATK_TIME := 0.32
const TOP_FX := preload("res://art/heroes/top_fx.png")  ## мелочь по 64 px: ряд мышей, ряд рыбок, сердце

const POOL_RADIUS := 80.0  ## пятно жгучего света от фонаря Фонарщицы
const CHAIN_RANGE := 150.0  ## на сколько перескакивает молния Механика
const BAT_TEXTURE := preload("res://art/sprites/bat.svg")
const BATS := 1  ## спутников у буста «Спутники» на 1 уровне
const BATS_HERO := 3  ## мышей в стае Ведьмы (её главное оружие) без улучшений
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
var _invulnerable := 0.0  ## после удара пару мгновений неуязвим
var _shield_recharge := 0.0  ## 0 — щита нет; иначе секунд до восстановления
var _shield_timer := 0.0
var _shield_up := false
var _orbit := 0.0  ## угол стаи летучих мышей
var _bats: Array[Dictionary] = []  ## мыши: {pos, rest, target}
var _clock := 0.0
var _waves: Array[Dictionary] = []  ## идущие волны песни: {r, hit}
var _atk := 0.0  ## сколько ещё играть кадры атаки
var _cast := 0.0  ## вспышка магического круга Ведьмы
var _sister: TwinSister


func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	_body = Node2D.new()
	_body.material = Enemy.neon_material(neon, 5.0)
	_body.draw.connect(_draw_sprite)
	add_child(_body)
	tree_exiting.connect(func():
		if is_instance_valid(_sister):
			_sister.queue_free())


## Герой с листом кадров: свечение уже в рисунке, контурный шейдер не нужен.
func use_sheet(tex: Texture2D) -> void:
	sheet = tex
	if _body:
		_body.material = null if sheet else Enemy.neon_material(neon, 5.0)


func _physics_process(delta: float) -> void:
	# 1. Движение: джойстик важнее клавиатуры.
	var dir := joystick_vector
	if dir == Vector2.ZERO:
		dir = _keyboard_vector()
	velocity = dir.limit_length(1.0) * speed
	var was := position
	move_and_slide()  # берег, причал и препятствия — стены (Arena._build_walls)
	if not Arena.on_land(position):
		position = was
	position = position.clamp(arena_rect.position, arena_rect.end)

	# 2. Таймеры.
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_recoil = maxf(_recoil - delta * 8.0, 0.0)
	_atk = maxf(_atk - delta, 0.0)
	_cast = maxf(_cast - delta, 0.0)
	if twin and not is_instance_valid(_sister) and get_parent():
		_sister = TwinSister.new()
		_sister.player = self
		get_parent().add_child(_sister)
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

	# 3. Автострельба: каждое взятое оружие бьёт само.
	_clock += delta
	for w in weapons:
		match w.id:
			"bats":
				_update_bats(delta, w)
			"wave":
				_update_waves(delta, w)
			_:
				w.cooldown -= delta
				if w.cooldown <= 0.0:
					var target := _nearest_enemy(w.range)
					if target:
						match w.id:
							"lightning":
								_zap(target, w)
							"lantern":
								_throw_lantern(target, w)
							_:
								_shoot_at(target, w)
						w.cooldown = weapon_interval(w)

	queue_redraw()


# --- Оружие ------------------------------------------------------------

## Взять оружие id на 1 уровне. stats — числа героя для его собственного оружия.
func add_weapon(id: String, stats := {}) -> void:
	if has_weapon(id):
		return
	var base: Dictionary = Upgrades.WEAPONS.get(id, Upgrades.WEAPONS["harpoon"])
	weapons.append({"id": id, "level": 1,
		"damage": int(stats.get("damage", base.damage)),
		"interval": float(stats.get("interval", base.interval)),
		"projectiles": 1,
		"pierce": int(stats.get("pierce", 0)),
		"range": float(stats.get("range", base.range)),
		"cooldown": 0.0,
		"hero": bool(stats.get("hero", false))})


## Следующий уровень оружия id: step из Upgrades.WEAPON_STEPS.
func level_weapon(id: String, step: String) -> void:
	var w := weapon_slot(id)
	if w.is_empty():
		return
	w.level += 1
	match step:
		"damage":
			w.damage += 1
		"multi":
			w.projectiles += 1
		"rate":
			w.interval *= Upgrades.WEAPON_RATE
		"pierce":
			w.pierce += 1


func weapon_slot(id: String) -> Dictionary:
	for w in weapons:
		if w.id == id:
			return w
	return {}


func has_weapon(id: String) -> bool:
	return not weapon_slot(id).is_empty()


func weapon_damage(w: Dictionary) -> int:
	return int(w.get("damage", 1)) + damage


func weapon_interval(w: Dictionary) -> float:
	return float(w.get("interval", 0.45)) * rate_mult


func weapon_shots(w: Dictionary) -> int:
	return int(w.get("projectiles", 1)) + projectiles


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


func _nearest_enemy(reach: float) -> Node2D:
	var best: Node2D = null
	var best_dist := reach * reach
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		var d := global_position.distance_squared_to(enemy.global_position)
		# Бьёт только тех, кого видно (и тех, кто уже у самого края экрана).
		if d < best_dist and (enemy as Enemy).on_screen(-20.0):
			best_dist = d
			best = enemy
	return best


func _shoot_at(target: Node2D, w: Dictionary) -> void:
	_recoil = 1.0
	_atk = ATK_TIME
	_facing = global_position.direction_to(target.global_position).angle()
	_aim_hold = 0.5
	fire_from(_hand(Vector2(0, 17), w), target, Color(1.0, 0.35, 0.78) if twin else Color(0, 0, 0, 0), w,
			"" if w.get("hero", false) else Upgrades.skin(w.id))


## Точка на рисунке героя (ствол, перчатка, шест) в мире: у его собственного оружия,
## если у героя лист кадров (кроме Близняшек). Второе оружие бьёт из центра.
func _hand(at: Vector2, w: Dictionary) -> Vector2:
	return global_position + (at.rotated(_facing) if sheet and not twin and w.get("hero", false) else Vector2.ZERO)


## Залп гарпунов из точки from по цели: им стреляет и герой, и сестра-близнец.
func fire_from(from: Vector2, target: Node2D, flare: Color, w := {}, look := "") -> void:
	if w.is_empty():
		w = weapon_slot("harpoon")
	Sound.play("shoot", -10.0)
	var base_dir := from.direction_to(target.global_position)
	var spread := deg_to_rad(12.0)
	for i in weapon_shots(w):
		# Первый гарпун всегда точно в цель, остальные по очереди слева и справа от него.
		var side := 1.0 if i % 2 == 1 else -1.0
		var offset := side * ((i + 1) / 2) * spread
		var bullet := BULLET_SCENE.instantiate() as Bullet
		bullet.direction = base_dir.rotated(offset)
		bullet.damage = _hit_damage(w)
		bullet.pierce = int(w.get("pierce", 0))
		bullet.flare = flare
		bullet.look = look
		bullet_container.add_child(bullet)
		bullet.global_position = from + base_dir * 28.0  # из ствола ружья


## Радиус пятна света фонаря: уровни и Рог расширяют его.
func pool_radius(w := {}) -> float:
	if w.is_empty():
		w = weapon_slot("lantern")
	return POOL_RADIUS * (1.0 + 0.2 * (weapon_shots(w) - 1))


## Фонарщица бросает фонарь в цель: он падает и разливается пятном жгучего света (LanternShot).
func _throw_lantern(target: Node2D, w: Dictionary) -> void:
	Sound.play("shoot", -12.0)
	_recoil = 1.0
	_atk = ATK_TIME
	_facing = global_position.direction_to(target.global_position).angle()
	_aim_hold = 0.5
	var shot := LanternShot.new()
	shot.from = _hand(Vector2(36, -24), w)
	shot.to = target.global_position
	shot.radius = pool_radius(w)
	shot.damage = weapon_damage(w)
	shot.crit_chance = crit_chance
	shot.look = "" if w.get("hero", false) else Upgrades.skin("lantern")
	bullet_container.add_child(shot)


func _hit_damage(w: Dictionary) -> int:
	return weapon_damage(w) * (2 if randf() < crit_chance else 1)


## Молния Механика: бьёт цель мгновенно и перескакивает на ближайших врагов рядом.
func _zap(first: Node2D, w: Dictionary) -> void:
	Sound.play("shoot", -12.0)
	_facing = global_position.direction_to(first.global_position).angle()
	_aim_hold = 0.5
	_recoil = 1.0
	_atk = ATK_TIME
	var points := PackedVector2Array([_hand(Vector2(26, 17), w)])
	var hit := {}
	var current: Node2D = first
	var jumps := 2 + (weapon_shots(w) - 1)
	var last: Node2D = null
	for i in jumps + 1:
		if current == null:
			# Перескочить не на кого (одиночная цель, босс): разряд бьёт по ней ещё раз.
			if is_instance_valid(last) and not (last as Enemy)._dead and i > 0:
				points.append(last.global_position + Vector2(randf_range(-14, 14), randf_range(-14, 14)))
				(last as Enemy).hit(_hit_damage(w))
			break
		hit[current] = true
		points.append(current.global_position)
		(current as Enemy).hit(_hit_damage(w))
		last = current
		current = _nearest_from(current.global_position, CHAIN_RANGE, hit)
	if not w.get("hero", false) and Upgrades.skin("lightning") == "hex":
		# Порча Ведьмы: та же цепь, но лиловая, и на каждом задетом вспыхивает метка.
		Fx.bolt(points, Color(0.85, 0.45, 1.0))
		for i in range(1, points.size()):
			Fx.ring(points[i], Color(1.0, 0.35, 0.78), 22.0, 0.25, 3.0)
	else:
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
	var w := weapon_slot("bats")
	return (BATS_HERO if w.get("hero", false) else BATS) + weapon_shots(w) - 1


## Место мыши номер i в хороводе вокруг героя, когда ей некого кусать.
func _bat_home(i: int) -> Vector2:
	return global_position + Vector2.RIGHT.rotated(_orbit + TAU * i / bat_count()) * BAT_ORBIT


## Летучие мыши Ведьмы: кружат вокруг, а заметив врага рядом, бросаются на него, кусают и летят к следующему.
## Пауза оружия — сколько мышь отдыхает после укуса.
func _update_bats(delta: float, w: Dictionary) -> void:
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
				_atk = ATK_TIME
				_cast = 0.35
				_facing = global_position.direction_to((b.target as Node2D).global_position).angle()
				_aim_hold = 0.35
		var goal := _bat_home(i)
		var en := b.target as Enemy
		if en:
			# Цель убежала из охотничьего круга — мышь возвращается.
			if global_position.distance_to(en.global_position) > BAT_HUNT + 80.0:
				b.target = null
			else:
				goal = en.global_position
		b.pos = pos.move_toward(goal, BAT_SPEED * delta)
		if (b.pos as Vector2).distance_squared_to(pos) > 0.01:
			b["dir"] = pos.direction_to(b.pos)
		b["hunt"] = en != null and b.target != null
		if en and b.target and (b.pos as Vector2).distance_to(en.global_position) <= en.radius + 8.0:
			en.hit(_hit_damage(w))
			Sound.play("shoot", -18.0)
			if sheet:
				var mine := companion_kind() != "bats"
				Fx.ring(en.global_position, companion_color().lightened(0.25) if mine else Color(1.0, 0.55, 0.85), 30.0, 0.2, 3.0)
				Fx.burst(en.global_position, companion_color() if mine else Color(1.0, 0.45, 0.8), 5, 220.0, 3.0)
			b.rest = weapon_interval(w)
			b.target = null


func wave_radius() -> float:
	return WAVE_RADIUS * (1.0 + 0.2 * (weapon_shots(weapon_slot("wave")) - 1))


## Песня Сирены: кольцо расходится от героя, ранит и отбрасывает каждого врага один раз.
func _update_waves(delta: float, w: Dictionary) -> void:
	w.cooldown -= delta
	if w.cooldown <= 0.0 and _nearest_from(global_position, wave_radius() + 80.0, {}) != null:
		w.cooldown = weapon_interval(w)
		_waves.append({"r": 20.0, "hit": {}})
		Sound.play("shoot", -8.0)
		_recoil = 1.0
		_atk = ATK_TIME
	var top := wave_radius()
	for ring in _waves:
		ring.r += top / WAVE_TIME * delta
		for e in get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en == null or en._dead or ring.hit.has(en):
				continue
			var d := global_position.distance_to(en.global_position)
			if d <= ring.r + en.radius:
				ring.hit[en] = true
				en.hit(_hit_damage(w))
				if not en._dead and not en is Boss:
					en._knock = global_position.direction_to(en.global_position) * WAVE_PUSH
	_waves = _waves.filter(func(ring): return ring.r < top)


func _draw() -> void:
	for w in _waves:
		var k: float = 1.0 - w.r / wave_radius()
		draw_arc(Vector2.ZERO, w.r, 0.0, TAU, 72, Color(0.5, 1.0, 0.9, 0.75 * k + 0.1), 7.0, true)
		draw_arc(Vector2.ZERO, w.r * 0.86, 0.0, TAU, 72, Color(1.0, 0.4, 0.8, 0.5 * k) if sheet else Color(0.5, 1.0, 0.9, 0.35 * k), 4.0, true)
		if sheet:
			draw_arc(Vector2.ZERO, w.r * 0.68, 0.0, TAU, 72, Color(0.5, 1.0, 0.9, 0.28 * k), 2.5, true)
			for i in 12:
				var dir := Vector2.RIGHT.rotated(TAU * i / 12.0 + 0.3)
				draw_line(dir * (w.r + 6.0), dir * (w.r + 6.0 + 14.0 * k), Color(0.9, 1.0, 0.98, 0.8 * k), 2.5, true)
	if has_weapon("bats") and sheet and weapon == "bats":
		_draw_witch_fx()
	elif has_weapon("bats") and sheet and companion_kind() != "bats":
		_draw_companions()
	elif has_weapon("bats"):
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
	if sheet and weapon == "wave" and not has_weapon("bats"):
		for i in 3:
			var a := -_clock * (1.3 + i * 0.12) + TAU * i / 3.0
			_draw_fx(1, int(_clock * 8.0 + i) % 4, Vector2.RIGHT.rotated(a) * (64.0 + 8.0 * sin(_clock * 1.3 + i * 2.0)), a - PI / 2.0, 30.0)
	if twin:
		draw_heart(self, _clock, 0.0)
	if sheet and orbit != "" and not has_weapon("bats"):
		_draw_orbit()
	var moving := velocity.length() > 10.0
	var bob := absf(sin(_walk)) * 4.0 if moving else 0.0
	var sq := 1.0 + _recoil * 0.08
	_body.position = Vector2(0, -bob)
	_body.rotation = _facing + (sin(_walk) * 0.08 if moving else 0.0)
	if sheet:
		_body.position = Vector2.ZERO
		_body.rotation = _facing
	_body.scale = Vector2(sq, 1.0 / sq)
	_body.queue_redraw()


## Сам смотритель — на дочернем узле с золотым неоновым контуром. Мигает, пока неуязвим.
func _draw_sprite() -> void:
	var blink := _invulnerable > 0.0 and int(_invulnerable * 20.0) % 2 == 0
	if sheet:
		draw_sheet(_body, sheet, sheet_frame(_clock, _walk, velocity.length() > 10.0, _atk), 0.35 if blink else 1.0)
		return
	var size := texture.get_size() / Enemy.SVG_SCALE * 0.6
	_body.draw_texture_rect(texture, Rect2(-size / 2.0, size), false, Color(tint, 0.35 if blink else 1.0))


## Какой кадр листа показать: атака стоя, шаг по пройденному пути или дыхание.
static func sheet_frame(clock: float, walk: float, moving: bool, atk: float) -> int:
	if moving:
		return 8 + int(fposmod(walk, TAU) / TAU * 12.0) % 12
	if atk > 0.0:
		return 20 + clampi(int((1.0 - atk / ATK_TIME) * 5.0), 0, 4)
	return int(fposmod(clock, 3.0) / 3.0 * 8.0) % 8


static func draw_sheet(on: CanvasItem, tex: Texture2D, frame: int, alpha := 1.0) -> void:
	var src := Rect2((frame % 5) * SHEET_CELL, (frame / 5) * SHEET_CELL, SHEET_CELL, SHEET_CELL)
	on.draw_texture_rect_region(tex, Rect2(-SHEET_DRAW / 2.0, -SHEET_DRAW / 2.0, SHEET_DRAW, SHEET_DRAW), src, Color(1, 1, 1, alpha))


## Мелочь из TOP_FX (ряд row, кадр col), повёрнутая носом по углу angle.
func _draw_fx(row: int, col: int, at: Vector2, angle: float, size: float, mod := Color.WHITE) -> void:
	draw_set_transform(at, angle, Vector2.ONE)
	draw_texture_rect_region(TOP_FX, Rect2(-size / 2.0, -size / 2.0, size, size), Rect2(col * 64.0, row * 64.0, 64.0, 64.0), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Золотое сердце на двоих кружит у каждой сестры и бьётся.
static func draw_heart(on: CanvasItem, clock: float, phase: float) -> void:
	var a := clock * 0.9 + phase
	var beat := 1.0 + 0.18 * exp(-pow((fposmod(clock, 1.0) - 0.1) / 0.07, 2.0))
	var s := 26.0 * beat
	on.draw_set_transform(Vector2.RIGHT.rotated(a) * 44.0, 0.0, Vector2.ONE)
	on.draw_texture_rect_region(TOP_FX, Rect2(-s / 2.0, -s / 2.0, s, s), Rect2(0, 128, 64, 64))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Стая Ведьмы: магический круг в момент броска, мыши носом по полёту, за охотящейся — розовый след.
func _draw_witch_fx() -> void:
	if _cast > 0.0:
		var k := _cast / 0.35
		var r := 40.0 + 12.0 * (1.0 - k)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.73, 0.55, 1.0, 0.8 * k), 2.5, true)
		draw_arc(Vector2.ZERO, r * 0.74, 0.0, TAU, 40, Color(1.0, 0.35, 0.78, 0.6 * k), 1.5, true)
		for j in 2:
			var pts := PackedVector2Array()
			for i in 4:
				pts.append(Vector2.RIGHT.rotated(_clock * 1.6 + TAU * i / 3.0 + PI * j) * r)
			draw_polyline(pts, Color(0.73, 0.55, 1.0, 0.55 * k), 1.5, true)
	for i in _bats.size():
		var b: Dictionary = _bats[i]
		var at: Vector2 = b.pos - global_position
		var dir: Vector2 = b.get("dir", Vector2.RIGHT)
		var hunt: bool = b.get("hunt", false)
		if hunt:
			draw_line(at - dir * 46.0, at, Color(1.0, 0.35, 0.78, 0.35), 5.0, true)
			draw_line(at - dir * 22.0, at, Color(1.0, 0.8, 0.95, 0.7), 2.5, true)
		draw_texture_rect(GLOW, Rect2(at - Vector2(26, 26), Vector2(52, 52)), false, Color(1.0, 0.35, 0.78, 0.5 if hunt else 0.3))
		_draw_fx(0, int(_clock * (22.0 if hunt else 12.0) + i) % 4, at, dir.angle(), 44.0 if hunt else 34.0)


## Кто у героя спутники: чайки, гайки, светлячки, рыбки; у Ведьмы и у героев без своих — мыши.
## Пока буст «Спутники» не взят, они кружат для красоты; с бустом те же существа нападают.
func companion_kind() -> String:
	return kind_of(orbit, weapon)


static func kind_of(orbit_id: String, weapon_id: String) -> String:
	if orbit_id != "":
		return orbit_id
	return "fish" if weapon_id == "wave" else "bats"


func companion_color() -> Color:
	match companion_kind():
		"gulls": return Color(0.25, 0.94, 0.82)
		"nuts": return Color(0.44, 0.85, 1.0)
		"flies": return Color(0.71, 1.0, 0.35)
		"fish": return Color(0.3, 1.0, 0.85)
	return Color(1.0, 0.35, 0.78)


## Спутники с бустом: кружат на своих местах, а на охоте летят во врага со следом своего цвета.
func _draw_companions() -> void:
	var kind := companion_kind()
	var col := companion_color()
	for i in _bats.size():
		var b: Dictionary = _bats[i]
		var at: Vector2 = b.pos - global_position
		var dir: Vector2 = b.get("dir", Vector2.RIGHT)
		var hunt: bool = b.get("hunt", false)
		if hunt:
			draw_line(at - dir * 46.0, at, Color(col, 0.35), 5.0, true)
			draw_line(at - dir * 22.0, at, Color(col.lightened(0.6), 0.7), 2.5, true)
		draw_texture_rect(GLOW, Rect2(at - Vector2(26, 26), Vector2(52, 52)), false, Color(col, 0.5 if hunt else 0.28))
		var k := 1.45 if hunt else 1.25
		match kind:
			"gulls":
				var w := (11.0 + 4.0 * sin(_clock * (16.0 if hunt else 8.0) + i * 2.0)) * k
				draw_set_transform(at, dir.angle(), Vector2.ONE)
				draw_polyline(PackedVector2Array([Vector2(-2, -w), Vector2(2.5, -w * 0.45), Vector2(2.5, 0), Vector2(2.5, w * 0.45), Vector2(-2, w)]), col, 2.6, true)
				draw_line(Vector2(-6, 0) * k, Vector2(7, 0) * k, Color(1.0, 0.78, 0.29), 3.0, true)
			"nuts":
				var hex := PackedVector2Array()
				for j in 7:
					hex.append(Vector2.RIGHT.rotated(TAU * j / 6.0) * 7.0 * k)
				draw_set_transform(at, _clock * (9.0 if hunt else 2.4) * (1.0 if i % 2 == 1 else -1.0), Vector2.ONE)
				draw_colored_polygon(hex.slice(0, 6), Color(0.02, 0.07, 0.1))
				draw_polyline(hex, col, 2.4, true)
				draw_arc(Vector2.ZERO, 2.6 * k, 0.0, TAU, 12, Color(1.0, 0.6, 0.29), 1.8, true)
			"flies":
				var p := 0.5 + 0.5 * sin(_clock * 5.0 + i * 2.0)
				draw_texture_rect(GLOW, Rect2(at - Vector2(18, 18), Vector2(36, 36)), false, Color(col, 0.4 + 0.4 * p))
				draw_circle(at, 2.8 * k, Color(0.95, 1.0, 0.82))
			"fish":
				_draw_fx(1, int(_clock * (16.0 if hunt else 8.0) + i) % 4, at, dir.angle(), 40.0 if hunt else 32.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Спутники героя: чайки Смотрителя, гайки Механика, светлячки Фонарщицы кружат рядом.
func _draw_orbit() -> void:
	match orbit:
		"gulls":
			for i in 2:
				var a := -_clock * (1.1 + i * 0.15) + i * PI
				var at := Vector2.RIGHT.rotated(a) * (66.0 + 6.0 * sin(_clock * 1.2 + i * 2.0))
				var w := 11.0 + 4.0 * sin(_clock * 8.0 + i * 2.0)
				draw_set_transform(at, a - PI / 2.0, Vector2.ONE)
				draw_polyline(PackedVector2Array([Vector2(-2, -w), Vector2(2.5, -w * 0.45), Vector2(2.5, 0), Vector2(2.5, w * 0.45), Vector2(-2, w)]), Color(0.25, 0.94, 0.82), 2.4, true)
				draw_line(Vector2(-5, 0), Vector2(6, 0), Color(1.0, 0.78, 0.29), 2.6, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"nuts":
			for i in 2:
				var a := _clock * (1.2 + i * 0.2) + i * PI
				var at := Vector2.RIGHT.rotated(a) * (64.0 + 6.0 * sin(_clock * 1.4 + i * 2.0))
				var hex := PackedVector2Array()
				for k in 7:
					hex.append(Vector2.RIGHT.rotated(TAU * k / 6.0) * 7.0)
				draw_set_transform(at, _clock * 2.4 * (1.0 if i == 1 else -1.0), Vector2.ONE)
				draw_colored_polygon(hex.slice(0, 6), Color(0.02, 0.07, 0.1))
				draw_polyline(hex, Color(0.44, 0.85, 1.0), 2.2, true)
				draw_arc(Vector2.ZERO, 2.6, 0.0, TAU, 12, Color(1.0, 0.6, 0.29), 1.6, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"flies":
			for i in 3:
				var a := _clock * (1.5 + i * 0.2) + TAU * i / 3.0
				var at := Vector2.RIGHT.rotated(a) * (60.0 + 9.0 * sin(_clock * 2.1 + i * 2.0))
				var b := 0.5 + 0.5 * sin(_clock * 5.0 + i * 2.0)
				draw_texture_rect(GLOW, Rect2(at - Vector2(16, 16), Vector2(32, 32)), false, Color(0.71, 1.0, 0.35, 0.35 + 0.4 * b))
				draw_circle(at, 2.4, Color(0.95, 1.0, 0.82))
