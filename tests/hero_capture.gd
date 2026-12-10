extends Node
## Ролик боя с выбранным героем, чтобы посмотреть кадры ходьбы и атаки:
## HERO=keeper|mechanic|witch|siren|lamp|twins|screen xvfb-run -a godot --path . --resolution 720x1280 --fixed-fps 30 --write-movie /tmp/hero.avi res://tests/hero_capture.tscn
var main: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("ru")
	_run.call_deferred()

func _run() -> void:
	seed(7)
	var hero := OS.get_environment("HERO") if OS.has_environment("HERO") else "witch"
	SaveData.tutorial_done = true
	if hero == "screen":
		get_window().size = Vector2i(720, 1560)
		await get_tree().process_frame
		# Экран «Герои» с живыми портретами: HERO=screen, список медленно прокручивается.
		SaveData.shells = 1640
		var menu: Node = load("res://scenes/menu.tscn").instantiate()
		add_child(menu)
		await get_tree().create_timer(0.5).timeout
		menu._workshop.open("heroes")
		await get_tree().create_timer(1.2).timeout
		for id in ["mechanic", "witch", "siren", "lamp", "twins"]:
			menu._workshop._stage.show_hero(id)
			await get_tree().create_timer(2.4).timeout
		menu._workshop._choose("twins")
		await get_tree().create_timer(1.2).timeout
		menu._workshop._choose("twins")
		await get_tree().create_timer(1.5).timeout
		get_tree().quit()
		return
	SaveData.levels = {"hp": 6, "power": 2}
	SaveData.hero = hero
	if not SaveData.heroes.has(hero):
		SaveData.heroes.append(hero)
	SaveData.current_night = 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.3).timeout
	main.player.global_position = Vector2(150, 190)
	main.camera.zoom = Vector2(1.5, 1.5)
	var steps := [[Vector2.ZERO, 1.2], [Vector2(0.9, 0.3), 1.6], [Vector2(0.1, 1.0), 1.4], [Vector2.ZERO, 1.6], [Vector2(-1.0, -0.2), 1.6], [Vector2(-0.3, -1.0), 1.4], [Vector2.ZERO, 1.2]]
	for s in steps:
		main.joystick.vector = s[0]
		var pp: Vector2 = main.player.global_position
		for i in 3:
			main._spawn_enemy(main.elapsed, ["crab", "jellyfish", "crab"][i], pp + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(230.0, 330.0))
		if hero == "twins":
			for i in 2:
				main._spawn_enemy(main.elapsed, "crab", -pp + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(230.0, 300.0))
		await get_tree().create_timer(s[1]).timeout
	get_tree().quit()
