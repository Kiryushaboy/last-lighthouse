extends Node
## Ролик запуска игры: заставка и переход в меню.
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 720x1560 --fixed-fps 60 --write-movie /tmp/splash.avi res://tests/splash_capture.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("LANG_EN") != "1":
		TranslationServer.set_locale("ru")
	SaveData.tutorial_done = true
	SaveData.shells = 1360
	for i in 8:
		SaveData.stars[i] = 2
	SaveData.daily["streak_day"] = Daily.day()  # окно «Каждый день» не открывается поверх меню
	var seconds := float(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 4.0
	# Эта сцена исчезнет при смене сцены, поэтому выход вешаем на само дерево.
	get_tree().create_timer(seconds).timeout.connect(get_tree().quit)
	get_tree().change_scene_to_file("res://scenes/splash.tscn")
