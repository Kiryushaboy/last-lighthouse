class_name UpgradeMenu
extends CanvasLayer
## Выбор 1 из 3 предметов: оружие (до 2) или амулет (до 3). Экран повторяет утверждённый макет
## (405×720, здесь всё в 720/405 раза крупнее): сверху слева слоты оружия, справа амулетов,
## ниже «Новый уровень!», заголовок и три строки с круглыми медалями, между ними тонкие линии.
## Строки выезжают по очереди; выбранная вспыхивает, остальные гаснут.

signal chosen(id: String)
signal reroll_pressed  ## «Перебор» из мастерской: сменить все варианты

const BG := Color("#040914")
const BG_TOP := Color("#0b1a33")
const LINE := Color("#1a2b47")
const TEXT := Color("#bac9e8")
const LABEL := Color("#8fa3c7")
const EMPTY := Color("#2c4466")
const PLUS := Color("#4a6288")
const PAD_X := 39.0  ## поля слева и справа (22 в макете)
const PAD_TOP := 50.0  ## поле сверху (28 в макете)
const SLOT := 96.0  ## ячейка слота (54 в макете)
const MEDAL := 149.0  ## медаль строки (84 в макете)

var _dim: Control
var _level: Label
var _title: Label
var _slots: HBoxContainer
var _weapon_slots: HBoxContainer
var _amulet_slots: HBoxContainer
var _choices: VBoxContainer

var _picking := false
var hint_on := false  ## обучение: под предметами подсказка, а места оружия и амулетов светятся
var _hint: VBoxContainer
var _marks: _Marks
var heading := ""  ## надпись над заголовком: «Новый уровень!» или «Сборы в дорогу»
var rerolls := 0  ## сколько переборов осталось (кнопка видна, если больше нуля)
var _reroll: Button
var last_choices: Array = []  ## что предложено сейчас (читает бот проверки баланса)


func _ready() -> void:
	_dim = Backdrop.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = PAD_X
	box.offset_right = -PAD_X
	box.offset_top = PAD_TOP
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_theme_constant_override("separation", 0)
	add_child(box)

	_slots = HBoxContainer.new()
	_slots.name = "Slots"
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_slots)
	_weapon_slots = _slot_group(tr("Оружие"), false)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.add_child(gap)
	_amulet_slots = _slot_group(tr("Амулеты"), true)

	box.add_child(WatchUi.spacer(53))
	_level = Label.new()
	_level.text = tr("Новый уровень!")
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var spaced := _bold()
	spaced.spacing_glyph = 1
	_level.add_theme_font_override("font", spaced)
	_level.add_theme_font_size_override("font_size", 25)
	_level.add_theme_color_override("font_color", WatchUi.GOLD)
	box.add_child(_level)
	box.add_child(WatchUi.spacer(7))
	_title = WatchUi.title(tr("Выберите предмет"), 57)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Мягкое голубое свечение за заголовком (text-shadow в макете).
	var glow := TextureRect.new()
	glow.texture = preload("res://art/fx/glow.tres")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = 40
	glow.offset_right = -40
	glow.offset_top = -30
	glow.offset_bottom = 30
	glow.modulate = Color(WatchUi.SKY, 0.22)
	glow.show_behind_parent = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(glow)
	box.add_child(_title)
	box.add_child(WatchUi.spacer(39))
	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.add_theme_constant_override("separation", 0)
	box.add_child(_choices)
	box.add_child(WatchUi.spacer(22))
	_reroll = WatchUi.pill("", WatchUi.CYAN)
	_reroll.pressed.connect(func() -> void:
		if not _picking:
			reroll_pressed.emit())
	box.add_child(_reroll)
	# Подсказка первых выборов (обучение по ходу вылазки).
	_hint = VBoxContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_constant_override("separation", 16)
	box.add_child(_hint)
	_hint.add_child(WatchUi.spacer(18))
	var tag := Label.new()
	tag.text = tr("ПЕРВОЕ УЛУЧШЕНИЕ")
	tag.add_theme_font_size_override("font_size", 25)
	tag.add_theme_color_override("font_color", MobIntro.CYAN)
	_hint.add_child(tag)
	_hint.add_child(MobIntro.line(tr("Выберите одно из трёх."), tr("Оно с вами до конца вылазки."), MobIntro.GOLD, "check", 29, false))
	_hint.add_child(MobIntro.line(tr("Оружие"), tr("бьёт врагов само. Мест два."), MobIntro.CYAN, "weapon", 29, false))
	_hint.add_child(MobIntro.line(tr("Амулет"), tr("помогает всё время. Мест три."), MobIntro.CYAN, "amulet", 29, false))
	_hint.add_child(MobIntro.line(tr("Полоски"), tr("уровень предмета. Тот же предмет ещё раз делает его сильнее."), MobIntro.GOOD, "levels", 29))
	_hint.hide()
	_marks = _Marks.new()
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks)
	_marks.hide()


## Подпись («ОРУЖИЕ» / «АМУЛЕТЫ») и ряд ячеек под ней. Амулеты прижаты вправо.
func _slot_group(caption: String, right: bool) -> HBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 11)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.add_child(col)
	var label := WatchUi.caption(caption, 20, LABEL)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END if right else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	return row


func show_choices(choices: Array, taken := {}, player: Player = null) -> void:
	_picking = false
	last_choices = choices
	for child in _choices.get_children():
		child.queue_free()
	_fill_slots(taken)
	_level.text = heading if heading != "" else tr("Новый уровень!")
	_reroll.visible = rerolls > 0
	_reroll.text = tr("Сменить варианты · осталось %d") % rerolls
	for i in choices.size():
		_choices.add_child(_make_row(choices[i], taken.get(choices[i].id, 0), player, i < choices.size() - 1))
	show()
	_hint.visible = hint_on
	_marks.visible = hint_on
	_marks.rows = [_weapon_slots, _amulet_slots]
	_dim.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.2)
	UiFx.bump(_title, 1.1)
	var rows := _choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
	UiFx.stagger([_slots, _level, _title] + rows, 0.09, 0.0)


## Слоты: сначала оружие (первое — героя), потом амулеты; пустые — пунктир с плюсом.
func _fill_slots(taken: Dictionary) -> void:
	for row in [_weapon_slots, _amulet_slots]:
		for c in row.get_children():
			c.queue_free()
	var held := Upgrades.held(taken)
	for i in Upgrades.WEAPON_SLOTS:
		_weapon_slots.add_child(_slot(held[0][i] if i < held[0].size() else "", taken, true))
	for i in Upgrades.AMULET_SLOTS:
		_amulet_slots.add_child(_slot(held[1][i] if i < held[1].size() else "", taken, false))


func _slot(id: String, taken: Dictionary, weapon: bool) -> Control:
	var cell := Slot.new()
	cell.square = weapon
	if id != "":
		cell.filled = true
		cell.color = UpgradeIcon.color_of(id)
		cell.level = taken.get(id, 0)
		cell.max_level = Upgrades.max_level(id)
		var icon := UpgradeIcon.new()
		icon.id = id
		icon.icon_size = 53.0 if weapon else 43.0
		icon.glow = false
		icon.position = Vector2((SLOT - icon.icon_size) / 2.0, 15.0 if weapon else 21.0)
		cell.add_child(icon)
	return cell


func _make_row(upgrade: Dictionary, level: int, player: Player, with_line: bool) -> Button:
	var color := UpgradeIcon.color_of(upgrade.id)
	var light := UpgradeIcon.light_of(upgrade.id)
	var weapon := Upgrades.is_weapon(upgrade.id)
	var row := Button.new()
	row.flat = true
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, MEDAL + 56.0)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		row.add_theme_stylebox_override(st, StyleBoxEmpty.new())

	# Медаль: значок в светящемся кольце цвета предмета.
	var medal := Medal.new()
	medal.color = color
	medal.position = Vector2(0, 28)
	row.add_child(medal)
	var icon := UpgradeIcon.new()
	icon.id = upgrade.id
	icon.icon_size = 82.0
	icon.glow = false
	icon.position = Vector2((MEDAL - 82.0) / 2.0, (MEDAL - 82.0) / 2.0)
	medal.add_child(icon)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = MEDAL + 28.0
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 9)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var tag_text := tr("УР. %d") % (level + 1)
	if level == 0:
		tag_text = tr("НОВОЕ ОРУЖИЕ") if weapon else tr("АМУЛЕТ")
	var tag := _tag(tag_text, color, light)
	# Длинное название уменьшаем, чтобы метка оставалась в строке.
	var room := 720.0 - 2.0 * PAD_X - col.offset_left - 18.0 - tag.get_combined_minimum_size().x
	var fs := 39
	while fs > 26 and WatchUi.TITLE_FONT.get_string_size(upgrade.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	var title := WatchUi.title(upgrade.title, fs)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	head.add_child(tag)

	# «Скорость атаки: +25%»: подпись обычная, числа золотом. У нового предмета — только то, что он даст.
	var parts := Upgrades.describe(upgrade.id, level, player).split(": ", true, 1)
	if parts.size() == 2 and level == 0 and "→" in parts[1]:
		parts[1] = parts[1].split("→")[-1].strip_edges()
	var stat := RichTextLabel.new()
	stat.bbcode_enabled = true
	stat.fit_content = true
	stat.scroll_active = false
	stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat.add_theme_font_size_override("normal_font_size", 25)
	stat.add_theme_font_size_override("bold_font_size", 25)
	stat.add_theme_font_override("bold_font", _bold())
	stat.add_theme_color_override("default_color", TEXT)
	stat.add_theme_constant_override("outline_size", 0)
	stat.text = parts[0] if parts.size() < 2 else "%s:  [b][color=#%s]%s[/color][/b]" % [parts[0], WatchUi.GOLD.to_html(false), parts[1]]
	col.add_child(stat)

	var pips := LevelBars.new()
	pips.level = level + 1
	pips.max_level = Upgrades.max_level(upgrade.id)
	pips.color = light
	pips.glow_last = level > 0
	col.add_child(pips)

	if with_line:
		var line := ColorRect.new()
		line.color = LINE
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -2
		row.add_child(line)

	UiFx.add_press_feedback(row)
	row.pressed.connect(_pick.bind(upgrade.id, row))
	return row


## Метка «НОВОЕ ОРУЖИЕ» / «АМУЛЕТ» / «УР. 2» в цвет предмета.
func _tag(text: String, color: Color, light: Color) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color, 0.2)
	st.set_corner_radius_all(11)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(WatchUi.caption(text, 18, light))
	return p


## Полужирный вариант основного шрифта (font-weight 600 в макете).
static func _bold() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.get_project_theme().default_font
	# Настоящая толщина 600 из переменного Rubik: искусственное утолщение
	# склеивало «ь» и «!» в «ы».
	var ts := TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): 600}
	return f


## Золотые рамки вокруг мест оружия и амулетов, пока висит подсказка обучения.
class _Marks extends Control:
	var rows: Array = []

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0)
		st.border_color = Color(1.0, 0.84, 0.4)
		st.set_border_width_all(4)
		st.set_corner_radius_all(26)
		st.shadow_color = Color(1.0, 0.84, 0.4, 0.35)
		st.shadow_size = 14
		st.anti_aliasing = true
		for r: Control in rows:
			draw_style_box(st, r.get_global_rect().grow(12.0))


func _unhandled_input(event: InputEvent) -> void:
	# Клавиши 1-3 на ноутбуке.
	if not visible or not event is InputEventKey or not event.pressed:
		return
	var index: int = (event as InputEventKey).keycode - KEY_1
	var buttons := _choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
	if index >= 0 and index < buttons.size():
		(buttons[index] as Button).pressed.emit()


func _pick(id: String, row: Button) -> void:
	if _picking:
		return
	_picking = true
	var tw := create_tween().set_ignore_time_scale().set_parallel()
	for other in _choices.get_children():
		if other != row:
			tw.tween_property(other, "modulate:a", 0.0, 0.15)
	row.pivot_offset = row.size / 2.0
	tw.tween_property(row, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_BACK)
	tw.tween_property(row, "modulate", Color(1.6, 1.4, 1.0), 0.12)
	tw.chain().tween_property(_dim, "modulate:a", 0.0, 0.12)
	tw.tween_property(row, "modulate:a", 0.0, 0.12)
	await tw.finished
	hide()
	chosen.emit(id)


## Фон: тёмно-синий, сверху мягкое светлое пятно (радиальный градиент макета). Закрывает игру целиком.
class Backdrop extends Control:
	var _glow: GradientTexture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var g := Gradient.new()
		g.set_color(0, UpgradeMenu.BG_TOP)
		g.set_color(1, UpgradeMenu.BG)
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 256
		_glow.height = 256

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UpgradeMenu.BG)
		# Эллипс 60% от «120% × 70%» макета: полуоси 518 и 537 пикселей, центр у верхнего края.
		var half := Vector2(518, 537) * size.x / 720.0
		draw_texture_rect(_glow, Rect2(Vector2(size.x / 2.0, 0) - half, half * 2.0), false)


## Медаль строки: тёмный круг, цветное кольцо, свечение снаружи и внутри.
class Medal extends Control:
	var color := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(UpgradeMenu.MEDAL, UpgradeMenu.MEDAL)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0 - 2.5
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(118, 118), Vector2(236, 236)), false, Color(color, 0.5))
		draw_circle(c, r, Color(0.03, 0.06, 0.13, 0.92))
		for k in 4:  # внутреннее свечение: несколько колец слабее к центру
			draw_arc(c, r - 4.0 - 5.0 * k, 0.0, TAU, 64, Color(color, 0.12 - 0.025 * k), 6.0, true)
		draw_arc(c, r, 0.0, TAU, 72, color, 5.0, true)


## Ячейка слота: квадрат со скруглением (оружие) или круг (амулет); под значком огоньки уровня.
## Пустая — пунктирный контур и плюс.
class Slot extends Control:
	var color := Color.WHITE
	var square := false
	var filled := false
	var level := 0
	var max_level := 3

	func _init() -> void:
		custom_minimum_size = Vector2(UpgradeMenu.SLOT, UpgradeMenu.SLOT)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size.x
		var radius := 25.0 if square else s / 2.0
		if not filled:
			_dashed(s, radius, UpgradeMenu.EMPTY)
			var font := ThemeDB.get_project_theme().default_font
			var fs := 43 if square else 39
			var w := font.get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2((s - w) / 2.0, s / 2.0 + fs * 0.36), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UpgradeMenu.PLUS)
			return
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(Vector2(-26, -26), Vector2(s + 52, s + 52)), false, Color(color, 0.35))
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(int(radius))
		st.anti_aliasing = true
		st.bg_color = Color(color, 0.12)
		st.border_color = color
		st.set_border_width_all(4)
		draw_style_box(st, Rect2(Vector2.ZERO, size))
		# Огоньки уровня: 11×5, через 4.
		var light := color.lerp(Color.WHITE, 0.3)
		var dim := UpgradeMenu.BG.lerp(color, 0.3)
		var total := max_level * 11.0 + (max_level - 1) * 4.0
		var y := 75.0 if square else 69.0
		for i in max_level:
			var r := Rect2(Vector2((s - total) / 2.0 + i * 15.0, y), Vector2(11, 5))
			_round(r, light if i < level else dim, 2)

	func _round(r: Rect2, col: Color, radius: int) -> void:
		var st := StyleBoxFlat.new()
		st.bg_color = col
		st.set_corner_radius_all(radius)
		st.anti_aliasing = true
		draw_style_box(st, r)

	## Пунктирный контур: прямые стороны и скругления (у круга — только дуга).
	func _dashed(s: float, radius: float, col: Color) -> void:
		var w := 4.0
		var inset := w / 2.0
		var r := radius - inset
		var dash := 9.0
		if not square:
			var count := int(TAU * r / (dash * 2.0))
			for i in count:
				var a := TAU * i / count
				draw_arc(Vector2(s, s) / 2.0, r, a, a + TAU / count / 2.0, 6, col, w, true)
			return
		var lo := inset + r
		var hi := s - inset - r
		for edge in [[Vector2(lo, inset), Vector2(hi, inset)], [Vector2(s - inset, lo), Vector2(s - inset, hi)],
				[Vector2(hi, s - inset), Vector2(lo, s - inset)], [Vector2(inset, hi), Vector2(inset, lo)]]:
			draw_dashed_line(edge[0], edge[1], col, w, dash, true)
		var corners := [[Vector2(hi, lo), -PI / 2.0], [Vector2(hi, hi), 0.0], [Vector2(lo, hi), PI / 2.0], [Vector2(lo, lo), PI]]
		for cr in corners:
			draw_arc(cr[0], r, cr[1] + 0.25, cr[1] + PI / 2.0 - 0.25, 8, col, w, true)


## Полоска уровня под описанием: чёрточки 43×11 через 7, свежий уровень у оружия светится.
class LevelBars extends Control:
	var level := 1
	var max_level := 5
	var color := Color.WHITE
	var glow_last := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(max_level * 50.0 - 7.0, 15)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	func _draw() -> void:
		var dim := UpgradeMenu.BG.lerp(color, 0.2)
		for i in max_level:
			var r := Rect2(Vector2(i * 50.0, 2), Vector2(43, 11))
			if glow_last and i == level - 1:
				draw_texture_rect(preload("res://art/fx/glow.tres"), r.grow(14), false, Color(color, 0.6))
			var st := StyleBoxFlat.new()
			st.bg_color = color if i < level else dim
			st.set_corner_radius_all(5)
			st.anti_aliasing = true
			draw_style_box(st, r)
