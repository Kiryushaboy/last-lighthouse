extends Node
## Снимки мастерской 0.56.0 в вылазке: «Сборы в дорогу» после таблички, 4 варианта и «Перебор»,
## привал с четырьмя предметами, лечением «Тёплого костра» и кнопкой перебора.
## Запуск: xvfb-run -a godot --path . --resolution 720x1560 res://tests/perks_capture.tscn
## Кадры: user://perks/*.png

var main: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://perks")
	TranslationServer.set_locale("ru")
	SaveData.current_night = Nights.SORTIE
	SaveData.tutorial_done = true
	SaveData.seen_mobs = ["crab", "jellyfish", "crab_king", "spark", "upgrade_1", "upgrade_2", "tip_shell",
		"tip_hearts", "tip_dark", "tip_goal", "story_intro"]
	SaveData.levels = {"heart": 2, "pack": 1, "fourth": 1, "reroll": 2, "camp": 2, "xp": 3, "boss": 3}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_always(1.5)
	if main.hud._intro != null:
		main.hud._end_intro()
	await _wait_always(1.2)
	await _shot("1_pack")
	main.upgrade_menu.reroll_pressed.emit()
	await _wait_always(1.0)
	await _shot("2_pack_reroll")
	var buttons: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
	(buttons[0] as Button).pressed.emit()
	await _wait_always(1.0)
	main.player._invulnerable = 999.0
	main.sortie.part_kills = 400
	await _wait(6.0)
	if is_instance_valid(main.boss):
		main.boss.hit(99999)
	var t := 0.0
	while not is_instance_valid(main.sortie._camp) and t < 15.0:
		if main.upgrade_menu.visible:
			var b: Array = main.upgrade_menu.get_node("Box/Choices").get_children()
			(b[0] as Button).pressed.emit()
		await _wait_always(0.3)
		t += 0.3
	await _wait_always(2.0)
	for n in get_tree().root.find_children("*", "StoryCard", true, false):
		n.queue_free()
	await _wait_always(0.5)
	await _shot("3_camp")
	if is_instance_valid(main.sortie._camp):
		main.sortie._camp._reroll()
		await _wait_always(1.0)
		await _shot("4_camp_reroll")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait_always(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://perks/%s.png" % name)
	print("снимок ", name)
