extends Node2D
## Главная сцена боя: вылазка (или учебная «Первая вахта»), появление врагов, опыт, уровни, конец забега.

## Сцены врагов по имени; какие и когда приходят — решает запись в scripts/nights.gd.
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
var ARENA := Arena.RECT  ## границы мира; в вылазке — большой остров (задаётся в _ready)
const MAX_ENEMIES := 150
const INTRO_GAP := 8.0  ## пауза между табличками, чтобы не сыпались подряд
const GOAL_TIP_AT := 30.0  ## когда подсказать про счёт до вожака
const INTRO_AFTER := 5.0  ## таблички новых врагов не раньше, чем уйдёт надпись задания
const SPAWN_MARGIN := 70.0  ## враги появляются чуть дальше края экрана
## С 0.47 бой крупнее (камера x2), а ходить можно только по острову: врагов на 20% меньше,
## чтобы бой остался таким же по трудности (проверено ботом tests/balance_test.gd).
const SPAWN_K := 0.8
## Как ночь нарастает к рассвету (ramp от 0 до 1): врагов за раз ×(1 + RAMP_COUNT),
## здоровье ×(1 + RAMP_HP), скорость ×(1 + RAMP_SPEED). В вылазке темп ведёт SortieRun.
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
var time_left := 180.0
var _boss_down := false  ## вожак повержен, идёт привал: погибнуть уже нельзя
var _bosses_beaten := 0  ## для задания дня «Победить босса»
var elapsed := 0.0  ## сколько секунд идёт ночь
var _level := ""  ## имя для статистики: "Sortie:Part01"
var kills := 0
var hits_taken := 0
var level := 1
var xp := 0
var xp_to_next := xp_needed(1)
var upgrades_taken := {}  ## id улучшения -> сколько раз взято

var _pending_levels := 0
var _pack_left := 0  ## «Сборы в дорогу»: сколько предметов ещё выбрать перед вылазкой
var rerolls_left := 0  ## «Перебор»: сколько раз ещё можно сменить варианты в этой вылазке
var _xp_frac := 0.0  ## «Яркая искра»: дробная часть опыта, чтобы +8% не терялись на мелких искрах
var _over := false
var won := false
var shells_this_run := 0
var boss: Boss
var _last_hp := 0
var _pace := 1.0  ## во сколько раз быстрее нарастает темп
const REVIVE_PUSH := 700.0  ## толчок врагам при «втором шансе»: отлетают примерно на 270
var _first_run := false  ## первая вылазка игрока: подсказка движения и подарок ракушек
var _intro_open := false  ## на экране табличка нового врага, бой стоит
var _intro_t := 0.0
var _intro_next := 0.0  ## раньше этого времени боя новую табличку с паузой не показываем
var tips: TipLine  ## строки-подсказки без паузы
var _boss_flying := false  ## камера летит к вожаку и обратно, бой стоит
var _revive_offered := false  ## «Второй шанс» предлагается один раз за ночь
var _reviving := false  ## открыто окно «Второй шанс»
var sortie: SortieRun  ## ход вылазки; в обучении его нет


func _ready() -> void:
	Fx.reset()
	night_index = SaveData.current_night
	UiTheme.apply()
	Sound.play_music(Nights.music_of(night_index))
	night = Nights.get_night(night_index)
	run_time = night.time
	time_left = run_time
	_first_run = not SaveData.tutorial_done
	_pace = night.get("pace", 1.0)
	Upgrades.banned = []
	# Продолжение вылазки с привала: сохранение берём один раз, новая вылазка его стирает.
	var saved: Dictionary = SaveData.sortie_run if (SaveData.resume_sortie and night.get("sortie", false)) else {}
	SaveData.resume_sortie = false
	if night.get("sortie", false) and saved.is_empty():
		SaveData.clear_sortie()
	if night.get("sortie", false):
		# Вылазка: большой остров, маяк острова погашен (луча нет), ход ведёт SortieRun.
		ARENA = Arena.bounds()
		Upgrades.banned = ["beam"]
		beam.visible = false
		beam.width_mult = 0.0
		beam.set_process(false)
		xp_to_next = int(xp_needed(1) * SortieRun.XP_COST)
	player.arena_rect = ARENA
	player.global_position = Arena.start()
	camera.reset_smoothing.call_deferred()
	player.bullet_container = $World/Bullets
	camera.limit_left = int(ARENA.position.x)
	camera.limit_top = int(ARENA.position.y)
	camera.limit_right = int(ARENA.end.x)
	camera.limit_bottom = int(ARENA.end.y)

	if saved.is_empty():
		_apply_workshop()
	else:
		_restore(saved)
	player.died.connect(_on_player_died)
	player.health_changed.connect(hud.set_health)
	player.health_changed.connect(_count_hits)
	spawn_timer.timeout.connect(_on_spawn_timer)
	upgrade_menu.chosen.connect(_on_upgrade_chosen)
	upgrade_menu.reroll_pressed.connect(_on_reroll)
	end_screen.restart_pressed.connect(_restart)
	# «Мастерская» в итогах ведёт в домик с улучшениями; из него вкладкой «Магазин» — к героям и сундуку.
	var house := HouseScreen.new()
	add_child(house)
	end_screen.workshop_pressed.connect(func(): end_screen.hide(); house.open())
	house.closed.connect(end_screen.show)
	house.shop_pressed.connect(func(): house.hide(); workshop.open())
	house.set_home_text(tr("Назад"))
	workshop.closed.connect(end_screen.show)
	workshop.set_home_text(tr("Назад"))
	hud.pause_pressed.connect(_open_pause)
	pause_menu.open_requested.connect(_open_pause)
	pause_menu.resume_pressed.connect(_close_pause)
	pause_menu.restart_pressed.connect(_restart)
	pause_menu.menu_pressed.connect(_to_menu)
	end_screen.menu_pressed.connect(_to_map)
	end_screen.next_pressed.connect(_to_sortie)

	hud.set_health(player.hp, player.max_hp)
	hud.set_xp(xp, xp_to_next, level)
	# В вылазке вверху «Тьма N» с первого кадра (таймера ночи нет, иначе там стояло «Рассвет близко»).
	if night.get("sortie", false):
		hud.set_time_text(tr("Тьма %d") % int(float(saved.get("dark_time", 0.0)) / 60.0))
	else:
		hud.set_time(time_left)
	_last_hp = player.hp
	if night.get("sortie", false):
		sortie = SortieRun.new()
		sortie.main = self
		sortie._resume = saved
		add_child(sortie)
		tips = TipLine.new()
		tips.main = self
		add_child(tips)
		if saved.is_empty():
			_sortie_intro()
			if _first_run:
				var hint := MoveHint.new()
				hint.player = player
				add_child(hint)
		else:
			hud.set_xp(xp, xp_to_next, level)
			hud.set_shells(shells_this_run)
	_update_task()
	_level = Analytics.level_name(night_index)
	Analytics.level_start(_level)
	Analytics.design("Run:Hero:%s" % str(SaveData.hero).capitalize().replace(" ", ""))


## Начало вылазки: перед самой первой — три строки сюжета, потом табличка с заданием.
func _sortie_intro() -> void:
	if Story.intro_wanted():
		var card := story_card("story_intro", tr("Причал"), Story.INTRO, tr(Story.INTRO_GO))
		await card.closed
	hud.show_intro(tr("Вылазка · %s") % tr(sortie.info().title), tr(sortie.info().intro),
			tr("победите %d врагов, и выйдет вожак") % int(sortie.info().kills))
	# «Сборы в дорогу»: сразу после таблички задания выбрать предметы из трёх.
	var pack := SaveData.level_of("pack")
	if pack > 0:
		await hud.intro_done
		if _over:
			return
		_pack_left = pack
		_pending_levels += pack
		if not upgrade_menu.visible:
			_offer_upgrade()


## Табличка сюжета поверх боя (lines переводятся здесь). pause — остановить бой, пока открыта.
func story_card(key: String, tag: String, lines: Array, go := "", pause := true) -> StoryCard:
	var card := StoryCard.new()
	add_child(card)
	card.open(key, tag, lines.map(func(l: String) -> String: return tr(l)), go, pause)
	return card


func _process(delta: float) -> void:
	if _over:
		return
	player.joystick_vector = joystick.vector
	elapsed += delta
	if sortie:
		_watch_new_mobs(delta)
		sortie.tick(delta)
		return
	time_left = maxf(run_time - elapsed, 0.0)
	hud.set_time(time_left)
	if time_left <= 0.0:
		_finish(true)


func _notification(what: int) -> void:
	# Свернули приложение на телефоне: открываем паузу, чтобы не погибнуть без нас.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_open_pause()


## Мастерская действует с первой секунды забега: сердца, переборы. «Сборы в дорогу» — после таблички задания.
func _apply_workshop() -> void:
	Heroes.apply(Heroes.current(), player)
	upgrades_taken[player.weapon] = 1  # оружие героя сразу в первом слоте, 1 уровень
	player.max_hp += SaveData.level_of("heart")
	rerolls_left = SaveData.level_of("reroll")
	# Ступени за покупку героев (неважно каких): каждый купленный делает всех чуть сильнее.
	var bought := Heroes.bought_count()
	if bought >= 1:
		player.max_hp += 1
	if bought >= 2:
		upgrades_taken[player.weapon] = 2
		Upgrades.apply(player.weapon, player, 2)
	if bought >= 3:
		var gifts: Array = Upgrades.amulet_ids().filter(func(id): return not id in Upgrades.banned)
		if not gifts.is_empty():
			var gift: String = gifts.pick_random()
			upgrades_taken[gift] = 1
			Upgrades.apply(gift, player, 1)
	player.hp = player.max_hp


## Сколько предметов предлагать на выбор: 3, с «Четвёртым вариантом» 4.
static func choice_count() -> int:
	return 3 + mini(SaveData.level_of("fourth"), 1)


## «Перебор»: сменить все варианты. Возвращает новые или пусто, если переборов не осталось.
func reroll_choices(old: Array) -> Array:
	if rerolls_left <= 0:
		return []
	var fresh := Upgrades.pick_choices(upgrades_taken, choice_count(), old.map(func(c): return c.id))
	if fresh.is_empty():
		return []
	rerolls_left -= 1
	return fresh


# --- Сохранение на привале ---------------------------------------------

## Привал: записать вылазку, чтобы после выхода из игры продолжить с этого костра.
## choices — три предмета этого привала: при возвращении они те же, перебрать их выходом нельзя.
func save_camp(choices: Array) -> void:
	SaveData.save_sortie({"v": 1, "hero": Upgrades._hero, "part": sortie.part, "dark_time": sortie.dark_time,
		"elapsed": elapsed, "kills": kills, "hits": hits_taken, "bosses": _bosses_beaten,
		"level": level, "xp": xp, "shells": shells_this_run, "taken": upgrades_taken.duplicate(),
		"hp": player.hp, "max_hp": player.max_hp, "revive": _revive_offered, "rerolls": rerolls_left,
		"choices": choices.map(func(c): return c.id)})


## Вернуть героя таким, каким он сел у костра: герой, предметы по порядку, сердца, опыт, счёт.
func _restore(st: Dictionary) -> void:
	Heroes.apply(Heroes.get_hero(st.get("hero", SaveData.hero)), player)
	rerolls_left = int(st.get("rerolls", SaveData.level_of("reroll")))
	upgrades_taken = {}
	var taken: Dictionary = st.get("taken", {})
	for id: String in taken:
		var n := int(taken[id])
		for lvl in range(1, n + 1):
			if not (lvl == 1 and id == player.weapon):  # оружие героя уже в первом слоте
				Upgrades.apply(id, player, lvl)
		upgrades_taken[id] = n
	if not upgrades_taken.has(player.weapon):
		upgrades_taken[player.weapon] = 1
	player.max_hp = int(st.get("max_hp", player.max_hp))
	player.hp = clampi(int(st.get("hp", player.max_hp)), 1, player.max_hp)
	elapsed = float(st.get("elapsed", 0.0))
	kills = int(st.get("kills", 0))
	hits_taken = int(st.get("hits", 0))
	_bosses_beaten = int(st.get("bosses", 0))
	level = int(st.get("level", 1))
	xp = int(st.get("xp", 0))
	xp_to_next = int(xp_needed(level) * SortieRun.XP_COST)
	shells_this_run = int(st.get("shells", 0))
	_revive_offered = bool(st.get("revive", false))
	check_super(true)


## Суперверсия: гарпуны 5 уровня вместе с амулетом «Рог» становятся «Шквалом».
## quiet — без надписи и вспышки (вылазка продолжена с привала, шквал уже был).
func check_super(quiet := false) -> void:
	var id := Upgrades.super_ready(upgrades_taken, player)
	if id == "":
		return
	player.weapon_slot(id)["super"] = true
	if quiet:
		return
	Sound.play("levelup")
	Settings.vibrate(120, 0.8)
	Fx.flash(Color(1, 0.85, 0.4, 0.6), 0.7)
	Fx.ring(player.global_position, Color(1, 0.85, 0.4), 360.0, 0.8, 14.0)
	Fx.burst(player.global_position, Color(1, 0.85, 0.4), 40, 460.0, 7.0)
	hud.show_boss_banner(tr("Суперверсия!"), tr(Upgrades.super_text(id)))
	Analytics.design("Sortie:Super:%s" % id.capitalize())


# --- Пауза -------------------------------------------------------------

func _open_pause() -> void:
	if _over or _reviving or upgrade_menu.visible or pause_menu.visible or _intro_open or (sortie and sortie.resting):
		return
	joystick.reset()
	get_tree().paused = true
	pause_menu.set_info(_pause_caption(), _pause_time(), _pause_goals())
	pause_menu.show_upgrades(upgrades_taken)
	pause_menu.show()


func _pause_caption() -> String:
	if sortie:
		return tr("Вылазка · %s") % tr(sortie.info().title)
	return tr(night.title)


func _pause_time() -> String:
	if sortie:
		return tr("Тьма %d") % sortie.darkness()
	var t := int(ceil(time_left))
	return tr("до рассвета %d:%02d") % [t / 60, t % 60]


## Строка цели для паузы: в вылазке — сколько врагов до вожака.
func _pause_goals() -> Array:
	return [[sortie.task_line(), 0]] if sortie else []


func _close_pause() -> void:
	pause_menu.hide()
	get_tree().paused = false


# --- Враги -------------------------------------------------------------

func _count_hits(hp: int, _max_hp: int) -> void:
	if hp < _last_hp:
		hits_taken += 1
		if tips:
			tips.push("hearts")
			if hp == 1 and player.max_hp > 1:
				tips.say("low_hp")
		_update_task()
	_last_hp = hp


func _update_task() -> void:
	if sortie:
		hud.set_task_line(sortie.task_line())


func _on_spawn_timer() -> void:
	if sortie:
		sortie.spawn_wave()
		return
	# Чем дольше идёт ночь, тем больше врагов за раз и тем чаще они приходят.
	# Когда пришёл босс, мелочи вдвое меньше, чтобы было видно его атаки.
	var r := ramp()
	var count := int((1.0 + RAMP_COUNT * r) * night.spawn * SPAWN_K)
	if is_instance_valid(boss):
		count = maxi(1, count / 2)
	for i in count:
		if enemies.get_child_count() >= MAX_ENEMIES:
			break
		_spawn_enemy(elapsed)
	spawn_timer.wait_time = maxf(0.6, 1.4 - 0.6 * r)


## Темп обучения: 0 в начале, 1 к рассвету. В вылазке его ведёт SortieRun.
func ramp() -> float:
	if sortie:
		return sortie.ramp()
	return clampf(elapsed * _pace / maxf(run_time, 1.0), 0.0, 1.0)


## enemy_type и at задаёт подмога босса; обычные враги выбираются по ночи и выходят из-за края экрана.
## Враг попросил создать рядом другого (пиявки из кома водорослей).
func _on_spawn_request(enemy_type: String, at: Vector2) -> void:
	if ENEMY_SCENES.has(enemy_type) and enemies.get_child_count() < MAX_ENEMIES + 20:
		_spawn_enemy.call_deferred(elapsed, enemy_type, at.clamp(ARENA.position, ARENA.end))


func _spawn_enemy(elapsed: float, enemy_type := "", at := Vector2.INF, elite := false) -> void:
	var scene: PackedScene = ENEMY_SCENES[enemy_type] if enemy_type != "" else _pick_enemy_type(elapsed)
	var enemy := scene.instantiate() as Enemy
	enemy.target = player
	enemy.beam = beam
	var r := ramp()
	# Со временем враги плавно крепчают и чуть ускоряются.
	var grow := 1.0 + RAMP_HP * r
	enemy.speed *= 1.0 + RAMP_SPEED * r
	enemy.max_hp = maxi(1, roundi(enemy.max_hp * grow * night.hp * (float(sortie.info().hp) if sortie else 1.0)))
	# Обычные враги не быстрее героя без бонусов: от них всегда можно убежать.
	enemy.speed = minf(enemy.speed * night.speed * (sortie.speed_mult() if sortie else 1.0), MAX_ENEMY_SPEED)
	if elite:
		enemy.make_elite()
	if enemy is Squid:
		(enemy as Squid).projectile_container = enemy_projectiles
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
	boss.setup(Nights.BOSS)
	if sortie:
		sortie.tune_boss(boss)
	boss.summon.connect(_on_boss_summon)
	boss.target = player
	boss.beam = beam
	boss.projectile_container = enemy_projectiles
	boss.max_hp = int(boss.max_hp * pow(night.hp, 0.55))
	boss.killed.connect(_on_boss_killed)
	boss.health_changed.connect(hud.set_boss_health)
	enemies.add_child(boss)
	boss.global_position = sortie.boss_spawn() if sortie else spawn_point(Vector2.UP)
	hud.show_boss(boss.hp, boss.max_hp, boss.title)
	# Секунда тишины, удар с колоколом и тема вожака; у Кракена своя.
	Sound.boss_entrance("kraken" if boss.kind == "kraken" else "leader")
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
	# Первая встреча с вожаком: вместо надписи табличка «чем опасен, чем слаб», пока камера на нём.
	var tell := MobIntro.wanted(boss.kind)
	if not tell:
		hud.show_boss_banner(tr(boss.title) + "!", boss.subtitle)
	_boss_flying = true
	var to_boss := boss.global_position - player.global_position
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(camera, "offset", to_boss, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(camera, "zoom", Vector2.ONE * GameCamera.ZOOM * 1.25, 0.7).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(Fx.ring.bind(boss.global_position, boss.color.lightened(0.3), 220.0, 0.6, 10.0))
	tw.tween_callback(Sound.play.bind("slam"))
	if tell:
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			if is_instance_valid(boss):
				hud.visible = false  # полоса здоровья вожака не просвечивает сквозь текст
				_tell_about(boss.kind, boss, 230.0).closed.connect(_boss_fly_back)
			else:
				_boss_fly_back())
		return
	tw.tween_interval(1.3)
	tw.tween_callback(_boss_fly_back)


func _boss_fly_back() -> void:
	hud.visible = true
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(camera, "offset", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(camera, "zoom", Vector2.ONE * GameCamera.ZOOM, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(_end_boss_intro)


func _end_boss_intro() -> void:
	_boss_flying = false
	if not _over and not upgrade_menu.visible and not pause_menu.visible:
		get_tree().paused = false


func _on_boss_killed(_at: Vector2, _xp: int) -> void:
	_add_shells(BOSS_SHELLS)
	_bosses_beaten += 1
	if sortie:
		sortie.on_boss_killed()


func _add_shells(amount: int) -> void:
	shells_this_run += amount
	hud.set_shells(shells_this_run)
	_update_task()


## Случайный тип врага с учётом весов среди уже открывшихся к этой секунде.
func _pick_enemy_type(elapsed: float) -> PackedScene:
	# Записи ночи: [тип, с какой секунды, вес].
	var open: Array = sortie.enemy_table() if sortie else night.enemies.filter(func(t): return elapsed >= t[1])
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


func _on_enemy_killed(at: Vector2, xp_value: int, shell_chance: float, _enemy_type := "") -> void:
	kills += 1
	if sortie:
		sortie.on_enemy_killed()
		if kills == 100 and tips:
			tips.say("kills_100")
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
	if is_shell and tips:
		tips.push("shell")


# --- Опыт и улучшения --------------------------------------------------

## Сколько опыта нужно до следующего уровня. За 3-минутную ночь выходит 8–10 улучшений в начале
## кампании и до 15 к концу (врагов больше): сначала примерно раз в 15 секунд, к рассвету реже.
static func xp_needed(lvl: int) -> int:
	var k := lvl - 1
	return int(5.0 + 4.0 * k + 0.5 * k * k)


func _xp_for(lvl: int) -> int:
	if sortie:
		return int(xp_needed(lvl) * SortieRun.XP_COST)
	return xp_needed(lvl)


## Можно ли сейчас остановить игру ради таблички нового врага.
func can_tutor() -> bool:
	return not _over and not _intro_open and not upgrade_menu.visible and not pause_menu.visible and not get_tree().paused


# --- Обучение по ходу вылазки -----------------------------------------------

## Первый раз на экране враг, о котором игрок ещё не знает: бой замирает, табличка рассказывает о нём.
func _watch_new_mobs(delta: float) -> void:
	_intro_t -= delta
	if elapsed >= GOAL_TIP_AT and not boss:
		tips.push("goal")
	if elapsed >= 2.5:
		tips.say("hello", false, true)  # Анемоня знакомится один раз за всю игру
	if _intro_t > 0.0 or elapsed < maxf(INTRO_AFTER, _intro_next) or not can_tutor():
		return
	_intro_t = 0.25
	var screen := get_viewport().get_visible_rect()
	var area := Rect2(70.0, 230.0, screen.size.x - 140.0, screen.size.y - 420.0)
	var best: Enemy = null
	var best_d := INF
	for e: Node in enemies.get_children():
		if e is Boss or not e is Enemy:
			continue
		if not MobIntro.wanted(_kind_of(e)):
			continue
		if not area.has_point((e as Enemy).get_global_transform_with_canvas().origin):
			continue
		var d: float = (e as Enemy).global_position.distance_squared_to(player.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best:
		_tell_about(_kind_of(best), best, clampf(best.radius * 2.9 * camera.zoom.x, 80.0, 200.0))
		return
	# Первая искра опыта на земле: что это и зачем полоса сверху.
	if MobIntro.wanted("spark"):
		for g: Node in gems.get_children():
			var gem := g as XpGem
			if gem and not gem.is_shell and area.has_point(gem.get_global_transform_with_canvas().origin):
				_tell_about("spark", gem, 70.0, hud.xp_rect())
				return


func _kind_of(e: Node) -> String:
	return e.scene_file_path.get_file().get_basename()


func _tell_about(kind: String, who: Node2D, radius: float, box := Rect2()) -> MobIntro:
	_intro_open = true
	joystick.reset()
	get_tree().paused = true
	var intro := MobIntro.new()
	add_child(intro)
	intro.open(kind, who, radius, box)
	intro.closed.connect(_on_intro_closed)
	return intro


func _on_intro_closed() -> void:
	_intro_open = false
	_intro_next = elapsed + INTRO_GAP
	if not _over and not upgrade_menu.visible and not pause_menu.visible and not _boss_flying:
		get_tree().paused = false


func _add_xp(amount: int) -> void:
	if _over:
		return
	# «Яркая искра»: +8% опыта за уровень, дробная часть копится.
	_xp_frac += amount * (1.0 + SaveData.XP_STEP * SaveData.level_of("xp"))
	var whole := int(_xp_frac)
	_xp_frac -= whole
	xp += whole
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = _xp_for(level)
		_pending_levels += 1
	hud.set_xp(xp, xp_to_next, level)
	if _pending_levels > 0 and not upgrade_menu.visible:
		_offer_upgrade()


func _offer_upgrade() -> void:
	var choices := Upgrades.pick_choices(upgrades_taken, choice_count())
	if choices.is_empty():
		_pending_levels = 0
		_pack_left = 0
		return
	_pending_levels -= 1
	joystick.reset()
	get_tree().paused = true
	Sound.play("levelup")
	Settings.vibrate(60, 0.6)
	Fx.flash(Color(1, 0.85, 0.4, 0.5), 0.5)
	Fx.ring(player.global_position, Color(1, 0.85, 0.4), 260.0, 0.6, 10.0)
	Fx.burst(player.global_position, Color(1, 0.85, 0.4), 24, 380.0, 6.0)
	# Первые два выбора: под предметами подсказка, что такое оружие, амулеты и уровни.
	upgrade_menu.hint_on = false
	for key: String in ["upgrade_1", "upgrade_2"]:
		if not SaveData.seen_mobs.has(key):
			SaveData.mark_seen(key)
			upgrade_menu.hint_on = true
			break
	upgrade_menu.heading = tr("Сборы в дорогу") if _pack_left > 0 else tr("Новый уровень!")
	upgrade_menu.rerolls = rerolls_left
	upgrade_menu.show_choices(choices, upgrades_taken, player)


func _on_reroll() -> void:
	var fresh := reroll_choices(upgrade_menu.last_choices)
	if fresh.is_empty():
		return
	Sound.play("levelup")
	upgrade_menu.rerolls = rerolls_left
	upgrade_menu.show_choices(fresh, upgrades_taken, player)


func _on_upgrade_chosen(id: String) -> void:
	_pack_left = maxi(_pack_left - 1, 0)
	upgrades_taken[id] = upgrades_taken.get(id, 0) + 1
	Upgrades.apply(id, player, upgrades_taken[id])
	hud.set_health(player.hp, player.max_hp)
	get_tree().paused = false
	check_super()
	if _pending_levels > 0:
		_offer_upgrade()


# --- Конец забега ------------------------------------------------------

func _on_player_died() -> void:
	if _over or _boss_down:
		return
	# Один раз за ночь можно вернуться в бой за рекламный ролик .
	if _revive_offered:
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
	get_tree().paused = true
	var gift := 0
	if sortie:
		SaveData.clear_sortie()  # вылазка кончилась: продолжать с привала больше нечего
	if _first_run:
		# Первая вылазка дарит ракушки на первый бонус мастерской.
		SaveData.set_tutorial_done(true)
		gift = 30 if victory else 10
	# Бонус за выживание: ракушка за каждые 20 секунд боя.
	shells_this_run += int(elapsed / 20.0) + gift
	# «Удачливый ныряльщик»: +10% за уровень.
	shells_this_run = int(round(shells_this_run * (1.0 + 0.1 * SaveData.level_of("diver"))))
	SaveData.add_shells(shells_this_run)
	_report_end(victory)
	var daily_done: Array = Daily.report({"kills": kills, "shells": shells_this_run, "levels": level - 1,
			"won": victory, "hits": hits_taken, "bosses": _bosses_beaten})
	Fx.reset()
	Sound.duck_music(true)  # итог звучит поверх притихшей музыки
	Sound.play("win" if victory else "lose")
	end_screen.show_result({
		"won": victory, "title": night.title, "level": level,
		"survived": elapsed, "shells": shells_this_run, "gift": gift, "kills": kills, "daily": daily_done,
		"sortie": sortie != null, "part": tr(sortie.info().title) if sortie else "",
		"part_done": tr(sortie.info().done) if sortie else "",
		"darkness": sortie.darkness() if sortie else 0,
		"anya": Mascot.line("win" if victory else "lose") if sortie else "",
	})


## Статистика конца ночи: прошёл, погиб (и на какой секунде) или бросил.
func _report_end(victory: bool) -> void:
	if sortie:
		Analytics.design("Sortie:Darkness", sortie.darkness())
	if victory:
		Analytics.level_complete(_level, 0)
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
	SaveData.clear_sortie()  # «Заново» — это новая вылазка с причала
	Fx.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()


## После обучения — сразу в первую вылазку.
func _to_sortie() -> void:
	SaveData.current_night = Nights.SORTIE
	_restart()


func _to_map() -> void:
	Fx.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func _to_menu() -> void:
	_report_quit("Menu")
	Fx.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
