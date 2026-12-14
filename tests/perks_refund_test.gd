extends SceneTree
## Проверка 0.56.0: старые улучшения мастерской возвращаются ракушками, новые не трогаются.
## Запуск: XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s res://tests/perks_refund_test.gd

func _initialize() -> void:
	var sd := root.get_node("SaveData")
	var ok := true
	sd.test_mode = false
	sd.shells = 10
	sd.levels = {"hp": 2, "power": 1, "luck": 3, "heart": 1}
	sd._refund_old_perks()
	# hp 25+50, power 105, luck 80+155+260 = 675
	ok = ok and sd.shells == 685 and sd.levels == {"heart": 1}
	# Тестовый режим: возврат по уровням до него, текущие старые стираются.
	sd.test_mode = true
	sd.shells = 0
	sd.levels = {"hp": 8, "power": 6, "pack": 2}
	sd._test_backup = {"levels": {"crit": 1, "xp": 1}, "hero": "keeper"}
	sd._refund_old_perks()
	ok = ok and sd.shells == 40 and sd.levels == {"pack": 2} and sd._test_backup.levels == {"xp": 1}
	var total := 0
	for p in sd.PERKS:
		total += (p.costs as Array).reduce(func(a, b): return a + b, 0)
		ok = ok and (p.steps as Array).size() == (p.costs as Array).size()
	ok = ok and total == 3260
	print("PERKS REFUND ", "OK" if ok else "FAIL", " shells=", sd.shells, " total=", total)
	quit(0 if ok else 1)
