extends Node
## Снимки обучения по ходу вылазки: подсказка движения, таблички краба, медузы и вожака, первое меню и итог.
## Запуск: XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 res://tests/intro_capture.tscn
## Кадры: user://intro/*.png. LANG_UI=en — английский.

var main: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://intro")
	TranslationServer.set_locale(OS.get_environment("LANG_UI") if OS.get_environment("LANG_UI") != "" else "ru")
	SaveData.tutorial_done = false
	SaveData.seen_mobs = []
	SaveData.current_night = Nights.SORTIE
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE  # как в игре: на паузе бой и камера стоят
	add_child(main)
	await _wait(1.6)
	await _shot("1_move_hint")
	main.joystick.vector = Vector2(0.2, -1.0).normalized()
	await _wait(1.2)
	main.joystick.vector = Vector2.ZERO
	await _until_intro(12.0)
	await _shot("2_crab")
	await _close_intro()
	# Первая искра: табличка «Опыт» с подсветкой полосы сверху.
	for e in main.enemies.get_children():
		e.queue_free()
	main._spawn_gem(main.player.global_position + Vector2(70, -140), 1)
	main._intro_next = 0.0
	await _until_intro(6.0)
	await _shot("2a_spark")
	await _close_intro()
	# Первый выбор улучшения с подсказкой, потом строка про ракушку.
	main._add_xp(20)
	await _wait_always(1.3)
	await _shot("2b_upgrade")
	var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
	(buttons[0] as Button).pressed.emit()
	await _wait_always(0.5)
	while main.upgrade_menu.visible:
		buttons = main.upgrade_menu.get_node("Box/Choices").get_children()
		(buttons[0] as Button).pressed.emit()
		await _wait_always(0.5)
	main._spawn_gem(main.player.global_position + Vector2(-80, -150), 1, true)
	await _wait(1.0)
	await _shot("2c_tip")
	main._intro_next = 0.0
	var p: Vector2 = main.player.global_position
	main._spawn_enemy(main.elapsed, "jellyfish", p + Vector2(-90, -180))
	await _until_intro(6.0)
	await _shot("3_jellyfish")
	await _close_intro()
	main.player._invulnerable = 99.0
	main.player.global_position = SortieIsland.C_B + Vector2(40, 60)
	main.camera.reset_smoothing()
	main.sortie.part_kills = 9999
	await _until_intro(15.0)
	await _shot("4_boss")
	await _close_intro()
	await _wait_always(1.5)
	await _shot("5_after")
	# Первый привал: строка-подсказка у костра.
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	var t := 0.0
	while not is_instance_valid(main.sortie._camp) and t < 14.0:
		if main.upgrade_menu.visible:
			var rows: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
			(rows[0] as Button).pressed.emit()
		await _wait_always(0.3)
		t += 0.3
	await _wait_always(2.2)
	await _shot("5b_camp")
	main._finish(false)
	await _wait_always(2.5)
	await _shot("6_end")
	get_tree().quit()


## Ждём, пока на экране появится табличка (и проявится).
func _until_intro(limit: float) -> void:
	var t := 0.0
	while not main._intro_open and t < limit:
		await _wait_always(0.1)
		t += 0.1
	print("табличка: ", main._intro_open, " через ", t)
	await _wait_always(0.6)


func _close_intro() -> void:
	for c in main.get_children():
		if c is MobIntro:
			c.close()
	await _wait_always(0.5)


func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func _wait_always(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://intro/%s.png" % name)
	print("кадр ", name)
