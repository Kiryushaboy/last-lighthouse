extends Node
## Снимки «Маяка» (сборка 3 вылазки) для проверки глазами: табличка части, бой у маяка,
## табличка Кракена, три фазы Кракена (удар щупальцем с малым кругом, подмога, свет маяка), победа и итог.
## Запуск: XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 540x1170 res://tests/mayak_capture.tscn
## Кадры: user://mayak/*.png

var main: Node
var hold := false  ## табличку Кракена не закрывать, пока не снята


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://mayak")
	TranslationServer.set_locale(OS.get_environment("LANG_CODE") if OS.get_environment("LANG_CODE") != "" else "ru")
	SaveData.tutorial_done = true
	SaveData.clear_sortie()
	SaveData.seen_mobs = ["crab", "jellyfish", "crab_king", "squid", "puffer", "angler", "serpent", "spark",
		"upgrade_1", "upgrade_2", "tip_shell", "tip_hearts", "tip_dark", "tip_goal", "tip_camp"]
	SaveData.current_night = Nights.SORTIE
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_always(1.0)
	main.hud._end_intro()
	main.player._invulnerable = 999.0
	# Берег и Глубь пропускаем: вожаки выходят и сразу падают.
	for kills in [200, 400]:
		main.sortie.part_kills = kills
		await _until(func(): return is_instance_valid(main.boss), 6.0)
		await _wait(3.5)
		if is_instance_valid(main.boss):
			main.boss.hit(99999)
		await _until(func(): return is_instance_valid(main.sortie._camp), 15.0)
		await _wait_always(1.2)
		main.sortie._camp._go()
		await _wait_always(1.0)
	main.player._invulnerable = 999.0
	main.sortie.dark_time = 6.0 * 60.0 + 20.0
	await _wait_always(0.5)
	await _shot("1_mayak_intro")
	main.hud._end_intro()
	# Бой на подходе к маяку.
	main.sortie.part_time = 60.0
	main.joystick.vector = Vector2(0.0, -1.0)
	await _wait(1.6)
	main.joystick.vector = Vector2.ZERO
	for i in 4:
		main.sortie.spawn_wave()
	main.sortie._spawn_elite()
	await _wait(2.5)
	await _shot("2_mayak_fight")
	# Кракен просыпается у башни.
	hold = true
	main.sortie.part_kills = 150
	await _until(func(): return main.get_children().any(func(n): return n is MobIntro), 6.0)
	await _wait_always(1.0)
	await _shot("3_kraken_intro")
	hold = false
	await _until(func(): return not main._boss_flying, 6.0)
	main.player._invulnerable = 999.0
	# Фаза 1: удар щупальцем, малый круг под героем.
	main.boss.global_position = main.player.global_position + Vector2(40, -260)
	main.boss._slam_timer = 0.0
	await _until(func(): return main.boss._slam_warning >= 0.6, 5.0)
	await _shot("4_phase1_slam")
	# Фаза 2: ниже 60% — кальмары и щупальца чаще.
	main.boss.hit(int(main.boss.max_hp * 0.42))
	await _wait(2.2)
	await _shot("5_phase2_summon")
	# Фаза 3: ниже 30% загорается маяк.
	main.boss.hit(int(main.boss.max_hp * 0.3))
	await _wait(0.9)
	await _shot("6_beacon_lit")
	for i in 3:
		main.sortie.spawn_wave()
	await _wait(2.6)
	await _shot("7_in_the_light")
	main.boss.hit(99999)
	await _wait(1.0)
	await _shot("8_kraken_down")
	await _until(func(): return main._over, 10.0)
	await _wait_always(1.5)
	await _shot("9_end")
	print("итог: фаза ", main.sortie.kraken_phase, " маяк ", main.sortie.lit, " победа ", main.won)
	get_tree().quit()


func _process(_d: float) -> void:
	if not hold:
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
	get_viewport().get_texture().get_image().save_png("user://mayak/%s.png" % name)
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
