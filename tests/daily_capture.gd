extends Node
## Снимки окна «Каждый день» и меню для проверки глазами.
## Запуск (нужен экран): XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 720x1280 res://tests/daily_capture.tscn
## Английский: LANG_EN=1. Снимки — в user://daily/.

func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await get_tree().create_timer(1.6).timeout
	get_viewport().get_texture().get_image().save_png("user://daily/%s.png" % name)
	print("снимок ", name)


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	DirAccess.make_dir_recursive_absolute("user://daily")
	SaveData.tutorial_done = true
	SaveData.shells = 340
	SaveData.daily = {}
	# Третий день серии, награда за сегодня ещё не забрана.
	for i in 2:
		Daily.claim_streak()
		Daily.debug_next_day()
	# Одно задание выполнено, одно забрано, одно в процессе.
	var q: Array = Daily.quests()
	q[0].progress = q[0].goal
	q[0].claimed = true
	q[1].progress = q[1].goal
	q[2].progress = int(q[2].goal * 0.4)
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	# Награда за вход ждёт, поэтому меню само открывает окно.
	await get_tree().create_timer(1.0).timeout
	await _shot("panel")
	menu._daily.close()
	await _shot("menu")
	menu.queue_free()
	var end: EndScreen = load("res://scenes/ui/end_screen.tscn").instantiate()
	add_child(end)
	end.show_result({"won": true, "night": 3, "title": "Старый причал", "level": 9, "survived": 180.0, "shells": 74,
		"star_bonus": 11, "stars": [true, true, false], "hits": 1, "task": Daily.quest_text(q[1]), "task_line": Daily.quest_text(q[1]) + ": 3/5",
		 "has_next": true, "endless": false, "kills": 300, "records": [false, false],
		"daily": [Daily.quest_text(q[1])]})
	await get_tree().create_timer(1.5).timeout
	await _shot("end")
	get_tree().quit()
