class_name DailyPanel
extends CanvasLayer
## Окно «Каждый день»: календарь серии входов на 7 дней и три задания дня с наградами.
## Вся логика — в автозагрузке Daily, здесь только показ. Собирается кодом.

signal closed

const SHELL := preload("res://art/sprites/seashell.svg")
const GOLD := Color(1.0, 0.8, 0.35)
const PINK := Color(1.0, 0.55, 0.7)
const MINT := Color(0.45, 1.0, 0.8)
const BLUE := Color(0.4, 0.85, 1.0)

var _root: Control
var _shells: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
var _timer: Label
var _tick := 0.0


func _ready() -> void:
	layer = 12
	hide()
	_build()


func open() -> void:
	_rebuild()
	show()
	UiFx.pop_in(_root)
	_scroll.scroll_vertical = 0
	UiFx.stagger(_content.get_children(), 0.05, 0.1)


func close() -> void:
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		if is_instance_valid(_timer):
			_timer.text = _timer_text()


func _build() -> void:
	UiTheme.add_backdrop(self)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	_root = margin
	SafeArea.apply_margin.call_deferred(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	# Шапка: название, ракушки и крестик.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 72
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	head.add_child(UiTheme.title_label(tr("Каждый день")))
	var chip := UiTheme.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")
	var close_btn := UiTheme.close_button()
	close_btn.pressed.connect(close)
	head.add_child(close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_scroll)


func _rebuild() -> void:
	_shells.text = str(SaveData.shells)
	if _content:
		_content.queue_free()
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 14)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(_make_streak())
	_content.add_child(_make_quests_header())
	var quests := Daily.quests()
	for i in quests.size():
		_content.add_child(_make_quest(i, quests[i]))
	_content.add_child(_make_bonus())
	_scroll.add_child(_content)
	UiFx.touch_scroll(_scroll)


# --- Серия входов --------------------------------------------------------

func _make_streak() -> Control:
	var ready := Daily.streak_ready()
	var filled := Daily.streak_filled()
	# Какой день календаря сегодня: следующий за забранными, либо последний забранный.
	var today := filled if ready else filled - 1
	var card := _tile(GOLD, ready)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var head := _label(tr("Награда за вход"), 32, Color(1, 1, 1))
	head.theme_type_variation = &"TitleLabel"
	box.add_child(head)
	box.add_child(_label(tr("Пропустите день — серия начнётся заново."), 20, Color(1, 1, 1, 0.7)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for i in Daily.STREAK.size():
		row.add_child(_make_day(i, i < filled, i == today, ready))

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 84)
	if ready:
		btn.theme_type_variation = &"PrimaryButton"
		btn.text = tr("Забрать: +%d") % Daily.streak_reward(filled)
		btn.pressed.connect(_claim.bind(Daily.claim_streak))
	else:
		btn.disabled = true
		btn.text = tr("Завтра: +%d") % Daily.streak_reward(filled)
	box.add_child(btn)
	return card


## Клетка календаря: номер дня, ракушка, награда. Забранные — с галочкой, сегодняшняя подсвечена.
func _make_day(index: int, claimed: bool, today: bool, ready: bool) -> Control:
	var last := index == Daily.STREAK.size() - 1
	var col := PINK if last else GOLD
	var cell := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.tile_bg().lerp(col, 0.32 if claimed else 0.08)
	style.border_color = Color(col, 1.0 if today else (0.6 if claimed else 0.3))
	style.set_border_width_all(4 if today else 2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(6)
	if today:
		style.shadow_color = Color(col, 0.45 if ready else 0.2)
		style.shadow_size = 12
	cell.add_theme_stylebox_override("panel", style)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	cell.add_child(box)
	box.add_child(_label(tr("День %d") % (index + 1), 16, Color(1, 1, 1, 0.9 if today else 0.6)))
	if claimed:
		var check := _label("✓", 36, MINT)
		check.custom_minimum_size.y = 44
		check.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(check)
	else:
		var pic := _picture(SHELL, 44)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.modulate.a = 1.0 if today else 0.6
		box.add_child(pic)
	box.add_child(_label(str(Daily.STREAK[index]), 24, col.lightened(0.45) if (today or claimed) else Color(1, 1, 1, 0.6)))
	return cell


# --- Задания дня ---------------------------------------------------------

func _make_quests_header() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var head := _label(tr("Задания дня"), 34, Color(1, 1, 1))
	head.theme_type_variation = &"TitleLabel"
	head.custom_minimum_size.y = 46
	head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	box.add_child(head)
	_timer = _label(_timer_text(), 20, Color(1, 1, 1, 0.6))
	box.add_child(_timer)
	return box


func _timer_text() -> String:
	var s := Daily.seconds_to_reset()
	return tr("Новые через %d ч %02d мин") % [s / 3600, (s % 3600) / 60]


func _make_quest(index: int, q: Dictionary) -> Control:
	var done := Daily.quest_done(q)
	var claimed: bool = q.claimed
	var col := MINT if done else BLUE
	var card := _tile(col, done and not claimed)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 8)
	row.add_child(text)
	var title := _label(Daily.quest_text(q), 25, Color(1, 1, 1, 0.5 if claimed else 0.95))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(title)
	# Полоса хода и счёт в одной строке.
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	text.add_child(line)
	var bar := ProgressBar.new()
	bar.max_value = q.goal
	bar.value = q.progress
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.modulate.a = 0.5 if claimed else 1.0
	line.add_child(bar)
	var count := Label.new()
	count.text = "%d / %d" % [q.progress, q.goal]
	count.add_theme_font_size_override("font_size", 20)
	count.add_theme_color_override("font_color", col.lightened(0.3) if not claimed else Color(1, 1, 1, 0.45))
	line.add_child(count)
	# Не нравится задание — раз в день можно заменить за ролик.
	if Daily.can_reroll(index):
		var swap := Button.new()
		swap.focus_mode = Control.FOCUS_NONE
		swap.text = tr("▶  Заменить за рекламу")
		swap.custom_minimum_size = Vector2(0, 56)
		swap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		swap.add_theme_font_size_override("font_size", 20)
		swap.pressed.connect(func() -> void:
			if not UiFx.tap_ok(_scroll):
				return
			swap.disabled = true
			Ads.rewarded("reroll", func(ok: bool) -> void:
				if not ok:
					swap.disabled = false
					return
				Daily.reroll(index)
				Sound.play("shell")
				var pos := _scroll.scroll_vertical
				_rebuild()
				await get_tree().process_frame
				_scroll.scroll_vertical = pos))
		text.add_child(swap)

	row.add_child(_reward_button(q.reward, done, claimed, _claim.bind(Daily.claim_quest.bind(index))))
	return card


## Награда за все три задания.
func _make_bonus() -> Control:
	var quests := Daily.quests()
	var done := quests.filter(func(q: Dictionary) -> bool: return Daily.quest_done(q)).size()
	var ready := Daily.bonus_ready()
	var claimed := Daily.bonus_claimed()
	var card := _tile(PINK, ready)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	var title := _label(tr("Все три задания"), 28, Color(1, 1, 1))
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(title)
	var sub := _label(tr("Выполнено %d из %d") % [done, quests.size()], 21, Color(1, 1, 1, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(sub)
	row.add_child(_reward_button(Daily.bonus_amount(), ready or claimed, claimed, _claim.bind(Daily.claim_bonus)))
	return card


## Кнопка награды справа: «+20» с ракушкой. Не выполнено — серая, выполнено — жёлтая, забрано — галочка.
func _reward_button(amount: int, done: bool, claimed: bool, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 92)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = claimed or not done
	if claimed:
		b.text = "✓"
		return b
	if done:
		b.theme_type_variation = &"PrimaryButton"
		b.pressed.connect(func() -> void:
			if UiFx.tap_ok(_scroll):
				action.call())
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -6
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate.a = 1.0 if done else 0.6
	b.add_child(row)
	row.add_child(_picture(SHELL, 36))
	var num := Label.new()
	num.text = "+%d" % amount
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 2
	num.add_theme_font_override("font", font)
	num.add_theme_font_size_override("font_size", 32)
	num.add_theme_constant_override("outline_size", 0)
	num.add_theme_color_override("font_color", b.get_theme_color("font_color", "PrimaryButton") if done else Color(1, 1, 1, 0.8))
	row.add_child(num)
	return b


## Забрать награду: giver возвращает число ракушек (0 — не вышло).
func _claim(giver: Callable) -> void:
	var got: int = giver.call()
	if got <= 0:
		return
	Sound.play("levelup", -4.0)
	Settings.vibrate(50, 0.6)
	var pos := _scroll.scroll_vertical
	_rebuild()
	UiFx.bump(_shells, 1.3)
	await get_tree().process_frame
	_scroll.scroll_vertical = pos


# --- Мелочи --------------------------------------------------------------

func _tile(col: Color, strong := false) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UiTheme.glass(30, 0.6, 16)
	if strong:
		style.border_color = Color(col, 0.8)
		style.shadow_color = Color(col, 0.25)
		style.shadow_size = 16
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		pic.custom_minimum_size = Vector2(side, side)
	return pic


func _label(t: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
