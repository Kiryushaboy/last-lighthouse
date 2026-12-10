extends SceneTree
## Проверка растущей цены героев: XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s res://tests/hero_price_test.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sd = root.get_node("SaveData")
	var Heroes = load("res://scripts/heroes.gd")  # глобальные SaveData видны только после старта
	sd.heroes = ["keeper"]
	var ok := true
	ok = _check("первый герой", Heroes.price(), 1500) and ok
	ok = _check("закрыто кроме ведьмы", Heroes.others_locked("witch"), 4) and ok
	sd.heroes.append("siren")
	ok = _check("после одной покупки", Heroes.price(), 3500) and ok
	sd.heroes.append("bosun")  # удалённый герой не в счёт
	ok = _check("удалённый не считается", Heroes.price(), 3500) and ok
	sd.heroes.erase("bosun")
	sd.heroes.append("mechanic")
	ok = _check("после двух покупок", Heroes.price(), 5500) and ok
	ok = _check("остались ведьма, близняшки и фонарщица", Heroes.others_locked("witch"), 2) and ok
	sd.heroes.append("twins")
	ok = _check("после трёх покупок", Heroes.price(), 7500) and ok
	sd.heroes.append("lamp")
	ok = _check("после четырёх покупок", Heroes.price(), 9500) and ok
	ok = _check("ведьма последняя", Heroes.others_locked("witch"), 0) and ok
	print("HERO PRICE ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)


func _check(what: String, got: int, want: int) -> bool:
	if got != want:
		print("FAIL ", what, ": ", got, " != ", want)
	return got == want
