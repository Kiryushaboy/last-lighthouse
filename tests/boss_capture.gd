extends Node
## Снимки заставки ночи (длинное название) и победы над боссом.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 540x1170 res://tests/boss_capture.tscn
## Снимки — в user://boss/.

func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, wait := 1.0) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("user://boss/%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://boss")
	SaveData.tutorial_done = true
	SaveData.levels = {"hp": 8, "power": 6}
	SaveData.current_night = 15  # «Ночь 16 · Бронированный риф»
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("01_banner", 1.2)
	main.queue_free()
	await get_tree().process_frame
	SaveData.current_night = 17  # «Морской змей», босс
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("02_boss_banner", 1.2)
	main.elapsed = 149.0
	await _shot("03_boss_came", 3.0)
	await _shot("04_boss_fight", 3.0)
	main.boss.hit(99999)
	await _shot("05_boss_down", 0.8)
	await _shot("06_dawn", 3.0)
	get_tree().quit()
