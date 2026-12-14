extends SceneTree
## Проверка баланса: бот играет одну ночь без экрана и печатает одну строку итога.
## Запуск: NIGHT=7 HERO=mechanic PERKS="hp=2,power=1" godot --headless --path . --fixed-fps 60 -s res://tests/balance_test.gd
## Пачкой по всем ночам и героям: tools/balance.sh
## Бот играет заметно хуже живого игрока: если он проходит ночь, человек пройдёт тем более.

var main: Node
var frames := 0
var night_no := 1
var hero := "keeper"
var perks := ""
var sortie := false
var _boss_t := -1
var _boss_at := {}  ## часть -> секунда, когда вышел вожак
var _part_end := {}  ## часть -> секунда, когда вожак повержен
var _part_lvl := {}
var _part := 0
var _hp_was := -1
var _near := "?"
var _slams := 0  ## попадания удара Кракена по кругу
var _phase := 0  ## до какой фазы Кракена дошёл бой
var alive_max := {}
var hit_by := {}  ## кто ранил героя: имя сцены -> сколько раз

## Каким улучшениям бот отдаёт предпочтение (как средний игрок: урон и выживание).
## Бот берёт первое из предложенного по этому списку: сначала общий урон, потом второе оружие.
var prefer: Array = PREFER
const PREFER := ["damage", "multishot", "fire_rate", "harpoon", "lightning", "lantern", "bats", "wave", "max_hp", "shield", "beam", "speed", "magnet"]


func _initialize() -> void:
	night_no = int(OS.get_environment("NIGHT")) if OS.get_environment("NIGHT") != "" else 1
	sortie = OS.get_environment("NIGHT") == "sortie"  # NIGHT=sortie — вылазка на остров «Причал»
	hero = OS.get_environment("HERO") if OS.get_environment("HERO") != "" else "keeper"
	perks = OS.get_environment("PERKS")
	# FIRST="harpoon,multishot" — что бот берёт в первую очередь (проверка, собирается ли суперверсия).
	if OS.get_environment("FIRST") != "":
		prefer = Array(OS.get_environment("FIRST").split(",", false)) + PREFER
	var sd := root.get_node("SaveData")
	sd._ready()
	sd.levels = {}
	for pair in perks.split(",", false):
		var kv := pair.split("=")
		sd.levels[kv[0]] = int(kv[1])
	sd.hero = hero
	if not sd.heroes.has(hero):
		sd.heroes.append(hero)
	# BOUGHT="mechanic,witch" — какие ещё герои куплены (ступени за покупку).
	for id in OS.get_environment("BOUGHT").split(",", false):
		if not sd.heroes.has(id):
			sd.heroes.append(id)
	sd.test_mode = false
	sd.tutorial_done = true
	sd._save()
	# Бот меряет баланс: таблички новых врагов ему не показываем.
	sd.seen_mobs = ["crab", "jellyfish", "crab_king", "squid", "puffer", "angler", "serpent", "kraken", "spark", "upgrade_1", "upgrade_2", "tip_shell", "tip_hearts", "tip_dark", "tip_goal", "tip_camp"]
	sd._save()
	sd.current_night = 97
	sortie = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	_close_intros(main)
	frames += 1
	if frames < 2:
		return false
	var t := frames / 60.0
	var away := Vector2.ZERO
	var me: Vector2 = main.player.global_position
	var danger := false
	for e: Node2D in main.enemies.get_children():
		var d := me.distance_to(e.global_position)
		if d < 170.0:
			danger = true
		if d < 260.0:
			away += (me - e.global_position) / maxf(d * d, 1.0)
	for p: Node2D in main.enemy_projectiles.get_children():
		var d := me.distance_to(p.global_position)
		if d < 120.0:
			away += (me - p.global_position) / maxf(d * d, 1.0) * 2.0
	var dir := away.normalized() if away.length() > 0.0005 else Vector2.ZERO
	if not danger:
		var best: Node2D = null
		var best_d := 420.0
		for g: Node2D in main.gems.get_children():
			var gd := me.distance_to(g.global_position)
			if gd < best_d:
				best_d = gd
				best = g
		if best:
			dir = (dir * 0.5 + me.direction_to(best.global_position)).normalized()
	if sortie:
		# Держится середины своей части; на привале берёт предмет и идёт дальше.
		dir += ((main.sortie.info().center as Vector2) - me) / 900.0 * 0.6
		if is_instance_valid(main.boss) and not _boss_at.has(main.sortie.part):
			_boss_at[main.sortie.part] = int(main.elapsed)
			_boss_t = int(main.elapsed)
		if main.sortie.resting and not _part_end.has(main.sortie.part):
			_part_end[main.sortie.part] = int(main.elapsed)
			_part_lvl[main.sortie.part] = main.level
		if main.hud._intro != null:
			main.hud._end_intro()
		_part = main.sortie.part
		if is_instance_valid(main.sortie._camp) and frames % 30 == 0:
			main.sortie._camp._go()
	else:
		dir += -me / 900.0 * 0.6
	# Красный круг удара босса: живой игрок из него выбегает.
	if is_instance_valid(main.boss) and main.boss._slam_warning >= 0.0:
		var sp: Vector2 = main.boss._slam_pos
		if me.distance_to(sp) < main.boss.slam_radius + 40.0:
			dir = (me - sp).normalized() if me != sp else Vector2.RIGHT
	# Бросок вожака (Морской змей): он замер и целится — живой игрок уходит вбок с линии броска.
	if is_instance_valid(main.boss) and main.boss._lunge >= 0.0 and me.distance_to(main.boss.global_position) < 460.0:
		var side: Vector2 = me.direction_to(main.boss.global_position).orthogonal()
		dir = side if main.sortie.island.walkable(me + side * 60.0) else -side
	main.joystick.vector = dir.normalized() if dir.length() > 0.05 else Vector2.RIGHT.rotated(t * 0.5) * 0.3

	if _hp_was >= 0 and main.player.hp < _hp_was:
		hit_by[_near] = hit_by.get(_near, 0) + 1
	# Кто ближе всех к герою: ранивший враг или клякса могут исчезнуть в том же кадре.
	_near = "?"
	var best := 120.0
	for n: Node2D in main.enemies.get_children() + main.enemy_projectiles.get_children():
		var d: float = me.distance_to(n.global_position) - (n.get("radius") if "radius" in n else 0.0)
		if d < best:
			best = d
			_near = n.scene_file_path.get_file().get_basename() if n.scene_file_path != "" else String(n.name)
			if n.has_meta("from"):
				_near = "spike"
	_hp_was = main.player.hp
	if is_instance_valid(main.boss):
		_slams = main.boss.slam_hits
		_phase = main.sortie.kraken_phase if sortie else 0
	if main._reviving:
		main._reviving = false
		main._finish(false)

	var slot := int(main.elapsed / 30.0)
	alive_max[slot] = maxi(alive_max.get(slot, 0), main.enemies.get_child_count())
	var menu: CanvasLayer = main.upgrade_menu
	if menu.visible:
		var buttons: Array = menu.get_node("Box/Choices").get_children().filter(
			func(b): return not b.is_queued_for_deletion())
		var choices: Array = menu.last_choices
		var pick := 0
		if choices.size() == buttons.size():
			var best_rank := 99
			for i in choices.size():
				var r := prefer.find(choices[i].id)
				if r >= 0 and r < best_rank:
					best_rank = r
					pick = i
		(buttons[pick] as Button).pressed.emit()

	if main._over:
		print("RESULT night=%d hero=%s perks=%s %s t=%d lvl=%d kills=%d hits=%d hp=%d/%d shells=%d" % [
			night_no, hero, perks if perks != "" else "-", "WIN" if main.won else "LOSE",
			int(main.elapsed), main.level, main.kills, main.hits_taken, main.player.hp, main.player.max_hp,
			main.shells_this_run], " by=", hit_by,
			(" dark=%d part=%d boss_at=%s part_end=%s lvl_at=%s super=%s" % [main.sortie.darkness(), _part, _boss_at, _part_end, _part_lvl,
				main.player.weapon_slot("harpoon").get("super", false)]) + (" slams=%d phase=%d" % [_slams, _phase]) if sortie else "", " alive=", alive_max)
		return true
	if frames > 60 * 900:
		print("RESULT night=%d hero=%s TIMEOUT boss_hp=%s" % [night_no, hero,
			str(main.boss.hp) if is_instance_valid(main.boss) else "-"])
		return true
	return false


## Таблички закрываются только касанием: проверка «касается» сама, чуть погодя.
func _close_intros(m) -> void:
	if not is_instance_valid(m):
		return
	for n in m.get_children():
		if n.get_script() and String(n.get_script().resource_path).get_file() in ["mob_intro.gd", "story_card.gd"] and n._t > 1.2:
			n.close()
	if m.hud._intro != null and Time.get_ticks_msec() - m.hud._intro_since > 1200:
		m.hud._end_intro()
