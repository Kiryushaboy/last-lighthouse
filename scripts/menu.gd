extends Node2D
## Главное меню «Бездна под маяком»: маяк на скале и вода главы в разрезе. Ночи идут вглубь: каждая
## пройденная опускает свет маяка ниже, на дне ждёт босс. Отметки ночей на столбе света — они же карта
## (нажал на пройденную и переигрываешь). Буй на воде — задания дня, затонувший сундук на уступе —
## сундук за рекламу, у маяка стоит выбранный герой. Главы листаются пальцем влево-вправо.
## Всё собирается кодом; картинки сцены лежат в art/menu/abyss, значки в art/menu.

const GAME_SCENE := "res://scenes/main.tscn"
const U := AbyssScene.U
const TITLE_FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const SHELL := preload("res://art/menu/icon_shell.png")
const FLAME := preload("res://art/menu/icon_flame.png")
const GEAR := preload("res://art/menu/icon_gear.png")
const EYE := preload("res://art/menu/icon_eye.png")
const STAR_ON := preload("res://art/menu/icon_star_on.png")
const STAR_OFF := preload("res://art/menu/icon_star_off.png")
const CHEST := preload("res://art/chest/epic_icon.svg")
const BUOY := preload("res://art/menu/abyss/buoy.png")
const BUOY_GOLD := preload("res://art/menu/abyss/buoy_gold.png")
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

var _scene: AbyssScene
var _path: DepthPath
var _shells: Label
var _streak_chip: Button
var _streak_num: Label
var _settings_btn: Button
var _caption_l: Label
var _title: Label
var _task: Label
var _story_btn: Button
var _exit: ExitDialog
var _home_btn: Button
var _pager: Pager
var _buoy: Button
var _buoy_pic: TextureRect
var _buoy_label: Label
var _buoy_dot: Panel
var _chest: Button
var _chest_dot: Panel
var _surface := 484.0
var _play: Button
var _play_pic: TextureRect
var _play_text: Label
var _play_sub: Label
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
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_scene = AbyssScene.new()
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
	_exit = ExitDialog.new()
	add_child(_exit)
	# Выход из настроек — сразу, без вопроса: игрок сам нашёл эту кнопку.
	$SettingsLayer/Card/Box/Quit.pressed.connect(App.quit_game)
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
	var s := clampf(h / 1480.0, 0.8, 1.0)  # на коротких экранах маяк и заголовок мельче
	var play_top := h - 24.0 - NavBar.HEIGHT - 26.0 - 137.0
	_surface = (94.0 + 168.0 * s) * U  # поверхность воды: над ней небо и маяк, под ней ночи главы
	# На коротком экране глубина сжимается, чтобы все шесть ночей встали над кнопкой.
	var kd := clampf((play_top - 64.0 - _surface) / (344.0 * U + 24.0), 0.55, 1.0)
	_scene.layout(inset.x + _surface, s, kd)

	_path = DepthPath.new()
	_path.kd = kd
	_path.position = Vector2(0, _surface)
	_path.size = Vector2(720, play_top - 50.0 - _surface)
	_path.metre_text = tr("%d м")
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

	# Заголовок: глава и крупно номер ночи.
	var head := VBoxContainer.new()
	head.position = Vector2(44, 124)
	head.size = Vector2(400, 0)
	head.add_theme_constant_override("separation", -6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(head)
	_caption_l = _caption("", 19, Color(1, 1, 1, 0.88))
	_caption_l.add_theme_constant_override("outline_size", 6)
	_caption_l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.1, 0.5))
	head.add_child(_caption_l)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", int(86 * s))
	_title.add_theme_constant_override("line_spacing", -10)
	_title.add_theme_constant_override("outline_size", 0)
	_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.08, 0.55))
	_title.add_theme_constant_override("shadow_outline_size", 24)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_title)

	# Буй на воде: задания дня.
	_buoy = _clear_button()
	_buoy.size = Vector2(90, 160) * U * s
	_buoy.position = Vector2(19.0 * U, _surface - 89.0 * U * s)
	_buoy.pivot_offset = Vector2(45, 89) * U * s
	_buoy.pressed.connect(_open_daily)
	_ui.add_child(_buoy)
	_buoy_pic = _picture(BUOY, 0)
	_buoy_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_buoy.add_child(_buoy_pic)
	_buoy_dot = _dot()
	_buoy_dot.position = Vector2(56, 8) * U * s
	_buoy.add_child(_buoy_dot)
	_buoy_label = _caption("", 18, Color.WHITE)
	_buoy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color(0.008, 0.03, 0.07, 0.72)
	tag.set_corner_radius_all(17)
	tag.content_margin_left = 14
	tag.content_margin_right = 14
	tag.content_margin_top = 4
	tag.content_margin_bottom = 4
	_buoy_label.add_theme_stylebox_override("normal", tag)
	_buoy_label.position = Vector2(12, _surface + 5.0 * U)
	_ui.add_child(_buoy_label)

	# Затонувший сундук на уступе скалы: сундук за рекламу.
	_chest = _clear_button()
	_chest.size = Vector2(74, 74) * U
	_chest.position = Vector2(50.0 * U, _surface + _scene.depth_of(4) - 46.0 * U)
	_chest.pivot_offset = _chest.size / 2.0
	_chest.pressed.connect(_on_tab.bind("chest"))
	_ui.add_child(_chest)
	var chest_pic := _picture(CHEST, 0)
	chest_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	chest_pic.offset_left = 8.0 * U
	chest_pic.offset_top = 8.0 * U
	chest_pic.offset_right = -8.0 * U
	chest_pic.offset_bottom = -8.0 * U
	_chest.add_child(chest_pic)
	_chest_dot = _dot()
	_chest_dot.position = Vector2(52, 2) * U
	_chest.add_child(_chest_dot)
	_scene.set_ledge(inset.x + _chest.position.y + _chest.size.y - 10.0 * U)

	# Справа под шапкой: история главы и возврат к своей ночи.
	_story_btn = _pill(tr("▶ История главы"), CYAN)
	_story_btn.pressed.connect(_replay_story)
	_ui.add_child(_story_btn)
	_home_btn = _pill("", GOLD)
	_home_btn.pressed.connect(func() -> void: _go_home(); _refresh())
	_ui.add_child(_home_btn)

	# Задание ночи: строка над кнопкой.
	_task = _text("", 23, GOLD)
	_task.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_task.add_theme_constant_override("outline_size", 8)
	_task.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.75))
	_task.position = Vector2(30, play_top - 42)
	_task.size = Vector2(660, 32)
	_task.clip_text = true
	_ui.add_child(_task)

	# Точки глав: сколько их всего и где мы сейчас.
	_pager = Pager.new()
	_pager.position = Vector2(0, play_top + 141)
	_pager.size = Vector2(720, 16)
	_ui.add_child(_pager)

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
	_animated = [top, head, _play, _nav]


## Прозрачная кнопка поверх картинки (буй, сундук).
func _clear_button() -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	UiFx.add_press_feedback(b)
	return b


## Красная точка «есть что забрать».
func _dot() -> Panel:
	var p := Panel.new()
	p.size = Vector2(30, 30)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color("ff3b5c")
	st.set_corner_radius_all(15)
	st.border_color = Color("07122b")
	st.set_border_width_all(3)
	st.shadow_color = Color(1.0, 0.23, 0.36, 0.6)
	st.shadow_size = 8
	st.anti_aliasing_size = 1.5
	p.add_theme_stylebox_override("panel", st)
	return p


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
	_scene.set_hero(SaveData.hero)
	_path.visible = not endless and not tutorial
	_path.set_chapter(ch)
	_path.selected = _selected
	_path.here = progress
	_path.boss_color = AbyssScene.BOSS_COLOR[ch]
	_pager.page = _page
	_pager.visible = not tutorial
	_pager.queue_redraw()
	_shells.text = _group(SaveData.shells)

	# Свет маяка: до ночи, на которой игрок остановился. В бесконечной ночи он достаёт до дна,
	# в главе, куда ещё не дошли, остаётся у поверхности.
	var reach := _path.reach()
	var light := 0.0
	if endless:
		light = _scene.depth_of(5)
	elif tutorial:
		light = _scene.depth_of(0) * 0.5
	elif reach >= 0:
		light = _scene.depth_of(reach)
	_scene.set_light(light, _ui.visible)
	var local := _selected - ch * Nights.NIGHTS_PER_CHAPTER
	_scene.keep_clear(_scene.depth_of(local) if not endless and not tutorial else -9999.0)

	# Заголовок.
	var unlocked := Nights.is_unlocked(_selected)
	var got := SaveData.stars_of(_selected) if not endless else 0
	_task.visible = true
	_task.add_theme_color_override("font_color", GOLD)
	if tutorial:
		_caption_l.text = tr("Обучение")
		_title.text = tr("Первая\nвахта")
		_task.text = tr("Старый смотритель покажет, что к чему")
	elif endless:
		_caption_l.text = tr("Бесконечная ночь")
		_title.text = "∞"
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
		_path.name_text = tr(night.title)
		_path.here_text = tr("Вы здесь") if _selected == progress else (tr("Пройдена") if got > 0 else tr("Закрыта") if not unlocked else tr("Выбрана"))
		if not unlocked:
			_task.text = tr("Откроется после ночи %d") % _selected
			_task.add_theme_color_override("font_color", MUTED)
		elif got < 3:
			_task.text = "☆ " + Nights.task_text(night.task)
		else:
			_task.text = tr("все звёзды собраны")
			_task.add_theme_color_override("font_color", MINT)

	# Босс на дне: кто и когда.
	var boss: Dictionary = Boss.KINDS[chapter.boss]
	_path.boss_title = tr(boss.title)
	var left := boss_night - progress
	if not boss_alive:
		_path.boss_when = tr("повержен")
	elif left <= 0:
		_path.boss_when = tr("этой ночью")
	elif left >= Nights.NIGHTS_PER_CHAPTER:
		_path.boss_when = tr("ждёт на дне")
	else:
		_path.boss_when = tr("через %d %s") % [left, _plural(left, tr("ночь"), tr("ночи"), tr("ночей"))]

	# Справа под шапкой: история главы и метка возврата, если смотрим не свою ночь.
	var at_home := _selected == progress
	var y := 118.0
	_story_btn.visible = not endless and not tutorial and Settings.story_seen(Story.chapter_id(ch))
	if _story_btn.visible:
		_story_btn.reset_size()
		_story_btn.position = Vector2(720 - 40 - _story_btn.get_combined_minimum_size().x, y)
		y += 54.0
	_home_btn.visible = not at_home and not tutorial
	_home_btn.text = tr("к ночи %d ›") % (progress + 1)
	_home_btn.reset_size()
	_home_btn.position = Vector2(720 - 40 - _home_btn.get_combined_minimum_size().x, y)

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
		_play_text.text = (tr("В бой") if _selected == boss_night else tr("Играть")).to_upper()
		_play_sub.text = tr("Ночь %d · свет дойдёт до %d м") % [_selected + 1, (local + 1) * 10]
	else:
		_play_text.text = tr("Переиграть").to_upper()
		_play_sub.text = (tr("Ночь %d · забрать все звёзды") if got < 3 else tr("Ночь %d · все звёзды собраны")) % (_selected + 1)
	_refresh_today()


## Буй с заданиями дня, сундук на уступе и серия в шапке.
func _refresh_today() -> void:
	var on := SaveData.tutorial_done
	_buoy.visible = on
	_buoy_label.visible = on
	_chest.visible = on
	_streak_chip.visible = on
	if not on:
		return
	_streak_num.text = str(Daily.streak())
	var quests := Daily.quests()
	var done := 0
	var to_claim := 1 if Daily.bonus_ready() else 0
	for q: Dictionary in quests:
		if Daily.quest_complete(q):
			done += 1
		if Daily.quest_done(q) and not q.claimed:
			to_claim += 1
	if Daily.streak_ready():
		to_claim += 1
	_buoy_label.text = tr("Задания %d/%d") % [done, quests.size()]
	_buoy_label.reset_size()
	_buoy_dot.visible = to_claim > 0
	_buoy_pic.texture = BUOY_GOLD if to_claim > 0 else BUOY
	var ready := Ads.chest_ready()
	_chest_dot.visible = ready
	_chest.modulate = Color.WHITE if ready else Color(0.55, 0.6, 0.75, 0.8)
	_nav.set_dot("shop", ready)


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
		if _exit.visible:
			_exit.close()
		elif _test_panel.visible:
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
		elif _ui.visible:
			# На главном экране «Назад» спрашивает, выходить ли из игры.
			_exit.open()


func _input(event: InputEvent) -> void:
	# Листание глав пальцем влево-вправо по сцене (выше кругов «на сегодня»).
	if not (event is InputEventScreenTouch) or not _ui.visible:
		return
	if event.pressed:
		_swipe_from = event.position if event.position.y < _play.global_position.y else Vector2.INF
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
	# Буй покачивается на волне, сундук с наградой едва заметно светится.
	_buoy.rotation = deg_to_rad(-5.0) + sin(t * 1.1) * 0.05
	if _chest_dot.visible:
		_chest.scale = Vector2.ONE * (1.0 + 0.04 * sin(t * 2.4))
	_clock += delta
	if _clock >= 1.0 and _ui.visible:
		_clock = 0.0
		_refresh_today()
