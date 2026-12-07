extends Node
## Скриншоты для страницы в Google Play: бой в разных главах, босс, улучшения, карта, герои, задания дня.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1080x1920x24" godot --path . --resolution 1080x1920 res://tests/store_capture.tscn
## LANG_EN=1 — английская версия. Снимки — в user://store/<ru|en>/.

var _dir := ""


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, wait := 1.4) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, name])
	print("снимок ", name)


func _run() -> void:
	var en := OS.get_environment("LANG_EN") == "1"
	TranslationServer.set_locale("en" if en else "ru")
	_dir = "user://store/" + ("en" if en else "ru")
	DirAccess.make_dir_recursive_absolute(_dir)
	SaveData.tutorial_done = true
	SaveData.shells = 2480
	SaveData.heroes = ["keeper", "mechanic", "witch", "siren"]
	for i in 21:
		SaveData.stars[i] = 3 if i % 4 else 2
	for i in 10:
		Settings.mark_story_seen(Story.chapter_id(i))
	SaveData.daily = {}
	Daily.claim_streak()

	# Бой: глава, герой, взятые улучшения, сколько секунд ночи «прошло».
	await _battle("01_battle", 4, "keeper", ["multishot", "multishot", "damage", "fire_rate", "pierce"], 120.0)
	await _battle("02_boss", 17, "mechanic", ["damage", "damage", "fire_rate", "multishot"], 140.0, true)
	await _battle("03_ice", 20, "witch", ["multishot", "multishot", "damage", "fire_rate"], 110.0)
	await _battle("04_upgrade", 26, "siren", ["damage", "fire_rate", "shield"], 90.0, false, true)
	await _battle("05_reef", 31, "siren", ["damage", "damage", "fire_rate", "multishot"], 120.0)

	var map: Node = load("res://scenes/map.tscn").instantiate()
	add_child(map)
	await _shot("06_map")
	map.queue_free()
	await get_tree().process_frame

	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await _shot("07_menu", 2.0)
	menu._workshop.open("heroes")
	await _shot("08_heroes")
	menu._workshop.close()
	menu._open_daily()
	await _shot("09_daily")
	menu.queue_free()
	await get_tree().process_frame
	get_tree().quit()


func _battle(name: String, night: int, hero: String, ups: Array, at: float, boss := false, upgrade := false) -> void:
	SaveData.hero = hero
	SaveData.current_night = night
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	# Герой на снимке не погибает, а сердца на экране остаются обычными.
	game.player.health_changed.disconnect(game.hud.set_health)
	game.player.died.disconnect(game._on_player_died)
	game.hud.set_health(4, 5)
	game.player._invulnerable = 999.0
	for id in ups:
		game.upgrades_taken[id] = game.upgrades_taken.get(id, 0) + 1
		Upgrades.apply(id, game.player, game.upgrades_taken[id])
	game.level = ups.size() + 4
	game.xp_to_next = game.xp_needed(game.level)
	game.xp = int(game.xp_to_next * 0.6)
	var xp_shown := Vector2i(game.xp, game.xp_to_next)
	game.xp_to_next = 1 << 30  # без новых уровней посреди съёмки
	game.elapsed = at
	# Сразу толпа врагов вокруг, как к середине ночи.
	for i in 55:
		var p: Vector2 = game.player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(260.0, 720.0)
		game._spawn_enemy(at, "", p.clamp(game.ARENA.position, game.ARENA.end))
	game.boss_at = at + 7.0 if boss else -1.0
	# Герой ходит кругами, чтобы враги собирались вокруг.
	var t := 0.0
	var steps := 7.5 if boss else 9.0
	while t < steps:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		if not get_tree().paused:
			game.joystick.vector = Vector2.RIGHT.rotated(t * 0.9) * 0.55
		game.player._invulnerable = 999.0
	game.hud.set_xp(xp_shown.x, xp_shown.y, game.level)
	if boss:
		# Заставка босса: камера на нём, имя ударом.
		await _shot(name + "_intro", 0.9)
		await get_tree().create_timer(4.0, true, false, true).timeout
		game.hud.set_xp(xp_shown.x, xp_shown.y, game.level)
		await _shot(name, 0.4)
	elif upgrade:
		game.xp_to_next = xp_shown.y
		game._pending_levels = 1
		game._offer_upgrade()
		await _shot(name, 1.2)
	else:
		await _shot(name, 0.4)
	get_tree().paused = false
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
