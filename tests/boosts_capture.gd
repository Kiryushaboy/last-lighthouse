extends Node
## Снимок своего второго оружия героя: HERO=keeper|mechanic|siren|witch, WEAPON=lantern|harpoon|lightning|bats.
## Кадр: user://boost_<герой>_<оружие>.png. Запуск: xvfb-run -a godot --path . --resolution 540x1170 res://tests/boosts_capture.tscn

func _ready() -> void:
	var hero := OS.get_environment("HERO") if OS.get_environment("HERO") != "" else "keeper"
	var weapon := OS.get_environment("WEAPON") if OS.get_environment("WEAPON") != "" else "lantern"
	TranslationServer.set_locale("ru")
	SaveData.hero = hero
	if not SaveData.heroes.has(hero):
		SaveData.heroes.append(hero)
	SaveData.levels = {}
	SaveData.current_night = Nights.SORTIE
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(4.5, false).timeout
	var p: Player = main.player
	p.max_hp = 99
	p.hp = 99
	main.upgrades_taken[weapon] = 1
	Upgrades.apply(weapon, p, 1)
	for w in p.weapons:  # в кадре работает только второе оружие
		if w.id != weapon:
			w.interval = 99.0
			w.cooldown = 99.0
		else:
			w.cooldown = 0.0
	main.spawn_timer.stop()
	for e in main.enemies.get_children():
		e.queue_free()
	for i in 6:  # крабы стоят кучкой выше героя и не умирают: видно сам буст
		var e_at := p.global_position + Vector2(-20, -175) + Vector2.RIGHT.rotated(TAU * i / 5.0) * (0.0 if i == 5 else 62.0)
		main._spawn_enemy(main.elapsed, "crab", e_at)
	await get_tree().process_frame
	for e in main.enemies.get_children():
		if e is Enemy:
			e.max_hp = 999
			e.hp = 999
			e.speed = 0.0
			e.contact_damage = 0
	main.spawn_timer.stop()
	await get_tree().create_timer(float(OS.get_environment("AFTER")) if OS.get_environment("AFTER") != "" else 1.0, false).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://boost_%s_%s.png" % [hero, weapon])
	get_tree().quit()
