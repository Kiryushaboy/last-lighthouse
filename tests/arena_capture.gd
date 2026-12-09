extends Node
## Снимок боя для проверки вида арены: NIGHT=<номер ночи> xvfb-run -a godot --path . --resolution 540x1170 res://tests/arena_capture.tscn
## Кадр сохраняется в user://mock/n<номер>.png.
var main: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("ru")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://mock")
	seed(7)
	SaveData.tutorial_done = true
	SaveData.levels = {"hp": 6, "power": 3, "bubble": 1}
	SaveData.current_night = int(OS.get_environment("NIGHT")) if OS.has_environment("NIGHT") else 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 3:
		main.joystick.vector = Vector2.RIGHT.rotated(i * 2.4) * 0.25
		await get_tree().create_timer(2.0).timeout
	main.joystick.vector = Vector2.ZERO
	main.player.global_position = Vector2(120, 150)
	var pp: Vector2 = main.player.global_position
	for e in [["crab", Vector2(190, 40)], ["crab", Vector2(230, 150)], ["crab", Vector2(-170, 260)], ["jellyfish", Vector2(-230, -140)], ["jellyfish", Vector2(120, -330)], ["squid", Vector2(-250, 60)], ["crab", Vector2(60, 330)], ["crab", Vector2(-60, -240)], ["jellyfish", Vector2(300, 330)], ["crab", Vector2(200, -160)]]:
		main._spawn_enemy(main.elapsed, e[0], pp + e[1])
	main.beam.rotation = 2.3
	await get_tree().create_timer(0.35).timeout
	get_viewport().get_texture().get_image().save_png("user://mock/%s.png" % ("n" + OS.get_environment("NIGHT")))
	get_tree().quit()
