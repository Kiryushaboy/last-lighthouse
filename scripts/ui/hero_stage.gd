class_name HeroStage
extends VBoxContainer
## Вкладка «Герои» Магазина: один герой в полный рост, целиком. Листается свайпом и кнопками-стрелками.
## Под героем имя, оружие и сердца в общем стиле интерфейса и одна золотая кнопка.
## Кнопка «i» прячет героя и показывает его историю, сильные и слабые стороны и шкалы.

signal act(id: String)      ## нажата золотая кнопка: выбрать или открыть героя
signal shown(id: String)    ## на сцене другой герой

const GLOW := preload("res://art/fx/glow.tres")
const NIGHT_INCOME := 60
const SLIDE := 0.26  ## секунд на смену героя
const MAX_TIGHT := 7
const FADE := 0.12   ## секунд на открытие и закрытие информации
const STAT_NAMES := ["Урон", "Темп атаки", "Скорость", "Дальность"]

var hero_id := "keeper"
var confirm := false  ## первое нажатие «Открыть» уже было: кнопка просит подтвердить покупку

var _main: VBoxContainer
var _info: VBoxContainer
var _stage: Control
var _glow: TextureRect
var _figure: HeroPortrait
var _arrows := {}
var _name: Label
var _count: Label
var _sub: RichTextLabel
var _cta: Button
var _press := Vector2.ZERO
var _dragging := false
var _t := 0.0
var _compact := false
var _density := 0
var _density_key := ""


func _ready() -> void:
	_compact = get_viewport().get_visible_rect().size.y < 1420.0
	add_theme_constant_override("separation", 0)
	_main = VBoxContainer.new()
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override("separation", 0)
	add_child(_main)
	_main.add_child(WatchUi.spacer(6 if _compact else 22))
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size.y = 300
	_stage.gui_input.connect(_on_stage_input)
	_main.add_child(_stage)
	_glow = TextureRect.new()
	_glow.texture = GLOW
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_glow)
	for dir in [-1, 1]:
		var a := _arrow(dir)
		_stage.add_child(a)
		_arrows[dir] = a
	var info_b := WatchUi.close_button()
	info_b.text = "i"
	info_b.add_theme_font_override("font", WatchUi.TITLE_FONT)
	info_b.add_theme_font_size_override("font_size", 36)
	info_b.position = Vector2(26, 4)
	info_b.size = Vector2(74, 74)
	info_b.pressed.connect(_set_info.bind(true))
	_stage.add_child(info_b)
	_stage.resized.connect(_layout)

	_main.add_child(WatchUi.spacer(8 if _compact else 18))
	_main.add_child(_pad(WatchUi.line()))
	_main.add_child(WatchUi.spacer(8 if _compact else 14))
	var head := HBoxContainer.new()
	_name = WatchUi.title("", 40)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_count = WatchUi.caption("", 19, WatchUi.MUTED)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	_main.add_child(_pad(head))
	_sub = _rich(28)
	_main.add_child(_pad(_sub))

	_info = VBoxContainer.new()
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 0)
	_info.visible = false
	add_child(_info)

	add_child(WatchUi.spacer(12 if _compact else 24))
	_cta = WatchUi.cta("")
	_cta.pressed.connect(func() -> void: act.emit(hero_id))
	add_child(_cta)
	add_child(WatchUi.spacer(14 if _compact else 46))
	show_hero(hero_id, 0)


func _process(delta: float) -> void:
	_t += delta
	# Золотая кнопка «дышит», пока ею можно пользоваться.
	_cta.pivot_offset = _cta.size / 2.0
	if not _cta.disabled and not _cta.has_meta("bump"):
		var k := 1.0 + 0.014 * sin(_t * 2.4)
		_cta.scale = Vector2(k, k)
	for dir in _arrows:
		(_arrows[dir] as Control).queue_redraw()


## Показать героя на сцене. dir: с какой стороны он выходит (−1 слева, 1 справа, 0 без движения).
func show_hero(id: String, dir := 99) -> void:
	var ids := Heroes.LIST.map(func(h: Dictionary) -> String: return h.id)
	if dir == 99:
		if id == hero_id:
			return
		dir = signi(ids.find(id) - ids.find(hero_id))
		Sound.play("shell", -10.0)
	hero_id = id
	confirm = false
	var h := Heroes.get_hero(id)
	var neon: Color = h.neon
	# Карусель: прежний герой целиком уезжает за край, новый въезжает с другой стороны.
	# Они не накладываются друг на друга и не просвечивают.
	var travel := maxf(_stage.size.x, 400.0) * 0.86
	var old := _figure
	if old:
		if dir == 0:
			old.queue_free()
		else:
			var out := old.create_tween().set_parallel()
			out.tween_property(old, "position:x", old.position.x - dir * travel, SLIDE) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			out.tween_property(old, "modulate:a", 0.0, SLIDE * 0.55)
			out.chain().tween_callback(old.queue_free)
	_figure = HeroPortrait.new()
	_figure.hero = h.portrait
	_stage.add_child(_figure)
	_stage.move_child(_figure, 1)
	_layout()
	if dir != 0:
		var to := _figure.position.x
		_figure.position.x = to + dir * travel
		_figure.modulate.a = 0.0
		var tw := _figure.create_tween().set_parallel()
		tw.tween_property(_figure, "position:x", to, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_figure, "modulate:a", 1.0, SLIDE * 0.6).set_delay(SLIDE * 0.25)
		# Подпись под героем сменяется вместе с ним, коротким проявлением.
		for l: Control in [_name, _sub, _count]:
			l.modulate.a = 0.0
			l.create_tween().tween_property(l, "modulate:a", 1.0, 0.16).set_delay(0.08)
	_glow.create_tween().tween_property(_glow, "modulate", Color(neon, 0.3), 0.3)
	var i := ids.find(id)
	(_arrows[-1] as Control).visible = i > 0
	(_arrows[1] as Control).visible = i < ids.size() - 1
	if _info.visible:
		_fit_info()
	refresh()
	shown.emit(id)


## Обновить надписи и кнопку (после покупки или выбора).
func refresh() -> void:
	var h := Heroes.get_hero(hero_id)
	var ids := Heroes.LIST.map(func(x: Dictionary) -> String: return x.id)
	var owned: bool = SaveData.hero_owned(hero_id)
	_name.text = tr(h.title)
	_count.text = tr("герой %d из %d") % [ids.find(hero_id) + 1, ids.size()]
	_sub.text = _sub_text(h)
	if SaveData.hero == hero_id:
		WatchUi.set_cta(_cta, tr("Выбран"), "", false)
	elif owned:
		WatchUi.set_cta(_cta, tr("Выбрать"))
	else:
		var cost := Heroes.price()
		if SaveData.shells >= cost and confirm:
			var sub := tr("ракушек хватает")
			if Heroes.PRICE_STEP > 0 and Heroes.others_locked(hero_id) > 0:
				sub = tr("остальные герои подорожают до %d") % Heroes.price_after(Heroes.bought_count() + 1)
			WatchUi.set_cta(_cta, tr("Купить за %d") % cost, sub, true, true)
			_cta.set_meta("bump", true)
			UiFx.bump(_cta, 1.05)
			get_tree().create_timer(0.5).timeout.connect(func() -> void:
				if is_instance_valid(_cta):
					_cta.remove_meta("bump"))
		elif SaveData.shells >= cost:
			WatchUi.set_cta(_cta, tr("Открыть за %d") % cost, tr("ракушек хватает"), true, true)
		else:
			var missing := cost - SaveData.shells
			var nights := ceili(float(missing) / NIGHT_INCOME)
			var sub := tr("не хватает %d") % missing
			if nights <= 5:
				sub += " · " + tr("примерно %d %s") % [nights, WatchUi.plural(nights, tr("ночь"), tr("ночи"), tr("ночей"))]
			WatchUi.set_cta(_cta, tr("Открыть за %d") % cost, sub, false, true)
	if _cta.disabled:
		_cta.scale = Vector2.ONE


## Вспышка на герое: только что куплен или выбран.
func flash() -> void:
	if not _figure:
		return
	_figure.modulate = Color(2.0, 1.8, 1.5)
	_figure.pivot_offset = _figure.size * Vector2(0.5, 0.9)
	_figure.scale = Vector2(1.06, 1.06)
	var tw := _figure.create_tween().set_parallel()
	tw.tween_property(_figure, "modulate", Color.WHITE, 0.5)
	tw.tween_property(_figure, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func step(dir: int) -> void:
	var ids := Heroes.LIST.map(func(h: Dictionary) -> String: return h.id)
	var i := ids.find(hero_id) + dir
	if i < 0 or i >= ids.size():
		return
	show_hero(ids[i])


## «Фонари с жгучим светом · Сердец 5»: подпись спокойная, число мятное.
func _sub_text(h: Dictionary) -> String:
	return "%s  ·  %s [color=#%s]%d[/color]" % [tr(h.get("weapon_text", Workshop.WEAPON_TEXT.get(h.weapon, ""))),
			tr("Сердец"), WatchUi.MINT.to_html(false), h.hp]


func _rich(font_size: int) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_color_override("default_color", WatchUi.SOFT)
	l.add_theme_constant_override("outline_size", 0)
	return l


func _pad(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_child(c)
	return m


## Кнопка-стрелка в стиле интерфейса: тёмно-синяя плашка, светящийся голубой шеврон.
func _arrow(dir: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(76, 96)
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
	b.pressed.connect(step.bind(dir))
	UiFx.add_press_feedback(b)
	return b


## Герой стоит на сцене целиком: вписан по высоте, ничего не обрезано.
func _layout() -> void:
	var s := _stage.size
	if _figure:
		var h := s.y
		var w := h * HeroPortrait.SIZE.x / HeroPortrait.SIZE.y
		_figure.position = Vector2((s.x - w) / 2.0, 0)
		_figure.size = Vector2(w, h)
	# Свечение за героем не шире сцены: у края оно уже гаснет, рамки не видно.
	_glow.position = Vector2(0, -s.y * 0.05)
	_glow.size = Vector2(s.x, s.y * 1.1)
	for dir in _arrows:
		var a: Control = _arrows[dir]
		a.position = Vector2(6.0 if dir < 0 else s.x - 82.0, s.y * 0.5 - 48.0)


func _on_stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
			_dragging = true
		elif _dragging:
			_dragging = false
			var dx: float = e.position.x - _press.x
			if absf(dx) > 50.0:
				step(-signi(int(dx)))


# --- Информация о герое ----------------------------------------------------

func _set_info(on: bool) -> void:
	Sound.play("shell", -10.0)
	_main.visible = not on
	_info.visible = on
	var panel := _info if on else _main
	if on:
		_fit_info()
	# Экран сменяется одним коротким проявлением, без поочерёдного появления строк.
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, FADE)


## Информация у всех героев выглядит одинаково и занимает экран целиком, без прокрутки:
## шрифт один на всех (самый крупный, при котором помещается самый длинный текст),
## а свободное место поровну расходится между разделами, так что блок всегда тянется до кнопки.
func _fit_info() -> void:
	if size.y <= 0.0:
		return
	var key := "%d %s" % [int(size.y), TranslationServer.get_locale()]
	if key != _density_key:
		_density_key = key
		var others := 0.0
		for c: Control in get_children():
			if c != _info and c != _main:
				others += c.get_combined_minimum_size().y
		var room := size.y - others
		_density = MAX_TIGHT
		for tight in MAX_TIGHT + 1:
			var fits := true
			for h in Heroes.LIST:
				_fill_info(tight, h.id)
				if _info_height() + 10.0 > room:
					fits = false
					break
			if fits:
				_density = tight
				break
	_fill_info(_density)


## Отступ между разделами: не меньше min_h, а свободное место экрана делится между такими отступами.
func _gap(min_h: int) -> Control:
	var c := WatchUi.spacer(min_h)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func _info_height() -> float:
	var w := size.x - 48.0
	var total := 0.0
	for c: Control in _info.get_children():
		if c.is_queued_for_deletion():
			continue
		total += _height(c, w if c is MarginContainer else size.x)
	return total


## Высота блока при заданной ширине: надписи с переносом считаются по строкам.
func _height(c: Control, w: float) -> float:
	if c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
		var l := c as Label
		var font := l.get_theme_font("font")
		var fs := l.get_theme_font_size("font_size")
		var lines := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y / font.get_height(fs)
		return lines * font.get_height(fs) + (lines - 1.0) * l.get_theme_constant("line_spacing")
	if c is RichTextLabel:
		return (c as RichTextLabel).get_theme_font("normal_font").get_height((c as RichTextLabel).get_theme_font_size("normal_font_size"))
	if c is MarginContainer:
		return _height(c.get_child(0), w)
	if c is VBoxContainer:
		var sep := (c as VBoxContainer).get_theme_constant("separation")
		var t := 0.0
		for k: Control in c.get_children():
			t += _height(k, w) + sep
		return t - sep if c.get_child_count() > 0 else 0.0
	if c is HBoxContainer:
		var sep := (c as HBoxContainer).get_theme_constant("separation")
		var kids := c.get_children()
		var fixed := 0.0
		var flex := 0
		for k: Control in kids:
			if k.size_flags_horizontal & Control.SIZE_EXPAND:
				flex += 1
			else:
				fixed += k.get_combined_minimum_size().x
		var each := (w - fixed - sep * (kids.size() - 1)) / maxf(flex, 1.0)
		var t := 0.0
		for k: Control in kids:
			t = maxf(t, _height(k, each if k.size_flags_horizontal & Control.SIZE_EXPAND else k.get_combined_minimum_size().x))
		return t
	return c.get_combined_minimum_size().y


## Экран информации: героя не видно, только текст в общем стиле интерфейса.
## tight: 0 обычный вид, дальше каждая ступень чуть плотнее (шрифт на пункт меньше).
func _fill_info(tight := -1, id := "") -> void:
	for c in _info.get_children():
		_info.remove_child(c)
		c.queue_free()
	if tight < 0:
		tight = _density
	var h := Heroes.get_hero(hero_id if id == "" else id)
	var gap: int = maxi(14 - tight * 2, 4)
	var fs: int = 26 - tight
	_info.add_child(WatchUi.spacer(maxi(22 - tight * 4, 4)))
	var head := HBoxContainer.new()
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 2)
	var name_l := WatchUi.title(tr(h.title), 46)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	names.add_child(name_l)
	var sub := _rich(fs + 2)
	sub.text = _sub_text(h)
	names.add_child(sub)
	head.add_child(names)
	var close := WatchUi.close_button()
	close.pressed.connect(_set_info.bind(false))
	head.add_child(close)
	_info.add_child(_pad(head))
	_info.add_child(_gap(gap))
	_info.add_child(_pad(WatchUi.line()))
	_info.add_child(_gap(gap))
	for part in [[h.story, WatchUi.SOFT], [h.desc, Color(0.9, 0.93, 0.98)]]:
		var story := WatchUi.text(tr(part[0]), fs, part[1])
		story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		story.add_theme_constant_override("line_spacing", 4)
		_info.add_child(_pad(story))
		if part[0] == h.story:
			_info.add_child(WatchUi.spacer(12))
	_info.add_child(_gap(gap))
	_info.add_child(_pad(WatchUi.line()))
	_info.add_child(_gap(gap))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	for side in [["Сильные стороны", "pros", "+", WatchUi.MINT], ["Слабые стороны", "cons", "−", Color("ff6f86")]]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", maxi(10 - tight, 4))
		col.add_child(WatchUi.caption(tr(side[0]), 18, WatchUi.MUTED))
		for item in h[side[1]]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var mark := WatchUi.text(side[2], 26, side[3])
			mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(mark)
			var l := WatchUi.text(tr(item), fs - 1, Color(0.9, 0.93, 0.98))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			col.add_child(row)
		cols.add_child(col)
	_info.add_child(_pad(cols))
	_info.add_child(_gap(gap))
	_info.add_child(_pad(WatchUi.line()))
	_info.add_child(_gap(gap))
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", maxi(16 - tight * 2, 4))
	for i in STAT_NAMES.size():
		var row := HBoxContainer.new()
		var l := WatchUi.text(tr(STAT_NAMES[i]), fs, WatchUi.SOFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var pips := Pips.new()
		pips.bars = true
		pips.level = h.stats[i]
		pips.max_level = 5
		pips.color = WatchUi.MINT
		row.add_child(pips)
		pips.size_flags_horizontal = Control.SIZE_SHRINK_END
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.custom_minimum_size = Vector2(340, 9)
		stats.add_child(row)
	_info.add_child(_pad(stats))
	_info.add_child(WatchUi.spacer(maxi(18 - tight * 2, 8)))  # воздух между шкалами и кнопкой
