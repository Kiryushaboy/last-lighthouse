extends Node
## Снимки задания за ролик в окне «Каждый день» и вопроса о выходе.
## Запуск: XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 720x1560 res://tests/exit_capture.tscn
## Снимки — в user://exit/.

func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png("user://exit/%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://exit")
	SaveData.tutorial_done = true
	SaveData.shells = 237
	SaveData.daily = {}
	Daily.claim_streak()
	var q: Array = Daily.quests()
	q[0].progress = int(q[0].goal * 0.66)
	q[1].progress = q[1].goal / 2
	q[2].progress = q[2].goal / 2
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(1.5).timeout
	menu._open_daily()
	await _shot("quest_progress")
	q[2].progress = q[2].goal
	menu._daily.open()
	await _shot("quest_ready")
	Daily.claim_quest(2)
	menu._daily.open()
	await _shot("quest_claimed")
	menu._daily.close()
	await get_tree().create_timer(0.5).timeout
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _shot("exit")
	get_tree().quit()
