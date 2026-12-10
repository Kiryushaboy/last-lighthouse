extends Node
## Ролик листания глав на главном экране: палец тянет сцену вверх-вниз, между главами проходит пласт дна.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1560 --fixed-fps 60 --write-movie /tmp/swipe.avi res://tests/swipe_capture.tscn

var _menu: Node


func _ready() -> void:
	_run.call_deferred()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _touch(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = pressed
	Input.parse_input_event(e)


## Провести пальцем от from до to за time секунд; в конце палец отпускается.
func _swipe(from: Vector2, to: Vector2, time: float, hold := 0.0) -> void:
	_touch(from, true)
	var steps := int(time * 60.0)
	var prev := from
	for i in steps:
		await get_tree().process_frame
		var k := float(i + 1) / steps
		var at := from.lerp(to, ease(k, 0.6))
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = at
		e.relative = at - prev
		e.velocity = (at - prev) * 60.0
		Input.parse_input_event(e)
		prev = at
	if hold > 0.0:
		await _wait(hold)
	_touch(to, false)


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	SaveData.tutorial_done = true
	SaveData.shells = 237
	SaveData.stars[0] = 3
	SaveData.daily = {}
	Daily.claim_streak()
	if OS.has_environment("MENU_STYLE"):
		AbyssScene.style = OS.get_environment("MENU_STYLE")
	if OS.get_environment("STARS") != "":
		for i in int(OS.get_environment("STARS")):
			SaveData.stars[i] = 3
	_menu = load("res://scenes/menu.tscn").instantiate()
	add_child(_menu)
	# SHOT=<файл.png>: только снимок главного экрана, без листания. PAGE=<номер> — на какой главе.
	if OS.get_environment("SHOT") != "":
		if OS.get_environment("PAGE") != "":
			_menu._turn(int(OS.get_environment("PAGE")), false)
		await _wait(2.0)
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
		get_tree().quit()
		return
	await _wait(1.8)
	# Свободное листание: короткий взмах — столб катится по инерции и останавливается сам, где придётся.
	await _swipe(Vector2(520, 1000), Vector2(505, 760), 0.18)
	await _wait(2.4)
	# Сильный взмах: пролетает главу и встаёт посреди следующей.
	await _swipe(Vector2(520, 1050), Vector2(505, 450), 0.2)
	await _wait(3.0)
	# Медленно потянуть пальцем и отпустить: столб остаётся там, где оставили.
	await _swipe(Vector2(420, 1000), Vector2(430, 640), 1.4, 0.4)
	await _wait(2.0)
	# Обратно вверх взмахом вниз.
	await _swipe(Vector2(420, 500), Vector2(430, 1050), 0.2)
	await _wait(3.0)
	# Упёрлись в первую главу: столб пружинит.
	await _swipe(Vector2(420, 500), Vector2(430, 1050), 0.2)
	await _wait(2.2)
	# Кнопка «к ночи 2» возвращает к своей главе.
	_menu._return_home()
	await _wait(2.8)
	get_tree().quit()
