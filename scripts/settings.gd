extends Node
## Настройки игрока. Хранятся в файле на устройстве и переживают перезапуск.
## Подключено как автозагрузка «Settings»: доступно из любого скрипта.

signal changed

const PATH := "user://settings.cfg"
const SENSITIVITY_MIN := 0.5
const SENSITIVITY_MAX := 2.0

## 1.0 — как в версии 0.1.0. Больше — меньше двигать пальцем до полной скорости.
var sensitivity := 1.0
var sound_on := true
var music_on := true
var vibration_on := true
var intro_seen := false  ## пролог (кат-сцена начала игры) уже показывали
var outro_seen := false  ## финал после последнего босса уже показывали
var _story: Array = []  ## какие кат-сцены глав уже показывали (id из Story.SCENES)
var analytics_on := true  ## анонимная статистика (GameAnalytics), можно выключить в настройках
var language := "auto"  ## "auto" — по языку телефона, или "ru" / "en"
var reopen_settings := false  ## после смены языка меню перезагружается и снова открывает настройки


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		sensitivity = clampf(cfg.get_value("controls", "sensitivity", 1.0), SENSITIVITY_MIN, SENSITIVITY_MAX)
		sound_on = cfg.get_value("audio", "sound", true)
		music_on = cfg.get_value("audio", "music", true)
		vibration_on = cfg.get_value("controls", "vibration", true)
		intro_seen = cfg.get_value("intro", "seen", false)
		outro_seen = cfg.get_value("intro", "outro_seen", false)
		_story = cfg.get_value("intro", "story", [])
		language = cfg.get_value("lang", "language", "auto")
		analytics_on = cfg.get_value("privacy", "analytics", true)
	Lang.apply(language)


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, SENSITIVITY_MIN, SENSITIVITY_MAX)
	_save()


func set_sound(on: bool) -> void:
	sound_on = on
	_save()


func set_music(on: bool) -> void:
	music_on = on
	_save()


## Сменить язык: "auto", "ru" или "en". Тексты на экране обновит тот, кто вызвал (перезагрузкой сцены).
func set_language(choice: String) -> void:
	language = choice
	Lang.apply(choice)
	_save()


func set_analytics(on: bool) -> void:
	analytics_on = on
	_save()
	Analytics.on_setting_changed(on)


func set_vibration(on: bool) -> void:
	vibration_on = on
	_save()
	if on:
		vibrate(60, 0.6)


## Вибрация телефона: duration_ms — длительность, strength — сила 0..1.
func vibrate(duration_ms: int, strength := 0.5) -> void:
	if vibration_on and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms, clampf(strength, 0.05, 1.0))


func mark_intro_seen() -> void:
	if not intro_seen:
		intro_seen = true
		_save()


func mark_outro_seen() -> void:
	if not outro_seen:
		outro_seen = true
		_save()


## Кат-сцену уже показывали? Пролог и финал хранятся в intro_seen / outro_seen.
func story_seen(id: String) -> bool:
	if id == Story.PROLOGUE:
		return intro_seen
	if id == Story.EPILOGUE:
		return outro_seen
	return id in _story


func mark_story_seen(id: String) -> void:
	if id == Story.PROLOGUE:
		mark_intro_seen()
	elif id == Story.EPILOGUE:
		mark_outro_seen()
	elif not id in _story:
		_story.append(id)
		_save()


## Показать пролог и кат-сцены глав снова (тестовая панель).
func reset_intro() -> void:
	intro_seen = false
	outro_seen = false
	_story.clear()
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "sensitivity", sensitivity)
	cfg.set_value("audio", "sound", sound_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("controls", "vibration", vibration_on)
	cfg.set_value("intro", "seen", intro_seen)
	cfg.set_value("intro", "outro_seen", outro_seen)
	cfg.set_value("intro", "story", _story)
	cfg.set_value("lang", "language", language)
	cfg.set_value("privacy", "analytics", analytics_on)
	cfg.save(PATH)
	changed.emit()
