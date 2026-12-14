class_name SortieRun
extends Node
## Ход вылазки на остров «Причал». Берег (Краб-король) → привал → Глубь (Морской змей) → привал → Маяк (Кракен).
## Победа над Кракеном — конец вылазки: маяк острова снова горит.
## Создаёт main.gd, когда ночь помечена "sortie". Таймера нет: часть кончается победой над вожаком.
## Правила (утверждены 12 декабря):
## - тьма +1 за минуту боя, каждый уровень даёт +8% врагов и +2% их скорости; обзор не трогает,
##   темнеют только края экрана и вода;
## - герой, мобы и вожаки твёрдые: не проходят друг через друга и не залезают друг на друга;
## - вожак ближнего боя просто добирается и бьёт, красного круга у него нет.

## Части вылазки. kills — сколько врагов победить, чтобы вышел вожак.
## enemies — кто нападает: [вид, с какой секунды части, вес]. ramp — темп в первую секунду части.
## elite_every — раз во столько секунд выходит элитный враг (0 — элитных нет).
## hp — во сколько раз крепче враги этой части, count — во сколько раз их больше (14 дек: герой к Маяку
## вырастает с 7-го до 13-го уровня, поэтому дальние части плотнее; Берег — мягкий вход).
## touch — урон вожака при ударе вблизи (Змей бьёт слабее, зато бросается); summon — кого и по сколько зовёт вожак; lunge — раз во столько секунд вожак бросается (0 — нет).
## slam — удар издалека с малым кругом: [раз во столько секунд, радиус круга] (только у Кракена, решено 12 дек).
const PARTS := [
	{"id": "bereg", "title": "Берег", "done": "Берег пройден", "kills": 200, "ramp": 0.3, "hp": 1.0, "count": 1.0,
		"enemies": [["crab", 0, 1.0], ["jellyfish", 25, 0.6]], "elite_every": 0.0, "elites": [],
		"boss": "crab_king", "touch": 1, "boss_hp": 2.5, "boss_speed": 1.4, "summon": ["crab", 5], "lunge": 0.0,
		"intro": "Маяк острова погашен. Тьма сгущается с каждой минутой",
		"camp": SortieIsland.CAMP1, "center": SortieIsland.C_B, "next": "Дальше: глубь острова"},
	{"id": "glub", "title": "Глубь", "done": "Глубь пройдена", "kills": 300, "ramp": 0.55, "hp": 1.2, "count": 1.0,
		"enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["squid", 8, 0.3], ["puffer", 45, 0.3], ["angler", 85, 0.45]],
		"elite_every": 30.0, "elites": ["crab", "jellyfish", "angler"],
		"boss": "serpent", "touch": 1, "boss_hp": 5.0, "boss_speed": 1.3, "summon": ["jellyfish", 3], "lunge": 6.5,
		"intro": "В глуби острова тесно и темно. Здесь твари крупнее",
		"camp": SortieIsland.CAMP2, "center": SortieIsland.C_G, "next": "Дальше: маяк"},
	{"id": "mayak", "title": "Маяк", "done": "Маяк Причала горит", "kills": 250, "ramp": 0.7, "hp": 2.0, "count": 1.4,
		"enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["squid", 0, 0.3], ["puffer", 20, 0.3], ["angler", 40, 0.45]],
		"elite_every": 12.0, "elites": ["crab", "jellyfish", "angler"],
		"boss": "kraken", "touch": 1, "boss_hp": 8.0, "boss_speed": 1.0, "summon": ["squid", 3], "lunge": 0.0,
		"slam": [3.0, 50.0],
		"intro": "Кракен спит у погасшего маяка. Шум боя его разбудит",
		"camp": SortieIsland.CAMP2, "center": SortieIsland.C_M + Vector2(0, 300), "next": ""},
]
## Фазы Кракена (доля здоровья): ниже KRAKEN_2 он зовёт кальмаров и бьёт щупальцем чаще,
## ниже KRAKEN_3 загорается маяк — один раз и до конца боя: на свету урон по врагам ×2, их скорость −40%.
const KRAKEN_2 := 0.6
const KRAKEN_3 := 0.3
const KRAKEN_SLAM_2 := 2.2  ## удар щупальцем во второй и третьей фазе
const KRAKEN_SUMMON := 9.0
const DARK_COUNT := 0.08  ## врагов больше за уровень тьмы
const DARK_SPEED := 0.02  ## враги быстрее за уровень тьмы
const DARK_MAX := 10
const DARK_AFTER := 0.25  ## после 10-го уровня: ещё врагов за каждый уровень
const SPAWN := 1.0  ## общий множитель числа врагов в волне (подобран ботом)
const RAMP_TIME := 180.0  ## за сколько секунд часть набирает полный темп
const PACK_EVERY := 20.0  ## раз во столько секунд с одной стороны выходит стая крабов
const PACK_SIZE := 5  ## крабов в стае; с каждым уровнем тьмы на одного больше
const XP_COST := 1.5  ## уровень в вылазке дороже: врагов больше, а рост героя должен идти по плану
const LAND_SPAWN := 260.0  ## если вода дальше этого от края экрана, враг вылезает из земли у края
const PEEK_CHANCE := 0.12  ## в каждой части вылазки: шанс, что выглянет Анемоня (AnyaPeek)
const NEAR := 950.0  ## препятствия ближе этого к герою считаются в бою (остальные далеко за экраном)

const DARK_SHADER := """shader_type canvas_item;
uniform float d = 0.0;
void fragment(){
	vec2 u = UV - 0.5;
	float r = length(u * vec2(1.0, 1.18));
	float edge = smoothstep(mix(0.46, 0.33, d), mix(0.74, 0.60, d), r);
	float n = sin(u.x * 9.0 + TIME * 0.5) * sin(u.y * 7.0 - TIME * 0.4) * 0.04 * d;
	COLOR = vec4(0.0, 0.0, 0.02, clamp((edge + n) * (0.35 + 0.65 * d) * step(0.01, d), 0.0, 0.97));
}"""

var main: Node
var island: SortieIsland
var part := 0
var dark_time := 0.0  ## секунды боя: на привале тьма стоит
var part_time := 0.0
var part_kills := 0
var resting := false  ## привал или переход к нему: врагов нет, тьма стоит
var boss_out := false
var _carry := 0.0  ## дробная часть волны: +8% врагов не теряются при округлении
var _dark_mat: ShaderMaterial
var _dark_shown := 0.0
var _near_t := 0.0
var _shown_level := -1
var _fade: ColorRect
var _camp: SortieCamp
var _pack_t := 0.0
var _elite_t := 0.0
var _resume := {}  ## сохранение привала, с которого продолжаем (пусто — вылазка с начала)
var kraken_phase := 0  ## 0 — Кракена нет, 1..3 — фаза боя
var lit := false  ## маяк загорелся (третья фаза Кракена)
var _peek_at := -1.0  ## на какой секунде части выглянет Анемоня (-1 — не в этой части)
static var force_peek := false  ## снимки и проверки: Анемоня выглядывает в каждой части


func _ready() -> void:
	island = (main.get_node("World/Arena") as Arena).island
	Enemy.lit = false  # свет маяка — только в третьей фазе Кракена этой вылазки
	# Тьма по краям экрана: под интерфейсом, над боем.
	var cl := CanvasLayer.new()
	cl.layer = 1
	main.add_child(cl)
	main.move_child(cl, 0)
	var v := ColorRect.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = DARK_SHADER
	_dark_mat = ShaderMaterial.new()
	_dark_mat.shader = sh
	v.material = _dark_mat
	cl.add_child(v)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0.0, 0.0, 0.02, 0.0)
	cl.add_child(_fade)
	_refresh_near()
	_roll_peek()
	if not _resume.is_empty():
		_enter_saved_camp.call_deferred()


## Жребий пасхалки: выглянет ли в этой части Анемоня и когда (до выхода вожака).
func _roll_peek() -> void:
	_peek_at = randf_range(35.0, 110.0) if (force_peek or randf() < PEEK_CHANCE) else -1.0
	if force_peek:
		_peek_at = 6.0


func _try_peek() -> void:
	var hero: Vector2 = main.player.global_position
	# Только там, где её видно: на экране, но не у самого края и не под плашками сверху и снизу.
	var view: Rect2 = (main.camera as GameCamera).world_view()
	view = Rect2(view.position + Vector2(50, view.size.y * 0.18), view.size - Vector2(100, view.size.y * 0.42))
	var spots: Array[Vector2] = []
	# Лучше всего — из-за камня или домика рядом, с дальней от героя стороны.
	for o in Arena.obstacles:
		var p: Vector2 = o.p
		if not view.grow(80.0).has_point(p):
			continue
		for a: float in [0.5, -0.5, 0.0]:
			spots.append(p + hero.direction_to(p).rotated(a) * ((o.r as float) + 40.0))
	for i in 16:
		spots.append(hero + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(170.0, 300.0))
	for p in spots:
		var d := p.distance_to(hero)
		if d > 160.0 and view.has_point(p) and SortieIsland.walkable(p, 34.0):
			var peek := AnyaPeek.new()
			peek.main = main
			peek.global_position = p
			main.gems.add_child(peek)
			_peek_at = -1.0
			return


func info() -> Dictionary:
	return PARTS[part]


## Уровень тьмы: 0 в начале, +1 за каждую минуту боя.
func darkness() -> int:
	return int(dark_time / 60.0)


## Во сколько раз больше врагов из-за тьмы.
func count_mult() -> float:
	var d := darkness()
	return 1.0 + DARK_COUNT * mini(d, DARK_MAX) + DARK_AFTER * maxi(d - DARK_MAX, 0)


func speed_mult() -> float:
	return 1.0 + DARK_SPEED * mini(darkness(), DARK_MAX)


## Темп части: info().ramp в начале, 1 через RAMP_TIME секунд.
func ramp() -> float:
	var from: float = info().ramp
	return clampf(from + (1.0 - from) * part_time / RAMP_TIME, 0.0, 1.0)


## Каждый кадр боя (зовёт main._process).
func tick(delta: float) -> void:
	if not resting:
		dark_time += delta
		part_time += delta
	var d := darkness()
	_dark_shown = move_toward(_dark_shown, clampf(d / float(DARK_MAX), 0.0, 1.0), delta * 0.25)
	# Маяк горит: тьма по краям отступает, хотя счёт тьмы идёт дальше.
	var shown := _dark_shown * (1.0 - 0.6 * island.beacon)
	_dark_mat.set_shader_parameter("d", shown)
	# Музыка растёт с тьмой; в Глуби слоёв не меньше, чем на середине Берега.
	Sound.set_darkness(maxf(_dark_shown, 0.35 * part))
	island.set_dark(shown)
	main.hud.set_time_text(main.tr("Тьма %d") % d)
	if d != _shown_level:
		if _shown_level >= 0 and d >= 1 and main.tips:
			main.tips.push("dark")
			if d >= 3:
				main.tips.say("dark")
		if _shown_level >= 0 and not resting:
			Sound.play("warning", -10.0)
			Fx.flash(Color(0.25, 0.1, 0.45, 0.35), 0.5)
		_shown_level = d
	if not boss_out and not resting and part_kills >= int(info().kills):
		boss_out = true
		main._spawn_boss()
	_near_t -= delta
	if _near_t <= 0.0:
		_refresh_near()
	if _peek_at >= 0.0 and part_time >= _peek_at and not resting and not boss_out and main.can_tutor():
		_peek_at += 2.0  # не нашлось места — попробуем чуть позже
		_try_peek()
	if not resting and not boss_out:
		_pack_t += delta
		if _pack_t >= PACK_EVERY:
			_pack_t = 0.0
			_spawn_pack()
		var every: float = info().elite_every
		if every > 0.0:
			_elite_t += delta
			if _elite_t >= every:
				_elite_t = 0.0
				_spawn_elite()


## Кто нападает в этой части к этой секунде: записи [вид, с какой секунды, вес].
func enemy_table() -> Array:
	return (info().enemies as Array).filter(func(t): return part_time >= t[1])


## Элитный враг: один из уже знакомых видов, выходит из-за края экрана.
func _spawn_elite() -> void:
	var open := enemy_table().map(func(t): return t[0])
	var kinds: Array = (info().elites as Array).filter(func(k): return k in open)
	if kinds.is_empty() or main.enemies.get_child_count() >= main.MAX_ENEMIES:
		return
	main._spawn_enemy(main.elapsed, kinds.pick_random(), Vector2.INF, true)


## Стая: крабы выходят кучкой с одной стороны, из-за края экрана.
func _spawn_pack() -> void:
	var hp: Vector2 = main.player.global_position
	var dir := Vector2.RIGHT.rotated(randf() * TAU)
	for i in PACK_SIZE + darkness():
		if main.enemies.get_child_count() >= main.MAX_ENEMIES:
			break
		var at := hp + dir.rotated(randf_range(-0.35, 0.35)) * randf_range(520.0, 640.0)
		main._spawn_enemy(main.elapsed, "crab", at)


## В бою считаются только препятствия рядом с героем: на большом острове их под сотню.
func _refresh_near() -> void:
	_near_t = 0.4
	var hp: Vector2 = main.player.global_position
	var near: Array[Dictionary] = []
	for o in SortieIsland.all_obstacles:
		if hp.distance_squared_to(o.p) < NEAR * NEAR:
			near.append(o)
	Arena.obstacles = near


## Волна врагов (зовёт таймер main). Тьма добавляет врагов; когда вышел вожак, мелочи вдвое меньше.
func spawn_wave() -> void:
	if resting:
		return
	var r := ramp()
	var want: float = float(info().count) * (1.0 + main.RAMP_COUNT * r) * float(main.night.spawn) * SPAWN * main.SPAWN_K * count_mult()
	if is_instance_valid(main.boss):
		want *= 0.5
	_carry += want
	var count := int(_carry)
	_carry -= count
	for i in count:
		if main.enemies.get_child_count() >= main.MAX_ENEMIES:
			break
		main._spawn_enemy(main.elapsed)
	main.spawn_timer.wait_time = maxf(0.6, 1.4 - 0.6 * r)


func on_enemy_killed() -> void:
	part_kills += 1


## Вожак этой части: без залпа и красного круга, бьёт вблизи.
func tune_boss(boss: Boss) -> void:
	boss.setup(info().boss)
	boss.barrage_every = 0.0
	boss.slam_every = 0.0
	boss.contact_damage = int(info().touch)
	boss.max_hp = int(boss.max_hp * float(info().boss_hp))
	boss.speed *= float(info().boss_speed)
	boss.summon_type = info().summon[0]
	boss.summon_count = info().summon[1]
	boss.lunge_every = info().lunge
	var slam: Array = info().get("slam", [])
	if not slam.is_empty():
		boss.slam_every = slam[0]
		boss.slam_radius = slam[1]
	if boss.kind == "kraken":
		# Первая фаза: только щупальца. Подмогу зовёт со второй.
		boss.summon_every = 0.0
		kraken_phase = 1
		boss.health_changed.connect(_on_kraken_health.bind(boss))


## Фазы Кракена по здоровью.
func _on_kraken_health(hp: int, max_hp: int, boss: Boss) -> void:
	var k := float(hp) / float(maxi(max_hp, 1))
	if kraken_phase == 1 and k <= KRAKEN_2:
		kraken_phase = 2
		boss.slam_every = KRAKEN_SLAM_2
		boss.summon_every = KRAKEN_SUMMON
		boss._summon_timer = 0.8
		Sound.play("phase")
		Fx.ring(boss.global_position, boss.color.lightened(0.3), 420.0, 0.6, 10.0)
		Fx.shake(0.35)
	if kraken_phase == 2 and k <= KRAKEN_3 and hp > 0:
		kraken_phase = 3
		light_beacon()


## Маяк загорается один раз и горит до конца боя. Луча нет: светит на всё вокруг.
func light_beacon() -> void:
	if lit:
		return
	lit = true
	Enemy.lit = true
	Sound.play("beacon")
	Sound.play_music("kraken_lit")  # маяк зажёгся: музыка боя светлеет
	Fx.flash(Color(1.0, 0.9, 0.6, 0.75), 1.0)
	Fx.shake(0.4)
	Fx.ring(SortieIsland.C_M, Color(1.0, 0.85, 0.5), 900.0, 1.0, 16.0)
	Settings.vibrate(250, 0.8)
	create_tween().tween_property(island, "beacon", 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	main.hud.show_boss_banner(main.tr("Маяк зажёгся!"), main.tr("На свету враги слабее: урон ×2"))
	Analytics.design("Sortie:Beacon", int(dark_time))


## Откуда выходит вожак: из моря со стороны берега, а не из-за стены тьмы.
## Раньше он всегда появлялся над героем и мог выйти выше прохода, вне Берега.
func boss_spawn(r := 70.0) -> Vector2:
	var hero: Vector2 = main.player.global_position
	if info().boss == "kraken":
		return _kraken_spawn(hero, r)
	# Сначала подальше и со стороны моря (снизу), потом ближе и с любой стороны.
	for dist: float in [560.0, 460.0, 360.0, 260.0]:
		for k in 16:
			# 0 — прямо вниз, дальше веером влево и вправо до самого верха.
			var turn := (k + 1) / 2 * (TAU / 16.0) * (1.0 if k % 2 == 0 else -1.0)
			var at: Vector2 = hero + Vector2.DOWN.rotated(turn) * dist
			if at.y > SortieIsland.gate_y + 140.0 and _boss_fits(at, r) and _clear_way(at, hero, r):
				return at
	# Запас: причал у берега или костёр первого привала — до них всегда есть дорога.
	return SortieIsland.start() if part == 0 else SortieIsland.CAMP1 + Vector2(0, -70)


## Кракен спал у башни маяка: просыпается с её дальней от героя стороны.
func _kraken_spawn(hero: Vector2, r: float) -> Vector2:
	var away := SortieIsland.C_M.direction_to(hero) * -1.0 if hero != SortieIsland.C_M else Vector2.UP
	for dist: float in [190.0, 240.0, 300.0]:
		for k in 12:
			var turn := (k + 1) / 2 * (TAU / 12.0) * (1.0 if k % 2 == 0 else -1.0)
			var at := SortieIsland.C_M + away.rotated(turn) * dist
			if _boss_fits(at, r) and at.distance_to(hero) > 200.0:
				return at
	return SortieIsland.C_M + Vector2(0, -200)


## Вожаку здесь есть где стоять: суша с запасом от воды и не внутри препятствия.
func _boss_fits(at: Vector2, r: float) -> bool:
	return SortieIsland.sdf(at) <= -r * 0.6 and SortieIsland.walkable(at, r)


## По прямой от at до героя можно пройти посуху.
func _clear_way(at: Vector2, hero: Vector2, r: float) -> bool:
	var steps := int(at.distance_to(hero) / 30.0)
	for i in range(1, steps):
		if not SortieIsland.walkable(at.lerp(hero, float(i) / steps), r * 0.7):
			return false
	return true


var _boss_was := Vector2.INF
var _boss_still := 0.0

## Запасной выход: вожак далеко от героя и 4 с топчется на месте (упёрся) — переставляем его на берег рядом.
func _unstick_boss(delta: float) -> void:
	var boss: Boss = main.boss
	if boss == null or not is_instance_valid(boss):
		_boss_was = Vector2.INF
		return
	if _boss_was == Vector2.INF or boss.global_position.distance_to(_boss_was) > 40.0 \
			or boss.global_position.distance_to(main.player.global_position) < 300.0:
		_boss_was = boss.global_position
		_boss_still = 0.0
		return
	_boss_still += delta
	if _boss_still >= 4.0:
		boss.global_position = boss_spawn(boss.radius)
		Fx.ring(boss.global_position, Color(1.0, 0.45, 0.35), 160.0, 0.5, 10.0)
		_boss_was = boss.global_position
		_boss_still = 0.0


## Строка под сердцами: сколько осталось до вожака.
func task_line() -> String:
	var need: int = info().kills
	var boss_title: String = main.tr(Boss.KINDS[info().boss].title)
	if resting:
		return main.tr(info().done)
	if boss_out:
		return main.tr("Победите вожака: %s") % boss_title
	return main.tr("До вожака: %d/%d") % [mini(part_kills, need), need]


# --- Твёрдые тела ------------------------------------------------------

func _physics_process(delta: float) -> void:
	if main == null or main._over or resting or get_tree().paused:
		return
	_unstick_boss(delta)
	var player: Player = main.player
	var list: Array[Enemy] = []
	var bosses: Array[Enemy] = []
	for e in main.enemies.get_children():
		if e is Boss:
			bosses.append(e)
		elif e is Enemy:
			list.append(e)
	# Мобы расталкивают друг друга: соседей ищем по сетке, а не каждый с каждым.
	const CELL := 56.0
	var grid := {}
	for e in list:
		var key := Vector2i(floori(e.global_position.x / CELL), floori(e.global_position.y / CELL))
		if grid.has(key):
			(grid[key] as Array).append(e)
		else:
			grid[key] = [e]
	for key: Vector2i in grid:
		var mine: Array = grid[key]
		for dx in [0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy < 0:
					continue
				var other: Array = mine if (dx == 0 and dy == 0) else grid.get(key + Vector2i(dx, dy), [])
				if other.is_empty():
					continue
				for i in mine.size():
					var a: Enemy = mine[i]
					var from := i + 1 if (dx == 0 and dy == 0) else 0
					for j in range(from, other.size()):
						var b: Enemy = other[j]
						var need := (a.radius + b.radius) * 0.92
						var dv := b.global_position - a.global_position
						var dist := dv.length()
						if dist < need:
							var n := dv / dist if dist > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
							var push := n * (need - dist) * 0.5
							a.global_position -= push
							b.global_position += push
	# Вожак стоит как скала: мелочь его обтекает.
	for boss in bosses:
		for e in list:
			var need := boss.radius * 1.15 + e.radius
			var dv := e.global_position - boss.global_position
			if dv.length_squared() < need * need:
				var dist := dv.length()
				e.global_position = boss.global_position + (dv / dist if dist > 0.01 else Vector2.RIGHT) * need
	# Герой: враг упирается в него и бьёт, а не залезает сверху. Героя тоже нельзя пройти насквозь.
	var hp := player.global_position
	for e in list + bosses:
		# У вожака рисунок шире круга тела: держим героя у края клешней, а не под ними.
		var touch := e.radius * (1.3 if e is Boss else 1.0) + SortieIsland.HERO_R
		var dv := e.global_position - hp
		if dv.length_squared() > (touch + 3.0) * (touch + 3.0):
			continue
		var dist := dv.length()
		var n := dv / dist if dist > 0.01 else Vector2.UP
		player.take_damage(e.contact_damage)
		if e is Boss:
			(e as Boss).play_melee()
		if dist >= touch:
			continue
		var over := touch - dist
		# Мелкого врага герой может потеснить, вожака — нет: отходит сам, если есть куда.
		var share := 1.0 if e is Boss else 0.35
		var moved := hp - n * over * share
		if SortieIsland.walkable(moved):
			hp = moved
			e.global_position += n * over * (1.0 - share)
		else:
			e.global_position += n * over
	player.global_position = hp


# --- Конец части и привал ---------------------------------------------

## Вожак повержен: враги рассыпаются, герой идёт к костру, там привал.
func on_boss_killed() -> void:
	resting = true
	main._boss_down = true
	main.boss = null
	main.hud.hide_boss()
	main.spawn_timer.stop()
	main._update_task()
	for e in main.enemies.get_children():
		if e is Node2D and not (e is Boss):
			Fx.burst((e as Node2D).global_position, Color(1.0, 0.9, 0.6), 8, 220.0, 4.0)
			e.queue_free()
	for pr in main.enemy_projectiles.get_children():
		pr.queue_free()
	Fx.flash(Color(1, 0.95, 0.75, 0.7), 0.8)
	Fx.shake(0.5)
	Sound.play("levelup")
	var last := part + 1 >= PARTS.size()
	if last:
		light_beacon()  # маяк горит наверняка, даже если Кракена добили одним залпом
	# Под «повержен!» — строка сюжета этой части.
	main.hud.show_boss_banner(main.tr("%s повержен!") % main.tr(Boss.KINDS[info().boss].title),
			main.tr(Story.BOSS_DOWN.get(info().boss, "")))
	# Опыт и ракушки с поля сами летят к герою: за ними не надо возвращаться.
	for g in main.gems.get_children():
		if g is XpGem:
			(g as XpGem)._magnet = true
	await _wait(2.6)
	while main.upgrade_menu.visible or main._pending_levels > 0:
		await _wait(0.3)
	if main._over:
		return
	if last:
		await _wait(1.2)
		if main._over:
			return
		# Первая победа над Кракеном: маяк горит, на севере видна следующая тёмная башня.
		if Story.final_wanted():
			await main.story_card("story_final", main.tr("Причал"), Story.FINAL).closed
		main._finish(true)
		return
	await _to_camp()


## Ждёт t секунд игры: пока открыт выбор предмета или пауза, время стоит.
func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## Сколько сердец лечит привал: одно всегда, «Тёплый костёр» из мастерской добавляет ещё.
static func camp_heal() -> int:
	return 1 + SaveData.level_of("camp")


## Переход к костру. saved — сохранение, если продолжаем вылазку с этого привала.
func _to_camp(saved := {}) -> void:
	if saved.is_empty():
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.45)
		await tw.finished
	var player: Player = main.player
	var camp_at: Vector2 = info().camp
	player.global_position = camp_at + Vector2(-25, 55)
	player.velocity = Vector2.ZERO
	main.joystick.reset()
	for g in main.gems.get_children():
		g.queue_free()
	for i in part + 1:
		island.fires[i] = 1.0
	# Вожак повержен: тьма отступает к следующему проходу, привал стоит уже за прежней стеной.
	island.set_gate(SortieIsland.GATE2_Y if part == 0 else SortieIsland.NO_GATE)
	_refresh_near()
	var choices: Array
	if saved.is_empty():
		player.heal(camp_heal())
		choices = Upgrades.pick_choices(main.upgrades_taken, main.choice_count())
		main.save_camp(choices)
	else:
		choices = (saved.get("choices", []) as Array).map(func(id): return Upgrades.info(id)).filter(func(c): return not c.is_empty())
	main._last_hp = player.hp
	Sound.play_music("camp")  # у костра тихо: море, огонь и тема маяка
	# Привал — живая сцена: бой не на паузе, просто герой сидит у огня и врагов нет.
	player._invulnerable = 0.0
	player.joystick_vector = Vector2.ZERO
	player.set_physics_process(false)
	main.get_node("Controls").hide()
	var cam: Camera2D = main.camera
	cam.position = Vector2(25, -55) + Vector2(0, -27)  # костёр чуть ниже середины экрана, как на образце
	cam.reset_smoothing()
	_camp = SortieCamp.new()
	main.add_child(_camp)
	_camp.open(main, self, choices)
	if main.tips:
		main.tips.say("boss_down" if saved.is_empty() else "camp", true)
		main.tips.push("camp")
	# У костра — следующая запись журнала смотрителя (по одной за привал, по порядку).
	var page := Story.next_journal()
	if saved.is_empty() and page >= 0:
		_journal_after(page)
	_camp.done.connect(_on_camp_done)
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, 0.5)


## Запись журнала встаёт, когда костёр уже виден: бой не останавливает, привал и так без врагов.
func _journal_after(page: int) -> void:
	await _wait(0.9)
	if main._over or _camp == null:
		return
	main.story_card("story_journal_%d" % (page + 1),
			main.tr("Журнал смотрителя · запись %d") % (page + 1), [Story.JOURNAL[page]], "", false)


## Продолжение вылазки после выхода из игры: сразу у костра сохранённого привала.
func _enter_saved_camp() -> void:
	part = clampi(int(_resume.get("part", 0)), 0, PARTS.size() - 1)
	dark_time = float(_resume.get("dark_time", 0.0))
	resting = true
	boss_out = true
	main._boss_down = true
	main.spawn_timer.stop()
	main._update_task()
	_fade.color.a = 1.0
	_to_camp(_resume)


## На привале выбран предмет и нажато «Взять и в путь».
func _on_camp_done(id: String) -> void:
	if id != "":
		main.upgrades_taken[id] = main.upgrades_taken.get(id, 0) + 1
		Upgrades.apply(id, main.player, main.upgrades_taken[id])
		main.hud.set_health(main.player.hp, main.player.max_hp)
	main.camera.position = Vector2.ZERO
	main.player.set_physics_process(true)
	main.get_node("Controls").show()
	_camp.queue_free()
	_camp = null
	main.check_super()
	_start_part(part + 1)


## Следующая часть: счёт побед с нуля, вожака нет, тьма идёт дальше с того же уровня.
func _start_part(i: int) -> void:
	part = i
	kraken_phase = 0
	part_time = 0.0
	part_kills = 0
	boss_out = false
	resting = false
	_carry = 0.0
	_pack_t = 0.0
	_elite_t = 0.0
	_roll_peek()
	_shown_level = darkness()
	main._boss_down = false
	main.spawn_timer.start()
	main._update_task()
	Sound.play_music(Nights.music_of(main.night_index))
	Analytics.design("Sortie:Part:%s" % str(info().id).capitalize())
	main.hud.show_intro(main.tr("Вылазка · %s") % main.tr(info().title), main.tr(info().intro),
			main.tr("победите %d врагов, и выйдет вожак") % int(info().kills))
