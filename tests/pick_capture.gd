extends Node
## Снимок экрана выбора предмета: оружие героя 3 ур., одно амулет-место занято.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 720x1280 res://tests/pick_capture.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://ui")
	SaveData.tutorial_done = true
	SaveData.current_night = 2
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().create_timer(1.0).timeout
	game.upgrades_taken["harpoon"] = 3
	game.upgrades_taken["damage"] = 1
	var choices := [Upgrades.info("lightning"), Upgrades.info("harpoon"), Upgrades.info("fire_rate")]
	get_tree().paused = true
	game.upgrade_menu.show_choices(choices, game.upgrades_taken, game.player)
	await get_tree().create_timer(1.6, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("user://ui/pick.png")
	get_tree().quit()
