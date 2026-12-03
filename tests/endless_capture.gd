extends Node
## Снимки бесконечной ночи: страница на карте, бой, итог.
## Снимки в user://endless/. Проверяет, что «∞» открывается и бой запускается (TEST_MODE=1 — тестовый режим).
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 720x1280 res://tests/endless_capture.tscn

func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, wait := 1.4) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("user://endless/%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	TranslationServer.set_locale("ru")
	DirAccess.make_dir_recursive_absolute("user://endless")
	SaveData.tutorial_done = true
	if OS.get_environment("TEST_MODE") == "1":
		SaveData.test_mode = true
	else:
		for i in 30:
			SaveData.stars[i] = 3
	for i in 10:
		Settings.mark_story_seen(Story.chapter_id(i))
	var map: Node = load("res://scenes/map.tscn").instantiate()
	add_child(map)
	await _shot("01_map")
	for i in 20:
		map._turn(1)
	await _shot("02_map_endless")
	print("go disabled=", map._go.disabled, " selected=", map._selected)
	# Сцену меняем как в игре, но снимающий узел не должен пропасть вместе со старой сценой.
	map.reparent(get_tree().root)
	get_tree().current_scene = map
	map._start()
	await _shot("03_after_start", 3.0)
	print("scene=", get_tree().current_scene.scene_file_path if get_tree().current_scene else "none")
	await _shot("04_game", 20.0)
	var game: Node = get_tree().current_scene
	if game and game.has_method("_finish"):
		game.elapsed = 400.0
		game._finish(false)
		await _shot("05_end", 2.5)
	get_tree().quit()
