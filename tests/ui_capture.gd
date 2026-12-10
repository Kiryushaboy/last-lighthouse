extends Node
## Снимки всех экранов для обзора интерфейса.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 720x1280 res://tests/ui_capture.tscn
## Снимки — в user://ui/.

func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, wait := 1.4) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("user://ui/%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://ui")
	SaveData.tutorial_done = true
	SaveData.shells = 1340
	for i in 8:
		SaveData.stars[i] = 3 if i < 5 else 2
	SaveData.daily = {}
	Daily.claim_streak()
	# Самый первый запуск: обучение ещё не пройдено.
	SaveData.tutorial_done = false
	var first: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(first)
	await _shot("00_menu_first_run", 2.0)
	first.queue_free()
	await get_tree().process_frame
	SaveData.tutorial_done = true
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await _shot("01_menu", 2.0)
	menu._select(7)
	await _shot("01b_menu_replay", 0.6)
	menu._go_home()
	menu._turn(1, false)
	await _shot("01c_menu_next_chapter", 0.8)
	menu._turn(-2, false)
	await _shot("01d_menu_done_chapter", 0.8)
	for ch in [3, 4, 5, 6, 7, 8, 9]:
		menu._page = ch - 1
		menu._turn(1, false)
		await _shot("01e_menu_ch%d" % ch, 0.6)
	menu._turn(1, false)
	await _shot("01f_menu_endless", 0.8)
	menu._go_home()
	menu._refresh()
	if OS.get_environment("MENU_ONLY") == "1":
		get_tree().quit()
		return
	menu._on_settings_pressed()
	await _shot("01g_settings", 0.8)
	menu._settings_back.pressed.emit()
	menu._workshop.open("perks")
	await _shot("02_workshop_perks")
	menu._workshop._switch("heroes")
	await _shot("03_workshop_heroes")
	menu._workshop._stage.show_hero("witch")
	menu._workshop._choose("witch")
	await _shot("03b_hero_confirm")
	menu._workshop._switch("chest")
	await _shot("04_workshop_shop")
	menu._workshop.close()
	menu._open_daily()
	await _shot("05_daily")
	menu.queue_free()
	await get_tree().process_frame
	SaveData.current_night = 8
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _shot("07_hud_banner", 1.0)
	await _shot("08_hud", 6.0)
	game._offer_upgrade()
	await _shot("09_upgrade")
	game.upgrade_menu.hide()
	get_tree().paused = false
	game._open_pause()
	await _shot("10_pause")
	game._close_pause()
	game._finish(true)
	await _shot("11_end", 2.5)
	get_tree().quit()
