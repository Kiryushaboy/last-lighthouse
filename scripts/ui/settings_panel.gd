class_name SettingsPanel
extends VBoxContainer
## Настройки: звук, музыка и вибрация круглыми переключателями, чувствительность ползунком.
## Один и тот же блок в паузе и в главном меню (там ещё язык и ссылки).

const PRIVACY_URL := "https://kiryushaboy.github.io/last-lighthouse/privacy.html"
const ICON_SOUND := preload("res://art/menu/icon_sound.png")
const ICON_MUSIC := preload("res://art/menu/icon_music.png")
const ICON_VIBRO := preload("res://art/menu/icon_vibro.png")

var _sens_label: Label


func _ready() -> void:
	add_theme_constant_override("separation", 26)

	var toggles := HBoxContainer.new()
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 56)
	add_child(toggles)
	toggles.add_child(_round_toggle(ICON_SOUND, tr("Звуки"), Settings.sound_on, Settings.set_sound))
	toggles.add_child(_round_toggle(ICON_MUSIC, tr("Музыка"), Settings.music_on, Settings.set_music))
	toggles.add_child(_round_toggle(ICON_VIBRO, tr("Вибрация"), Settings.vibration_on, Settings.set_vibration))

	var sens := VBoxContainer.new()
	sens.add_theme_constant_override("separation", 0)
	add_child(sens)
	_sens_label = WatchUi.text("", 26, WatchUi.SOFT)
	_sens_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sens.add_child(_sens_label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(0, 76)
	slider.min_value = Settings.SENSITIVITY_MIN
	slider.max_value = Settings.SENSITIVITY_MAX
	slider.step = 0.1
	slider.value = Settings.sensitivity
	slider.add_theme_stylebox_override("slider", _bar(Color(1, 1, 1, 0.13)))
	slider.add_theme_stylebox_override("grabber_area", _bar(WatchUi.CYAN, true))
	slider.add_theme_stylebox_override("grabber_area_highlight", _bar(WatchUi.CYAN, true))
	for g in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(g, _knob())
	slider.value_changed.connect(func(v): Settings.set_sensitivity(v); _update_label())
	sens.add_child(slider)
	var hint := WatchUi.text(tr("Больше — меньше вести пальцем до полной скорости"), 21, WatchUi.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sens.add_child(hint)

	# Язык меняем только из главного меню: оно перезагружается, и все надписи сразу на новом языке.
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path.ends_with("menu.tscn"):
		_language()
		_text_toggle(tr("Анонимная статистика"), Settings.analytics_on, Settings.set_analytics)
		# Где закон требует согласия на рекламу (ЕС и др.), его можно изменить в любой момент.
		if Ads.privacy_options_required():
			var privacy := WatchUi.link(tr("Реклама: конфиденциальность"))
			privacy.pressed.connect(Ads.show_privacy_options)
			add_child(privacy)
		# Google Play требует, чтобы политика конфиденциальности открывалась из самой игры.
		var policy := WatchUi.link(tr("Политика конфиденциальности"), WatchUi.SKY)
		policy.pressed.connect(func() -> void: OS.shell_open(PRIVACY_URL))
		add_child(policy)
	_update_label()


## Кнопка языка: по кругу «Авто» (по телефону) → «Русский» → «English».
func _language() -> void:
	var names := {"ru": "Русский", "en": "English"}
	var current: String = names[Lang.resolve(Settings.language)]
	var text := "%s: %s" % [tr("Язык"), current]
	if Settings.language == "auto":
		text = "%s: %s (%s)" % [tr("Язык"), tr("Авто"), current]
	var b := WatchUi.pill(text, WatchUi.CYAN)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.pressed.connect(func() -> void:
		var order := ["auto", "ru", "en"]
		Settings.set_language(order[(order.find(Settings.language) + 1) % order.size()])
		Settings.reopen_settings = true
		get_tree().reload_current_scene.call_deferred())
	add_child(b)


## Круглый переключатель со значком и подписью снизу: включён — светится, выключен — тусклый.
func _round_toggle(icon: Texture2D, title: String, on: bool, setter: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(122, 122)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st_on := StyleBoxFlat.new()
	st_on.bg_color = Color(0.06, 0.17, 0.33, 0.9)
	st_on.border_color = Color(WatchUi.CYAN, 0.6)
	st_on.set_border_width_all(3)
	st_on.set_corner_radius_all(61)
	st_on.shadow_color = Color(WatchUi.CYAN, 0.25)
	st_on.shadow_size = 16
	st_on.anti_aliasing_size = 1.5
	var st_off := st_on.duplicate() as StyleBoxFlat
	st_off.bg_color = Color(0.04, 0.08, 0.16, 0.9)
	st_off.border_color = Color(1, 1, 1, 0.14)
	st_off.shadow_size = 0
	for s in ["normal", "hover", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, st_off)
	for s in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st_on)
	var pic := WatchUi.picture(icon, 0)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		pic.set("offset_" + side, 33 * (1 if side in ["left", "top"] else -1))
	b.add_child(pic)
	box.add_child(b)
	var l := WatchUi.text(title, 23, WatchUi.SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var refresh := func(state: bool) -> void:
		pic.modulate.a = 1.0 if state else 0.35
		l.modulate.a = 1.0 if state else 0.55
	refresh.call(on)
	b.toggled.connect(func(state: bool) -> void: setter.call(state); refresh.call(state))
	UiFx.add_press_feedback(b)
	return box


## Переключатель строкой текста: «Анонимная статистика: вкл».
func _text_toggle(title: String, on: bool, setter: Callable) -> void:
	var b := WatchUi.link("")
	b.toggle_mode = true
	b.button_pressed = on
	var refresh := func(state: bool) -> void: b.text = "%s: %s" % [title, tr("вкл") if state else tr("выкл")]
	refresh.call(on)
	b.toggled.connect(func(state: bool) -> void: setter.call(state); refresh.call(state))
	add_child(b)


func _bar(color: Color, glow := false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(6)
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	if glow:
		st.shadow_color = Color(color, 0.5)
		st.shadow_size = 8
	return st


## Белый светящийся кружок ползунка.
func _knob() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.52, 0.6, 1.0])
	grad.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.3, 0.85, 1, 0.5), Color(0.3, 0.85, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 76
	tex.height = 76
	return tex


func _update_label() -> void:
	_sens_label.text = tr("Чувствительность: %.1f×") % Settings.sensitivity
