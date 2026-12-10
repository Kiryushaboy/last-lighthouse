extends Node2D
## Главное меню «Вахта»: живая сцена с маяком и боссом на горизонте, крупно — ночь, которая ждёт
## игрока, по воде — дорожка ночей главы (она же карта: нажал на пройденную ночь и переигрываешь),
## над кнопкой три круга «на сегодня», внизу вкладки. Главы листаются пальцем влево-вправо.
## Всё собирается кодом; картинки сцены и значки лежат в art/menu.

const GAME_SCENE := "res://scenes/main.tscn"
const U := MenuScene.U
const TITLE_FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const SHELL := preload("res://art/menu/icon_shell.png")
const FLAME := preload("res://art/menu/icon_flame.png")
const GEAR := preload("res://art/menu/icon_gear.png")
const EYE := preload("res://art/menu/icon_eye.png")
const STAR_ON := preload("res://art/menu/icon_star_on.png")
const STAR_OFF := preload("res://art/menu/icon_star_off.png")
const CHEST := preload("res://art/menu/icon_chest_violet.png")
const PLAY := preload("res://art/menu/play.png")
const PLAY_OFF := preload("res://art/menu/play_off.png")
const CYAN := Color("7fe3ff")
const GOLD := Color("ffd56b")
const MINT := Color("7ff5c8")
const MUTED := Color(0.56, 0.64, 0.78)

const HOLD_TIME := 1.2  ## сколько держать «Настройки», чтобы открылось тестовое окно

var _test_panel: TestPanel
var _daily: DailyPanel
var _hold := 0.0
var _holding := false
var _held := false

var _pages := Nights.CHAPTERS.size() + 1  ## последняя страница — бесконечная ночь
var _page := 0
var _selected := 0
var _swipe_from := Vector2.INF
var _clock := 0.0

var _scene: MenuScene
var _path: NightPath
var _shells: Label
var _streak_chip: Button
var _streak_num: Label
var _settings_btn: Button
var _caption_l: Label
var _title: Label
var _name_l: Label
var _stars_row: HBoxContainer
var _stars: Array[TextureRect] = []
var _stars_text: Label
var _task: Label
var _story_btn: Button
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_when: Label
var _here: Label
var _home_btn: Button
var _pager: Pager
var _w_streak: RingWidget
var _w_quests: RingWidget
var _w_chest: RingWidget
var _widgets: HBoxContainer
var _play: Button
var _play_pic: TextureRect
var _play_text: Label
var _play_sub: Label
var _nav: NavBar
var _animated: Array[Control] = []
var _roomy := true  ## экран достаточно высокий, чтобы подписать босса на горизонте

@onready var _ui: Control = $UI/Root
@onready var _workshop: Workshop = $Workshop
@onready var _settings: CanvasLayer = $SettingsLayer
@onready var _settings_back: Button = $SettingsLayer/Card/Box/Back


func _ready() -> void:
	get_tree().paused = false
	UiTheme.apply(Nights.progress_chapter())
	Sound.play_music("menu")
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_scene = MenuScene.new()
	layer.add_child(_scene)
	SafeArea.apply(_ui)
	_build()
	_workshop.closed.connect(_show_menu)
	_daily = DailyPanel.new()
	add_child(_daily)
	_daily.closed.connect(_show_menu)
	_test_panel = TestPanel.new()
	add_child(_test_panel)
	_test_panel.closed.connect(_on_test_closed)
	$SettingsLayer/Card/Box/Quit.pressed.connect(func(): get_tree().quit())
	_settings_back.pressed.connect(func(): _settings.hide(); _show_menu())
	_restyle_settings()
	_settings.visibility_changed.connect(_on_settings_visibility)
	_go_home()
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

func _build() -> void:
	var inset := SafeArea.insets(get_viewport())
	var full := get_viewport().get_visible_rect().size
	var h := full.y - inset.x - inset.y  # высота между вырезом камеры и нижней полоской
	var s := clampf(h / 1480.0, 0.8, 1.0)  # на коротких экранах сцена и заголовок мельче
	var play_top := h - 24.0 - NavBar.HEIGHT - 26.0 - 137.0
	var widgets_top := play_top - 201.0
	var hz := widgets_top - 226.0 * s  # горизонт: над ним небо и босс, под ним дорожка ночей
	_scene.layout(inset.x + hz, s)
	_roomy = h >= 1340.0

	_path = NightPath.new()
	_path.k = U * s
	_path.position = Vector2(0, hz)
	_path.size = Vector2(720, 200.0 * s)
	_path.night_selected.connect(_select)
	_path.locked_pressed.connect(func(n: int) -> void: Settings.vibrate(20, 0.3); _select(n))
	_ui.add_child(_path)

	# Верхняя строка: ракушки слева, серия дней и настройки справа.
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 40
	top.offset_right = -40
	top.offset_top = 24
	top.offset_bottom = 104
	top.add_theme_constant_override("separation", 16)
	_ui.add_child(top)
	var purse := _chip(CYAN)
	purse.pressed.connect(_on_tab.bind("shop"))
	var purse_row := purse.get_meta("row") as HBoxContainer
	_shells = _chip_label()
	purse_row.add_child(_shells)
	purse_row.add_child(ShellMark.after(_shells))
	purse_row.add_child(_plus())
	top.add_child(purse)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	_streak_chip = _chip(Color("ffb52e"))
	_streak_chip.pressed.connect(_open_daily)
	var streak_row := _streak_chip.get_meta("row") as HBoxContainer
	streak_row.add_theme_constant_override("separation", 2)
	streak_row.add_child(_picture(FLAME, 54))
	_streak_num = _chip_label()
	streak_row.add_child(_streak_num)
	var pad := Control.new()
	pad.custom_minimum_size.x = 10
	streak_row.add_child(pad)
	top.add_child(_streak_chip)
	_settings_btn = _round_button(GEAR)
	_settings_btn.pressed.connect(_on_settings_pressed)
	# Долгое нажатие на настройки открывает скрытое окно тестового режима.
	_settings_btn.button_down.connect(func(): _hold = 0.0; _holding = true; _held = false)
	_settings_btn.button_up.connect(func(): _holding = false)
	top.add_child(_settings_btn)

	# Заголовок: глава, крупно номер ночи, её имя, звёзды и задание.
	var head := VBoxContainer.new()
	head.position = Vector2(48, 138)
	head.size = Vector2(470, 0)
	head.add_theme_constant_override("separation", 0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(head)
	_caption_l = _caption("", 21, CYAN)
	head.add_child(_caption_l)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", int(108 * s))
	_title.add_theme_constant_override("line_spacing", -10)
	_title.add_theme_constant_override("outline_size", 0)
	_title.add_theme_color_override("font_shadow_color", Color(0.3, 0.85, 1.0, 0.22))
	_title.add_theme_constant_override("shadow_outline_size", 30)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_title)
	_name_l = _text("", int(maxf(30, 35 * s)), Color(0.86, 0.9, 1.0))
	_name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_l.custom_minimum_size.x = 390
	head.add_child(_name_l)
	head.add_child(_spacer(int(20 * s)))
	_stars_row = HBoxContainer.new()
	_stars_row.add_theme_constant_override("separation", 8)
	_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_stars_row)
	for i in 3:
		var star := _picture(STAR_OFF, 48)
		_stars.append(star)
		_stars_row.add_child(star)
	_stars_text = _text("", 24, Color(0.71, 0.77, 0.89))
	_stars_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stars_row.add_child(_spacer(0, 4))
	_stars_row.add_child(_stars_text)
	head.add_child(_spacer(8))
	_task = _text("", 23, GOLD)
	_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task.custom_minimum_size.x = 400
	head.add_child(_task)
	# Пересмотреть сюжетную сцену главы (появляется, когда её уже показывали).
	_story_btn = _pill(tr("▶ История главы"), CYAN)
	_story_btn.pressed.connect(_replay_story)
	head.add_child(_spacer(10))
	head.add_child(_story_btn)

	# Подпись у босса на горизонте.
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(150 * U * s, hz - 86 * U * s)
	_boss_box.size = Vector2(230, 0)
	_boss_box.add_theme_constant_override("separation", 0)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_boss_box)
	var boss_row := HBoxContainer.new()
	boss_row.add_theme_constant_override("separation", 8)
	boss_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(boss_row)
	var eye := _picture(EYE, 34)
	eye.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	boss_row.add_child(eye)
	_boss_name = _caption("", 20, Color("ff8fb0"))
	_boss_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_name.custom_minimum_size.x = 180
	_boss_name.add_theme_constant_override("line_spacing", -2)
	boss_row.add_child(_boss_name)
	_boss_when = _text("", 22, Color(0.91, 0.71, 0.79))
	_boss_box.add_child(_boss_when)

	_here = _caption(tr("Вы здесь"), 19, GOLD)
	_here.add_theme_constant_override("outline_size", 8)
	_here.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.1, 0.7))
	_ui.add_child(_here)
	_home_btn = _pill("", GOLD)
	_home_btn.pressed.connect(func() -> void: _go_home(); _refresh())
	_ui.add_child(_home_btn)

	# Точки глав: сколько их всего и где мы сейчас.
	_pager = Pager.new()
	_pager.position = Vector2(0, play_top + 141)
	_pager.size = Vector2(720, 16)
	_ui.add_child(_pager)

	# Три круга «на сегодня».
	_widgets = HBoxContainer.new()
	_widgets.position = Vector2(24, widgets_top)
	_widgets.size = Vector2(672, 190)
	_widgets.add_theme_constant_override("separation", 0)
	_ui.add_child(_widgets)
	_w_streak = _widget(_open_daily)
	_w_streak.ring_color = Color("ffb52e")
	_w_streak.icon_tex = FLAME
	_w_quests = _widget(_open_daily)
	_w_chest = _widget(_on_tab.bind("chest"))
	_w_chest.ring_color = Color("c07bff")
	_w_chest.icon_tex = CHEST

	# Одна главная кнопка.
	_play = Button.new()
	_play.flat = true
	_play.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_play.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_play.position = Vector2(55, play_top)
	_play.size = Vector2(610, 137)
	_play.pivot_offset = _play.size / 2.0
	_play.pressed.connect(_on_play)
	_ui.add_child(_play)
	_play_pic = _picture(PLAY, 0)
	_play_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_play_pic.position = Vector2(-40, -40) * U
	_play_pic.size = Vector2(410, 154) * U
	_play.add_child(_play_pic)
	_play_text = Label.new()
	_play_text.add_theme_font_override("font", TITLE_FONT)
	_play_text.add_theme_font_size_override("font_size", 50)
	_play_text.add_theme_color_override("font_color", Color("2b1600"))
	_play_text.add_theme_constant_override("outline_size", 0)
	_play_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_text.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_play_text.offset_top = 16
	_play_text.offset_bottom = 78
	_play_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(_play_text)
	_play_sub = _text("", 24, Color(0.17, 0.09, 0.0, 0.8))
	_play_sub.add_theme_constant_override("outline_size", 0)
	_play_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_play_sub.offset_top = 80
	_play_sub.offset_bottom = 112
	_play.add_child(_play_sub)
	UiFx.add_press_feedback(_play)

	_nav = NavBar.new()
	_nav.set_active("home")
	_nav.selected.connect(_on_tab)
	_ui.add_child(_nav)
	_animated = [top, head, _widgets, _play, _nav]


func _widget(action: Callable) -> RingWidget:
	var w := RingWidget.new()
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.pressed.connect(action)
	_widgets.add_child(w)
	return w


## Стеклянная плашка-кнопка в верхней строке. Содержимое кладётся в ряд из меты "row".
func _chip(border: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 80)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.1, 0.2, 0.9)
	st.border_color = Color(border, 0.45)
	st.set_border_width_all(3)
	st.set_corner_radius_all(40)
	st.shadow_color = Color(border, 0.16)
	st.shadow_size = 14
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(14, 0)
	b.add_child(row)
	# Кнопка растягивается по содержимому ряда.
	row.minimum_size_changed.connect(func() -> void:
		row.size = Vector2(row.get_combined_minimum_size().x, 80)
		b.custom_minimum_size.x = row.size.x + 28)
	b.set_meta("row", row)
	UiFx.add_press_feedback(b)
	return b


func _chip_label() -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Зелёный кружок «+» в плашке ракушек.
func _plus() -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(54, 54)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color("3fd9a4")
	st.set_corner_radius_all(27)
	st.shadow_color = Color(0.31, 0.89, 0.69, 0.5)
	st.shadow_size = 8
	st.anti_aliasing_size = 1.5
	p.add_theme_stylebox_override("panel", st)
	var l := Label.new()
	l.text = "+"
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color("03271c"))
	l.add_theme_constant_override("outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = -4
	p.add_child(l)
	return p


func _round_button(tex: Texture2D) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(80, 80)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.1, 0.2, 0.9)
	st.border_color = Color(1, 1, 1, 0.16)
	st.set_border_width_all(3)
	st.set_corner_radius_all(40)
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	var pic := _picture(tex, 0)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 13
	pic.offset_top = 13
	pic.offset_right = -13
	pic.offset_bottom = -13
	b.add_child(pic)
	UiFx.add_press_feedback(b)
	return b


## Маленькая кнопка-метка с тонкой кромкой.
func _pill(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 21)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, color)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.075, 0.15, 0.8)
	st.border_color = Color(color, 0.55)
	st.set_border_width_all(2)
	st.set_corner_radius_all(22)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	UiFx.add_press_feedback(b)
	return b


## Мелкая подпись заглавными буквами с разрядкой.
func _caption(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.uppercase = true
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 3
	font.variation_embolden = 0.6
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _text(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.1, 0.45))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _spacer(height: int, width := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		t.custom_minimum_size = Vector2(side, side)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


# --- Что показано ----------------------------------------------------------

## Вернуться к ночи, на которой игрок остановился.
func _go_home() -> void:
	_selected = Nights.progress_night()
	_page = _selected / Nights.NIGHTS_PER_CHAPTER


func _select(night: int) -> void:
	if night == _selected:
		return
	_selected = night
	_refresh()
	UiFx.bump(_title, 1.06)


## Перелистнуть главу. На новой странице выбираем первую непройденную открытую ночь.
func _turn(step: int) -> void:
	var page := clampi(_page + step, 0, _pages - 1)
	if page == _page or not SaveData.tutorial_done:
		return
	_page = page
	if page >= Nights.CHAPTERS.size():
		_selected = Nights.ENDLESS
	else:
		_selected = page * Nights.NIGHTS_PER_CHAPTER
		for i in Nights.NIGHTS_PER_CHAPTER:
			var n := page * Nights.NIGHTS_PER_CHAPTER + i
			if Nights.is_unlocked(n):
				_selected = n
				if SaveData.stars_of(n) == 0:
					break
	_refresh()
	UiFx.bump(_title, 1.06)


func _refresh() -> void:
	var tutorial := not SaveData.tutorial_done
	var endless := _page >= Nights.CHAPTERS.size()
	var ch := mini(_page, Nights.CHAPTERS.size() - 1)
	var chapter: Dictionary = Nights.CHAPTERS[ch]
	var progress := Nights.progress_night()
	var boss_night := ch * Nights.NIGHTS_PER_CHAPTER + Nights.NIGHTS_PER_CHAPTER - 1
	var boss_alive := SaveData.stars_of(boss_night) == 0
	UiTheme.apply(ch)
	_scene.set_chapter(ch, boss_alive and not endless)
	_path.visible = not endless
	_path.set_chapter(ch)
	_path.selected = _selected
	_path.here = progress
	_pager.page = _page
	_pager.visible = not tutorial
	_pager.queue_redraw()
	_shells.text = _group(SaveData.shells)

	# Заголовок.
	var unlocked := Nights.is_unlocked(_selected)
	var got := SaveData.stars_of(_selected) if not endless else 0
	_stars_row.visible = unlocked and not endless and not tutorial
	_task.visible = true
	_task.add_theme_color_override("font_color", GOLD)
	if tutorial:
		_caption_l.text = tr("Обучение")
		_title.text = tr("Первая\nвахта")
		_name_l.text = tr("Старый смотритель покажет, что к чему")
		_task.visible = false
	elif endless:
		_caption_l.text = tr("Испытание на выносливость")
		_title.text = "∞"
		_name_l.text = tr("Бесконечная ночь")
		var best := int(SaveData.best_time)
		if not unlocked:
			_task.text = tr("Откроется после ночи %d") % (Nights.ENDLESS_AFTER + 1)
			_task.add_theme_color_override("font_color", MUTED)
		elif best > 0:
			_task.text = tr("Рекорд: %d:%02d · врагов %d") % [best / 60, best % 60, SaveData.best_kills]
		else:
			_task.text = tr("Событие каждые 2 минуты, босс каждые 5")
	else:
		var night := Nights.get_night(_selected)
		_caption_l.text = tr("Глава %d · %s") % [ch + 1, tr(chapter.title)]
		_title.text = tr("Ночь %d") % (_selected + 1)
		_name_l.text = tr(night.title)
		for i in 3:
			_stars[i].texture = STAR_ON if i < got else STAR_OFF
		_stars_text.text = [tr("3 звезды ждут"), tr("не хватает двух"), tr("не хватает одной"), tr("все звёзды собраны")][got]
		if not unlocked:
			_task.text = tr("Откроется после ночи %d") % _selected
			_task.add_theme_color_override("font_color", MUTED)
		elif got < 3:
			_task.text = "☆ " + Nights.task_text(night.task)
		else:
			_task.visible = false
	_story_btn.visible = not endless and not tutorial and Settings.story_seen(Story.chapter_id(ch))

	# Босс на горизонте: кто и когда.
	_boss_box.visible = not endless and not tutorial and _roomy
	var boss: Dictionary = Boss.KINDS[chapter.boss]
	_boss_name.text = tr(boss.title)
	var left := boss_night - progress
	if not boss_alive:
		_boss_when.text = tr("повержен")
		_boss_when.add_theme_color_override("font_color", MINT)
	else:
		_boss_when.add_theme_color_override("font_color", Color(0.91, 0.71, 0.79))
		if left <= 0:
			_boss_when.text = tr("этой ночью")
		elif left >= Nights.NIGHTS_PER_CHAPTER:
			_boss_when.text = tr("ждёт в конце главы")
		else:
			_boss_when.text = tr("через %d %s") % [left, _plural(left, tr("ночь"), tr("ночи"), tr("ночей"))]

	# «Вы здесь» у текущей ночи и метка возврата, если смотрим другую.
	var at_home := _selected == progress
	var here_visible := at_home and not endless and not tutorial
	_here.visible = here_visible
	if here_visible:
		var i := progress % Nights.NIGHTS_PER_CHAPTER
		var spot: Vector2 = _path.position + Vector2(NightPath.SPOTS[i][0], NightPath.SPOTS[i][1]) * _path.k
		var r: float = NightPath.SPOTS[i][2] * _path.k
		_here.position = spot + Vector2(r + 12, -12) if i < 3 else spot + Vector2(r + 10, -14)
	_home_btn.visible = not at_home and not tutorial
	_home_btn.text = tr("к ночи %d ›") % (progress + 1)
	_home_btn.reset_size()
	_home_btn.position = Vector2(720 - 40 - _home_btn.get_combined_minimum_size().x, _path.position.y + 150 * _path.k / U)

	# Кнопка.
	var can_play := unlocked or tutorial
	_play.disabled = not can_play
	_play_pic.texture = PLAY if can_play else PLAY_OFF
	if tutorial:
		_play_text.text = tr("Играть").to_upper()
		_play_sub.text = tr("Обучение · 1 минута")
	elif not can_play:
		_play_text.text = tr("Закрыто").to_upper()
		_play_sub.text = tr("Сначала пройдите ночь %d") % (progress + 1)
	elif endless:
		_play_text.text = tr("Играть").to_upper()
		_play_sub.text = tr("Сколько продержитесь?")
	elif got == 0:
		_play_text.text = tr("Играть").to_upper()
		_play_sub.text = tr("Ночь %d · %d мин до рассвета") % [_selected + 1, int(Nights.get_night(_selected).time) / 60]
	else:
		_play_text.text = tr("Переиграть").to_upper()
		_play_sub.text = (tr("Ночь %d · забрать все звёзды") if got < 3 else tr("Ночь %d · все звёзды собраны")) % (_selected + 1)
	_refresh_today()


## Круги «на сегодня» и серия в шапке. Таймеры в них тикают раз в секунду.
func _refresh_today() -> void:
	var on := SaveData.tutorial_done
	_widgets.visible = on
	_streak_chip.visible = on
	if not on:
		return
	var streak := Daily.streak()
	_streak_num.text = str(streak)
	_w_streak.fraction = Daily.streak_filled() / float(Daily.STREAK.size())
	if Daily.streak_ready():
		_w_streak.badge = 1
		_w_streak.set_texts(_streak_text(streak), tr("забрать +%d") % Daily.streak_reward(streak), MINT)
	else:
		_w_streak.badge = 0
		_w_streak.set_texts(_streak_text(streak), tr("завтра +%d") % Daily.streak_reward(streak), GOLD)
	var quests := Daily.quests()
	var done := 0
	var to_claim := 1 if Daily.bonus_ready() else 0
	for q: Dictionary in quests:
		if Daily.quest_done(q):
			done += 1
			if not q.claimed:
				to_claim += 1
	_w_quests.center_text = "%d/%d" % [done, quests.size()]
	_w_quests.fraction = done / float(maxi(quests.size(), 1))
	_w_quests.badge = to_claim
	if to_claim > 0:
		_w_quests.set_texts(tr("Задания дня"), tr("забрать награду"), MINT)
	else:
		_w_quests.set_texts(tr("Задания дня"), tr("ещё %s") % _timer(Daily.seconds_to_reset()))
	if Ads.chest_ready():
		_w_chest.fraction = 1.0
		_w_chest.icon_dim = false
		_w_chest.badge = 1
		_w_chest.set_texts(tr("Сундук готов"), tr("бесплатно"), MINT)
	else:
		_w_chest.fraction = 0.0
		_w_chest.icon_dim = true
		_w_chest.badge = 0
		_w_chest.set_texts(tr("Сундук"), tr("ещё %s") % _timer(Daily.seconds_to_reset()))
	_nav.set_dot("shop", Ads.chest_ready())


func _streak_text(days: int) -> String:
	return tr("Серия %d %s") % [days, _plural(days, tr("день"), tr("дня"), tr("дней"))]


static func _timer(seconds: int) -> String:
	return "%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]


## Русское склонение после числа: 1 ночь, 2 ночи, 5 ночей.
static func _plural(n: int, one: String, few: String, many: String) -> String:
	var d := n % 10
	var h := n % 100
	if d == 1 and h != 11:
		return one
	if d >= 2 and d <= 4 and (h < 12 or h > 14):
		return few
	return many


## Точки глав над кругами: пройденные главы золотые, текущая страница длинная.
class Pager extends Control:
	var page := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var n := Nights.CHAPTERS.size() + 1
		var step := 20.0
		var x := (size.x - (n - 1) * step - 16.0) / 2.0
		for i in n:
			var lit := i < Nights.CHAPTERS.size() and SaveData.stars_of(i * Nights.NIGHTS_PER_CHAPTER + Nights.NIGHTS_PER_CHAPTER - 1) > 0
			var color := Color(1.0, 0.84, 0.42, 0.95) if lit else Color(1, 1, 1, 0.22)
			var w := 22.0 if i == page else 6.0
			if i == page:
				color = Color(0.5, 0.89, 1.0)
			draw_rect(Rect2(x, 5, w, 6), color)
			draw_circle(Vector2(x, 8), 3.0, color)
			draw_circle(Vector2(x + w, 8), 3.0, color)
			x += step + (w - 6.0)


# --- Действия --------------------------------------------------------------

func _on_tab(id: String) -> void:
	if id == "home":
		if _workshop.visible:
			_workshop.close()
		return
	_ui.hide()
	# «shop» — просто Магазин на той вкладке, где игрок был; иначе сразу нужная вкладка.
	if not _workshop.visible:
		_workshop.open("" if id == "shop" else id)
	elif id != "shop":
		_workshop.show_tab(id)


func _open_daily() -> void:
	_ui.hide()
	_daily.open()


func _on_play() -> void:
	# Первый запуск: короткая учебная ночь, а перед ней — кат-сцена начала истории.
	if not SaveData.tutorial_done:
		SaveData.current_night = Nights.TUTORIAL
		if not Settings.intro_seen:
			StoryScene.go(get_tree(), [Story.PROLOGUE], GAME_SCENE, "")
		else:
			get_tree().change_scene_to_file(GAME_SCENE)
		return
	if not Nights.is_unlocked(_selected):
		return
	SaveData.current_night = _selected
	# Первая ночь новой главы: сначала её кат-сцена.
	StoryScene.enter_night(get_tree(), _selected, GAME_SCENE)


func _replay_story() -> void:
	# Первая глава — вместе с прологом, чтобы история читалась с начала.
	var ids := [Story.chapter_id(_page)]
	if _page == 0:
		ids.push_front(Story.PROLOGUE)
	var cs := Cutscene.create(ids, Cutscene.chapter_music(_page))
	cs.overlay = true
	cs.finished.connect(func(): Sound.play_music("menu"))
	add_child(cs)


## Окно настроек в подаче «Вахты»: без рамки, заголовок шрифтом названия, одна золотая кнопка.
func _restyle_settings() -> void:
	($SettingsLayer/Dim as ColorRect).color = Color(WatchUi.NIGHT, 0.92)
	($SettingsLayer/Card as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box: VBoxContainer = $SettingsLayer/Card/Box
	box.add_theme_constant_override("separation", 24)
	var title: Label = $SettingsLayer/Card/Box/Title
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_constant_override("outline_size", 0)
	_settings_back.hide()
	var back := WatchUi.cta(tr("Назад"))
	back.pressed.connect(_settings_back.pressed.emit)
	box.add_child(back)
	var quit: Button = $SettingsLayer/Card/Box/Quit
	var quit_link := WatchUi.link(quit.text, Color(1.0, 0.56, 0.69))
	quit_link.pressed.connect(quit.pressed.emit)
	quit.hide()
	box.add_child(quit_link)


func _on_settings_pressed() -> void:
	if _held:
		return
	_ui.hide()
	_settings.show()


func _on_test_closed() -> void:
	# Открытые главы могли измениться.
	_go_home()
	_show_menu()


func _show_menu() -> void:
	_refresh()
	# Плашка уже переехала на «Маяк» в панели Магазина: здесь она просто стоит на месте.
	_nav.set_active("home", false)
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
		elif _selected != Nights.progress_night():
			_go_home()
			_refresh()


func _input(event: InputEvent) -> void:
	# Листание глав пальцем влево-вправо по сцене (выше кругов «на сегодня»).
	if not (event is InputEventScreenTouch) or not _ui.visible:
		return
	if event.pressed:
		_swipe_from = event.position if event.position.y < _widgets.global_position.y else Vector2.INF
	elif _swipe_from != Vector2.INF:
		var d: Vector2 = event.position - _swipe_from
		_swipe_from = Vector2.INF
		if absf(d.x) > 110.0 and absf(d.x) > absf(d.y) * 1.5:
			_turn(-1 if d.x > 0.0 else 1)


func _on_settings_visibility() -> void:
	if _settings.visible:
		UiFx.pop_in($SettingsLayer/Card, $SettingsLayer/Dim)


func _process(delta: float) -> void:
	if _holding and not _held:
		_hold += delta
		if _hold >= HOLD_TIME:
			_held = true
			_holding = false
			Settings.vibrate(40, 0.6)
			_ui.hide()
			_test_panel.open()
	# Главная кнопка едва заметно дышит, таймеры в кругах тикают.
	var t := Time.get_ticks_msec() / 1000.0
	if not _play.disabled and not _play.button_pressed:
		_play_pic.modulate = Color.WHITE.lerp(Color(1.12, 1.1, 1.0), 0.5 + 0.5 * sin(t * 2.2))
	_clock += delta
	if _clock >= 1.0 and _ui.visible:
		_clock = 0.0
		_refresh_today()
