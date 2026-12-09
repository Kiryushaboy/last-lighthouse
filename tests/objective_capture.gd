extends Node
## Снимки новых ночей и событий: xvfb-run -a godot --path . --resolution 540x1170 res://tests/objective_capture.tscn
## Кадры сохраняются в user://mock/obj_*.png.
var main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("ru")
	_run.call_deferred()


func _start(night: int) -> void:
	if main:
		main.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	SaveData.tutorial_done = true
	SaveData.levels = {"hp": 6, "power": 4, "bubble": 1}
	SaveData.current_night = night
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(4.6).timeout


func _shot(name: String) -> void:
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("user://mock/obj_%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://mock")
	seed(3)
	# Огни: один горит, второй разжигается.
	await _start(1)
	var o: Objective = main.objective
	o.lanterns[0].lit = true
	o.lanterns[0].flame = 0.8
	o.lanterns[1].k = 0.55
	main.player.global_position = o.lanterns[1].p + Vector2(-40, 50)
	o._pack(o.lanterns[0].node, 3, "douser")
	await get_tree().create_timer(1.2).timeout
	o.lanterns[1].k = 0.55
	await _shot("lights")
	# Лодка: середина пути, её грызут.
	await _start(3)
	o = main.objective
	o.boat_pos = Objective.BOAT_FROM.lerp(o.boat_to, 0.45)
	o._boat_node.position = o.boat_pos
	o.boat_hp = o._boat_max * 0.7
	main.player.global_position = o.boat_pos + Vector2(110, -120)
	o._pack(o._boat_node, 3, "biter")
	await get_tree().create_timer(3.2).timeout
	await _shot("boat")
	# Вожак стаи.
	await _start(2)
	o = main.objective
	main.player.global_position = Vector2(60, 200)
	o._elite_at = 0.0
	await get_tree().create_timer(4.2).timeout
	await _shot("elite")
	# Тонущая лодка.
	o._rescue_at = 0.0
	await get_tree().create_timer(0.3).timeout
	o.rescue_pos = main.player.global_position + Vector2(-150, -260)
	await get_tree().create_timer(2.6).timeout
	await _shot("rescue")
	get_tree().quit()
