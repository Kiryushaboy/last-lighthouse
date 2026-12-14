extends Node
## Снимки «Глуби» (сборка 2 вылазки) для проверки глазами: табличка Глуби, бой с элитными,
## удильщик, «Шквал гарпунов», Морской змей и его бросок, второй привал, итог, продолжение с привала.
## Запуск: XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 540x1170 res://tests/glub_capture.tscn
## Кадры: user://glub/*.png

var main: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://glub")
	TranslationServer.set_locale("ru")
	SaveData.tutorial_done = true
	SaveData.clear_sortie()
	SaveData.seen_mobs = []  # таблички новых врагов: Глубь и Змей тоже должны их показать
	SaveData.current_night = Nights.SORTIE
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_always(1.0)
	main.hud._end_intro()
	main.player._invulnerable = 999.0
	# Берег пропускаем: вожак сразу выходит и падает.
	main.sortie.part_kills = 200
	await _wait(3.5)
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	await _until(func(): return is_instance_valid(main.sortie._camp), 15.0)
	await _wait_always(1.2)
	main.sortie._camp._go()
	await _wait_always(1.0)
	await _shot("1_glub_intro")
	main.hud._end_intro()
	main.player._invulnerable = 999.0
	# Глубь, середина части: тьма 3, все виды уже выходят.
	main.sortie.part_time = 100.0
	main.sortie.dark_time = 3.0 * 60.0 + 30.0
	main.joystick.vector = Vector2(0.2, -1.0).normalized()
	await _wait(2.5)
	main.joystick.vector = Vector2.ZERO
	for i in 4:
		main.sortie.spawn_wave()
	main.sortie._spawn_elite()
	var hp: Vector2 = main.player.global_position
	main._spawn_enemy(main.elapsed, "angler", hp + Vector2(150, -140), true)
	main._spawn_enemy(main.elapsed, "crab", hp + Vector2(-170, -60), true)
	main._spawn_enemy(main.elapsed, "squid", hp + Vector2(120, 230))
	main._spawn_enemy(main.elapsed, "puffer", hp + Vector2(-150, 200))
	await _wait(3.0)
	await _shot("2_glub_fight")
	# Суперверсия: гарпуны 5 уровня + «Рог».
	main.upgrades_taken["multishot"] = 1
	Upgrades.apply("multishot", main.player, 1)
	for lvl in range(main.upgrades_taken.get("harpoon", 1) + 1, 6):
		main.upgrades_taken["harpoon"] = lvl
		Upgrades.apply("harpoon", main.player, lvl)
	main.check_super()
	await _wait_always(0.5)
	await _shot("3_super_banner")
	await _wait(3.0)
	for i in 3:
		main.sortie.spawn_wave()
	await _wait(1.6)
	await _shot("4_super_fire")
	# Морской змей.
	main.sortie.part_kills = 400
	await _until(func(): return is_instance_valid(main.boss), 5.0)
	await _wait(3.2)
	await _shot("5_serpent")
	main.boss.global_position = main.player.global_position + Vector2(0, -330)
	main.boss._lunge_cd = 0.0
	await _until(func(): return main.boss._lunge >= 0.0, 4.0)
	await _wait(0.35)
	await _shot("6_serpent_aim")
	await _wait(0.55)
	await _shot("7_serpent_lunge")
	main.boss.hit(99999)
	await _until(func(): return is_instance_valid(main.sortie._camp), 15.0)
	await _wait_always(1.6)
	await _shot("8_camp2")
	print("сохранено: ", SaveData.sortie_run.keys())
	main.sortie._camp._go()
	await _wait_always(2.5)
	await _shot("9_end")
	# Меню: вылазка сохранена на привале — спросить, продолжить ли.
	SaveData.save_sortie({"v": 1, "hero": "keeper", "part": 1, "dark_time": 330.0, "elapsed": 340.0, "kills": 690,
		"level": 12, "xp": 3, "shells": 80, "taken": {"harpoon": 5, "multishot": 1, "damage": 2, "lantern": 2},
		"hp": 4, "max_hp": 5, "choices": ["damage", "speed", "lantern"]})
	get_tree().paused = false
	main.queue_free()
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await _wait_always(2.0)
	menu._daily.hide()
	menu._show_menu()
	await _wait_always(0.6)
	menu._on_play()
	await _wait_always(1.0)
	await _shot("10_resume_dialog")
	# Продолжение: сразу у второго костра, предметы и сердца прежние.
	SaveData.resume_sortie = true
	SaveData.current_night = Nights.SORTIE
	menu.queue_free()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_always(3.0)
	await _shot("11_resumed_camp")
	print("после продолжения: уровень ", main.level, " сердца ", main.player.hp, "/", main.player.max_hp,
		" предметы ", main.upgrades_taken, " шквал ", main.player.weapon_slot("harpoon").get("super", false))
	get_tree().quit()


func _process(_d: float) -> void:
	_close_intros(main)
	if main and is_instance_valid(main) and main.upgrade_menu.visible and not main.upgrade_menu._picking:
		var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
		if not buttons.is_empty():
			(buttons[0] as Button).pressed.emit()


func _until(f: Callable, limit: float) -> void:
	var t := 0.0
	while not f.call() and t < limit:
		await _wait_always(0.1)
		t += 0.1


func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func _wait_always(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://glub/%s.png" % name)
	print("кадр ", name)


## Таблички закрываются только касанием: проверка «касается» сама, чуть погодя.
func _close_intros(m: Node) -> void:
	if m == null or not is_instance_valid(m):
		return
	for n in m.get_children():
		if n.get_script() and String(n.get_script().resource_path).ends_with("mob_intro.gd") and n._t > 1.2:
			n.close()
	if m.hud._intro != null and Time.get_ticks_msec() - m.hud._intro_since > 1200:
		m.hud._end_intro()
