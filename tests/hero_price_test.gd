extends SceneTree
## Проверка цены героев (одна для всех): XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s res://tests/hero_price_test.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sd = root.get_node("SaveData")
	var Heroes = load("res://scripts/heroes.gd")  # глобальные SaveData видны только после старта
	sd.heroes = ["keeper"]
	var ok := true
	ok = _check("первый герой", Heroes.price(), 1200) and ok
	ok = _check("закрыто кроме ведьмы", Heroes.others_locked("witch"), 2) and ok
	sd.heroes.append("siren")
	ok = _check("после одной покупки", Heroes.price(), 1200) and ok
	sd.heroes.append("bosun")  # удалённый герой не в счёт
	ok = _check("удалённый не считается", Heroes.price(), 1200) and ok
	sd.heroes.erase("bosun")
	sd.heroes.append("mechanic")
	ok = _check("после двух покупок", Heroes.price(), 1200) and ok
	ok = _check("осталась ведьма", Heroes.others_locked("witch"), 0) and ok
	sd.heroes.append("lamp")  # Фонарщицы и Близняшек в игре больше нет
	sd.heroes.append("twins")
	ok = _check("убранные не считаются", Heroes.price(), 1200) and ok
	sd.shells = 0
	sd.hero = "lamp"
	sd._drop_removed_heroes()
	ok = _check("убранных нет, ракушки не вернулись", int("lamp" in sd.heroes) + int("twins" in sd.heroes) + sd.shells, 0) and ok
	ok = _check("выбран Смотритель", int(sd.hero == "keeper"), 1) and ok
	# Ступень наград закрепляется по главе старой кампании.
	sd.stars = {}
	ok = _check("новый игрок: ступень 0", sd._tier_from_stars(), 0) and ok
	for i in 14:
		sd.stars[i] = 1
	ok = _check("14 ночей пройдено: третья глава", sd._tier_from_stars(), 2) and ok
	for i in 60:
		sd.stars[i] = 3
	ok = _check("вся кампания: ступень 9", sd._tier_from_stars(), 9) and ok
	print("HERO PRICE ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)


func _check(what: String, got: int, want: int) -> bool:
	if got != want:
		print("FAIL ", what, ": ", got, " != ", want)
	return got == want
