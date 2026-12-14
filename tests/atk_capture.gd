extends Node
## Снимок мобов в замахе крупным планом: MOB=crab|... Кадр: user://atk_<моб>.png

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
		main._spawn_enemy(main.elapsed, mob, p.global_position + Vector2(-110 + 110 * i, -150))
	await get_tree().create_timer(0.6, false).timeout
	var list: Array = main.enemies.get_children()
	var at := [0.3, 0.5, 0.7]
	var n := 0
	for e in list:
		if e is Enemy:
			e.speed = 0.0
			e.contact_damage = 0
			e.melee_attack = false
			e._atk = at[n % 3]
			n += 1
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://atk_%s.png" % mob)
	get_tree().quit()
