extends Node
## Ролик открытия сундука за рекламу (для проверки на глаз и показа).
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path . --resolution 540x960 --write-movie /tmp/chest.avi \
##     --fixed-fps 30 res://tests/chest_capture.tscn
## CHEST_TIER=0..2 — редкость; CHEST_UP=1 — сундук повысится на втором касании.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en" if OS.get_environment("LANG_EN") == "1" else "ru")
	SaveData.shells = 1360
	var from := int(OS.get_environment("CHEST_TIER")) if OS.get_environment("CHEST_TIER") != "" else 0
	var tier := mini(from + (1 if OS.get_environment("CHEST_UP") == "1" else 0), 2)
	var amount := 24
	SaveData.shells += amount
	# Фон: главное меню, как в игре.
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	# Вкладка «Сундук» мастерской, как её видит игрок.
	var ws := Workshop.new()
	add_child(ws)
	ws.open("shop")
	await get_tree().create_timer(1.6).timeout
	var c := ChestOpening.new()
	add_child(c)
	c.play({"amount": amount, "tier": tier, "from_tier": from})
	for t in [1.9, 0.75, 1.9 if tier != from else 0.75]:
		await get_tree().create_timer(t).timeout
		c._tap()
	await get_tree().create_timer(6.5 if tier == from else 7.5).timeout
	c._close()
	await get_tree().create_timer(0.8).timeout
	get_tree().quit()
