extends Node
## Снимки вылазки для проверки глазами: старт на причале, бой, тьма, стена тьмы, вожак, привал, итог, меню.
## Запуск: xvfb-run -a godot --path . --resolution 540x1170 res://tests/sortie_capture.tscn
## Кадры: user://sortie/build1_*.png

var main: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://sortie")
	TranslationServer.set_locale(OS.get_environment("LANG_UI") if OS.get_environment("LANG_UI") != "" else "ru")
	if OS.get_environment("SHOT") == "menu":
		SaveData.tutorial_done = true
		var menu: Node = load("res://scenes/menu.tscn").instantiate()
		add_child(menu)
		await _wait_always(2.0)
		menu._daily.hide()
		menu._show_menu()
		await _wait_always(1.5)
		await _shot("0_menu")
		get_tree().quit()
		return
	SaveData.current_night = Nights.SORTIE
	# Таблички обучения здесь не снимаем (для них tests/intro_capture), остаётся только строка привала.
	SaveData.tutorial_done = true
	SaveData.seen_mobs = ["crab", "jellyfish", "crab_king", "spark", "upgrade_1", "upgrade_2", "tip_shell", "tip_hearts", "tip_dark", "tip_goal"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	await _shot("1_start")
	await _wait(4.0)
	main.joystick.vector = Vector2(-0.5, -1.0).normalized()
	await _wait(2.2)
	main.joystick.vector = Vector2.ZERO
	for i in 3:
		main.sortie.spawn_wave()
	await _wait(6.0)
	await _shot("2_fight")
	# Тьма 6: гуще волны, темнее края.
	main.sortie.dark_time = 6.0 * 60.0 + 1.0
	main.player._invulnerable = 99.0
	for i in 5:
		main.sortie.spawn_wave()
	await _wait(5.0)
	await _shot("3_dark6")
	# Камень закрывает от выстрелов: герой у камня.
	main.sortie.dark_time = 125.0
	# Стена тьмы у прохода в Глубь.
	main.player.global_position = Vector2(-15, SortieIsland.GATE_Y + 150.0)
	main.camera.reset_smoothing()
	await _wait(2.5)
	await _shot("4_gate")
	main.player.global_position = SortieIsland.C_B + Vector2(40, 60)
	main.camera.reset_smoothing()
	main.sortie.part_kills = 120
	await _wait(4.5)
	await _shot("5_boss")
	await _wait(4.0)
	await _shot("6_boss_close")
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	await _wait(1.2)
	await _shot("7_boss_down")
	var t := 0.0
	while not is_instance_valid(main.sortie._camp) and t < 12.0:
		if main.upgrade_menu.visible:
			var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
			(buttons[0] as Button).pressed.emit()
		await _wait_always(0.3)
		t += 0.3
	await _wait_always(1.6)
	await _shot("8_camp")
	if is_instance_valid(main.sortie._camp):
		main.sortie._camp._select(1)
		await _wait_always(0.6)
		await _shot("9_camp_pick")
		main.sortie._camp._go()
	await _wait_always(2.5)
	await _shot("10_end")
	get_tree().quit()


func _process(_d: float) -> void:
	_close_intros(main)
	# Выбор предмета не должен останавливать съёмку: берём первый.
	if main and main.upgrade_menu.visible and not main.upgrade_menu._picking:
		var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
		if not buttons.is_empty():
			(buttons[0] as Button).pressed.emit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func _wait_always(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://sortie/build1_%s.png" % name)
	print("кадр ", name)


## Таблички закрываются только касанием: проверка «касается» сама, чуть погодя.
func _close_intros(m) -> void:
	if not is_instance_valid(m):
		return
	for n in m.get_children():
		if n.get_script() and String(n.get_script().resource_path).ends_with("mob_intro.gd") and n._t > 1.2:
			n.close()
	if m.hud._intro != null and Time.get_ticks_msec() - m.hud._intro_since > 1200:
		m.hud._end_intro()
