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
	# Какой по счёту сундук за день (1..3): CHEST_DAY, иначе по редкости.
	var nth := int(OS.get_environment("CHEST_DAY")) if OS.get_environment("CHEST_DAY") != "" else from + 1
	SaveData.chest_day = Daily.today()
	SaveData.chest_count = nth
	# Фон: главное меню, как в игре.
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.7).timeout
	var c := ChestOpening.new()
	add_child(c)
	c.play({"amount": amount, "tier": tier, "from_tier": from})
	for t in [2.6, 1.0, 2.1 if tier != from else 1.0]:
		await get_tree().create_timer(t).timeout
		c._tap()
	await get_tree().create_timer(8.0).timeout
	c._close()
	await get_tree().create_timer(0.8).timeout
	get_tree().quit()
