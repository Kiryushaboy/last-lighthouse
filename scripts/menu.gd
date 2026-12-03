extends Node2D
## Главное меню в стиле «Ночное стекло»: маяк на ночном море, сверху ракушки, «Каждый день»
## и настройки, в центре текущая глава и большая кнопка «Играть», внизу вкладки
## «Маяк», «Бонусы», «Герои», «Магазин». Всё собирается кодом.

const GAME_SCENE := "res://scenes/map.tscn"  ## «Играть» ведёт на карту маяков
const BG := preload("res://art/splash/bg.png")
const SHELL := preload("res://art/sprites/seashell.svg")
const CALENDAR := preload("res://art/ui/calendar.svg")
const GEAR := preload("res://art/ui/gear.svg")

const HOLD_TIME := 1.2  ## сколько держать «Настройки», чтобы открылось тестовое окно

var _test_panel: TestPanel
var _daily: DailyPanel
var _hold := 0.0
var _holding := false
var _held := false

var _shells: Label
var _play: Button
var _daily_btn: Button
var _daily_dot: Control
var _settings_btn: Button
var _title: Label
var _chapter_caption: Label
var _night_label: Label
var _chapter_bar: ProgressBar
var _stars_label: Label
var _nav: NavBar
var _animated: Array[Control] = []

@onready var _ui: Control = $UI/Root
@onready var _workshop: Workshop = $Workshop
@onready var _settings: CanvasLayer = $SettingsLayer
@onready var _settings_back: Button = $SettingsLayer/Card/Box/Back


func _ready() -> void:
	get_tree().paused = false
	UiTheme.apply(Nights.progress_chapter())
	Sound.play_music("menu")
	_build_background()
	_build()
	SafeArea.apply(_ui)
	_workshop.closed.connect(_show_menu)
	_workshop.tab_requested.connect(_on_tab)
	_daily = DailyPanel.new()
	add_child(_daily)
	_daily.closed.connect(_show_menu)
	_test_panel = TestPanel.new()
	add_child(_test_panel)
	_test_panel.closed.connect(_on_test_closed)
	$SettingsLayer/Card/Box/Quit.pressed.connect(func(): get_tree().quit())
	_settings_back.pressed.connect(func(): _settings.hide(); _show_menu())
	_settings.visibility_changed.connect(_on_settings_visibility)
	_show_menu()
	if Settings.reopen_settings:
		Settings.reopen_settings = false
		_on_settings_pressed()
		return
	UiFx.stagger(_animated, 0.07, 0.1)
	# Первый заход за день: сразу показываем награду за вход.
	if SaveData.tutorial_done and Daily.streak_ready():
		await get_tree().create_timer(0.9).timeout
		if _ui.visible:
			_open_daily()


# --- Сборка экрана ---------------------------------------------------------

## Картина с маяком на всю высоту и затемнение сверху и снизу, чтобы текст читался.
func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var bg := TextureRect.new()
	bg.texture = BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Картину опускаем, растягивая её рамку вниз за край экрана: верх всегда закрыт картиной
	# (раньше рамка начиналась на 80 пикселей ниже и сверху оставалась чёрная полоса).
	bg.offset_bottom = 160
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.26, 0.5, 0.74, 1.0])
	grad.colors = PackedColorArray([Color(0.02, 0.03, 0.1, 0.6), Color(0.02, 0.03, 0.1, 0.0),
			Color(0.02, 0.03, 0.1, 0.0), Color(0.02, 0.03, 0.12, 0.9), Color(0.02, 0.03, 0.1, 0.97)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var shade := TextureRect.new()
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)


func _build() -> void:
	# Верхняя строка: ракушки слева, «Каждый день» и настройки справа.
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 24
	top.offset_bottom = 96
	top.add_theme_constant_override("separation", 16)
	_ui.add_child(top)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiTheme.glass(36, 0.6, 0))
	chip.get_theme_stylebox("panel").content_margin_left = 12
	chip.get_theme_stylebox("panel").content_margin_right = 24
	top.add_child(chip)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 10)
	chip.add_child(purse)
	purse.add_child(_picture(SHELL, 40))
	_shells = Label.new()
	_shells.add_theme_font_size_override("font_size", 30)
	purse.add_child(_shells)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	_daily_btn = _icon_button(CALENDAR)
	_daily_btn.pressed.connect(_open_daily)
	top.add_child(_daily_btn)
	_daily_dot = _dot()
	_daily_btn.add_child(_daily_dot)
	_settings_btn = _icon_button(GEAR)
	_settings_btn.pressed.connect(_on_settings_pressed)
	# Долгое нажатие на настройки открывает скрытое окно тестового режима.
	_settings_btn.button_down.connect(func(): _hold = 0.0; _holding = true; _held = false)
	_settings_btn.button_up.connect(func(): _holding = false)
	top.add_child(_settings_btn)

	# Название и подзаголовок.
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.text = tr("Последний\nмаяк")
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 80)
	_title.add_theme_constant_override("line_spacing", -12)
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 124
	_title.offset_bottom = 300
	_ui.add_child(_title)
	var sub := _caption(tr("Продержитесь до рассвета"), 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 304
	sub.offset_bottom = 340
	_ui.add_child(sub)

	# Низ: карточка главы и «Играть» над вкладками.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_bottom = -(NavBar.HEIGHT + 24 + 36)
	bottom.offset_top = bottom.offset_bottom - 330
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 24)
	_ui.add_child(bottom)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.glass(32, 0.6, 24))
	card.get_theme_stylebox("panel").content_margin_top = 18
	card.get_theme_stylebox("panel").content_margin_bottom = 20
	bottom.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	_chapter_caption = _caption("", 20)
	info.add_child(_chapter_caption)
	_night_label = Label.new()
	_night_label.add_theme_font_size_override("font_size", 32)
	_night_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_night_label)
	_chapter_bar = ProgressBar.new()
	_chapter_bar.show_percentage = false
	_chapter_bar.custom_minimum_size = Vector2(0, 10)
	_chapter_bar.max_value = Nights.NIGHTS_PER_CHAPTER
	info.add_child(_chapter_bar)
	var star_box := VBoxContainer.new()
	star_box.alignment = BoxContainer.ALIGNMENT_CENTER
	star_box.add_theme_constant_override("separation", 0)
	row.add_child(star_box)
	_stars_label = Label.new()
	_stars_label.add_theme_font_size_override("font_size", 30)
	_stars_label.add_theme_color_override("font_color", Color(1, 0.8, 0.38))
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_box.add_child(_stars_label)
	var of := _caption(tr("из %d") % (Nights.count() * 3), 18)
	of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_box.add_child(of)

	_play = Button.new()
	_play.theme_type_variation = &"PrimaryButton"
	_play.text = tr("Играть").to_upper()
	_play.focus_mode = Control.FOCUS_NONE
	_play.custom_minimum_size = Vector2(0, 128)
	_play.add_theme_font_size_override("font_size", 48)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := (_play.get_theme_stylebox(st, "PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
		box.set_corner_radius_all(64)
		_play.add_theme_stylebox_override(st, box)
	_play.pressed.connect(_on_play)
	UiFx.add_press_feedback(_play)
	bottom.add_child(_play)

	_nav = NavBar.new()
	_nav.set_active("home")
	_nav.selected.connect(_on_tab)
	_ui.add_child(_nav)
	_animated = [top, _title, sub, card, _play, _nav]


func _icon_button(tex: Texture2D) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(72, 72)
	var st := UiTheme.glass(24, 0.6, 0)
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	var pic := _picture(tex, 0)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 16
	pic.offset_top = 16
	pic.offset_right = -16
	pic.offset_bottom = -16
	b.add_child(pic)
	UiFx.add_press_feedback(b)
	return b


func _dot() -> Panel:
	var dot := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 0.35, 0.48)
	st.set_corner_radius_all(11)
	st.shadow_color = Color(1, 0.35, 0.48, 0.6)
	st.shadow_size = 8
	dot.add_theme_stylebox_override("panel", st)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -16
	dot.offset_right = 6
	dot.offset_top = -6
	dot.offset_bottom = 16
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


## Мелкая подпись заглавными буквами с разрядкой.
func _caption(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.uppercase = true
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 2
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.78, 0.88, 1, 0.62))
	l.add_theme_constant_override("outline_size", 0)
	return l


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		t.custom_minimum_size = Vector2(side, side)
	return t


# --- Действия --------------------------------------------------------------

func _on_tab(id: String) -> void:
	if id == "home":
		if _workshop.visible:
			_workshop.close()
		return
	_ui.hide()
	if _workshop.visible:
		_workshop.show_tab(id)
	else:
		_workshop.open(id)


func _open_daily() -> void:
	_ui.hide()
	_daily.open()


func _on_play() -> void:
	var next := GAME_SCENE
	# Первый запуск: вместо карты — короткая учебная ночь.
	if not SaveData.tutorial_done:
		SaveData.current_night = Nights.TUTORIAL
		next = "res://scenes/main.tscn"
	# Самое первое «Играть»: сначала кат-сцена начала истории, потом обучение.
	if not Settings.intro_seen:
		StoryScene.go(get_tree(), [Story.PROLOGUE], next, "")
		return
	get_tree().change_scene_to_file(next)


func _on_settings_pressed() -> void:
	if _held:
		return
	_ui.hide()
	_settings.show()


func _on_test_closed() -> void:
	# Тема и открытые главы могли измениться.
	_show_menu()


func _show_menu() -> void:
	_shells.text = _group(SaveData.shells)
	var night := Nights.progress_night()
	var ch := night / Nights.NIGHTS_PER_CHAPTER
	var chapter: Dictionary = Nights.CHAPTERS[mini(ch, Nights.CHAPTERS.size() - 1)]
	_chapter_caption.text = tr("Глава %d · %s") % [ch + 1, tr(chapter.title)]
	_night_label.text = tr("Ночь %d · %s") % [night + 1, tr(Nights.get_night(night).title)]
	if not SaveData.tutorial_done:
		_night_label.text = tr("Обучение")
	_chapter_bar.value = night % Nights.NIGHTS_PER_CHAPTER
	_stars_label.text = "★ %d" % SaveData.total_stars()
	# Задания появляются после обучения. Точка — есть награда, которую можно забрать.
	_daily_btn.visible = SaveData.tutorial_done
	_daily_dot.visible = SaveData.tutorial_done and Daily.pending() > 0
	_nav.set_dot("shop", Ads.chest_ready() and SaveData.tutorial_done)
	_nav.set_active("home")
	_ui.show()


## 1360 → «1 360»: так крупные числа читаются легче.
static func _group(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _unhandled_input(event: InputEvent) -> void:
	# Кнопка «Назад» на Android и Esc на ноутбуке закрывают окна меню.
	if event.is_action_pressed("ui_cancel"):
		if _test_panel.visible:
			_test_panel.close()
		elif _settings.visible:
			_settings_back.pressed.emit()
		elif _workshop.visible:
			_workshop.close()
		elif _daily.visible:
			_daily.close()


func _on_settings_visibility() -> void:
	if _settings.visible:
		UiFx.pop_in($SettingsLayer/Card, $SettingsLayer/Dim)


func _process(_delta: float) -> void:
	if _holding and not _held:
		_hold += _delta
		if _hold >= HOLD_TIME:
			_held = true
			_holding = false
			Settings.vibrate(40, 0.6)
			_ui.hide()
			_test_panel.open()
	# Название мягко покачивается, как на волнах.
	var t := Time.get_ticks_msec() / 1000.0
	_title.rotation = sin(t * 0.8) * 0.015
	_title.pivot_offset = _title.size / 2.0
