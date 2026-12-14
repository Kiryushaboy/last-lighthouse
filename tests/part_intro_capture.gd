extends Node
## Табличка задания «Вылазка · …»: на старте после сюжета и при входе в следующую часть,
## когда в тот же миг взята суперверсия (надпись «Суперверсия!» не должна прятать текст таблички).
## xvfb-run -a godot --path . --resolution 540x1170 res://tests/part_intro_capture.tscn → user://intro_bug/*.png
var main: Node

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://intro_bug")
	TranslationServer.set_locale("ru")
	SaveData.current_night = Nights.SORTIE
	SaveData.tutorial_done = true
	SaveData.seen_mobs = ["crab", "jellyfish", "crab_king", "spark", "upgrade_1", "upgrade_2", "tip_shell", "tip_hearts", "tip_dark", "tip_goal"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0, true).timeout
	await _shot("story")
	for n in main.get_children():
		if n is StoryCard:
			n.close()
	for t in [0.05, 0.1, 0.3, 1.0]:
		await get_tree().create_timer(t, true).timeout
		await _shot("start_%s" % t)
	main.hud._end_intro()
	await get_tree().create_timer(1.0, true).timeout
	await _shot("fight")
	main.hud.show_boss_banner(tr("Суперверсия!"), "test")
	main.sortie._start_part(1)
	for t in [0.05, 0.3, 1.0, 2.5]:
		await get_tree().create_timer(t, true).timeout
		await _shot("part2_%s" % t)
	main.hud._end_intro()
	await get_tree().create_timer(0.8, true).timeout
	await _shot("part2_after")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://intro_bug/%s.png" % n)
