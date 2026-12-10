extends Node
## Ролик нижней панели и вкладок Магазина: плашка активной вкладки переезжает.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 --fixed-fps 30 --write-movie /tmp/nav.avi res://tests/nav_capture.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("ru")
	SaveData.tutorial_done = true
	SaveData.shells = 1640
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	# Окно «Каждый день» открывается само: закрываем, чтобы было видно меню с панелью.
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		if menu._daily.visible:
			await get_tree().create_timer(0.3).timeout
			menu._daily.close()
			break
	await get_tree().create_timer(1.4).timeout
	menu._on_tab("shop")
	await get_tree().create_timer(1.3).timeout
	for t in ["heroes", "chest", "perks", "heroes"]:
		menu._workshop._switch(t)
		await get_tree().create_timer(1.1).timeout
	menu._on_tab("home")
	await get_tree().create_timer(1.4).timeout
	menu._on_tab("shop")
	await get_tree().create_timer(1.2).timeout
	menu._on_tab("home")
	await get_tree().create_timer(1.2).timeout
	get_tree().quit()
