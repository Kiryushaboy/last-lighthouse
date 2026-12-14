extends Node
## Снимки маскота Анемони в игре: знакомство, реплика на табличке врага, пасхалка (выглянула,
## «Ой!», поймали), привал после вожака и итог вылазки.
## Запуск: XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 res://tests/anya_capture.tscn
## Кадры: user://anya/*.png. LANG_UI=en — английский.

var main: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://anya")
	TranslationServer.set_locale(OS.get_environment("LANG_UI") if OS.get_environment("LANG_UI") != "" else "ru")
	SaveData.tutorial_done = true
	SaveData.seen_mobs = ["spark", "tip_shell", "tip_goal", "tip_dark", "tip_hearts", "story_intro"]
	for i in Story.JOURNAL.size():
		SaveData.seen_mobs.append("story_journal_%d" % (i + 1))
	SaveData.current_night = Nights.SORTIE
	SortieRun.force_peek = true
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await _wait_always(1.2)
	main.hud._end_intro()  # табличка задания: «нажмите, чтобы начать»
	await _wait(1.0)
	main.player._invulnerable = 999.0
	await _wait(2.6)
	await _shot("1_hello")
	await _until_intro(12.0)
	await _shot("2_crab")
	await _close_intro()
	var t := 0.0
	while _peek() == null and t < 15.0:
		await _wait(0.2)
		t += 0.2
	await _wait(0.8)
	await _shot("3_peek")
	var peek := _peek()
	if peek:
		main.player.global_position = peek.global_position.move_toward(main.player.global_position, 130.0)
		await _wait(0.35)
		await _shot("4_oy")
		await _wait(0.6)
		main.player.global_position = peek.global_position
		await _wait(0.45)
		await _shot("5_caught")
	await _wait(1.5)
	main.sortie.part_kills = 9999
	t = 0.0
	while not is_instance_valid(main.boss) and t < 10.0:
		await _wait_always(0.2)
		t += 0.2
	await _wait_always(3.0)
	for c in main.get_children():
		if c is MobIntro:
			c.close()
	await _wait_always(2.0)
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	t = 0.0
	while not is_instance_valid(main.sortie._camp) and t < 14.0:
		if main.upgrade_menu.visible:
			var rows: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
			(rows[0] as Button).pressed.emit()
		await _wait_always(0.3)
		t += 0.3
	await _wait_always(2.4)
	await _shot("6_camp")
	main.sortie._camp.queue_free()
	main._finish(false)
	await _wait_always(2.5)
	await _shot("7_end")
	get_tree().quit()


## Под xvfb окно теряет фокус, и игра сама встаёт на паузу: снимаем её.
func _process(_delta: float) -> void:
	if is_instance_valid(main) and main.pause_menu.visible:
		main._close_pause()


func _peek() -> AnyaPeek:
	for c in main.gems.get_children():
		if c is AnyaPeek:
			return c
	return null


func _until_intro(limit: float) -> void:
	var t := 0.0
	while not main._intro_open and t < limit:
		await _wait_always(0.1)
		t += 0.1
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
	get_viewport().get_texture().get_image().save_png("user://anya/%s.png" % name)
	print("кадр ", name)
