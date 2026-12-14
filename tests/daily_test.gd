extends SceneTree
## Проверка заданий дня и серии входов без экрана.
## Запуск: XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s res://tests/daily_test.gd

var _fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print("  %s %s" % ["✓" if ok else "✗ ОШИБКА:", what])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("SaveData")
	var daily := root.get_node("Daily")
	save.daily = {}
	save.shells = 0

	print("Задания дня")
	var q: Array = daily.quests()
	_check(q.size() == 3, "три задания")
	var kinds := q.map(func(x): return x.kind)
	_check(kinds.size() == 3 and kinds[0] != kinds[1] and kinds[1] != kinds[2] and kinds[0] != kinds[2], "виды не повторяются: %s" % str(kinds))
	_check(daily.quests() == q, "в тот же день набор не меняется")
	_check(daily.claim_quest(0) == 0, "невыполненное задание награду не даёт")
	_check(not daily.bonus_ready(), "общая награда закрыта")
	# Очень удачная ночь закрывает всё, кроме заданий на несколько ночей.
	var run := {"kills": 5000, "beam_kills": 5000, "shells": 5000, "levels": 100, "won": true, "hits": 0,
			"stars": 3, "task": true, "bosses": 1}
	var done := 0
	for i in 3:
		done += daily.report(run).size()
	_check(done == 3, "после трёх побед выполнены все три")
	_check(q.all(func(x): return x.progress == x.goal), "ход не уходит за цель")
	var before: int = save.shells
	var got := 0
	for i in 3:
		got += daily.claim_quest(i)
	_check(got == q[0].reward + q[1].reward + q[2].reward and save.shells == before + got, "награды выданы: %d" % got)
	_check(daily.claim_quest(0) == 0, "второй раз награду не забрать")
	_check(daily.bonus_ready() and daily.claim_bonus() == daily.bonus_amount(), "награда за все три: %d" % daily.bonus_amount())
	_check(daily.claim_bonus() == 0 and not daily.bonus_ready(), "она тоже одна")

	print("Задания, выданные до 0.42.0")
	save.daily = {"day": daily.day(), "bonus": false, "rerolled": false, "v": daily.POOL_VERSION, "quests": [
		{"kind": "levels", "goal": 12, "reward": 20, "progress": 8, "claimed": false},
		{"kind": "wins", "goal": 2, "reward": 30, "progress": 1, "claimed": false},
		{"kind": "clean", "goal": 2, "reward": 40, "progress": 1, "claimed": false}]}
	var up: Array = daily.quests()
	_check(daily.is_ad(up[2]) and up[2].kind != "clean" and up[2].progress == 0, "третье стало заданием за ролик: %s" % up[2].kind)
	_check(up[0].progress == 8 and up[1].progress == 1 and not daily.is_ad(up[0]), "ход первых двух сохранён")
	_check(not daily.can_reroll(2), "задание за ролик не заменить")
	_check(up[2].kind != up[0].kind and up[2].kind != up[1].kind, "виды не повторяются")
	save.daily = {}

	print("Задания, выданные до 0.48.2")
	save.daily = {"day": daily.day(), "bonus": false, "rerolled": false, "quests": [
		{"kind": "stars", "goal": 4, "reward": 20, "progress": 4, "claimed": true, "ad": false},
		{"kind": "beam_kills", "goal": 65, "reward": 30, "progress": 10, "claimed": false, "ad": false},
		{"kind": "stars", "goal": 2, "reward": 40, "progress": 0, "claimed": false, "ad": true}]}
	var np: Array = daily.quests()
	_check(np[0].kind == "stars" and np[0].claimed, "забранное задание осталось")
	_check(not np[1].kind in ["stars", "tasks", "beam_kills"] and np[1].reward == 30 and np[1].progress == 0, "второе заменено новым: %s" % np[1].kind)
	_check(not np[2].kind in ["stars", "tasks", "beam_kills"] and daily.is_ad(np[2]), "третье заменено и осталось за ролик: %s" % np[2].kind)
	_check(not "%" in daily.quest_text({"kind": "boss", "goal": 1}) and not "1" in daily.quest_text({"kind": "boss", "goal": 1}), "один вожак — без числа")
	save.daily = {}

	print("Серия входов")
	var total := 0
	for i in 7:
		_check(daily.streak_ready() and daily.streak() == i, "день %d: награда ждёт" % (i + 1))
		var r: int = daily.claim_streak()
		total += r
		_check(r == daily.STREAK[i] and daily.claim_streak() == 0, "выдано %d, повторно нельзя" % r)
		_check(daily.streak_filled() == i + 1, "в календаре закрашено %d" % (i + 1))
		_check(daily.pending() == 0, "забирать больше нечего")
		daily.debug_next_day()
	_check(total == 430, "за неделю 430 ракушек")
	_check(daily.streak_filled() == 0 and daily.claim_streak() == daily.STREAK[0], "восьмой день: новый круг")
	_check(daily.quests() != q or daily.quests()[0].progress == 0, "на новый день задания новые")
	daily.debug_next_day()
	daily.debug_next_day()
	_check(daily.streak() == 0 and daily.claim_streak() == daily.STREAK[0], "пропуск дня: серия с начала")

	print("Замена задания за ролик")
	save.daily = {}
	var before_kind: String = daily.quests()[1].kind
	var reward: int = daily.quests()[1].reward
	_check(daily.can_reroll(1), "замена доступна")
	daily.reroll(1)
	var after: Dictionary = daily.quests()[1]
	var kinds2: Array = daily.quests().map(func(x): return x.kind)
	_check(after.kind != before_kind and after.reward == reward and after.progress == 0, "задание заменено: %s → %s" % [before_kind, after.kind])
	_check(kinds2[0] != kinds2[1] and kinds2[1] != kinds2[2] and kinds2[0] != kinds2[2], "виды по-прежнему разные")
	_check(not daily.can_reroll(0) and not daily.can_reroll(2), "второй раз за день нельзя")
	daily.debug_next_day()
	_check(daily.can_reroll(0), "на новый день снова можно")

	print("Набор заданий по дням (14 дней)")
	for d in 14:
		print("  ", daily._roll(20000 + d).map(func(x): return "%s %d (+%d)" % [x.kind, x.goal, x.reward]))
	print("ИТОГ: %s" % ("всё в порядке" if _fails == 0 else "ошибок: %d" % _fails))
	quit(1 if _fails > 0 else 0)
