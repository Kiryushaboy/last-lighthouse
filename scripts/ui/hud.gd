class_name Hud
extends CanvasLayer
## Интерфейс поверх игры: таймер, опыт, жизни, уровень, кнопка паузы.

signal pause_pressed
signal intro_ended  ## табличка задания при входе закрыта

@onready var _time: Label = $Root/TimeLabel
@onready var _hearts: Hearts = $Root/Hearts
@onready var _level: Label = $Root/LevelLabel
@onready var _xp_bar: ProgressBar = $Root/XPBar

var _xp_tween: Tween



var _info: VBoxContainer  ## стеклянная плашка слева: ракушки и три звезды ночи


func _ready() -> void:
	SafeArea.apply($Root)
	$Root/PauseButton.pressed.connect(pause_pressed.emit)
	var pause_font := ThemeDB.get_project_theme().get_font("font", "TitleLabel")
	$Root/PauseButton.add_theme_font_override("font", pause_font)
	$Root/LevelLabel.add_theme_font_override("font", pause_font)
	_build_info()


## Плашка под сердцем: ракушки за ночь, ниже три звезды (или рекорд в бесконечной ночи).
func _build_info() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.glass(26, 0.55, 14))
	card.position = Vector2(24, 132)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(card)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 4)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_info)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 8)
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(purse)
	var shells: Label = $Root/ShellsLabel
	shells.reparent(purse, false)
	purse.add_child(ShellMark.after(shells))
	shells.text = "0"
	shells.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	shells.add_theme_font_size_override("font_size", 26)
	var task: Label = $Root/TaskLabel
	task.reparent(_info, false)
	task.add_theme_font_size_override("font_size", 23)
	task.visible = task.text != ""


func set_time(seconds: float, counting_up := false) -> void:
	var s := int(seconds) if counting_up else int(ceil(maxf(seconds, 0.0)))
	var text := "%d:%02d" % [s / 60, s % 60] if (s > 0 or counting_up) else tr("Рассвет близко")
	if counting_up:
		_time.text = text
		return
	if text != _time.text:
		_time.text = text
		# Последние 10 секунд таймер вздрагивает и желтеет — рассвет близко.
		if s <= 10 and s > 0:
			_time.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
			UiFx.bump(_time, 1.2)


## Вместо времени — надпись («Босс!», «Рассвет!»).
func set_time_text(text: String) -> void:
	if _time.text != text:
		_time.text = text
		_time.add_theme_color_override("font_color", Color(1, 0.5, 0.5) if text == tr("Босс!") else Color(1, 0.85, 0.4))
		UiFx.bump(_time, 1.25)


func set_health(hp: int, max_hp: int) -> void:
	_hearts.set_values(hp, max_hp)


func set_xp(xp: int, xp_to_next: int, level: int) -> void:
	var new_level := tr("Ур. %d") % level
	if new_level != _level.text:
		_level.text = new_level
		UiFx.bump(_level, 1.5)
		_xp_bar.value = 0.0
	_xp_bar.max_value = xp_to_next
	# Полоса опыта плавно доезжает до нового значения.
	if _xp_tween:
		_xp_tween.kill()
	_xp_tween = create_tween().set_ignore_time_scale()
	_xp_tween.tween_property(_xp_bar, "value", float(xp), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_boss(hp: int, max_hp: int, title := "") -> void:
	if title != "":
		$Root/BossLabel.text = title
	# Имя и полоса босса — сразу под панелью заданий, чтобы она их не закрывала.
	var top := maxf(244.0, _info.get_global_rect().end.y - ($Root as Control).get_global_rect().position.y + 14.0)
	$Root/BossLabel.offset_top = top
	$Root/BossLabel.offset_bottom = top + 40.0
	$Root/BossBar.offset_top = top + 44.0
	$Root/BossBar.offset_bottom = top + 64.0
	$Root/BossLabel.show()
	$Root/BossBar.show()
	set_boss_health(hp, max_hp)


func set_boss_health(hp: int, max_hp: int) -> void:
	var bar: ProgressBar = $Root/BossBar
	bar.max_value = max_hp
	bar.value = hp


func set_shells(count: int) -> void:
	var l: Label = _info.get_child(0).get_child(0)
	l.text = str(count)
	UiFx.bump(l, 1.3)


func show_night_banner(title: String, modifier: String, task: String) -> void:
	var banner: Control = $Root/Banner
	$Root/Banner/Title.text = title
	_fit_banner_title()
	$Root/Banner/Modifier.text = modifier
	$Root/Banner/Modifier.visible = modifier != ""
	$Root/Banner/Task.text = tr("Задание: ") + task
	banner.show()
	banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.4)
	tw.tween_interval(3.4)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	tw.tween_callback(banner.hide)


## Задание при входе в вылазку: экран темнеет, текст на табличке, игра стоит.
## Бой начинается только после касания: табличка сама не исчезает. Касание раньше INTRO_MIN секунд
## не считается, чтобы случайный тап не пропустил задание.
const INTRO_MIN := 0.6
var _intro: Control
var _intro_since := 0

func show_intro(title: String, modifier: String, task: String) -> void:
	var banner: Control = $Root/Banner
	$Root/Banner/Title.text = title
	_fit_banner_title()
	$Root/Banner/Modifier.text = modifier
	$Root/Banner/Modifier.visible = modifier != ""
	$Root/Banner/Task.text = tr("Задание: ") + task
	_intro = Control.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.process_mode = Node.PROCESS_MODE_ALWAYS
	_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	$Root.add_child(_intro)
	$Root.move_child(_intro, banner.get_index())
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(dim)
	var plate := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.11, 0.94)
	sb.border_color = Color(0.3, 0.85, 1.0, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0.3, 0.85, 1.0, 0.25)
	sb.shadow_size = 18
	plate.add_theme_stylebox_override("panel", sb)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(plate)
	var hint := Label.new()
	hint.text = tr("нажмите, чтобы начать")
	hint.add_theme_font_size_override("font_size", 30)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(hint)
	banner.show()
	banner.modulate.a = 1.0
	_intro.modulate.a = 0.0
	get_tree().paused = true
	await get_tree().process_frame
	if _intro == null:
		return
	var r := banner.get_global_rect().grow_individual(14, 30, 14, 30)
	plate.global_position = r.position
	plate.size = r.size
	hint.global_position = Vector2(r.position.x, r.end.y + 24.0)
	hint.size.x = r.size.x
	_intro_since = Time.get_ticks_msec()
	_intro.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed \
				and Time.get_ticks_msec() - _intro_since >= INTRO_MIN * 1000.0:
			_end_intro())
	var tw := _intro.create_tween()
	tw.tween_property(_intro, "modulate:a", 1.0, 0.25)


func _end_intro() -> void:
	if _intro == null:
		return
	var gone := _intro
	_intro = null
	get_tree().paused = false
	intro_ended.emit.call_deferred()
	var banner: Control = $Root/Banner
	var tw := create_tween().set_parallel()
	tw.tween_property(gone, "modulate:a", 0.0, 0.3)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(func() -> void:
		gone.queue_free()
		banner.hide())


## Крупная надпись при появлении босса. Работает и пока игра на паузе.
func show_boss_banner(title: String, subtitle: String) -> void:
	var banner: Control = $Root/Banner
	$Root/Banner/Title.text = title
	_fit_banner_title()
	$Root/Banner/Modifier.text = subtitle
	$Root/Banner/Modifier.visible = true
	$Root/Banner/Task.text = ""
	banner.show()
	banner.modulate.a = 0.0
	banner.pivot_offset = banner.size / 2.0
	banner.scale = Vector2(1.4, 1.4)
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.6)
	tw.chain().tween_property(banner, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(banner.hide)


## Вылазка: в углу одна строка — сколько осталось до вожака.
func set_task_line(text: String) -> void:
	var task: Label = _info.get_node("TaskLabel")
	if task.text != text:
		task.text = text
	task.show()


func hide_boss() -> void:
	$Root/BossLabel.hide()
	$Root/BossBar.hide()


## Длинное название ночи («Ночь 16 · Бронированный риф») уменьшаем, чтобы влезло в ширину экрана;
## если и на минимальном размере не влезает — переносим на вторую строку.
func _fit_banner_title() -> void:
	var t: Label = $Root/Banner/Title
	var font := t.get_theme_font("font")
	var width := get_viewport().get_visible_rect().size.x - 48.0
	var fs := 48
	while fs > 34 and font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 2
	t.add_theme_font_size_override("font_size", fs)


## Где на экране полоса опыта: обучение подсвечивает её вместе с первой искрой.
func xp_rect() -> Rect2:
	return _xp_bar.get_global_rect().grow(8.0)
