extends Node
## Снимок моба в миг попадания (вспышка) крупным планом: MOB=crab|jellyfish. Кадр: user://hit_<моб>.png

func _ready() -> void:
	var mob := OS.get_environment("MOB") if OS.get_environment("MOB") != "" else "crab"
	SaveData.hero = "keeper"
	SaveData.levels = {}
	SaveData.current_night = Nights.SORTIE
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(4.5, false).timeout
	var p: Player = main.player
	p.max_hp = 99
	p.hp = 99
	for w in p.weapons:
		w.cooldown = 99.0
	main.spawn_timer.stop()
	for e in main.enemies.get_children():
		e.queue_free()
	for i in 3:
		main._spawn_enemy(main.elapsed, mob, p.global_position + Vector2(-90 + 90 * i, -150))
	await get_tree().create_timer(0.6, false).timeout
	for e in main.enemies.get_children():
		if e is Enemy:
			e.max_hp = 999
			e.hp = 999
			e.speed = 0.0
			e.contact_damage = 0
	var list: Array = main.enemies.get_children()
	(list[1] as Enemy).hit(1)
	(list[2] as Enemy).hit(1)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://hit_%s.png" % mob)
	get_tree().quit()
