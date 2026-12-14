class_name SortieCamp
extends CanvasLayer
## Привал «Костёр на берегу» (утверждённый образец, вариант А). Бой на паузе, камера та же, что в бою:
## герой у костра, три предмета лежат медалями на камнях вокруг огня. Нажали на предмет — он выбран,
## внизу написано, что он даст. Золотая кнопка «Взять и в путь» ведёт дальше.

signal done(id: String)

const TEXT := Color("#bac9e8")
const MINT := Color("#7ff5c8")
const MEDAL := 149.0
## Где лежат предметы относительно середины экрана (костёр чуть ниже середины).
const SPOTS := [Vector2(0, -250), Vector2(-215, -95), Vector2(215, -95)]
## Четыре предмета («Четвёртый вариант» из мастерской): два сверху, два по бокам.
const SPOTS4 := [Vector2(-125, -265), Vector2(125, -265), Vector2(-240, -60), Vector2(240, -60)]

var _main: Node
var _run: SortieRun
var _choices: Array = []
var _picked := 0
var _root: Control
var _items: Array[Button] = []
var _rings: Array[Control] = []
var _name: Label
var _tag_box: HBoxContainer
var _stat: RichTextLabel
var _bars_box: Control
var _cta: Button
var _closing := false


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(main: Node, run: SortieRun, choices: Array) -> void:
	_main = main
	_run = run
	_choices = choices
	_main.hud.hide()
	_build()
	_select(0)
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_root, "modulate:a", 1.0, 0.4)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)

	# Сверху: сердца (+1 за привал) и то, что уже собрано.
	var player: Player = _main.player
	var hearts := Hearts.new()
	hearts.set_values(player.hp, player.max_hp)
	hearts.hp = player.hp
	hearts.position = Vector2(39, 62)
	hearts.size = Vector2(160, 50)
	_root.add_child(hearts)
	var plus := WatchUi.text("+%d" % SortieRun.camp_heal(), 26, MINT)
	plus.add_theme_font_override("font", UpgradeMenu._bold())
	plus.position = Vector2(39 + hearts.content_width() + 12.0, 66)
	_root.add_child(plus)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	slots.scale = Vector2(0.62, 0.62)
	_root.add_child(slots)
	var held := Upgrades.held(_main.upgrades_taken)
	var menu: UpgradeMenu = _main.upgrade_menu
	for i in Upgrades.WEAPON_SLOTS:
		slots.add_child(menu._slot(held[0][i] if i < held[0].size() else "", _main.upgrades_taken, true))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(18, 0)
	slots.add_child(gap)
	for i in Upgrades.AMULET_SLOTS:
		slots.add_child(menu._slot(held[1][i] if i < held[1].size() else "", _main.upgrades_taken, false))
	var slots_w := (UpgradeMenu.SLOT * 5.0 + 10.0 * 5.0 + 18.0) * 0.62
	slots.position = Vector2(720.0 - 39.0 - slots_w, 52)

	var cap := WatchUi.caption(tr("Привал · %d из %d") % [_run.part + 1, 2], 21, WatchUi.GOLD)
	cap.position = Vector2(39, 142)
	_root.add_child(cap)
	var title := WatchUi.title(tr("Костёр на берегу"), 50)
	title.position = Vector2(39, 170)
	_root.add_child(title)
	var sub := RichTextLabel.new()
	sub.bbcode_enabled = true
	sub.fit_content = true
	sub.scroll_active = false
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("normal_font_size", 25)
	sub.add_theme_font_size_override("bold_font_size", 25)
	sub.add_theme_font_override("bold_font", UpgradeMenu._bold())
	sub.add_theme_color_override("default_color", TEXT)
	var healed := tr("Сердце вернулось") if SortieRun.camp_heal() == 1 else tr("Сердца вернулись")
	sub.text = healed + tr(" · тьма стоит на [b][color=#%s]%d[/color][/b]") % [MINT.to_html(false), _run.darkness()]
	sub.position = Vector2(39, 240)
	sub.size = Vector2(642, 36)
	_root.add_child(sub)
	var track := Track.new()
	track.part = _run.part
	track.position = Vector2(39, 292)
	track.size = Vector2(642, 40)
	_root.add_child(track)

	# Предметы на камнях вокруг костра.
	var mid := Control.new()
	mid.set_anchors_preset(Control.PRESET_CENTER)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(mid)
	for i in _choices.size():
		var up: Dictionary = _choices[i]
		var color := UpgradeIcon.color_of(up.id)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.size = Vector2(230, 250)
		var spot: Vector2 = (SPOTS4 if _choices.size() > 3 else SPOTS)[i]
		b.position = spot - Vector2(115, 100)
		b.pivot_offset = Vector2(115, 100)
		mid.add_child(b)
		var stone := Stone.new()
		stone.color = color
		stone.position = Vector2(115, 100)
		b.add_child(stone)
		var ring := Ring.new()
		ring.position = Vector2(115, 100)
		ring.visible = false
		b.add_child(ring)
		_rings.append(ring)
		var medal := UpgradeMenu.Medal.new()
		medal.color = color
		medal.position = Vector2(115 - MEDAL / 2.0, 100 - MEDAL / 2.0)
		b.add_child(medal)
		var icon := UpgradeIcon.new()
		icon.id = up.id
		icon.icon_size = 82.0
		icon.glow = false
		icon.position = Vector2((MEDAL - 82.0) / 2.0, (MEDAL - 82.0) / 2.0)
		medal.add_child(icon)
		var name := WatchUi.title(up.title, 27)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.position = Vector2(-20, 186)
		name.size = Vector2(270, 34)
		name.add_theme_constant_override("outline_size", 8)
		name.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.9))
		b.add_child(name)
		var lvl: int = _main.upgrades_taken.get(up.id, 0)
		var small := WatchUi.caption(_tag_text(up.id, lvl), 17, UpgradeIcon.light_of(up.id))
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		small.position = Vector2(-20, 222)
		small.size = Vector2(270, 24)
		b.add_child(small)
		b.pressed.connect(_select.bind(i))
		_items.append(b)

	# Внизу: что даст выбранный предмет и золотая кнопка.
	var foot := VBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 39
	foot.offset_right = -39
	foot.offset_top = -430
	foot.offset_bottom = -70
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 12)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(foot)
	_tag_box = HBoxContainer.new()
	_tag_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_tag_box.add_theme_constant_override("separation", 16)
	_tag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(_tag_box)
	_name = WatchUi.title("", 40)
	_tag_box.add_child(_name)
	_stat = RichTextLabel.new()
	_stat.bbcode_enabled = true
	_stat.fit_content = true
	_stat.scroll_active = false
	_stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat.add_theme_font_size_override("normal_font_size", 26)
	_stat.add_theme_font_size_override("bold_font_size", 26)
	_stat.add_theme_font_override("bold_font", UpgradeMenu._bold())
	_stat.add_theme_color_override("default_color", TEXT)
	foot.add_child(_stat)
	_bars_box = HBoxContainer.new()
	(_bars_box as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_bars_box.custom_minimum_size = Vector2(0, 18)
	_bars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(_bars_box)
	foot.add_child(WatchUi.spacer(14))
	# «Перебор» из мастерской: сменить все предметы у костра.
	var left: int = _main.rerolls_left
	if left > 0 and not _choices.is_empty():
		foot.offset_top = -540
		var again := WatchUi.pill(tr("Сменить предметы · осталось %d") % left, WatchUi.CYAN)
		again.pressed.connect(_reroll)
		foot.add_child(again)
	_cta = WatchUi.cta(tr("Взять и в путь"), tr(_run.info().next))
	_cta.pressed.connect(_go)
	foot.add_child(_cta)
	if _choices.is_empty():
		_name.text = tr("Всё собрано")
		_stat.text = "[center]%s[/center]" % tr("Отдохните у огня и идите дальше")
		WatchUi.set_cta(_cta, tr("В путь"), tr(_run.info().next))


func _reroll() -> void:
	if _closing:
		return
	var fresh: Array = _main.reroll_choices(_choices)
	if fresh.is_empty():
		return
	_choices = fresh
	_main.save_camp(fresh)  # выход из игры не вернёт прежние предметы и не даст лишний перебор
	_items.clear()
	_rings.clear()
	_root.queue_free()
	_build()
	_select(0)


func _tag_text(id: String, level: int) -> String:
	if level > 0:
		return tr("УР. %d") % (level + 1)
	return tr("НОВОЕ ОРУЖИЕ") if Upgrades.is_weapon(id) else tr("АМУЛЕТ")


func _select(i: int) -> void:
	if _choices.is_empty() or _closing:
		return
	_picked = i
	var up: Dictionary = _choices[i]
	var lvl: int = _main.upgrades_taken.get(up.id, 0)
	for k in _items.size():
		_rings[k].visible = k == i
		var tw := create_tween().set_parallel()
		tw.tween_property(_items[k], "scale", Vector2.ONE * (1.14 if k == i else 0.94), 0.16).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_items[k], "modulate", Color.WHITE if k == i else Color(0.72, 0.76, 0.86), 0.16)
	Sound.play("xp", -6.0)
	_name.text = up.title
	while _tag_box.get_child_count() > 1:
		var old := _tag_box.get_child(1)
		_tag_box.remove_child(old)
		old.queue_free()
	_tag_box.add_child((_main.upgrade_menu as UpgradeMenu)._tag(_tag_text(up.id, lvl), UpgradeIcon.color_of(up.id), UpgradeIcon.light_of(up.id)))
	var parts := Upgrades.describe(up.id, lvl, _main.player).split(": ", true, 1)
	if parts.size() == 2 and lvl == 0 and "→" in parts[1]:
		parts[1] = parts[1].split("→")[-1].strip_edges()
	var line: String = parts[0] if parts.size() < 2 else "%s:  [b][color=#%s]%s[/color][/b]" % [parts[0], WatchUi.GOLD.to_html(false), parts[1]]
	_stat.text = "[center]%s[/center]" % line
	for c in _bars_box.get_children():
		c.queue_free()
	var bars := UpgradeMenu.LevelBars.new()
	bars.level = lvl + 1
	bars.max_level = Upgrades.max_level(up.id)
	bars.color = UpgradeIcon.light_of(up.id)
	bars.glow_last = true
	_bars_box.add_child(bars)


func _go() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("levelup")
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.3)
	await tw.finished
	_main.hud.show()
	done.emit(_choices[_picked].id if not _choices.is_empty() else "")


func _unhandled_input(event: InputEvent) -> void:
	# Клавиши 1-3 и Enter на ноутбуке.
	if not event is InputEventKey or not event.pressed:
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_1 and key - KEY_1 < _choices.size():
		_select(key - KEY_1)
	elif key == KEY_ENTER or key == KEY_SPACE:
		_go()


## Затемнение сверху и снизу, чтобы надписи читались поверх острова; середина остаётся живой сценой.
class Shade extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var night := Color(0.016, 0.035, 0.08)
		draw_rect(Rect2(0, 0, size.x, 330.0), Color(night, 0.94))
		draw_polygon(PackedVector2Array([Vector2(0, 330), Vector2(size.x, 330), Vector2(size.x, 500), Vector2(0, 500)]),
				PackedColorArray([Color(night, 0.94), Color(night, 0.94), Color(night, 0.0), Color(night, 0.0)]))
		var bot := size.y - 560.0
		draw_polygon(PackedVector2Array([Vector2(0, bot), Vector2(size.x, bot), Vector2(size.x, size.y), Vector2(0, size.y)]),
				PackedColorArray([Color(night, 0.0), Color(night, 0.0), Color(night, 0.97), Color(night, 0.97)]))
		draw_rect(Rect2(0, size.y - 330.0, size.x, 330.0), Color(night, 0.55))


## Плоский камень под предметом: гранёная плита с неоновой кромкой цвета предмета.
class Stone extends Control:
	var color := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array()
		for k in 6:
			var a := TAU * k / 6.0 + 0.2
			pts.append(Vector2(cos(a) * 98.0, 52.0 + sin(a) * 40.0))
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(8, 10))
		draw_colored_polygon(sh, Color(0, 0, 0.02, 0.45))
		draw_colored_polygon(pts, Color(0.12, 0.15, 0.22))
		pts.append(pts[0])
		draw_polyline(pts, Color(color, 0.25), 7.0, true)
		draw_polyline(pts, Color(color, 0.9), 2.0, true)


## Золотое пунктирное кольцо вокруг выбранного предмета, медленно вращается.
class Ring extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(-150, -150, 300, 300), false, Color(1.0, 0.8, 0.4, 0.35))
		const N := 22
		for i in N:
			var a := TAU * i / N + t * 0.5
			draw_arc(Vector2.ZERO, 92.0, a, a + TAU / N * 0.55, 5, WatchUi.GOLD, 3.5, true)


## Дорожка вылазки: Берег — привал — Глубь — привал — Маяк. Пройденное горит.
class Track extends Control:
	var part := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font := ThemeDB.get_project_theme().default_font
		var names := [tr("Берег"), tr("Глубь"), tr("Маяк")]
		var x := 10.0
		var y := 20.0
		for i in 3:
			var passed := i <= part
			var col := SortieCamp.MINT if passed else Color(0.45, 0.55, 0.72)
			if passed:
				draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(x - 18, y - 18, 36, 36), false, Color(col, 0.6))
				draw_circle(Vector2(x, y), 8.0, col)
			else:
				draw_arc(Vector2(x, y), 7.5, 0, TAU, 20, col, 2.0, true)
			draw_string(font, Vector2(x + 18.0, y + 8.0), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE if passed else col)
			x += 18.0 + font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 14.0
			if i == 2:
				break
			# Привал между частями: ромб, текущий — золотой.
			var here := i == part
			var done := i < part
			var lc := WatchUi.GOLD if here else (SortieCamp.MINT if done else Color(0.3, 0.38, 0.52))
			draw_line(Vector2(x, y), Vector2(x + 36.0, y), lc if (here or done) else Color(0.3, 0.38, 0.52), 2.0)
			var c := Vector2(x + 54.0, y)
			var d := PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 0), c + Vector2(0, 12), c + Vector2(-12, 0)])
			if here:
				draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(26, 26), Vector2(52, 52)), false, Color(WatchUi.GOLD, 0.7))
				draw_colored_polygon(d, WatchUi.GOLD)
			else:
				d.append(d[0])
				draw_polyline(d, lc, 2.0, true)
			draw_line(Vector2(x + 72.0, y), Vector2(x + 108.0, y), Color(0.3, 0.38, 0.52) if not done else SortieCamp.MINT, 2.0)
			x += 124.0
