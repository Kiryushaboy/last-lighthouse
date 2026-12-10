extends Node
## Ролик страницы героя: листание стрелками, экран информации у каждого героя.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 --fixed-fps 30 --write-movie /tmp/page.avi res://tests/hero_page_capture.tscn
## SHOTS=1 без записи ролика кладёт снимки информации в user://heroes/info_<id>.png и печатает запас по высоте.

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
	var st: HeroStage = menu._workshop._stage
	var shots := OS.get_environment("SHOTS") == "1"
	await get_tree().create_timer(1.0).timeout
	if shots:
		for h in Heroes.LIST:
			st.show_hero(h.id)
			st._set_info(true)
			await get_tree().create_timer(0.9).timeout
			var sc: ScrollContainer = menu._workshop._scroll
			print(h.id, " content ", st.get_combined_minimum_size().y, " room ", sc.size.y, " estimate ", st._info_height(), " scroll max ", sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page)
			get_viewport().get_texture().get_image().save_png("user://heroes/info_%s.png" % h.id)
			st._set_info(false)
			await get_tree().create_timer(0.5).timeout
			get_viewport().get_texture().get_image().save_png("user://heroes/%s.png" % h.id)
		print("user dir: ", OS.get_user_data_dir())
		get_tree().quit()
		return
	for i in 3:
		st.step(1)
		await get_tree().create_timer(1.1).timeout
	st._set_info(true)
	await get_tree().create_timer(1.6).timeout
	st._set_info(false)
	await get_tree().create_timer(0.9).timeout
	for i in 2:
		st.step(1)
		await get_tree().create_timer(1.1).timeout
	st._set_info(true)
	await get_tree().create_timer(1.4).timeout
	st._set_info(false)
	await get_tree().create_timer(0.8).timeout
	for i in 3:
		st.step(-1)
		await get_tree().create_timer(0.9).timeout
	get_tree().quit()
