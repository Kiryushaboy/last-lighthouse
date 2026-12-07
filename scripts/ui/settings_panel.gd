class_name SettingsPanel
extends VBoxContainer
## Настройки: чувствительность, звук, музыка, вибрация. Один и тот же блок в паузе и в главном меню.

const TRACK := preload("res://ui/slider_track.tres")
const FILL := preload("res://ui/slider_fill.tres")
const PRIVACY_URL := "https://kiryushaboy.github.io/last-lighthouse/privacy.html"

var _sens_label: Label
var _sound: Button
var _music: Button


func _ready() -> void:
	add_theme_constant_override("separation", 20)

	_sens_label = Label.new()
	_sens_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_sens_label)

	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(0, 80)
	slider.min_value = Settings.SENSITIVITY_MIN
	slider.max_value = Settings.SENSITIVITY_MAX
	slider.step = 0.1
	slider.value = Settings.sensitivity
	slider.add_theme_stylebox_override("slider", TRACK)
	slider.add_theme_stylebox_override("grabber_area", FILL)
	slider.add_theme_stylebox_override("grabber_area_highlight", FILL)
	slider.value_changed.connect(func(v): Settings.set_sensitivity(v); _update_label())
	add_child(slider)

	var hint := Label.new()
	hint.text = tr("Больше — меньше вести пальцем до полной скорости")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(hint)

	_sound = _toggle(tr("Звуки"), Settings.sound_on, Settings.set_sound)
	_music = _toggle(tr("Музыка"), Settings.music_on, Settings.set_music)
	_toggle(tr("Вибрация"), Settings.vibration_on, Settings.set_vibration)
	# Язык меняем только из главного меню: оно перезагружается, и все надписи сразу на новом языке.
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path.ends_with("menu.tscn"):
		_language()
		_toggle(tr("Анонимная статистика"), Settings.analytics_on, Settings.set_analytics)
		# Где закон требует согласия на рекламу (ЕС и др.), его можно изменить в любой момент.
		if Ads.privacy_options_required():
			var privacy := Button.new()
			privacy.custom_minimum_size = Vector2(0, 90)
			privacy.focus_mode = Control.FOCUS_NONE
			privacy.text = tr("Реклама: конфиденциальность")
			privacy.pressed.connect(Ads.show_privacy_options)
			add_child(privacy)
		# Google Play требует, чтобы политика конфиденциальности открывалась из самой игры.
		var policy := Button.new()
		policy.custom_minimum_size = Vector2(0, 90)
		policy.focus_mode = Control.FOCUS_NONE
		policy.text = tr("Политика конфиденциальности")
		policy.pressed.connect(func() -> void: OS.shell_open(PRIVACY_URL))
		add_child(policy)
	_update_label()


## Кнопка языка: по кругу «Авто» (по телефону) → «Русский» → «English».
func _language() -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 90)
	b.focus_mode = Control.FOCUS_NONE
	var names := {"ru": "Русский", "en": "English"}
	var current: String = names[Lang.resolve(Settings.language)]
	if Settings.language == "auto":
		b.text = "%s: %s (%s)" % [tr("Язык"), tr("Авто"), current]
	else:
		b.text = "%s: %s" % [tr("Язык"), current]
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.pressed.connect(func() -> void:
		var order := ["auto", "ru", "en"]
		Settings.set_language(order[(order.find(Settings.language) + 1) % order.size()])
		Settings.reopen_settings = true
		get_tree().reload_current_scene.call_deferred())
	add_child(b)


## Большая кнопка-переключатель: на телефоне в неё легко попасть пальцем.
func _toggle(title: String, on: bool, setter: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(0, 90)
	var refresh := func(state: bool): b.text = "%s: %s" % [title, tr("вкл") if state else tr("выкл")]
	refresh.call(on)
	b.toggled.connect(func(state: bool): setter.call(state); refresh.call(state))
	add_child(b)
	return b


func _update_label() -> void:
	_sens_label.text = tr("Чувствительность: %.1f×") % Settings.sensitivity
