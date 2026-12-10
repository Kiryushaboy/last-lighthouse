extends Node
## Снимки острова и камеры (0.47): общий вид острова сверху и один и тот же момент боя при зуме 1 и 2.
## XDG_DATA_HOME=$(mktemp -d) NIGHT=3 xvfb-run -a godot --path . --resolution 540x1170 res://tests/island_shots.tscn
## Кадры: user://mock/island_*.png
var main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("ru")
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://mock/island_%s.png" % name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://mock")
	seed(7)
	SaveData.tutorial_done = true
	SaveData.levels = {"hp": 6, "power": 3}
	SaveData.current_night = int(OS.get_environment("NIGHT")) if OS.has_environment("NIGHT") else 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.5).timeout
	get_tree().paused = true
	for e in main.enemies.get_children():
		e.queue_free()
	var cam: Camera2D = main.camera
	# Общий вид: камера над маяком, видно весь остров.
	cam.position_smoothing_enabled = false
	cam.limit_left = -10000; cam.limit_top = -10000; cam.limit_right = 10000; cam.limit_bottom = 10000
	main.hud.visible = false
	main.get_node("Controls").visible = false
	cam.zoom = Vector2.ONE * 0.62
	cam.global_position = Vector2.ZERO
	cam.position = -main.player.position + Vector2(0, 40)
	await _shot("overview")
	cam.position = Vector2.ZERO
	main.hud.visible = true
	main.get_node("Controls").visible = true
	get_tree().paused = false
	main.player.global_position = Vector2(150, 230)
	var pp: Vector2 = main.player.global_position
	for e in [["crab", Vector2(120, 20)], ["crab", Vector2(150, 120)], ["crab", Vector2(-120, 180)], ["jellyfish", Vector2(-140, -120)], ["squid", Vector2(-150, 40)], ["crab", Vector2(30, 260)], ["jellyfish", Vector2(100, -240)], ["crab", Vector2(-40, -200)], ["eel", Vector2(250, 300)], ["crab", Vector2(300, -100)]]:
		main._spawn_enemy(main.elapsed, e[0], pp + e[1])
	await get_tree().create_timer(0.6).timeout
	get_tree().paused = true
	for z: float in [1.0, 1.5, 2.0]:
		cam.zoom = Vector2.ONE * z
		cam.force_update_scroll()
		await _shot("zoom%s" % str(z))
	get_tree().quit()
