extends Node
## Анонимная статистика через GameAnalytics (бесплатно). Автозагрузка «Analytics».
##
## Что видно в кабинете GameAnalytics: сколько людей играет, удержание D1/D7/D30, длина и число
## сессий, где бросают (ночь, глава, шаг обучения), от чего погибают и как пользуются рекламой.
## Своё имя, почту и номер рекламы игрок не сообщает: user_id — случайный номер, созданный на телефоне.
##
## Устроено без плагинов, на HTTP (REST API v2): события копятся в очереди на диске и раз в
## 20 секунд уходят пачкой. Нет сети — подождут. Игрок может выключить статистику в настройках.
## В редакторе события только печатаются в «Вывод», на сервер не уходят.
##
## Ключи берутся в кабинете GameAnalytics: Game settings → Keys. Пустые — статистика выключена.

const GAME_KEY := "34feade319ee5985c9d7762c99b411db"
const SECRET_KEY := "7c5ace76d77420afcae0506e560645d24f4961ef"

const HOST := "https://api.gameanalytics.com"

## Можно подменить в тестах (локальный сервер вместо настоящего).
var host := HOST
var game_key := GAME_KEY
var secret_key := SECRET_KEY
var allow_in_editor := false
const STATE_PATH := "user://analytics.cfg"
const QUEUE_PATH := "user://analytics_queue.json"
const FLUSH_EVERY := 20.0
const MAX_QUEUE := 2000  ## больше не копим: самые старые события выбрасываются
const MAX_BATCH := 300
const NEW_SESSION_AFTER := 60  ## свернули игру дольше чем на минуту — при возврате новая сессия
const MAX_ERRORS := 10  ## GameAnalytics просит не больше 10 ошибок за запуск

var _user_id := ""
var _session_id := ""
var _session_num := 0
var _session_start := 0
var _paused_at := 0
var _ts_offset := 0  ## поправка часов телефона по серверу
var _queue: Array = []
var _sending := false
var _ready_to_send := false  ## /init прошёл: ключи верные, сервер принимает
var _initing := false
var _http: HTTPRequest
var _timer: Timer
var _attempts := {}  ## попытки уровня до его прохождения: "Chapter01:Night03" -> 2
var _open_level := ""  ## начатая и не законченная ночь (если игру закрыли посреди ночи)
var _errors := 0


func enabled() -> bool:
	return Settings.analytics_on


func _keys_set() -> bool:
	return not game_key.is_empty() and not secret_key.is_empty()


func _can_send() -> bool:
	return _keys_set() and (allow_in_editor or not OS.has_feature("editor"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_state()
	_load_queue()
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_timer = Timer.new()
	_timer.wait_time = FLUSH_EVERY
	_timer.autostart = true
	_timer.timeout.connect(_flush)
	add_child(_timer)
	_start_session()
	# Прошлый запуск закрыли посреди ночи: считаем это уходом с уровня.
	if not _open_level.is_empty():
		design("Quit:%s:AppClosed" % _open_level)
		level_fail(_open_level)
	_init_server.call_deferred()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _paused_at == 0:
				_paused_at = _now()
				# Конец сессии записываем сразу: телефон может закрыть игру, пока она свёрнута.
				_end_session_pending()
				_save_queue()
				_flush()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _paused_at > 0:
				var away := _now() - _paused_at
				_paused_at = 0
				if away >= NEW_SESSION_AFTER:
					_start_session()
				else:
					_drop_pending_end()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if _paused_at == 0:
				_end_session_pending()
			_save_queue()


# --- Что зовёт игра ---------------------------------------------------------

## Ночь началась. level — "Chapter01:Night03", "Tutorial", "Endless".
func level_start(level: String) -> void:
	if not _open_level.is_empty():
		_progression("Fail", _open_level)
	_open_level = level
	_attempts[level] = int(_attempts.get(level, 0)) + 1
	_progression("Start", level)
	_save_state()


## Ночь пройдена (score — звёзды или секунды в бесконечной ночи).
func level_complete(level: String, score := -1) -> void:
	_progression("Complete", level, int(_attempts.get(level, 1)), score)
	_attempts.erase(level)
	_open_level = ""
	_save_state()


## Ночь проиграна или брошена.
func level_fail(level: String, score := -1) -> void:
	_progression("Fail", level, int(_attempts.get(level, 1)), score)
	_open_level = ""
	_save_state()


## Событие геймдизайна: до 5 частей через «:», например "Tutorial:Step:Move". value — число.
func design(event_id: String, value: Variant = null) -> void:
	var e := {"category": "design", "event_id": _clean_id(event_id)}
	if value != null:
		e["value"] = float(value)
	_add(e)


func error(message: String, severity := "error") -> void:
	if _errors >= MAX_ERRORS:
		return
	_errors += 1
	_add({"category": "error", "severity": severity, "message": message.left(8000)})


## Имя уровня для ночи кампании: "Chapter01:Night03".
static func level_name(night_index: int) -> String:
	if night_index == Nights.TUTORIAL:
		return "Tutorial"
	if night_index == Nights.ENDLESS:
		return "Endless"
	if night_index == Nights.SORTIE:
		return "Sortie:Part01"
	return "Chapter%02d:Night%02d" % [night_index / Nights.NIGHTS_PER_CHAPTER + 1,
			night_index % Nights.NIGHTS_PER_CHAPTER + 1]


## Игрок включил или выключил статистику в настройках.
func on_setting_changed(on: bool) -> void:
	if not on:
		_queue.clear()
		_save_queue()
	else:
		_start_session()


# --- Сессии ---------------------------------------------------------------

func _start_session() -> void:
	_drop_pending_end(true)
	_session_id = _uuid()
	_session_num += 1
	_session_start = _now()
	_save_state()
	_add({"category": "user"})


## Конец сессии лежит отдельно, пока не ясно, вернётся ли игрок в течение минуты.
func _end_session_pending() -> void:
	if _session_id.is_empty():
		return
	var e := _event({"category": "session_end", "length": clampi(_now() - _session_start, 0, 172800)})
	var cfg := _state_file()
	cfg.set_value("session", "pending_end", e)
	cfg.save(STATE_PATH)


## commit=true — отправить отложенный конец сессии (прошлая сессия правда кончилась).
func _drop_pending_end(commit := false) -> void:
	var cfg := _state_file()
	if not cfg.has_section_key("session", "pending_end"):
		return
	var e = cfg.get_value("session", "pending_end")
	if commit and enabled():
		_queue.append(e)
	cfg.erase_section_key("session", "pending_end")
	cfg.save(STATE_PATH)


# --- Очередь и отправка ----------------------------------------------------

func _progression(kind: String, level: String, attempt := 0, score := -1) -> void:
	var e := {"category": "progression", "event_id": kind + ":" + _clean_id(level)}
	if kind != "Start":
		e["attempt_num"] = maxi(attempt, 1)
		if score >= 0:
			e["score"] = score
	_add(e)


func _add(fields: Dictionary) -> void:
	if not enabled():
		return
	var e := _event(fields)
	if OS.has_feature("editor") or OS.is_debug_build() and not _keys_set():
		print("[Analytics] ", fields)
	if not _can_send():
		return
	_queue.append(e)
	if _queue.size() > MAX_QUEUE:
		_queue = _queue.slice(_queue.size() - MAX_QUEUE)


func _event(fields: Dictionary) -> Dictionary:
	var e := {
		"v": 2,
		"user_id": _user_id,
		"session_id": _session_id,
		"session_num": maxi(_session_num, 1),
		"client_ts": _now() + _ts_offset,
		"sdk_version": "rest api v2",
		"platform": _platform(),
		"os_version": _os_version(),
		"device": _device(),
		"manufacturer": _manufacturer(),
		"build": str(ProjectSettings.get_setting("application/config/version", "")).left(32),
	}
	e.merge(fields, true)
	return e


func _init_server() -> void:
	if not _can_send() or not enabled() or _initing:
		return
	_initing = true
	var body := JSON.stringify({"platform": _platform(), "os_version": _os_version(),
			"sdk_version": "rest api v2", "user_id": _user_id})
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h, data: PackedByteArray) -> void:
		http.queue_free()
		_initing = false
		if result != HTTPRequest.RESULT_SUCCESS or code >= 300:
			return
		var answer = JSON.parse_string(data.get_string_from_utf8())
		if answer is Dictionary and answer.has("server_ts"):
			_ts_offset = int(answer.server_ts) - _now()
			if answer.get("enabled", true) == false:
				return
		_ready_to_send = true
		_flush())
	http.request(host + "/v2/%s/init" % game_key, _headers(body), HTTPClient.METHOD_POST, body)


func _flush() -> void:
	if _sending or _queue.is_empty() or not enabled() or not _can_send():
		return
	if not _ready_to_send:
		_init_server()
		return
	var batch := _queue.slice(0, MAX_BATCH)
	var body := JSON.stringify(batch)
	_sending = true
	if _http.request_completed.is_connected(_on_sent):
		_http.request_completed.disconnect(_on_sent)
	_http.request_completed.connect(_on_sent.bind(batch.size()), CONNECT_ONE_SHOT)
	if _http.request(host + "/v2/%s/events" % game_key, _headers(body), HTTPClient.METHOD_POST, body) != OK:
		_sending = false


func _on_sent(result: int, code: int, _h, _data, count: int) -> void:
	_sending = false
	# 200 — принято, 400 — часть событий отбракована (повторять бесполезно), 401 — неверные ключи.
	# Сеть упала или сервер занят — пачка остаётся в очереди до следующей попытки.
	if result == HTTPRequest.RESULT_SUCCESS and code in [200, 400, 401, 413]:
		if code == 413:
			count = maxi(1, count / 2)  # слишком большая пачка: половину выбрасываем, чтобы не застрять
		_queue = _queue.slice(count)
		_save_queue()
		if code == 401:
			_ready_to_send = false
		elif not _queue.is_empty():
			_flush.call_deferred()


func _headers(body: String) -> PackedStringArray:
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, secret_key.to_utf8_buffer())
	hmac.update(body.to_utf8_buffer())
	var auth := Marshalls.raw_to_base64(hmac.finish())
	return PackedStringArray(["Authorization: " + auth, "Content-Type: application/json"])


## Подпись тела запроса (для проверки в тестах).
static func sign(body: String, secret: String) -> String:
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, secret.to_utf8_buffer())
	hmac.update(body.to_utf8_buffer())
	return Marshalls.raw_to_base64(hmac.finish())


# --- Хранение -------------------------------------------------------------

func _state_file() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	return cfg


func _load_state() -> void:
	var cfg := _state_file()
	_user_id = cfg.get_value("user", "id", "")
	if _user_id.is_empty():
		_user_id = _uuid()
	_session_num = cfg.get_value("user", "session_num", 0)
	_attempts = cfg.get_value("progress", "attempts", {})
	_open_level = cfg.get_value("progress", "open_level", "")


func _save_state() -> void:
	var cfg := _state_file()
	cfg.set_value("user", "id", _user_id)
	cfg.set_value("user", "session_num", _session_num)
	cfg.set_value("progress", "attempts", _attempts)
	cfg.set_value("progress", "open_level", _open_level)
	cfg.save(STATE_PATH)


func _load_queue() -> void:
	if not FileAccess.file_exists(QUEUE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(QUEUE_PATH))
	if data is Array:
		_queue = data
		# JSON читает числа как float, а сервер ждёт целые.
		for e in _queue:
			for k in ["v", "session_num", "client_ts", "length", "attempt_num", "score"]:
				if e is Dictionary and e.has(k):
					e[k] = int(e[k])


func _save_queue() -> void:
	var f := FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_queue))


# --- Устройство -----------------------------------------------------------

func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _platform() -> String:
	match OS.get_name():
		"Android": return "android"
		"iOS": return "ios"
		"Windows": return "windows"
		"macOS": return "mac_osx"
		"Web": return "webgl"
	return "linux"


## "android 14" — только цифры и до трёх частей, иначе сервер отбракует событие.
func _os_version() -> String:
	var parts := []
	for p in OS.get_version().split("."):
		var digits := ""
		for c in p:
			if c >= "0" and c <= "9":
				digits += c
		if digits.is_empty():
			break
		parts.append(digits.left(5))
		if parts.size() == 3:
			break
	if parts.is_empty():
		parts.append("0")
	return "%s %s" % [_platform(), ".".join(parts)]


func _device() -> String:
	var m := OS.get_model_name()
	return "unknown" if m.is_empty() or m == "GenericDevice" else m.left(64)


func _manufacturer() -> String:
	# Godot отдаёт только модель; первое слово обычно и есть производитель («samsung SM-A515F»).
	var m := _device()
	return "unknown" if m == "unknown" else m.split(" ")[0].to_lower().left(64)


## Разрешённые символы в частях event_id: буквы, цифры, пробел и - _ . ( ) ! ?
func _clean_id(id: String) -> String:
	var parts := []
	for p in id.split(":"):
		var clean := ""
		for c in p:
			if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c in " -_.()!?":
				clean += c
		parts.append(clean.left(64) if not clean.is_empty() else "x")
	return ":".join(parts.slice(0, 5))


func _uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]
