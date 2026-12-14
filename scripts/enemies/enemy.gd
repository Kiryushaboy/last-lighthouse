class_name Enemy
extends Area2D
## Общая основа всех врагов: здоровье, урон при касании, луч маяка, смерть.
## Конкретный враг наследует этот скрипт и переопределяет _move() и _draw_body().

signal killed(at: Vector2, xp_value: int)
## Враг просит создать рядом другого врага (ком водорослей распадается на пиявок). Создаёт main.gd.
signal spawn_request(enemy_type: String, at: Vector2)

@export var speed := 90.0
@export var max_hp := 2
@export var contact_damage := 1
@export var xp_value := 1
@export var shell_chance := 0.05  ## шанс уронить ракушку
@export var armor := 0  ## вычитается из каждого попадания, но урон не меньше 1
@export var color := Color(0.9, 0.35, 0.3)
@export var radius := 16.0
@export var texture: Texture2D  ## картинка врага; без неё рисуется круг
@export var texture_scale := 1.0

var target: Node2D
var beam: Beam
var hp := 0

var _flash := 0.0
var _dead := false
var _squash := 0.0  ## 0..1, сплющивание после попадания
var _age := 0.0  ## для появления из воды
var _knock := Vector2.ZERO  ## отбрасывание от попадания
var _body: Node2D  ## узел, на котором рисуется сама картинка (с неоновым материалом)

## Лист кадров (MobArt): ходьба и атака, моб поворачивается к герою. Пусто — старая картинка texture.
var art := {}
var facing := 0.0  ## куда смотрит моб (радианы); лист нарисован смотрящим вправо
var self_rotates := false  ## моб сам крутит _body (угорь, нарвал, ком...), поворот к герою не нужен
var melee_attack := true  ## сам замахивается, когда герой рядом; стрелки и тараны включают атаку сами
var turn_speed := 10.0
var _clock := randf() * 10.0
var _atk := -1.0  ## ход атаки 0..1, -1 — не атакует
var _atk_cd := randf()
const ATTACK_TIME := 0.6
const MELEE_REACH := 70.0  ## на каком расстоянии до героя (сверх радиуса) моб замахивается

## SVG-спрайты импортируются втрое крупнее (svg/scale=3), чтобы на больших экранах не было пикселей.
const SVG_SCALE := 3.0
const GLOW := preload("res://art/fx/glow.tres")
const NEON := preload("res://shaders/neon_outline.gdshader")
const HIT_FLASH := preload("res://shaders/hit_flash.gdshader")
static var _flash_mat: ShaderMaterial
static var _materials := {}


func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	_body = Node2D.new()
	art = MobArt.get_art(art_id())
	if art:
		_body.draw.connect(_draw_sheet)
	else:
		_body.material = neon_material(color, 3.0 if radius > 60.0 else 6.0)
		_body.draw.connect(_draw_texture if texture else func(): pass)
	add_child(_body)
	Fx.ring.call_deferred(global_position, Color(0.7, 0.9, 1.0, 0.7), radius * 2.2, 0.5, 4.0)  # всплеск


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	_age += delta
	_move(delta, speed * (Beam.SLOW_FACTOR if in_beam() else 1.0))
	global_position += _knock * delta
	# Камни, маяк, домик: враг их обходит, а не проходит насквозь.
	global_position = Arena.push_out(global_position, radius, target.global_position, speed * delta)
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	_squash = maxf(_squash - delta * 6.0, 0.0)
	if art:
		_animate(delta)

	for body in get_overlapping_bodies():
		if body is Player:
			(body as Player).take_damage(contact_damage)

	if _flash > 0.0:
		_flash -= delta
	_update_body()
	queue_redraw()


## Id листа кадров: имя файла сцены (crab.tscn → crab). Босс подставляет свой вид.
func art_id() -> String:
	return scene_file_path.get_file().get_basename()


## Начать атаку (кадры замаха и удара). Стрелки зовут в момент выстрела.
func play_attack() -> void:
	_atk = 0.0


## Ход атаки для кадра: 0..1 или -1. Нарвал и конёк считают его по своим фазам.
func attack_progress() -> float:
	return _atk


func _animate(delta: float) -> void:
	_clock += delta
	if _atk >= 0.0:
		_atk += delta / ATTACK_TIME
		if _atk >= 1.0:
			_atk = -1.0
	var to_target := target.global_position - global_position
	if melee_attack:
		_atk_cd -= delta
		if _atk < 0.0 and _atk_cd <= 0.0 and to_target.length() < radius + MELEE_REACH:
			play_attack()
			_atk_cd = 1.2 + randf() * 0.4
	if not self_rotates:
		facing = lerp_angle(facing, to_target.angle(), minf(1.0, turn_speed * delta))
		_body.rotation = facing


## По умолчанию идёт прямо на игрока.
func _move(delta: float, current_speed: float) -> void:
	global_position += global_position.direction_to(target.global_position) * current_speed * delta


## Враг виден на экране (с отступом от края). Стрелки и тараны нападают только так:
## при крупной камере нечестно получать удар от того, кого не видно.
func on_screen(margin := 15.0) -> bool:
	return GameCamera.sees(global_position, margin)


func in_beam() -> bool:
	return is_instance_valid(beam) and beam.contains(global_position)


func hit(amount: int) -> void:
	if _dead:
		return
	var dmg := maxi(amount - armor, 1)
	if in_beam():
		dmg *= Beam.DAMAGE_FACTOR
	hp -= dmg
	Sound.play("hit", -10.0)
	_flash = 0.08
	_squash = 1.0
	if is_instance_valid(target):
		_knock = target.global_position.direction_to(global_position) * 160.0 / sqrt(maxf(radius / 16.0, 1.0))
	Fx.text(global_position, str(dmg), Color(1, 0.85, 0.3) if dmg > amount else Color.WHITE, dmg > amount)
	Fx.burst(global_position, color, 3, 180.0, 4.0)
	if hp <= 0:
		_dead = true
		Sound.play("death", -6.0)
		_on_death_fx()
		killed.emit(global_position, xp_value)
		queue_free()


## Эффект гибели: брызги цвета врага и расходящееся кольцо. Босс переопределяет.
func _on_death_fx() -> void:
	Fx.burst(global_position, color, 14, 320.0, 6.0)
	Fx.ring(global_position, color.lightened(0.3), radius * 3.0, 0.4, 6.0)
	Fx.shake(0.08)


## Материал с неоновым контуром цвета врага. Один на цвет — общий для всех таких врагов.
static func neon_material(c: Color, width := 3.0) -> ShaderMaterial:
	var key := "%s_%s" % [c.to_html(), width]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = NEON
		m.set_shader_parameter("glow_color", c.lightened(0.35))
		m.set_shader_parameter("width", width * SVG_SCALE)
		_materials[key] = m
	return _materials[key]


func _update_body() -> void:
	# Появление: вырастает из воды за 0.25 с с лёгким перехлёстом; при попадании сплющивается.
	var grow := clampf(_age / 0.25, 0.0, 1.0)
	var pop := 1.0 + sin(grow * PI) * 0.15
	var sq := 1.0 + _squash * 0.25
	_body.scale = Vector2(sq, 1.0 / sq) * grow * pop
	_body.queue_redraw()


func _draw() -> void:
	# Ореол цвета врага под ним — в неоновой ночи враги видны издалека.
	var g := radius * 2.6
	if art:
		# Мягкая тень под мобом и слабый ореол: сам лист уже светится.
		var sh := radius * 1.7
		draw_texture_rect(GLOW, Rect2(Vector2(-sh, -sh) + Vector2(-0.15, 0.3) * radius, Vector2(sh, sh) * 2.0), false, Color(0, 0, 0, 0.55))
		draw_texture_rect(GLOW, Rect2(-g, -g, g * 2.0, g * 2.0), false, Color(color, 0.18))
	else:
		draw_texture_rect(GLOW, Rect2(-g, -g, g * 2.0, g * 2.0), false, Color(color, 0.4))
	if not texture:
		_draw_body(Color.WHITE if _flash > 0.0 else color)
	if in_beam():
		var t := Time.get_ticks_msec() / 200.0
		draw_arc(Vector2.ZERO, radius + 5.0 + sin(t) * 1.5, 0.0, TAU, 28, Color(1, 0.9, 0.5, 0.7), 2.5)


func _draw_body(c: Color) -> void:
	draw_circle(Vector2.ZERO, radius, c)


## Кадр листа: ходьба по часам моба или атака по её ходу; при попадании вспыхивает белым.
func _draw_sheet() -> void:
	var p := attack_progress()
	var frame := MobArt.attack_frame(p) if p >= 0.0 else MobArt.walk_frame(_clock)
	_body.material = flash_material() if _flash > 0.0 else null
	MobArt.draw_frame(_body, art, frame)


## Материал вспышки при попадании: белит только сам рисунок, свечение вокруг не трогает.
static func flash_material() -> ShaderMaterial:
	if _flash_mat == null:
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = HIT_FLASH
	return _flash_mat


## Картинка рисуется на дочернем узле _body с неоновым контуром; при попадании вспыхивает белым.
func _draw_texture() -> void:
	var size := texture.get_size() / SVG_SCALE * 0.5 * texture_scale
	var mod := Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	_body.draw_texture_rect(texture, Rect2(-size / 2.0, size), false, mod)
