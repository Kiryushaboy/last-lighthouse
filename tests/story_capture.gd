extends Node
## Снимки сюжета Причала: вступление, «вожак повержен» со строкой сюжета, запись журнала у костра,
## финал после Кракена, итог поражения. Таблички сюжета здесь не закрываются сами: снимаем их открытыми.
## Запуск: xvfb-run -a godot --path . --resolution 540x1170 res://tests/story_capture.tscn
## LANG_UI=en — английский. Кадры: user://story/<язык>_*.png

var main: Node
var _lang := "ru"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://story")
	_lang = OS.get_environment("LANG_UI") if OS.get_environment("LANG_UI") != "" else "ru"
	TranslationServer.set_locale(_lang)
	SaveData.current_night = Nights.SORTIE
	SaveData.tutorial_done = true
	SaveData.seen_mobs = ["crab", "jellyfish", "crab_king", "spark", "upgrade_1", "upgrade_2", "tip_shell", "tip_hearts", "tip_dark", "tip_goal", "tip_camp"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_always(1.6)
	await _shot("1_intro")
	_close_story()
	await _wait_always(0.3)
	if main.hud._intro != null:
		main.hud._end_intro()
	if _lang != "ru":
		await _wait_always(0.2)
		await _journal_only()
		get_tree().quit()
		return
	main.player._invulnerable = 999.0
	main.player.global_position = SortieIsland.C_B + Vector2(40, 60)
	main.camera.reset_smoothing()
	main.sortie.part_kills = 199
	main.sortie.on_enemy_killed()
	await _wait(4.0)
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	await _wait(0.9)
	await _shot("2_boss_down")
	var t := 0.0
	while not is_instance_valid(main.sortie._camp) and t < 12.0:
		await _wait_always(0.3)
		t += 0.3
	await _wait_always(2.6)
	await _shot("3_journal")
	_close_story()
	await _wait_always(0.5)
	main.sortie._camp._go()
	await _wait_always(1.5)
	if main.hud._intro != null:
		main.hud._end_intro()
	main.sortie.light_beacon()
	await _wait(1.5)
	main.story_card("story_final", tr("Причал"), Story.FINAL)
	await _wait_always(1.6)
	await _shot("4_final")
	_close_story()
	await _wait_always(0.5)
	main.player._invulnerable = 0.0
	main._finish(false)
	await _wait_always(1.5)
	await _shot("5_defeat")
	get_tree().quit()


## Английская проверка: вступление уже снято, ещё одна запись журнала поверх боя.
func _journal_only() -> void:
	main.story_card("story_journal_2", tr("Журнал смотрителя · запись %d") % 2, [Story.JOURNAL[1]], "", true)
	await _wait_always(1.6)
	await _shot("2_journal")


func _process(_d: float) -> void:
	if main and main.upgrade_menu.visible and not main.upgrade_menu._picking:
		var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
		if not buttons.is_empty():
			(buttons[0] as Button).pressed.emit()
	if main:
		for n in main.get_children():
			if n is MobIntro and n._t > 1.2:
				n.close()


func _close_story() -> void:
	for n in main.get_children():
		if n is StoryCard:
			n.close()


func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func _wait_always(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://story/%s_%s.png" % [_lang, name])
	print("кадр ", name)
