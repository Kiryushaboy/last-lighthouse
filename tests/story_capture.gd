extends Node
## Снимки кат-сцен для проверки глазами: каждый кадр каждой сцены после того, как он проявился.
## Запуск (нужен экран): xvfb-run godot --path . --resolution 720x1280 res://tests/story_capture.tscn
## Сцены: STORY=prologue,ch3 (по умолчанию все). Снимки — в user://story/.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = Story.SCENES.keys()
	var env := OS.get_environment("STORY")
	if env != "":
		ids = Array(env.split(","))
	if OS.get_environment("LANG_EN") == "1":
		TranslationServer.set_locale("en")
	DirAccess.make_dir_recursive_absolute("user://story")
	for id in ids:
		var cs := Cutscene.create([id])
		cs.autoplay = false
		add_child(cs)
		for i in Story.shots(id).size():
			await get_tree().create_timer(4.6 if i == 0 else 4.2).timeout
			# Дописать текст, чтобы на снимке он был целиком.
			if cs._typing:
				cs._typing.kill()
				cs._typing = null
			cs._text.visible_ratio = 1.0
			await get_tree().process_frame
			await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png("user://story/%s_%d.png" % [id, i])
			print("снимок ", id, " ", i)
			if cs._typing:
				cs._typing.kill()
				cs._typing = null
			cs._next_shot()
		cs.queue_free()
		await get_tree().process_frame
	get_tree().quit()
