extends Node
## Ролик вкладки «Сундук»: сундук на сцене, открытие с места, только по касаниям.
## CHEST_DAY=0..3 — сколько сундуков уже открыто сегодня; SHOT=путь.png — один снимок вкладки вместо ролика.
## xvfb-run -a godot --path . --resolution 720x1560 --fixed-fps 30 --write-movie /tmp/c.avi res://tests/chest_stage_capture.tscn

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	seed(3)
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	get_window().size = Vector2i(720, int(OS.get_environment("H")) if OS.has_environment("H") else 1560)
	await get_tree().process_frame
	SaveData.tutorial_done = true
	SaveData.shells = 35
	var done := int(OS.get_environment("CHEST_DAY")) if OS.has_environment("CHEST_DAY") else 0
	SaveData.chest_day = Daily.today()
	SaveData.chest_count = done
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.5).timeout
	menu._workshop.open("chest")
	if OS.has_environment("SHOT"):
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
		get_tree().quit()
		return
	await get_tree().create_timer(3.2).timeout
	if done >= 3:
		get_tree().quit()
		return
	# Игрок посмотрел ролик: сундук оживает на месте и ждёт касаний.
	var amount := 17
	SaveData.shells += amount
	SaveData.chest_count = done + 1
	menu._workshop._play_chest({"amount": amount, "tier": done, "from_tier": done})
	var c: ChestOpening = menu._workshop.get_child(menu._workshop.get_child_count() - 1)
	for t in [6.0, 1.3, 1.3]:
		await get_tree().create_timer(t).timeout
		c._tap()
	await get_tree().create_timer(7.0).timeout
	c._close()
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
