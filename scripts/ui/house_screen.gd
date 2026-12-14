class_name HouseScreen
extends CanvasLayer
## «Домик · Мастерская»: вечные улучшения за ракушки (SaveData.PERKS) на отдельном экране.
## Открывается нажатием на домик в «Тихой гавани» и ссылкой «Мастерская» в итогах вылазки.
## Подача как у экрана героев: одно улучшение крупно по центру, стрелки и свайп,
## под ним лента из девяти значков, описание и одна золотая кнопка. Внизу панель «Маяк · Магазин».

signal closed
signal shop_pressed  ## нажата вкладка «Магазин» нижней панели

## Порядок на экране: три группы по три улучшения.
const ORDER := ["hp", "regen", "bubble", "power", "crit", "start", "speed", "pull", "luck"]
const GROUPS := [["Выживание", Color("ff6b8a")], ["Сила", Color("ff8a65")], ["Добыча", Color("c58aff")]]
const BACK_TINT := Color(0.55, 0.55, 0.6)

var _perk := ""
var _t := 0.0
var _closing := false
var _shells: Label
var _group: Label
var _stage: Control
var _icon: TextureRect
var _arrows := {}
var _strip: HBoxContainer
var _detail: VBoxContainer
var _nav: NavBar
var _parts: Array[Control] = []
var _press := Vector2.ZERO
var _dragging := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  ## в бою итоги стоят на паузе
	layer = 25


func _ready() -> void:
	hide()
	_build()


func open(perk := "") -> void:
	if ORDER.has(perk):
		_perk = perk
	elif not ORDER.has(_perk):
		_perk = _first_choice()
	_nav.set_active("home", false)
	_refresh()
	for p in _parts:
		p.modulate.a = 0.0
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 1.0, 0.2)
	show()


func close() -> void:
	if _closing or not visible:
		return
	_closing = true
	for p in _parts:
		p.create_tween().set_ignore_time_scale().tween_property(p, "modulate:a", 0.0, 0.14)
	await get_tree().create_timer(0.16, true, false, true).timeout
	_closing = false
	hide()
	closed.emit()


## В бою первая вкладка ведёт назад к итогам, а не в главное меню.
func set_home_text(text: String) -> void:
	_nav.set_home_text(text)


## Есть ли улучшение, на которое уже хватает ракушек: тогда на домике горит красная точка.
static func can_buy_any() -> bool:
	for p in SaveData.PERKS:
		var c := SaveData.next_cost(p.id)
		if c >= 0 and c <= SaveData.shells:
			return true
	return false


## Сначала показываем самое дешёвое из доступных, иначе первое непрокачанное.
func _first_choice() -> String:
	var best := ""
	for id in ORDER:
		var c := SaveData.next_cost(id)
		if c >= 0 and c <= SaveData.shells and (best == "" or c < SaveData.next_cost(best)):
			best = id
	if best != "":
		return best
	for id in ORDER:
		if SaveData.next_cost(id) >= 0:
			return id
	return ORDER[0]


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://art/menu/bg_ch0.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = BACK_TINT
	add_child(bg)
	WatchUi.dim(self, 0.8)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	SafeArea.apply_margin.call_deferred(margin)
	var low := get_viewport().get_visible_rect().size.y < 1420.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8 if low else 14)
	margin.add_child(box)

	# Шапка: кнопка назад, «Домик · МАСТЕРСКАЯ», ракушки.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 84
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	var back := _arrow(-1, Vector2(80, 80))
	back.pressed.connect(close)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(back)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	var title := WatchUi.title(tr("Домик"), 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	names.add_child(title)
	var cap := WatchUi.caption(tr("Мастерская").to_upper(), 19, WatchUi.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	names.add_child(cap)
	var chip := WatchUi.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")

	_group = WatchUi.caption("", 24, Color.WHITE)
	_group.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_group)

	# Сцена: свечение, золотые кольца под значком, крупный значок, стрелки по бокам.
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size.y = 300 if low else 380
	_stage.clip_contents = false
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_on_stage_input)
	box.add_child(_stage)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_icon)
	for dir in [-1, 1]:
		var a := _arrow(dir, Vector2(76, 96))
		a.pressed.connect(_step.bind(dir))
		_stage.add_child(a)
		_arrows[dir] = a
	_stage.resized.connect(_layout)

	# Лента значков: все девять видны сразу, нажатие выбирает.
	_strip = HBoxContainer.new()
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_theme_constant_override("separation", 6)
	box.add_child(_strip)
	for id in ORDER:
		var b := _StripIcon.new()
		b.id = id
		b.pressed.connect(func() -> void:
			if _perk != id:
				Sound.play("shell", -8.0)
				_show(id))
		_strip.add_child(b)

	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 24)
	wrap.add_theme_constant_override("margin_right", 24)
	box.add_child(wrap)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10 if low else 12)
	wrap.add_child(_detail)

	_nav = NavBar.new()
	_nav.custom_minimum_size.y = NavBar.HEIGHT
	_nav.selected.connect(func(id: String) -> void:
		if id == "home":
			close()
		elif id == "shop":
			shop_pressed.emit())
	box.add_child(_nav)
	for c in box.get_children():
		if c != _nav:
			_parts.append(c)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_layout()
	_stage.queue_redraw()
	for dir in _arrows:
		(_arrows[dir] as Control).queue_redraw()


func _layout() -> void:
	var s := _stage.size
	var side := minf(s.y * 0.7, 300.0)
	var bob := sin(_t * 1.8) * 6.0
	_icon.size = Vector2(side, side)
	_icon.position = Vector2((s.x - side) / 2.0, s.y * 0.44 - side / 2.0 + bob)
	for dir in _arrows:
		var a: Control = _arrows[dir]
		a.position = Vector2(6.0 if dir < 0 else s.x - 82.0, s.y * 0.44 - 48.0)


func _draw_stage() -> void:
	var s := _stage.size
	var col := UpgradeIcon.color_of(_perk)
	var c := Vector2(s.x / 2.0, s.y * 0.44)
	var r := minf(s.y * 0.7, 300.0)
	_stage.draw_texture_rect(UpgradeIcon.GLOW, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(col, 0.32 + 0.06 * sin(_t * 2.4)))
	# Золотой «пьедестал» под значком, как компас под героем.
	var base := Vector2(c.x, c.y + r * 0.55)
	_stage.draw_set_transform(base, 0.0, Vector2(1.0, 0.26))
	_stage.draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 72, Color(WatchUi.GOLD, 0.2), 10.0, true)
	_stage.draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 72, Color(WatchUi.GOLD, 0.8), 3.5, true)
	_stage.draw_arc(Vector2.ZERO, r * 0.47, 0.0, TAU, 72, Color(WatchUi.GOLD, 0.45), 2.0, true)
	_stage.draw_set_transform(Vector2.ZERO)


func _on_stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
			_dragging = true
		elif _dragging:
			_dragging = false
			var dx: float = e.position.x - _press.x
			if absf(dx) > 50.0:
				_step(-signi(int(dx)))


func _step(dir: int) -> void:
	var i := ORDER.find(_perk) + dir
	if i < 0 or i >= ORDER.size():
		return
	Sound.play("shell", -8.0)
	_show(ORDER[i], dir)


func _show(id: String, dir := 0) -> void:
	_perk = id
	_refresh()
	# Новый значок проявляется и чуть подрастает; при листании — с лёгким поворотом в сторону листания.
	_icon.modulate.a = 0.0
	_icon.pivot_offset = _icon.size / 2.0
	_icon.scale = Vector2(0.85, 0.85)
	_icon.rotation = dir * 0.12
	var tw := _icon.create_tween().set_ignore_time_scale().set_parallel()
	tw.tween_property(_icon, "modulate:a", 1.0, 0.18)
	tw.tween_property(_icon, "rotation", 0.0, 0.25)
	tw.tween_property(_icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	_shells.text = str(SaveData.shells)
	var i := ORDER.find(_perk)
	var g: Array = GROUPS[i / 3]
	_group.text = tr(g[0]).to_upper()
	_group.add_theme_color_override("font_color", g[1])
	_icon.texture = UpgradeIcon.texture_of(_perk)
	(_arrows[-1] as Control).visible = i > 0
	(_arrows[1] as Control).visible = i < ORDER.size() - 1
	for b: _StripIcon in _strip.get_children():
		b.selected = b.id == _perk
		b.queue_redraw()
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_fill_detail(SaveData.perk(_perk))


## Выбранное улучшение: название, уровень, что даёт и что изменится, полоска уровней, кнопка.
func _fill_detail(p: Dictionary) -> void:
	var lvl := SaveData.level_of(p.id)
	var cost := SaveData.next_cost(p.id)
	var max_lvl: int = p.costs.size()
	var col := UpgradeIcon.color_of(p.id).lightened(0.15)

	var head := HBoxContainer.new()
	_detail.add_child(head)
	var title := WatchUi.title(tr(p.title), 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var level := WatchUi.caption((tr("ур. %d из %d") % [lvl, max_lvl]).to_upper(), 19, WatchUi.MUTED)
	level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(level)

	# «+1 к урону любого оружия • Урон +1 → +2»: описание спокойно, числа мятным.
	var parts := _change_text(p.id, lvl, cost < 0).split(": ", true, 1)
	var change := RichTextLabel.new()
	change.bbcode_enabled = true
	change.fit_content = true
	change.scroll_active = false
	change.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change.add_theme_font_size_override("normal_font_size", 24)
	change.add_theme_color_override("default_color", WatchUi.SOFT)
	change.add_theme_constant_override("outline_size", 0)
	var mint := WatchUi.MINT.to_html(false)
	var tail: String = parts[0] if parts.size() < 2 else "%s [color=#%s]%s[/color]" % [parts[0], mint, parts[1]]
	change.text = "%s  •  %s" % [tr(p.desc), tail]
	_detail.add_child(change)

	var pips := Pips.new()
	pips.bars = true
	pips.level = lvl
	pips.max_level = max_lvl
	pips.color = col
	_detail.add_child(pips)
	_detail.add_child(WatchUi.spacer(6))

	if SaveData.test_mode:
		# Тестовый режим: уровень можно свободно убавлять и прибавлять.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		for step in [-1, 1]:
			var b := Button.new()
			b.text = "−" if step < 0 else "+"
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 96)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.theme_type_variation = &"PrimaryButton" if step > 0 else &""
			b.disabled = (lvl <= 0) if step < 0 else (lvl >= max_lvl)
			b.pressed.connect(_shift.bind(p.id, step))
			row.add_child(b)
		_detail.add_child(row)
		return

	var buy := WatchUi.cta("")
	if cost < 0:
		WatchUi.set_cta(buy, tr("Прокачано до конца"), "", false)
	elif SaveData.shells >= cost:
		WatchUi.set_cta(buy, tr("Улучшить за %d") % cost, tr("ракушек хватает"), true, true)
	else:
		WatchUi.set_cta(buy, tr("Улучшить за %d") % cost, tr("не хватает %d") % (cost - SaveData.shells), false, true)
	buy.pressed.connect(_buy.bind(p.id))
	_detail.add_child(buy)


func _buy(id: String) -> void:
	if not SaveData.buy(id):
		Sound.play("nope")  # ракушек не хватает: мягкий глухой стук
		return
	Analytics.design("Economy:Perk:%s:L%d" % [id.capitalize().replace(" ", ""), SaveData.level_of(id)])
	Sound.play("buy")
	Settings.vibrate(50, 0.6)
	_after_change()


func _shift(id: String, step: int) -> void:
	SaveData.shift_level(id, step)
	Sound.play("levelup" if step > 0 else "shell", -6.0)
	_after_change()


func _after_change() -> void:
	_refresh()
	UiFx.bump(_shells, 1.3)
	_icon.pivot_offset = _icon.size / 2.0
	_icon.modulate = Color(1.8, 1.6, 1.2)
	_icon.scale = Vector2(1.1, 1.1)
	var tw := _icon.create_tween().set_ignore_time_scale().set_parallel()
	tw.tween_property(_icon, "modulate", Color.WHITE, 0.5)
	tw.tween_property(_icon, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Что именно даст следующий уровень улучшения домика, в цифрах.
func _change_text(id: String, lvl: int, maxed: bool) -> String:
	var now := ""
	var next := ""
	match id:
		"hp":
			return (tr("Сердец: %d") % (5 + lvl)) if maxed else tr("Сердец: %d → %d") % [5 + lvl, 6 + lvl]
		"power":
			return (tr("Урон: +%d") % lvl) if maxed else tr("Урон: +%d → +%d") % [lvl, lvl + 1]
		"crit":
			now = "%d%%" % (lvl * 8); next = "%d%%" % ((lvl + 1) * 8)
			return (tr("Двойной урон: %s") % now) if maxed else tr("Двойной урон: %s → %s") % [now, next]
		"speed":
			now = "+%d%%" % (lvl * 5); next = "+%d%%" % ((lvl + 1) * 5)
			return (tr("Скорость: %s") % now) if maxed else tr("Скорость: %s → %s") % [now, next]
		"start":
			return (tr("Улучшений сразу: %d") % lvl) if maxed else tr("Улучшений сразу: %d → %d") % [lvl, lvl + 1]
		"bubble":
			return tr("Щит уже на старте") if maxed else tr("Щит с первой секунды")
		"regen":
			if maxed:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[lvl]
			if lvl == 0:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[1]
			return tr("Сердце раз в %d → %d с") % [SaveData.REGEN_EVERY[lvl], SaveData.REGEN_EVERY[lvl + 1]]
		"pull":
			now = "+%d%%" % (lvl * 15); next = "+%d%%" % ((lvl + 1) * 15)
			return (tr("Радиус сбора: %s") % now) if maxed else tr("Радиус сбора: %s → %s") % [now, next]
		"luck":
			now = "+%d%%" % (lvl * 10); next = "+%d%%" % ((lvl + 1) * 10)
			return (tr("Ракушек: %s") % now) if maxed else tr("Ракушек: %s → %s") % [now, next]
	return ""


## Кнопка-стрелка в стиле экрана героев: тёмно-синяя плашка, светящийся голубой шеврон.
func _arrow(dir: int, sz: Vector2) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = sz
	b.custom_minimum_size = sz
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.12, 0.25, 0.85)
	st.border_color = Color(0.165, 0.29, 0.49)
	st.set_border_width_all(3)
	st.set_corner_radius_all(26)
	st.shadow_color = Color(WatchUi.CYAN, 0.16)
	st.shadow_size = 12
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.draw.connect(func() -> void:
		var c := b.size / 2.0 + Vector2(dir * (2.0 + sin(_t * 2.4) * 2.5), 0)
		var pts := PackedVector2Array([c + Vector2(-dir * 7.0, -15.0), c + Vector2(dir * 7.0, 0), c + Vector2(-dir * 7.0, 15.0)])
		b.draw_polyline(pts, Color(WatchUi.CYAN, 0.25), 12.0, true)
		b.draw_polyline(pts, WatchUi.SKY, 5.5, true)
		for p in pts:
			b.draw_circle(p, 2.75, WatchUi.SKY))
	UiFx.add_press_feedback(b)
	return b


## Значок ленты: выбранный в голубом кольце, прокачанный до конца с золотой точкой,
## тот, на который хватает ракушек, ярче остальных.
class _StripIcon extends Button:
	var id := ""
	var selected := false
	var _tex: Texture2D

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(68, 68)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		UiFx.add_press_feedback(self)

	func _ready() -> void:
		_tex = UpgradeIcon.texture_of(id)

	func _draw() -> void:
		var c := size / 2.0
		var cost := SaveData.next_cost(id)
		var maxed := cost < 0
		var can := not maxed and cost <= SaveData.shells
		if selected:
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.07, 0.19, 0.35)
			st.border_color = WatchUi.CYAN
			st.set_border_width_all(3)
			st.set_corner_radius_all(int(size.x / 2.0))
			st.shadow_color = Color(WatchUi.CYAN, 0.35)
			st.shadow_size = 10
			st.anti_aliasing_size = 1.5
			draw_style_box(st, Rect2(Vector2.ZERO, size))
		if _tex:
			var s := 46.0
			var a := 1.0 if selected or can or maxed or SaveData.level_of(id) > 0 else 0.5
			draw_texture_rect(_tex, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(1, 1, 1, a))
		if maxed:
			draw_circle(Vector2(size.x - 10, 10), 6.0, WatchUi.GOLD)
