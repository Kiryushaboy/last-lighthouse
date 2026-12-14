extends Node2D
## Главная сцена: таймер ночи, появление врагов, опыт, уровни, конец забега.

## Сцены врагов по имени; какие и когда приходят — решает ночь кампании (scripts/nights.gd).
const ENEMY_SCENES := {
	"crab": preload("res://scenes/enemies/crab.tscn"),
	"jellyfish": preload("res://scenes/enemies/jellyfish.tscn"),
	"squid": preload("res://scenes/enemies/squid.tscn"),
	"shell": preload("res://scenes/enemies/shell.tscn"),
	"puffer": preload("res://scenes/enemies/puffer.tscn"),
	"eel": preload("res://scenes/enemies/eel.tscn"),
	"narwhal": preload("res://scenes/enemies/narwhal.tscn"),
	"angler": preload("res://scenes/enemies/angler.tscn"),
	"seahorse": preload("res://scenes/enemies/seahorse.tscn"),
	"ghost": preload("res://scenes/enemies/ghost.tscn"),
	"ember": preload("res://scenes/enemies/ember.tscn"),
	"weed": preload("res://scenes/enemies/weed.tscn"),
	"leech": preload("res://scenes/enemies/leech.tscn"),
	"wisp": preload("res://scenes/enemies/wisp.tscn"),
}
const GEM_SCENE := preload("res://scenes/xp_gem.tscn")
## Во сколько раз реже враги роняют ракушки, чем записано в их сценах (с 0.29.0 — скупее).
const SHELL_DROP := 0.6
## Ракушки за победу над боссом.
const BOSS_SHELLS := 20
const BOSS_SCENE := preload("res://scenes/enemies/boss.tscn")
const MENU_SCENE := "res://scenes/menu.tscn"
const FOG_SHADER := preload("res://shaders/fog.gdshader")
var ARENA := Arena.RECT  ## границы мира; в вылазке — большой остров (задаётся в _ready)
const MAX_ENEMIES := 150
const SPAWN_MARGIN := 70.0  ## враги появляются чуть дальше края экрана
## С 0.47 бой крупнее (камера x2), а ходить можно только по острову: врагов на 20% меньше,
## чтобы ночи остались такими же по трудности (проверено ботом tests/balance_test.gd).
## Задания «победить N» и задания дня на убийства уменьшены так же.
const SPAWN_K := 0.8
## Как ночь нарастает к рассвету (ramp от 0 до 1): врагов за раз ×(1 + RAMP_COUNT),
## здоровье ×(1 + RAMP_HP), скорость ×(1 + RAMP_SPEED). Бесконечная ночь растёт по-своему.
const RAMP_COUNT := 1.5
const RAMP_HP := 0.4
const RAMP_SPEED := 0.25
const MAX_ENEMY_SPEED := 240.0
## Сколько врагов этого вида может быть на арене одновременно (у кого не указано — без ограничений).
const LIMITS := {"squid": 4, "puffer": 3}

@onready var player: Player = $World/Player
@onready var camera: Camera2D = $World/Player/Camera2D
@onready var enemies: Node2D = $World/Enemies
@onready var gems: Node2D = $World/Gems
@onready var beam: Beam = $World/Beam
@onready var enemy_projectiles: Node2D = $World/EnemyProjectiles
@onready var spawn_timer: Timer = $SpawnTimer
@onready var hud: Hud = $HUD
@onready var joystick: TouchJoystick = $Controls/Joystick
@onready var upgrade_menu: UpgradeMenu = $UpgradeMenu
@onready var end_screen: EndScreen = $EndScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var workshop: Workshop = $Workshop

var night_index := 0
var night: Dictionary
var run_time := 180.0  ## сколько длится ночь
var boss_at := -1.0  ## когда приходит спрут; -1 — в эту ночь его нет
var time_left := 180.0
var _regen_t := 0.0
var _bosses_met := 0
var _bosses_beaten := 0  ## для задания дня «Победить босса»
var elapsed := 0.0  ## сколько секунд идёт ночь
var endless := false
var _level := ""  ## имя ночи для статистики: "Chapter01:Night03", "Tutorial", "Endless"
var _next_event := Nights.EVENT_EVERY
var _event_end := -1.0
var _event := ""
var _fog_layer: CanvasLayer
var _fog_on := false
var _base_turn := 25.0
var kills := 0
var beam_kills := 0
var kills_by_type := {}  ## тип врага -> сколько побеждено (для заданий «Победить 20 медуз»)
var boss_came_at := -1.0  ## на какой секунде пришёл босс
var boss_beaten_in := -1.0  ## за сколько секунд побеждён босс; -1 — ещё не побеждён
var _boss_down := false  ## босс повержен, идёт праздник перед рассветом
var hits_taken := 0
var stars_got := 0
var level := 1
var xp := 0
var xp_to_next := xp_needed(1)
var upgrades_taken := {}  ## id улучшения -> сколько раз взято

var _pending_levels := 0
var _over := false
var won := false
var shells_this_run := 0
var boss: Boss
var _last_hp := 0
var _spawn_mult := 1.0
var _hp_mult := 1.0
var tutorial := false
var _pace := 1.0  ## во сколько раз быстрее нарастает темп
var _tut: Tutorial  ## обучение первой ночи
const REVIVE_PUSH := 700.0  ## толчок врагам при «втором шансе»: отлетают примерно на 270
var _revive_offered := false  ## «Второй шанс» предлагается один раз за ночь
var _reviving := false  ## открыто окно «Второй шанс»
var sortie: SortieRun  ## ход вылазки; в обычных ночах его нет


func _ready() -> void:
	Fx.reset()
	night_index = SaveData.current_night
	UiTheme.apply(Nights.CHAPTERS.find(Nights.chapter_of(night_index)))
	Sound.play_music(Nights.music_of(night_index))
	night = Nights.get_night(night_index)
	run_time = night.time
	time_left = run_time
	boss_at = night.get("boss_at", -1.0)
	endless = night.get("endless", false)
	tutorial = night.get("tutorial", false)
	_pace = night.get("pace", 1.0)
	Upgrades.banned = []
	if night.get("sortie", false):
		# Вылазка: большой остров, маяк острова погашен (луча нет), ход ведёт SortieRun.
		ARENA = Arena.bounds()
		Upgrades.banned = ["beam"]
		beam.visible = false
		beam.width_mult = 0.0
		beam.set_process(false)
		xp_to_next = int(xp_needed(1) * SortieRun.XP_COST)
	if tutorial:
		xp_to_next = _xp_for(1)
	if endless:
		boss_at = Nights.BOSS_EVERY - 60.0
	_base_turn = beam.turn_speed_deg
	_set_modifier(night.get("modifier", ""), true)
	player.arena_rect = ARENA
	player.global_position = Arena.start()
	camera.reset_smoothing.call_deferred()
	player.bullet_container = $World/Bullets
	camera.limit_left = int(ARENA.position.x)
	camera.limit_top = int(ARENA.position.y)
	camera.limit_right = int(ARENA.end.x)
	camera.limit_bottom = int(ARENA.end.y)

	_apply_workshop()
	player.died.connect(_on_player_died)
	player.health_changed.connect(hud.set_health)
	player.health_changed.connect(_count_hits)
	spawn_timer.timeout.connect(_on_spawn_timer)
	upgrade_menu.chosen.connect(_on_upgrade_chosen)
	end_screen.restart_pressed.connect(_restart)
	end_screen.workshop_pressed.connect(func(): end_screen.hide(); workshop.open())
	workshop.closed.connect(end_screen.show)
	workshop.set_home_text(tr("Назад"))
	hud.pause_pressed.connect(_open_pause)
	pause_menu.open_requested.connect(_open_pause)
	pause_menu.resume_pressed.connect(_close_pause)
	pause_menu.restart_pressed.connect(_restart)
	pause_menu.menu_pressed.connect(_to_menu)
	end_screen.menu_pressed.connect(_to_map)
	end_screen.next_pressed.connect(_next_night)

	hud.set_health(player.hp, player.max_hp)
	hud.set_xp(xp, xp_to_next, level)
	hud.set_time(time_left)
	_last_hp = player.hp
	if night.get("sortie", false):
		sortie = SortieRun.new()
		sortie.main = self
		add_child(sortie)
		hud.show_night_banner(tr("Вылазка · %s") % tr(sortie.info().title), tr("Маяк острова погашен. Тьма сгущается с каждой минутой"),
				tr("победите %d врагов, и выйдет вожак") % int(sortie.info().kills))
	elif endless:
		hud.show_night_banner(tr("Бесконечная ночь"), tr("Каждые 2 минуты событие, каждые 5 — спрут"),
				tr("продержитесь как можно дольше"))
	elif tutorial:
		# В обучении погибнуть трудно: запас сердец побольше.
		player.max_hp += 4
		player.heal(4)
		_tut = Tutorial.new()
		_tut.main = self
		add_child(_tut)
		_tut.begin()
		spawn_timer.paused = true
	else:
		var sub: String = Nights.MODIFIER_TEXT.get(night.get("modifier", ""), "")
		if boss_at >= 0.0:
			# Ночь с боссом: сразу объясняем, чем она кончится.
			var b := int(boss_at)
			sub = (tr(sub) + "\n" if sub != "" else "") + tr("Через %d:%02d придёт босс. Победите его — и наступит рассвет") % [b / 60, b % 60]
		var hint := Nights.task_hint(night.task)
		hud.show_night_banner(tr("Ночь %d · %s") % [night_index + 1, tr(night.title)], sub,
				Nights.task_text(night.task) + ("\n" + hint if hint != "" else ""))
	_update_task()
	_level = Analytics.level_name(night_index)
	Analytics.level_start(_level)
	Analytics.design("Run:Hero:%s" % str(SaveData.hero).capitalize().replace(" ", ""))


func _process(delta: float) -> void:
	if _over:
		return
	player.joystick_vector = joystick.vector
	# Обучение: пока игрок учится ходить, ночь не начинается.
	if _tut and _tut.hold:
		return
	spawn_timer.paused = false
	elapsed += delta
	if sortie:
		sortie.tick(delta)
		return
	_update_regen(delta)
	time_left = maxf(run_time - elapsed, 0.0)
	# В бесконечной ночи таймер идёт вперёд: сколько продержались.
	if endless:
		hud.set_time(elapsed, true)
	elif boss_at >= 0.0:
		# Ночь с боссом: таймер считает до его прихода, потом вместо времени — «Босс».
		if boss == null and not _boss_down:
			hud.set_time(maxf(boss_at - elapsed, 0.0))
		else:
			hud.set_time_text(tr("Босс!") if not _boss_down else tr("Рассвет!"))
	else:
		hud.set_time(time_left)
	if endless:
		_update_events()
	elif night.task[0] == "boss_fast" and boss_came_at >= 0.0 and boss_beaten_in < 0.0:
		_update_task()  # обратный отсчёт задания «Победить босса за N секунд»
	if boss_at >= 0.0 and boss == null and not _boss_down and elapsed >= boss_at:
		_spawn_boss()
	# Без спрута рассвет наступает, когда кончилось время.
	if not endless and boss_at < 0.0 and time_left <= 0.0:
		_finish(true)
	# В ночь с боссом рассвет наступает, только когда босс побеждён.


func _notification(what: int) -> void:
	# Свернули приложение на телефоне: открываем паузу, чтобы не погибнуть без нас.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_open_pause()


## Вечные бонусы из мастерской действуют с первой секунды забега.
func _apply_workshop() -> void:
	# В вылазке играют герои релиза; Близнецов в ней нет, за них выходит Смотритель.
	var hero := Heroes.current()
	if night.get("sortie", false) and hero.id == "twins":
		hero = Heroes.get_hero("keeper")
	Heroes.apply(hero, player)
	upgrades_taken[player.weapon] = 1  # оружие героя сразу в первом слоте, 1 уровень
	player.max_hp += SaveData.level_of("hp")
	# Ступени за покупку героев (неважно каких): каждый купленный делает всех чуть сильнее.
	var bought := Heroes.bought_count()
	if bought >= 1:
		player.max_hp += 1
	if bought >= 2:
		upgrades_taken[player.weapon] = 2
		Upgrades.apply(player.weapon, player, 2)
	if bought >= 3:
		var gifts: Array = Upgrades.amulet_ids().filter(func(id): return not id in Upgrades.banned and not (id == "shield" and SaveData.level_of("bubble") > 0))
		if not gifts.is_empty():
			var gift: String = gifts.pick_random()
			upgrades_taken[gift] = 1
			Upgrades.apply(gift, player, 1)
	player.hp = player.max_hp
	player.crit_chance = 0.08 * SaveData.level_of("crit")
	player.speed *= 1.0 + 0.05 * SaveData.level_of("speed")
	player.damage += SaveData.level_of("power")
	player.pickup_radius *= 1.0 + 0.15 * SaveData.level_of("pull")
	if SaveData.level_of("bubble") > 0:
		upgrades_taken["shield"] = 1
		Upgrades.apply("shield", player, 1)
	for i in SaveData.level_of("start"):
		var choice := Upgrades.pick_choices(upgrades_taken, 1)
		if choice.is_empty():
			break
		upgrades_taken[choice[0].id] = upgrades_taken.get(choice[0].id, 0) + 1
		Upgrades.apply(choice[0].id, player, upgrades_taken[choice[0].id])


# --- Пауза -------------------------------------------------------------

func _open_pause() -> void:
	if _over or _reviving or upgrade_menu.visible or pause_menu.visible or (_tut and _tut.busy()) or (sortie and sortie.resting):
		return
	joystick.reset()
	get_tree().paused = true
	pause_menu.set_info(_pause_caption(), _pause_time(), _pause_goals())
	pause_menu.show_upgrades(upgrades_taken)
	pause_menu.show()


func _pause_caption() -> String:
	if sortie:
		return tr("Вылазка · %s") % tr(sortie.info().title)
	if endless:
		return tr("Бесконечная ночь")
	if tutorial:
		return tr("Обучение · %s") % tr(night.title)
	return tr("Ночь %d · %s") % [night_index + 1, tr(night.title)]


func _pause_time() -> String:
	if sortie:
		return tr("Тьма %d") % sortie.darkness()
	if endless:
		return ""
	if boss_at >= 0.0:
		var left := int(ceil(boss_at - elapsed))
		return tr("до босса %d:%02d") % [left / 60, left % 60] if left > 0 else ""
	var t := int(ceil(time_left))
	return tr("до рассвета %d:%02d") % [t / 60, t % 60]


## Три условия звёзд для паузы, как в строках под сердцами.
func _pause_goals() -> Array:
	if sortie:
		return [[sortie.task_line(), 0]]
	if endless or tutorial:
		return []
	var failed: bool = night.task[0] == "boss_fast" and boss_came_at >= 0.0 and not task_done() \
			and (boss_beaten_in >= 0.0 or elapsed - boss_came_at > night.task[1])
	var max_hits := Nights.MAX_HITS_FOR_STAR
	return [
		[tr("Победить босса") if boss_at >= 0.0 else tr("Дожить до рассвета"), 0],
		[tr("Потерять не больше %d сердец: %d/%d") % [max_hits, mini(hits_taken, max_hits + 1), max_hits],
				1 if hits_taken <= max_hits else -1],
		[_task_line(), 1 if task_done() else (-1 if failed else 0)],
	]


func _close_pause() -> void:
	pause_menu.hide()
	get_tree().paused = false


# --- Враги -------------------------------------------------------------

## Особое условие ночи (туман, шторм, рой, тёмные воды). on=false снимает его —
## так бесконечная ночь включает и выключает события.
func _set_modifier(mod: String, on: bool) -> void:
	match mod:
		"fog":
			_fog_on = on
			if _fog_layer == null:
				_fog_layer = CanvasLayer.new()
				_fog_layer.layer = 1
				var rect := ColorRect.new()
				rect.set_anchors_preset(Control.PRESET_FULL_RECT)
				rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var m := ShaderMaterial.new()
				m.shader = FOG_SHADER
				m.set_shader_parameter("fog_color", Nights.theme_of(night_index).fog)
				rect.material = m
				_fog_layer.add_child(rect)
				add_child(_fog_layer)
				move_child(_fog_layer, 0)  # под интерфейсом
				rect.modulate.a = 0.0
			var r := _fog_layer.get_child(0) as ColorRect
			create_tween().tween_property(r, "modulate:a", 1.0 if on else 0.0, 1.5)
		"storm":
			beam.turn_speed_deg = _base_turn * (2.0 if on else 1.0)
			var water := $World/Arena.get_child(0) as Polygon2D
			if water:
				(water.material as ShaderMaterial).set_shader_parameter("foam",
						Color(0.6, 0.95, 1.0) if on else Color(0.3, 0.9, 1.0))
		"swarm":
			_spawn_mult = 1.6 if on else 1.0
			_hp_mult = 0.5 if on else 1.0
		"dark":
			beam.width_mult = 0.5 if on else 1.0


## Бесконечная ночь: каждые 2 минуты на 45 секунд случайное событие.
func _update_events() -> void:
	if _event != "" and elapsed >= _event_end:
		_set_modifier(_event, false)
		_event = ""
	if elapsed >= _next_event:
		_next_event += Nights.EVENT_EVERY
		_event = ["fog", "storm", "swarm", "dark"].pick_random()
		_event_end = elapsed + Nights.EVENT_LENGTH
		_set_modifier(_event, true)
		Sound.play("warning", -6.0)
		if not is_instance_valid(boss):
			Sound.play_music(Nights.music_of(night_index))  # каждое событие — новая музыка
		hud.show_night_banner(tr("Событие!"), Nights.MODIFIER_TEXT[_event], tr("продержитесь %d секунд") % int(Nights.EVENT_LENGTH))


func _count_hits(hp: int, _max_hp: int) -> void:
	if hp < _last_hp:
		hits_taken += 1
		if _tut:
			_tut.on_hit()
		_update_task()
	_last_hp = hp


func _task_progress() -> int:
	match night.task[0]:
		"kills": return kills
		"beam_kills": return beam_kills
		"shells": return shells_this_run
		"level": return level
		"enemy": return kills_by_type.get(night.task[2], 0)
		"boss_fast": return 1 if boss_beaten_in >= 0.0 and boss_beaten_in <= night.task[1] else 0
	return 0


## Выполнено ли задание ночи (третья звезда).
func task_done() -> bool:
	return _task_progress() >= Nights.task_goal(night.task)


## Строка задания для панели: «Победить 20 медуз: 7/20», у босса на время — сколько секунд осталось.
func _task_line() -> String:
	var t: Array = night.task
	if t[0] == "boss_fast":
		var text := Nights.task_text(t)
		if boss_beaten_in >= 0.0:
			return text + (" ✓" if task_done() else tr(": не успели"))
		if boss_came_at >= 0.0:
			return text + tr(": осталось %d с") % maxi(0, int(ceil(t[1] - (elapsed - boss_came_at))))
		return text
	return "%s: %d/%d" % [Nights.task_text(t), mini(_task_progress(), t[1]), t[1]]


func _update_task() -> void:
	if sortie:
		hud.set_task_line(sortie.task_line())
		return
	if endless:
		var b := int(SaveData.best_time)
		hud.set_record(tr("Рекорд: %d:%02d · врагов %d") % [b / 60, b % 60, SaveData.best_kills], kills)
		return
	var failed: bool = night.task[0] == "boss_fast" and boss_came_at >= 0.0 and not task_done() \
			and (boss_beaten_in >= 0.0 or elapsed - boss_came_at > night.task[1])
	hud.set_star_tasks(hits_taken, Nights.MAX_HITS_FOR_STAR, _task_line(), 1 if task_done() else (-1 if failed else 0),
			tr("Победить босса") if boss_at >= 0.0 and not tutorial else tr("Дожить до рассвета"))


func _on_spawn_timer() -> void:
	if sortie:
		sortie.spawn_wave()
		return
	# Чем дольше идёт ночь, тем больше врагов за раз и тем чаще они приходят.
	# Когда пришёл босс, мелочи вдвое меньше, чтобы было видно его атаки.
	var r := ramp()
	var count := int((1.0 + (2.0 if endless else RAMP_COUNT) * r) * night.spawn * _spawn_mult * SPAWN_K)
	if is_instance_valid(boss):
		count = maxi(1, count / 2)
	for i in count:
		if enemies.get_child_count() >= MAX_ENEMIES:
			break
		_spawn_enemy(elapsed)
	spawn_timer.wait_time = maxf(0.6, 1.4 - 0.6 * r)


## Темп ночи: 0 в начале, 1 к рассвету — от длины ночи не зависит, 3 минуты или минута обучения.
## В бесконечной ночи растёт дальше: 1 — на пятой минуте, 2 — на десятой.
func ramp() -> float:
	if sortie:
		return sortie.ramp()
	if endless:
		return elapsed / 300.0
	return clampf(elapsed * _pace / maxf(run_time, 1.0), 0.0, 1.0)


## enemy_type и at задаёт подмога босса; обычные враги выбираются по ночи и выходят из-за края экрана.
## Враг попросил создать рядом другого (пиявки из кома водорослей).
func _on_spawn_request(enemy_type: String, at: Vector2) -> void:
	if ENEMY_SCENES.has(enemy_type) and enemies.get_child_count() < MAX_ENEMIES + 20:
		_spawn_enemy.call_deferred(elapsed, enemy_type, at.clamp(ARENA.position, ARENA.end))


func _spawn_enemy(elapsed: float, enemy_type := "", at := Vector2.INF) -> void:
	var scene: PackedScene = ENEMY_SCENES[enemy_type] if enemy_type != "" else _pick_enemy_type(elapsed)
	var enemy := scene.instantiate() as Enemy
	enemy.target = player
	enemy.beam = beam
	var r := ramp()
	var grow := 1.0
	if endless:
		# Бесконечная ночь: каждые две минуты враги крепче.
		enemy.max_hp += int(elapsed / 120.0) * maxi(1, enemy.max_hp / 2)
		enemy.speed *= 1.0 + minf(r, 1.0) * 0.5
	else:
		# К рассвету враги плавно крепчают и чуть ускоряются.
		grow = 1.0 + RAMP_HP * r
		enemy.speed *= 1.0 + RAMP_SPEED * r
	# И от ночи к ночи (night.hp растёт с номером ночи).
	enemy.max_hp = maxi(1, roundi(enemy.max_hp * grow * night.hp * _hp_mult))
	# Обычные враги не быстрее героя без бонусов: от них всегда можно убежать.
	enemy.speed = minf(enemy.speed * night.speed * (sortie.speed_mult() if sortie else 1.0), MAX_ENEMY_SPEED)
	if enemy is Squid:
		(enemy as Squid).projectile_container = enemy_projectiles
		# В тумане кальмары подплывают ближе, чтобы их и их чернила было видно.
		if _fog_on:
			(enemy as Squid).keep_distance = 150.0
	elif enemy is Puffer:
		(enemy as Puffer).projectile_container = enemy_projectiles
	enemy.killed.connect(_on_enemy_killed.bind(enemy.shell_chance, scene.resource_path.get_file().get_basename()))
	enemy.spawn_request.connect(_on_spawn_request)
	enemies.add_child(enemy)
	if at != Vector2.INF:
		enemy.global_position = at
		return
	enemy.global_position = spawn_point(Vector2.RIGHT.rotated(randf() * TAU))


## Откуда выходит враг в направлении dir от героя: из-за края экрана и обязательно из воды.
## Стоит герой посреди острова — враги выныривают у берега и бегут к нему по суше.
func spawn_point(dir: Vector2) -> Vector2:
	var half := (camera as GameCamera).world_view().size / 2.0
	var to_edge := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var pos := player.global_position + dir * (to_edge + SPAWN_MARGIN)
	var edge := pos
	for i in 60:
		if not Arena.on_land(pos, -30.0):
			break
		pos += dir * 20.0
	# Вылазка: остров большой. Если вода далеко за краем экрана, враг вылезает из земли у самого края.
	if sortie and pos.distance_to(edge) > SortieRun.LAND_SPAWN:
		pos = edge
	return pos.clamp(ARENA.position, ARENA.end)


func _spawn_boss() -> void:
	boss = BOSS_SCENE.instantiate() as Boss
	# В бесконечной ночи боссы идут по кругу, в кампании — босс главы.
	var kinds := Boss.KINDS.keys()
	boss.setup(kinds[_bosses_met % kinds.size()] if endless else Nights.chapter_of(night_index).boss)
	if sortie:
		sortie.tune_boss(boss)
	_bosses_met += 1
	boss.summon.connect(_on_boss_summon)
	boss.target = player
	boss.beam = beam
	boss.projectile_container = enemy_projectiles
	# Босс крепчает от главы к главе медленнее мелочи, чтобы бой не затягивался.
	boss.max_hp = int(boss.max_hp * pow(night.hp, 0.55))
	if endless:
		boss.max_hp = int(boss.max_hp * (1.0 + elapsed / 400.0))  # каждый следующий спрут крепче
	boss.killed.connect(_on_boss_killed)
	boss_came_at = elapsed
	boss.health_changed.connect(hud.set_boss_health)
	enemies.add_child(boss)
	boss.global_position = sortie.boss_spawn() if sortie else spawn_point(Vector2.UP)
	hud.show_boss(boss.hp, boss.max_hp, boss.title)
	if not endless and not sortie:
		hud.set_time_text(tr("Босс!"))
	Sound.play_music(Nights.chapter_of(night_index).boss_music)
	Sound.play("warning")
	_boss_intro()


## Подмога босса: несколько врагов выныривают рядом с ним.
func _on_boss_summon(enemy_type: String, count: int) -> void:
	if not is_instance_valid(boss) or not ENEMY_SCENES.has(enemy_type):
		return
	for i in count:
		if enemies.get_child_count() >= MAX_ENEMIES:
			break
		var at := boss.global_position + Vector2.RIGHT.rotated(TAU * i / count) * (boss.radius + 60.0)
		_spawn_enemy(elapsed, enemy_type, at.clamp(ARENA.position, ARENA.end))


## Появление босса: игра замирает, камера летит к спруту, надпись, затем камера возвращается.
func _boss_intro() -> void:
	joystick.reset()
	get_tree().paused = true
	Settings.vibrate(450, 1.0)
	Fx.flash(Color(0.5, 0.2, 0.8, 0.45), 0.6)
	hud.show_boss_banner(tr(boss.title) + "!", boss.subtitle)
	var to_boss := boss.global_position - player.global_position
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(camera, "offset", to_boss, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(camera, "zoom", Vector2.ONE * GameCamera.ZOOM * 1.25, 0.7).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(Fx.ring.bind(boss.global_position, boss.color.lightened(0.3), 220.0, 0.6, 10.0))
	tw.tween_callback(Sound.play.bind("slam"))
	tw.tween_interval(1.3)
	tw.tween_property(camera, "offset", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(camera, "zoom", Vector2.ONE * GameCamera.ZOOM, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(_end_boss_intro)


func _end_boss_intro() -> void:
	if not _over and not upgrade_menu.visible and not pause_menu.visible:
		get_tree().paused = false


func _on_boss_killed(_at: Vector2, _xp: int) -> void:
	_add_shells(BOSS_SHELLS)
	_bosses_beaten += 1
	if sortie:
		sortie.on_boss_killed()
		return
	if endless:
		# Спрут повержен, но ночь продолжается: следующий придёт через 5 минут, крепче.
		boss = null
		boss_at = elapsed + Nights.BOSS_EVERY
		hud.hide_boss()
		Sound.play_music(Nights.music_of(night_index))
		return
	_boss_victory()


## Босс повержен: ясный момент победы. Враги рассыпаются, баннер «Босс повержен!», через пару секунд — рассвет.
func _boss_victory() -> void:
	_boss_down = true
	boss_beaten_in = elapsed - boss_came_at
	_update_task()
	hud.hide_boss()
	spawn_timer.stop()
	for e in enemies.get_children():
		if e is Node2D and e != boss:
			Fx.burst((e as Node2D).global_position, Color(1.0, 0.9, 0.6), 8, 220.0, 4.0)
			e.queue_free()
	for pr in enemy_projectiles.get_children():
		pr.queue_free()
	Fx.flash(Color(1, 0.95, 0.75, 0.7), 0.8)
	Fx.shake(0.5)
	Sound.play("levelup")
	var s := int(boss_beaten_in)
	hud.show_boss_banner(tr("Босс повержен!"), tr("Рассвет! Маяк устоял · за %d:%02d") % [s / 60, s % 60])
	await get_tree().create_timer(2.2, true, false, true).timeout
	if not _over:
		_finish(true)


## «Второе дыхание» из мастерской: раз в N секунд лечит одно сердце.
func _update_regen(delta: float) -> void:
	var lvl := SaveData.level_of("regen")
	if lvl == 0 or player.hp >= player.max_hp:
		_regen_t = 0.0
		return
	_regen_t += delta
	if _regen_t >= float(SaveData.REGEN_EVERY[lvl]):
		_regen_t = 0.0
		player.heal(1)
		Fx.ring(player.global_position, Color(1.0, 0.4, 0.5))


func _add_shells(amount: int) -> void:
	shells_this_run += amount
	hud.set_shells(shells_this_run)
	_update_task()


## Случайный тип врага с учётом весов среди уже открывшихся к этой секунде.
func _pick_enemy_type(elapsed: float) -> PackedScene:
	# Записи ночи: [тип, с какой секунды, вес].
	var open: Array = night.enemies.filter(func(t): return elapsed >= t[1])
	# Стрелков (кальмаров, рыб-ежей) одновременно немного: иначе экран тонет в чернилах.
	var alive := {}
	for e in enemies.get_children():
		var n: String = e.scene_file_path.get_file().get_basename()
		alive[n] = alive.get(n, 0) + 1
	var capped: Array = open.filter(func(t): return alive.get(t[0], 0) < LIMITS.get(t[0], MAX_ENEMIES))
	if not capped.is_empty():
		open = capped
	var total := 0.0
	for t in open:
		total += t[2]
	var roll := randf() * total
	for t in open:
		roll -= t[2]
		if roll <= 0.0:
			return ENEMY_SCENES[t[0]]
	return ENEMY_SCENES[open[0][0]]


func _on_enemy_killed(at: Vector2, xp_value: int, shell_chance: float, enemy_type := "") -> void:
	kills += 1
	kills_by_type[enemy_type] = kills_by_type.get(enemy_type, 0) + 1
	if sortie:
		sortie.on_enemy_killed()
	if beam.contains(at):
		beam_kills += 1
	_update_task()
	# Враг погиб во время расчёта физики, поэтому предметы создаём чуть позже.
	_spawn_gem.call_deferred(at, xp_value)
	if randf() < shell_chance * SHELL_DROP:
		_spawn_gem.call_deferred(at + Vector2(14, 0), 1, true)


func _spawn_gem(at: Vector2, value: int, is_shell := false) -> void:
	var gem := GEM_SCENE.instantiate() as XpGem
	gem.value = value
	gem.is_shell = is_shell
	gem.player = player
	gem.collected.connect(_add_shells if is_shell else _add_xp)
	gems.add_child(gem)
	gem.global_position = at


# --- Опыт и улучшения --------------------------------------------------

## Сколько опыта нужно до следующего уровня. За 3-минутную ночь выходит 8–10 улучшений в начале
## кампании и до 15 к концу (врагов больше): сначала примерно раз в 15 секунд, к рассвету реже.
static func xp_needed(lvl: int) -> int:
	var k := lvl - 1
	return int(5.0 + 4.0 * k + 0.5 * k * k)


## В учебной ночи уровни набираются быстрее.
func _xp_for(lvl: int) -> int:
	if sortie:
		return int(xp_needed(lvl) * SortieRun.XP_COST)
	return maxi(3, int(xp_needed(lvl) * 0.55)) if tutorial else xp_needed(lvl)


## Можно ли сейчас остановить игру ради подсказки обучения.
func can_tutor() -> bool:
	return not _over and not upgrade_menu.visible and not pause_menu.visible and not get_tree().paused


func _add_xp(amount: int) -> void:
	if _over:
		return
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = _xp_for(level)
		_pending_levels += 1
	hud.set_xp(xp, xp_to_next, level)
	if _pending_levels > 0 and not upgrade_menu.visible:
		_offer_upgrade()


func _offer_upgrade() -> void:
	var choices := Upgrades.pick_choices(upgrades_taken, 3)
	if choices.is_empty():
		_pending_levels = 0
		return
	_pending_levels -= 1
	joystick.reset()
	get_tree().paused = true
	Sound.play("levelup")
	Settings.vibrate(60, 0.6)
	Fx.flash(Color(1, 0.85, 0.4, 0.5), 0.5)
	Fx.ring(player.global_position, Color(1, 0.85, 0.4), 260.0, 0.6, 10.0)
	Fx.burst(player.global_position, Color(1, 0.85, 0.4), 24, 380.0, 6.0)
	upgrade_menu.show_choices(choices, upgrades_taken, player)
	if _tut:
		_tut.on_upgrade_offered()


func _on_upgrade_chosen(id: String) -> void:
	upgrades_taken[id] = upgrades_taken.get(id, 0) + 1
	Upgrades.apply(id, player, upgrades_taken[id])
	hud.set_health(player.hp, player.max_hp)
	get_tree().paused = false
	if _tut:
		_tut.on_upgrade_chosen()
	if _pending_levels > 0:
		_offer_upgrade()


# --- Конец забега ------------------------------------------------------

func _on_player_died() -> void:
	if _over or _boss_down:
		return
	# Один раз за ночь можно вернуться в бой за рекламный ролик (в обучении — нет).
	if tutorial or _revive_offered:
		_finish(false)
		return
	_revive_offered = true
	_reviving = true
	joystick.reset()
	get_tree().paused = true
	var dlg := UiDialog.new()
	add_child(dlg)
	dlg.setup(tr("Второй шанс"), tr("Смотритель ещё может подняться! Вернитесь в бой с половиной сердец."), Color(1, 0.6, 0.6))
	dlg.add_choice(tr("▶  Воскреснуть за рекламу"), true, func() -> void:
		Ads.rewarded("revive", _on_revive_ad))
	dlg.add_choice(tr("Сдаться"), false, func() -> void:
		Analytics.design("Ads:Revive:Declined")
		_reviving = false
		_finish(false))
	dlg.open()


func _on_revive_ad(ok: bool) -> void:
	_reviving = false
	if not ok:
		_finish(false)
		return
	# Встаём с половиной сердец, ненадолго неуязвимы, а ближайших врагов отбрасывает вспышкой.
	player.hp = 0
	player.heal(maxi(1, player.max_hp / 2))
	player._invulnerable = 2.5
	_last_hp = player.hp
	for e: Node2D in enemies.get_children():
		# Только отбрасывает: никого не убивает, вожак стоит где стоял.
		if e is Enemy and not e is Boss and e.global_position.distance_to(player.global_position) < 420.0:
			e._knock = player.global_position.direction_to(e.global_position) * REVIVE_PUSH
	Fx.ring(player.global_position, Color(1.0, 0.9, 0.5), 420.0, 0.6, 14.0)
	Fx.flash(Color(1, 0.95, 0.7, 0.6), 0.6)
	Sound.play("levelup")
	get_tree().paused = false


func _finish(victory: bool) -> void:
	if _over:
		return
	_over = true
	won = victory
	joystick.reset()
	upgrade_menu.hide()
	if _tut:
		_tut.close()
	get_tree().paused = true
	# Звёзды: пережить ночь, потерять не больше 2 сердец, выполнить задание.
	var star_flags := [victory, victory and hits_taken <= Nights.MAX_HITS_FOR_STAR,
			victory and task_done()]
	var star_bonus := 0
	var records := [false, false]
	if sortie:
		star_flags = [false, false, false]
		if victory:
			SaveData.light_lantern()
	elif tutorial:
		# Обучение звёзд не даёт, зато дарит ракушки на первый бонус мастерской.
		SaveData.set_tutorial_done(true)
		star_bonus = 30 if victory else 10
	elif endless:
		star_flags = [false, false, false]
		records = SaveData.record_endless(elapsed, kills)
	else:
		stars_got = star_flags.count(true)
		var new_stars := SaveData.record_stars(night_index, stars_got)
		star_bonus = new_stars * Nights.star_reward(night_index)
	# Бонус за выживание: ракушка за каждые 20 секунд ночи (9 за 3 минуты), плюс награда за новые звёзды.
	shells_this_run += int(elapsed / 20.0) + star_bonus
	# «Удачливый ныряльщик»: +10% за уровень.
	shells_this_run = int(round(shells_this_run * (1.0 + 0.1 * SaveData.level_of("luck"))))
	SaveData.add_shells(shells_this_run)
	_report_end(victory)
	# Задания дня: обучение не считается.
	var daily_done := []
	if not tutorial:
		daily_done = Daily.report({"kills": kills, "beam_kills": beam_kills, "shells": shells_this_run,
				"levels": level - 1, "won": victory, "hits": hits_taken, "stars": star_flags.count(true),
				"task": star_flags[2], "bosses": _bosses_beaten})
	Fx.reset()
	# Последний босс повержен: перед экраном победы — аутро-ролик (один раз).
	if victory and Outro.should_play(night_index, tutorial, endless):
		var outro := Outro.new()
		add_child(outro)
		await outro.finished
	Sound.play("win" if victory else "lose")
	end_screen.show_result({
		"won": victory, "night": night_index, "title": night.title, "level": level, "tutorial": tutorial,
		"survived": elapsed, "shells": shells_this_run, "star_bonus": star_bonus,
		"stars": star_flags, "hits": hits_taken, "task": Nights.task_text(night.task),
		"task_line": _task_line(), "boss_night": boss_at >= 0.0,
		"has_next": tutorial or (not endless and night_index + 1 < Nights.count()),
		"endless": endless, "kills": kills, "records": records, "daily": daily_done,
		"sortie": sortie != null, "part": tr(sortie.info().title) if sortie else "",
		"darkness": sortie.darkness() if sortie else 0,
	})


## Статистика конца ночи: прошёл, погиб (и на какой секунде) или бросил.
func _report_end(victory: bool) -> void:
	if sortie:
		Analytics.design("Sortie:Darkness", sortie.darkness())
	if endless:
		Analytics.design("Endless:Survived", elapsed)
		Analytics.level_fail(_level, int(elapsed))
	elif victory:
		Analytics.level_complete(_level, stars_got)
	else:
		Analytics.design("Death:%s" % _level, elapsed)
		Analytics.level_fail(_level, int(elapsed))
	Analytics.design("Economy:NightShells", shells_this_run)


## Ушли из ночи через паузу, не доиграв.
func _report_quit(how: String) -> void:
	if _over:
		return
	Analytics.design("Quit:%s:%s" % [_level, how], elapsed)
	Analytics.level_fail(_level, int(elapsed))


func _restart() -> void:
	_report_quit("Restart")
	Fx.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _next_night() -> void:
	SaveData.current_night = 0 if tutorial else mini(night_index + 1, Nights.count() - 1)
	# Первая ночь новой главы: сначала её кат-сцена.
	if Story.chapter_pending(SaveData.current_night):
		Fx.reset()
		StoryScene.enter_night(get_tree(), SaveData.current_night, scene_file_path)
		return
	_restart()


func _to_map() -> void:
	if tutorial:
		SaveData.current_night = 0
	Fx.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func _to_menu() -> void:
	_report_quit("Menu")
	if tutorial:
		SaveData.current_night = 0
	Fx.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
