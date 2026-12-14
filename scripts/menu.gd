extends Node2D
## Главное меню «Тихая гавань»: островок у маяка, вид сверху (сцена HavenScene). По берегу 12 фонарей:
## каждая победа в вылазке зажигает один. Золотая кнопка ведёт в вылазку на остров «Причал».
## Нажимаются сами предметы островка: герой у костра — экран героев, домик — мастерская,
## буй на воде — задания дня, сундук на берегу — сундук за рекламу.
## Всё собирается кодом; картинки сцены лежат в art/menu/haven, значки в art/menu.

const GAME_SCENE := "res://scenes/main.tscn"
const U := 720.0 / 390.0  ## макет нарисован на экране шириной 390, игра — 720
const TITLE_FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const SHELL := preload("res://art/menu/icon_shell.png")
const FLAME := preload("res://art/menu/icon_flame.png")
const GEAR := preload("res://art/menu/icon_gear.png")
const PLAY := preload("res://art/menu/play.png")
const CYAN := Color("7fe3ff")
const GOLD := Color("ffd56b")
const MINT := Color("7ff5c8")
const MUTED := Color(0.64, 0.71, 0.84)

const HOLD_TIME := 1.2  ## сколько держать «Настройки», чтобы открылось тестовое окно

static var _lit_shown := -1  ## сколько фонарей горело, когда игрок видел экран в прошлый раз

var _test_panel: TestPanel
var _daily: DailyPanel
var _hold := 0.0
var _holding := false
var _held := false
var _clock := 0.0

var _scene: HavenScene
var _shells: Label
var _streak_chip: Button
var _streak_num: Label
var _settings_btn: Button
var _sub: Label
var _exit: ExitDialog
var _buoy: Button
var _buoy_tag: HBoxContainer
var _chest: Button
var _chest_tag: HBoxContainer
var _house: Button
var _house_tag: HBoxContainer
var _hero: Button
var _lamps_tag: HBoxContainer
var _play: Button
var _play_pic: TextureRect
var _play_text: Label
var _play_sub: Label
var _nav: NavBar
var _animated: Array[Control] = []

@onready var _ui: Control = $UI/Root
@onready var _workshop: Workshop = $Workshop
var _house_screen: HouseScreen
@onready var _settings: CanvasLayer = $SettingsLayer
@onready var _settings_back: Button = $SettingsLayer/Card/Box/Back


const ISLAND_ZOOM := 1.12


func _ready() -> void:
	get_tree().paused = false
	UiTheme.apply()
	Sound.play_music("menu")
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var sea := ColorRect.new()
	sea.color = Color("030711")
	sea.set_anchors_preset(Control.PRESET_FULL_RECT)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sea)
	_scene = HavenScene.new()
	layer.add_child(_scene)
	# Сверху и снизу сцена уходит в темноту, чтобы шапка и кнопка читались.
	layer.add_child(_fade(true))
	layer.add_child(_fade(false))
	SafeArea.apply(_ui)
	_build()
	_workshop.closed.connect(_show_menu)
	_house_screen = HouseScreen.new()
	add_child(_house_screen)
	_house_screen.closed.connect(_show_menu)
	_house_screen.shop_pressed.connect(func() -> void:
		_house_screen.hide()
		_workshop.open())
	_daily = DailyPanel.new()
	add_child(_daily)
	_daily.closed.connect(_show_menu)
	_test_panel = TestPanel.new()
	add_child(_test_panel)
	_test_panel.closed.connect(_show_menu)
	_exit = ExitDialog.new()
	add_child(_exit)
	# Выход из настроек — сразу, без вопроса: игрок сам нашёл эту кнопку.
	$SettingsLayer/Card/Box/Quit.pressed.connect(App.quit_game)
	_settings_back.pressed.connect(func(): _settings.hide(); _show_menu())
	_restyle_settings()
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


## Затемнение края экрана: сверху под шапкой или снизу под кнопкой.
func _fade(at_top: bool) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0.012, 0.027, 0.067, 0.95 if at_top else 0.0))
	g.set_color(1, Color(0.012, 0.027, 0.067, 0.0 if at_top else 0.92))
	if at_top:
		g.set_offset(0, 0.3)
	else:
		g.set_offset(1, 0.62)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 4
	tex.height = 128
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_TOP_WIDE if at_top else Control.PRESET_BOTTOM_WIDE)
	if at_top:
		r.offset_bottom = 480
	else:
		r.offset_top = -560
	return r


# --- Сборка экрана ---------------------------------------------------------

func _build() -> void:
	var inset := SafeArea.insets(get_viewport())
	var full := get_viewport().get_visible_rect().size
	var h := full.y - inset.x - inset.y  # высота между вырезом камеры и нижней полоской
	var play_top := h - 24.0 - NavBar.HEIGHT - 26.0 - 137.0
	# Островок стоит между заголовком и кнопкой; на коротком экране он мельче.
	var room := play_top - 270.0
	# ISLAND_ZOOM: островок чуть крупнее (просьба 14 дек), экран не перекомпонуем.
	var k := clampf(room / 960.0, 0.66, 1.0) * ISLAND_ZOOM
	_scene.scale = Vector2.ONE * k
	_scene.position = Vector2(356.0, inset.x + 270.0 + room * 0.55)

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

	# Заголовок: островок и сколько фонарей уже горит.
	var head := VBoxContainer.new()
	head.position = Vector2(44, 124)
	head.size = Vector2(632, 0)
	head.add_theme_constant_override("separation", -2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(head)
	var cap := _caption(tr("Островок"), 19, Color(1, 1, 1, 0.75))
	head.add_child(cap)
	var title := Label.new()
	title.text = tr("Тихая гавань")
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_constant_override("outline_size", 0)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.08, 0.55))
	title.add_theme_constant_override("shadow_outline_size", 24)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	_sub = _text("", 27, MUTED)
	head.add_child(_sub)

	# Предметы островка нажимаются сами: над каждым прозрачная кнопка и короткая подпись.
	_house = _spot(HavenScene.HOUSE, Vector2(170, 150), inset.x, _open_house)
	_hero = _spot(HavenScene.HERO, Vector2(110, 110), inset.x, func() -> void: _on_tab("heroes"))
	_chest = _spot(HavenScene.CHEST, Vector2(100, 96), inset.x, func() -> void: _on_tab("chest"))
	_buoy = _spot(HavenScene.BUOY, Vector2(110, 110), inset.x, _open_daily)
	_house_tag = _tag(HavenScene.HOUSE + Vector2(-2, -42), inset.x)
	_set_tag(_house_tag, tr("Домик"))
	_chest_tag = _tag(HavenScene.CHEST + Vector2(0, 26), inset.x)
	_buoy_tag = _tag(HavenScene.BUOY + Vector2(0, 34), inset.x)
	_lamps_tag = _tag(HavenScene.lamp_point(0) + Vector2(0, -22), inset.x)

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


## Прозрачная кнопка над предметом островка.
func _spot(at: Vector2, size: Vector2, inset_top: float, action: Callable) -> Button:
	var b := _clear_button()
	b.size = size * _scene.scale.x
	b.position = _scene.to_screen(at) - Vector2(0, inset_top) - b.size / 2.0
	b.pivot_offset = b.size / 2.0
	b.pressed.connect(action)
	_ui.add_child(b)
	return b


## Подпись у предмета островка: ряд коротких слов, середина ряда стоит в точке at.
func _tag(at: Vector2, inset_top: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("at", _scene.to_screen(at) - Vector2(0, inset_top))
	_ui.add_child(row)
	return row


## Текст подписи: белые слова, мятные числа (value), красная точка «есть что забрать» (dot).
func _set_tag(row: HBoxContainer, text: String, value := "", dot := false) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	if dot:
		var d := _dot()
		d.custom_minimum_size = Vector2(22, 22)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		(d.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(11)
		row.add_child(d)
	for part in [[text, Color.WHITE], [value, MINT]]:
		if part[0] == "":
			continue
		var l := _text(part[0], 22, part[1])
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0.0, 0.01, 0.04, 0.7))
		row.add_child(l)
	row.reset_size()
	row.position = (row.get_meta("at") as Vector2) - row.get_combined_minimum_size() / 2.0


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

func _refresh() -> void:
	var tutorial := not SaveData.tutorial_done
	var lit := clampi(SaveData.lanterns, 0, HavenScene.LAMPS)
	_shells.text = _group(SaveData.shells)
	_scene.set_hero(SaveData.hero)
	# Новый фонарь вспыхивает, когда игрок возвращается с победой.
	_scene.set_lit(lit, _lit_shown >= 0 and lit > _lit_shown)
	_lit_shown = lit
	if tutorial:
		_sub.text = tr("Маяк острова погашен. Всё покажем по пути")
		_play_text.text = tr("В вылазку").to_upper()
		_play_sub.text = tr("Причал · Берег · около 3 минут")
	else:
		if lit == 0:
			_sub.text = tr("Фонари ещё не горят. Зажгите первый")
		elif lit >= HavenScene.LAMPS:
			_sub.text = tr("Горят все %d фонарей") % HavenScene.LAMPS
		else:
			_sub.text = tr("%s %d %s из %d · до Кракена %d") % [_plural(lit, tr("Горит"), tr("Горят"), tr("Горит")), lit,
					_plural(lit, tr("фонарь"), tr("фонаря"), tr("фонарей")), HavenScene.LAMPS, HavenScene.LAMPS - lit]
		_play_text.text = tr("В вылазку").to_upper()
		_play_sub.text = tr("Причал · Берег · около 3 минут")
	_set_tag(_lamps_tag, tr("Фонари"), tr("%d из %d") % [lit, HavenScene.LAMPS])
	_refresh_today()


## Буй с заданиями дня, сундук на берегу и серия в шапке.
func _refresh_today() -> void:
	var on := SaveData.tutorial_done
	for c: CanvasItem in [_buoy, _buoy_tag, _chest, _chest_tag, _house, _house_tag, _hero, _lamps_tag, _streak_chip]:
		c.visible = on
	_scene.buoy.visible = on
	_scene.chest.visible = on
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
	_set_tag(_buoy_tag, tr("Задания"), "%d/%d" % [done, quests.size()], to_claim > 0)
	var ready := Ads.chest_ready()
	_set_tag(_chest_tag, tr("Сундук"), "", ready)
	_set_tag(_house_tag, tr("Домик"), "", HouseScreen.can_buy_any())
	_scene.chest.modulate = Color.WHITE if ready else Color(0.6, 0.65, 0.8, 0.85)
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


func _open_house() -> void:
	_ui.hide()
	_house_screen.open()


func _open_daily() -> void:
	_ui.hide()
	_daily.open()


func _on_play() -> void:
	SaveData.current_night = Nights.SORTIE
	SaveData.resume_sortie = false
	if SaveData.can_resume_sortie():
		_ask_resume()
		return
	get_tree().change_scene_to_file(GAME_SCENE)


## Вылазка сохранена на привале: продолжить с костра или начать с причала.
func _ask_resume() -> void:
	var st: Dictionary = SaveData.sortie_run
	var part: Dictionary = SortieRun.PARTS[clampi(int(st.get("part", 0)), 0, SortieRun.PARTS.size() - 1)]
	var dlg := UiDialog.new()
	add_child(dlg)
	dlg.setup(tr("Вылазка не закончена"), tr("Вы остановились на привале: %s, уровень %d. Продолжить с костра?")
			% [tr(part.done).to_lower(), int(st.get("level", 1))])
	dlg.add_choice(tr("Продолжить с привала"), true, func() -> void:
		SaveData.resume_sortie = true
		get_tree().change_scene_to_file(GAME_SCENE))
	dlg.add_choice(tr("Начать заново"), false, func() -> void:
		get_tree().change_scene_to_file(GAME_SCENE))
	dlg.open()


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
		elif _house_screen.visible:
			_house_screen.close()
		elif _daily.visible:
			_daily.close()
		elif _ui.visible:
			# На главном экране «Назад» спрашивает, выходить ли из игры.
			_exit.open()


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
	# Главная кнопка едва заметно дышит.
	var t := Time.get_ticks_msec() / 1000.0
	if not _play.button_pressed:
		_play_pic.modulate = Color.WHITE.lerp(Color(1.12, 1.1, 1.0), 0.5 + 0.5 * sin(t * 2.2))
	_clock += delta
	if _clock >= 1.0 and _ui.visible:
		_clock = 0.0
		_refresh_today()
