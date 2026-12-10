extends Node
## Снимки вкладки «Герои» по каждому герою: user://heroes/<id>.png
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 res://tests/hero_shots.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://heroes")
	SaveData.tutorial_done = true
	SaveData.shells = 1640
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.6).timeout
	menu._workshop.open("heroes")
	for h in Heroes.LIST:
		menu._workshop._stage.show_hero(h.id)
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("user://heroes/%s.png" % h.id)
	menu._workshop._stage._set_info(true)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("user://heroes/info.png")
	menu._workshop._stage.show_hero("keeper")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("user://heroes/info_keeper.png")
	for t in ["perks", "chest"]:
		menu._workshop._switch(t)
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("user://heroes/tab_%s.png" % t)
	menu._workshop.close()
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("user://heroes/menu.png")
	print("user dir: ", OS.get_user_data_dir())
	get_tree().quit()
