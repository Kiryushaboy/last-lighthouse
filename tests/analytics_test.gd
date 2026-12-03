extends SceneTree
## Проверка статистики: подпись запроса, имена событий и отправка на локальный сервер.
## Запуск: python3 ga_mock.py 8765 log.txt & godot --headless --path . -s res://tests/analytics_test.gd

const SANDBOX_SECRET := "16813a12f718bc5c620f56944e1abc3ea13ccbac"

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: Node = root.get_node("Analytics")
	var ok := true
	# Пример из документации GameAnalytics.
	var sig: String = a.sign('{"test": "test"}', SANDBOX_SECRET)
	ok = ok and _check("подпись", sig == "slnR8CKJtKtFDaESSrqnqQeUvp5FaVV7d5XHxt50N5A=")
	ok = ok and _check("имя ночи", a.level_name(8) == "Chapter02:Night03")
	ok = ok and _check("обучение", a.level_name(98) == "Tutorial")
	ok = ok and _check("чистка id", a._clean_id("Quit:Глава 1:Menu") == "Quit: 1:Menu")
	ok = ok and _check("ОС", a._os_version().split(" ").size() == 2)

	var port := OS.get_environment("GA_MOCK_PORT")
	if not port.is_empty():
		root.get_node("Settings").analytics_on = true
		a.host = "http://127.0.0.1:" + port
		a.game_key = "5c6bcb5402204249437fb5a7a80a4959"
		a.secret_key = SANDBOX_SECRET
		a.allow_in_editor = true
		a._queue.clear()
		a._start_session()
		a.level_start("Chapter01:Night01")
		a.design("Tutorial:Step:Welcome")
		a.design("Ads:Revive:Rewarded")
		a.level_complete("Chapter01:Night01", 3)
		a._end_session_pending()
		a._drop_pending_end(true)
		a._flush()
		for i in 60:
			await process_frame
			await create_timer(0.1).timeout
			if a._queue.is_empty() and a._ready_to_send:
				break
		ok = ok and _check("очередь ушла", a._queue.is_empty())
		ok = ok and _check("поправка часов", a._ts_offset >= 99 and a._ts_offset <= 101)
	print("ИТОГ: ", "OK" if ok else "ОШИБКА")
	quit(0 if ok else 1)


func _check(what: String, cond: bool) -> bool:
	print(("  ✓ " if cond else "  ✗ ") + what)
	return cond
