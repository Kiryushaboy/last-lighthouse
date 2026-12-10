class_name DailyPanel
extends CanvasLayer
## Окно «Каждый день»: серия входов дорожкой из 7 огней и три задания дня строками с кольцами.
## Без рамок, одна золотая кнопка забирает всё, что уже заработано.
## Вся логика — в автозагрузке Daily, здесь только показ. Собирается кодом.

signal closed

const FLAME := preload("res://art/menu/icon_flame.png")
const CHEST := preload("res://art/menu/icon_chest_gold.png")
const GOLD := WatchUi.GOLD
const MINT := WatchUi.MINT
const CYAN := WatchUi.CYAN

var _root: Control
var _shells: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
var _timer: Label
var _cta: Button
var _tick := 0.0


func _ready() -> void:
	layer = 12
	hide()
	_build()


func open() -> void:
	_rebuild()
	show()
	_scroll.scroll_vertical = 0
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)
	UiFx.stagger(_content.get_children(), 0.04, 0.05)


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
	# Сцена главы остаётся под окном: тёмная и приглушённая.
	var bg := TextureRect.new()
	bg.texture = load("res://art/menu/bg_ch%d.jpg" % clampi(UiTheme.chapter, 0, 9))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.6)
	add_child(bg)
	WatchUi.dim(self, 0.84)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)
	_root = margin
	SafeArea.apply_margin.call_deferred(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)

	# Шапка: название, ракушки и крестик.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 84
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var title := WatchUi.title(tr("Каждый день"), 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var chip := WatchUi.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")
	var close_btn := WatchUi.close_button()
	close_btn.pressed.connect(close)
	head.add_child(close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_scroll)

	_cta = WatchUi.cta("")
	_cta.pressed.connect(_claim_all)
	box.add_child(_cta)


func _rebuild() -> void:
	_shells.text = str(SaveData.shells)
	if _content:
		_content.queue_free()
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_make_streak()
	_content.add_child(WatchUi.spacer(6))
	_content.add_child(WatchUi.line())
	_content.add_child(WatchUi.spacer(6))
	_make_quests_header()
	var quests := Daily.quests()
	for i in quests.size():
		_content.add_child(_make_quest(i, quests[i]))
	_content.add_child(WatchUi.spacer(2))
	_content.add_child(WatchUi.line())
	_content.add_child(WatchUi.spacer(2))
	_content.add_child(_make_bonus())
	_scroll.add_child(_content)
	UiFx.touch_scroll(_scroll)
	_refresh_cta()


# --- Серия входов --------------------------------------------------------

func _make_streak() -> void:
	var ready := Daily.streak_ready()
	var filled := Daily.streak_filled()
	# Какой день календаря сегодня: следующий за забранными, либо последний забранный.
	var today := filled if ready else filled - 1
	_content.add_child(WatchUi.caption(tr("Серия · день %d") % (today + 1), 21, GOLD))
	var week := Week.new()
	week.filled = filled
	week.today = today
	week.can_claim = ready
	_content.add_child(week)
	var hint := WatchUi.text(tr("Пропустите день — серия начнётся заново."), 23, WatchUi.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(hint)


## Дорожка недели: забранные дни с галочкой, сегодняшний горит, в конце недели сундук.
class Week extends Control:
	var filled := 0
	var today := 0
	var can_claim := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var n := Daily.STREAK.size()
		var font := ThemeDB.get_project_theme().default_font
		var step := (size.x - 96.0) / (n - 1)
		var y := 50.0
		var at := func(i: int) -> Vector2: return Vector2(48.0 + step * i, y)
		draw_line(at.call(0), at.call(n - 1), Color(1, 1, 1, 0.13), 5.0, true)
		if filled > 0:
			draw_line(at.call(0), at.call(mini(filled, n - 1)), WatchUi.MINT, 5.0, true)
		for i in n:
			var c: Vector2 = at.call(i)
			var claimed := i < filled
			var now := i == today
			var last := i == n - 1
			var num_col := Color(0.5, 0.58, 0.72)
			if now and can_claim:
				draw_circle(c, 60.0, Color(1.0, 0.71, 0.18, 0.12))
				draw_circle(c, 52.0, Color(1.0, 0.71, 0.18, 0.2))
				draw_circle(c, 44.0, Color("ffbe35"))
				draw_circle(c - Vector2(0, 6), 34.0, Color("ffe08a"))
				draw_texture_rect(DailyPanel.FLAME, Rect2(c - Vector2(30, 32), Vector2(60, 60)), false)
				num_col = WatchUi.GOLD
			elif claimed:
				var r := 40.0 if now else 32.0
				draw_circle(c, r, Color(0.05, 0.17, 0.165))
				draw_arc(c, r, 0.0, TAU, 48, WatchUi.MINT, 3.0, true)
				draw_texture_rect(WatchUi.CHECK, Rect2(c - Vector2(19, 19), Vector2(38, 38)), false)
				num_col = WatchUi.MINT
			elif last:
				draw_circle(c, 48.0, Color(0.7, 0.53, 1.0, 0.16))
				draw_circle(c, 41.0, Color(0.1, 0.07, 0.22))
				draw_arc(c, 41.0, 0.0, TAU, 48, WatchUi.VIOLET, 3.0, true)
				draw_texture_rect(DailyPanel.CHEST, Rect2(c - Vector2(31, 31), Vector2(62, 62)), false)
				num_col = Color("cdb4ff")
			else:
				draw_circle(c, 32.0, Color(0.043, 0.094, 0.19))
				draw_arc(c, 32.0, 0.0, TAU, 48, Color(1, 1, 1, 0.14), 3.0, true)
				var t := str(i + 1)
				var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
				draw_string(font, c + Vector2(-w / 2.0, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, num_col)
			var reward := "+%d" % Daily.STREAK[i]
			var rw := font.get_string_size(reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, Vector2(c.x - rw / 2.0, y + 86.0), reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
					Color(num_col, 0.6 if claimed else 1.0))


# --- Задания дня ---------------------------------------------------------

func _make_quests_header() -> void:
	var row := HBoxContainer.new()
	var head := WatchUi.caption(tr("Задания дня"), 21, CYAN)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(head)
	_timer = WatchUi.text(_timer_text(), 22, WatchUi.MUTED)
	row.add_child(_timer)
	_content.add_child(row)


func _timer_text() -> String:
	var s := Daily.seconds_to_reset()
	return tr("Новые через %d ч %02d мин") % [s / 3600, (s % 3600) / 60]


func _make_quest(index: int, q: Dictionary) -> Control:
	var done := Daily.quest_done(q)
	var claimed: bool = q.claimed
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.custom_minimum_size.y = 124
	var ring := WatchUi.Ring.new()
	ring.done = done
	ring.faded = claimed
	ring.color = MINT if done else CYAN
	ring.fraction = float(q.progress) / maxf(1.0, float(q.goal))
	ring.label = "%d/%d" % [q.progress, q.goal]
	row.add_child(ring)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var color := Color.WHITE
	if claimed:
		color = Color(1, 1, 1, 0.45)
	elif done:
		color = MINT
	var title := WatchUi.text(Daily.quest_text(q), 28, color)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(title)
	if claimed:
		text.add_child(WatchUi.text(tr("награда получена"), 22, WatchUi.MUTED))
	elif Daily.is_ad(q) and done:
		# Задание за ролик выполнено: награду отдаёт ролик.
		var take := _row_link(tr("▶ забрать за ролик"), GOLD)
		take.pressed.connect(func() -> void:
			if not UiFx.tap_ok(_scroll):
				return
			take.disabled = true
			Ads.rewarded("quest", func(ok: bool) -> void:
				if not ok:
					take.disabled = false
					return
				Daily.claim_quest(index)
				Sound.play("levelup", -4.0)
				Settings.vibrate(50, 0.6)
				var pos := _scroll.scroll_vertical
				_rebuild()
				UiFx.bump(_shells, 1.3)
				await get_tree().process_frame
				_scroll.scroll_vertical = pos))
		text.add_child(take)
	elif Daily.is_ad(q):
		text.add_child(WatchUi.text(tr("награда за ролик"), 22, WatchUi.MUTED))
	elif done:
		text.add_child(WatchUi.text(tr("выполнено"), 22, WatchUi.MUTED))
	elif Daily.can_reroll(index):
		# Не нравится задание — раз в день можно заменить за ролик.
		var swap := _row_link(tr("▶ заменить за ролик"), WatchUi.SKY)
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
	row.add_child(_reward(q.reward, done, claimed))
	return row


## Ссылка под названием задания («заменить за ролик», «забрать за ролик»).
func _row_link(t: String, color: Color) -> Button:
	var b := WatchUi.link(t, color, 22)
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var flat := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, flat)
	return b


## Награда за все три задания.
func _make_bonus() -> Control:
	var quests := Daily.quests()
	var done := quests.filter(func(q: Dictionary) -> bool: return Daily.quest_complete(q)).size()
	var claimed := Daily.bonus_claimed()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.custom_minimum_size.y = 110
	var chest := WatchUi.picture(CHEST, 96)
	chest.modulate.a = 0.45 if claimed else 1.0
	row.add_child(chest)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 14)
	row.add_child(text)
	text.add_child(WatchUi.text(tr("Все три задания"), 28, Color(1, 1, 1, 0.45) if claimed else Color.WHITE))
	var pips := Pips.new()
	pips.bars = true
	pips.level = done
	pips.max_level = quests.size()
	pips.color = MINT
	text.add_child(pips)
	row.add_child(_reward(Daily.bonus_amount(), Daily.bonus_ready() or claimed, claimed))
	return row


## Награда справа: «+20» и ракушка. Заработанная горит золотом, полученная тускнеет.
func _reward(amount: int, done: bool, claimed: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.modulate.a = 0.4 if claimed else 1.0
	var num := WatchUi.text("+%d" % amount, 32, GOLD if done else Color(0.85, 0.89, 0.97))
	num.custom_minimum_size.x = 76
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(num)
	row.add_child(ShellMark.after(num))
	return row


# --- Забрать -------------------------------------------------------------

## Сколько ракушек можно забрать прямо сейчас: вход, выполненные задания и награда за все три.
func _claimable() -> int:
	var total := 0
	if Daily.streak_ready():
		total += Daily.streak_reward(Daily.streak_filled())
	var quests := Daily.quests()
	var all_done := true
	for q in quests:
		if Daily.quest_done(q) and not q.claimed and not Daily.is_ad(q):
			total += int(q.reward)
		all_done = all_done and Daily.quest_complete(q)
	if all_done and not Daily.bonus_claimed():
		total += Daily.bonus_amount()
	return total


func _refresh_cta() -> void:
	var total := _claimable()
	var tomorrow := Daily.streak_reward(Daily.streak_filled() + (1 if Daily.streak_ready() else 0))
	if total > 0:
		WatchUi.set_cta(_cta, tr("Забрать +%d") % total, tr("завтра за вход: +%d") % tomorrow)
	else:
		WatchUi.set_cta(_cta, tr("Завтра: +%d") % tomorrow, tr("заходите каждый день"), false)


func _claim_all() -> void:
	var got := Daily.claim_streak()
	var quests := Daily.quests()
	for i in quests.size():
		if Daily.quest_done(quests[i]) and not quests[i].claimed and not Daily.is_ad(quests[i]):
			got += Daily.claim_quest(i)
	if Daily.bonus_ready():
		got += Daily.claim_bonus()
	if got <= 0:
		return
	Sound.play("levelup", -4.0)
	Settings.vibrate(50, 0.6)
	var pos := _scroll.scroll_vertical
	_rebuild()
	UiFx.bump(_shells, 1.3)
	await get_tree().process_frame
	_scroll.scroll_vertical = pos
