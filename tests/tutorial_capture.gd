extends Node
## Снимки всех шагов обучения первой ночи — проверить, что окно и подсказка ничего не закрывают.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 540x1170 res://tests/tutorial_capture.tscn
## (540x1170 — пропорции высокого телефона 1080x2340). Снимки — в user://tutorial/.

const SHELL_SRC := "extends Node2D\nvar is_shell := true\n"

var main: Node
var tut: Tutorial


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, wait := 1.3) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	main.hud.set_health(9, 9)
	if tut and tut._typing:
		tut._typing.kill()
		tut._text.visible_ratio = 1.0
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://tutorial/%s.png" % name)
	print("снимок ", name)


func _next() -> void:
	if tut._typing:
		tut._typing.kill()
	tut._text.visible_ratio = 1.0
	tut._shown_at = 1.0
	tut.advance()


## Подождать, пока обучение само начнёт очередной шаг.
func _wait_step() -> void:
	for i in 300:
		if tut.busy():
			return
		await get_tree().process_frame


## Точка в мире, которая видна на экране в точке p (доли экрана).
func _world_at(p: Vector2) -> Vector2:
	var s := get_viewport().get_visible_rect().size
	return get_viewport().canvas_transform.affine_inverse() * (p * s)


func _dummy(container: Node, p: Vector2, shell := false) -> Node2D:
	var n := Node2D.new()
	if shell:
		var sc := GDScript.new()
		sc.source_code = SHELL_SRC
		sc.reload()
		n.set_script(sc)
	container.add_child(n)
	var want := p * get_viewport().get_visible_rect().size
	n.global_position = main.player.global_position
	for i in 4:
		var t := n.get_global_transform_with_canvas()
		n.global_position += t.affine_inverse().basis_xform(want - t.origin)
	print("  метка ", p, " на экране ", n.get_global_transform_with_canvas().origin / get_viewport().get_visible_rect().size)
	return n


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://tutorial")
	SaveData.current_night = Nights.TUTORIAL
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	tut = main._tut
	# На снимках герой не должен погибнуть: сердец много, а на экране прежние.
	main.player.health_changed.disconnect(main.hud.set_health)
	main.player.max_hp = 999
	main.player.heal(999)
	await _wait_step()
	await _shot("01_welcome")
	_next()
	await _shot("02_move")
	_next()
	await _shot("03_walk_chip", 0.8)
	tut._walked = Tutorial.WALK_GOAL
	await get_tree().create_timer(2.5).timeout
	for e in main.enemies.get_children():
		e.queue_free()
	main.spawn_timer.paused = true
	# Сердца, рассвет.
	tut._say_hud()
	await _wait_step()
	await _shot("04_hearts")
	_next()
	await _shot("05_time")
	_next()
	await get_tree().create_timer(1.0).timeout
	# Враг рядом с героем.
	var foe := _dummy(main, Vector2(0.72, 0.38))
	tut._say("enemy", [{"title": tr("Гости из глубины"), "text": tr("Морские твари ползут на свет маяка. Стрелять не нужно: герой сам бьёт ближайшего. Ваше дело — не дать себя окружить."),
			"target": tut._around.bind(foe, 64.0)}])
	await _wait_step()
	await _shot("07_enemy")
	_next()
	foe.queue_free()
	await get_tree().create_timer(1.0).timeout
	# Искра под плашкой заданий (её не видно) и искра на открытом месте.
	_dummy(main.gems, Vector2(0.12, 0.2))
	_dummy(main.gems, Vector2(0.6, 0.62))
	await _wait_step()
	await _shot("08_xp")
	_next()
	await _shot("09_xp_bar")
	_next()
	for g in main.gems.get_children():
		g.queue_free()
	await get_tree().create_timer(1.0).timeout
	# Ракушка внизу экрана.
	_dummy(main.gems, Vector2(0.15, 0.08), true)
	_dummy(main.gems, Vector2(0.35, 0.8), true)
	await _wait_step()
	await _shot("10_shell")
	_next()
	await _shot("11_shells_label")
	_next()
	for g in main.gems.get_children():
		g.queue_free()
	await get_tree().create_timer(1.0).timeout
	# Улучшения: подсказка без паузы поверх выбора.
	main._pending_levels = 1
	main._offer_upgrade()
	await _shot("12_upgrade", 1.6)
	main.upgrade_menu.chosen.emit("damage")
	main.upgrade_menu.hide()
	await get_tree().create_timer(1.0).timeout
	# Луч маяка.
	tut._beam_from = main.elapsed - 10.0
	await _wait_step()
	await _shot("13_beam")
	_next()
	await get_tree().create_timer(1.0).timeout
	# Рассвет близко.
	main.elapsed = main.run_time - 9.0
	main.time_left = 9.0
	await _shot("14_dawn", 1.5)
	# Итог обучения: кнопка ведёт в вылазку.
	main._finish(true)
	await _shot("15_end", 2.5)
	get_tree().quit()
