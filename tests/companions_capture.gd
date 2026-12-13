extends Node
## Снимок буста «Спутники» у героя: HERO=keeper|mechanic|siren|witch|lamp. Кадр: user://companions_<герой>.png
## Запуск: xvfb-run -a godot --path . --resolution 540x1170 res://tests/companions_capture.tscn

func _ready() -> void:
	var hero := OS.get_environment("HERO") if OS.get_environment("HERO") != "" else "keeper"
	TranslationServer.set_locale("ru")
	SaveData.hero = hero
	if not SaveData.heroes.has(hero):
		SaveData.heroes.append(hero)
	SaveData.current_night = 0 if hero == "siren" else Nights.SORTIE  # Сирены в вылазке пока нет
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(4.5, false).timeout
	var p: Player = main.player
	p.max_hp = 99
	p.hp = 99
	if not p.has_weapon("bats"):
		main.upgrades_taken["bats"] = 1
		Upgrades.apply("bats", p, 1)
	for w in p.weapons:  # в кадре работают только спутники
		if w.id != "bats":
			w.interval = 99.0
			w.cooldown = 99.0
	for i in 5:
		main._spawn_enemy(main.elapsed, "crab", p.global_position + Vector2.RIGHT.rotated(0.6 + i * 1.3) * 240.0)
	await get_tree().create_timer(0.75, false).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://companions_%s.png" % hero)
	get_tree().quit()
