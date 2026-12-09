class_name HeroStage
extends VBoxContainer
## Вкладка «Герои»: сцена с одним героем в полный рост. Листается свайпом, стрелками по краям
## и медальонами под сценой; ниже имя, оружие, описание и одна золотая кнопка. Никаких плиток.

signal act(id: String)      ## нажата золотая кнопка: выбрать или открыть героя
signal shown(id: String)    ## на сцене другой герой

const GLOW := preload("res://art/fx/glow.tres")
const NIGHT_INCOME := 60

var hero_id := "keeper"
var confirm := false  ## первое нажатие «Открыть» уже было: кнопка просит подтвердить покупку

var _stage: Control
var _glow: TextureRect
var _figure: HeroPortrait
var _deco: Control
var _medals: Medals
var _caption: Label
var _name: Label
var _desc: Label
var _cta: Button
var _press := Vector2.ZERO
var _dragging := false
var _t := 0.0


func _ready() -> void:
	var compact := get_viewport().get_visible_rect().size.y < 1420.0
	add_theme_constant_override("separation", 6 if compact else 12)
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size.y = 300
	_stage.gui_input.connect(_on_stage_input)
	add_child(_stage)
	_glow = TextureRect.new()
	_glow.texture = GLOW
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_glow)
	_deco = Control.new()
	_deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco.draw.connect(_draw_deco)
	_stage.add_child(_deco)
	_stage.resized.connect(_layout)

	_medals = Medals.new()
	_medals.picked.connect(func(id: String) -> void: show_hero(id))
	add_child(_medals)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	add_child(text)
	_caption = WatchUi.caption("", 19, WatchUi.MUTED)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(_caption)
	_name = WatchUi.title("", 46 if compact else 54)
	text.add_child(_name)
	_desc = WatchUi.text("", 22 if compact else 24, WatchUi.SOFT)
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(0, 88 if compact else 96)
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_child(_desc)
	text.add_child(pad)

	_cta = WatchUi.cta("")
	_cta.pressed.connect(func() -> void: act.emit(hero_id))
	add_child(_cta)
	show_hero(hero_id, 0)


func _process(delta: float) -> void:
	_t += delta
	_deco.queue_redraw()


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
	var old := _figure
	if old:
		var out := old.create_tween().set_parallel()
		out.tween_property(old, "position:x", old.position.x - dir * 90.0, 0.18).set_ease(Tween.EASE_IN)
		out.tween_property(old, "modulate:a", 0.0, 0.18)
		out.chain().tween_callback(old.queue_free)
	_figure = HeroPortrait.new()
	_figure.hero = h.portrait
	_stage.add_child(_figure)
	_stage.move_child(_deco, -1)
	_layout()
	if dir != 0:
		var to := _figure.position.x
		_figure.position.x = to + dir * 110.0
		_figure.modulate.a = 0.0
		var tw := _figure.create_tween().set_parallel()
		tw.tween_property(_figure, "position:x", to, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_figure, "modulate:a", 1.0, 0.22)
	_glow.create_tween().tween_property(_glow, "modulate", Color(neon, 0.42), 0.3)
	_medals.current = id
	_medals.queue_redraw()
	refresh()
	shown.emit(id)


## Обновить надписи и кнопку (после покупки или выбора).
func refresh() -> void:
	var h := Heroes.get_hero(hero_id)
	var neon: Color = h.neon
	var owned: bool = SaveData.hero_owned(hero_id)
	_caption.text = "%s  ·  ♥ %d" % [tr(h.get("weapon_text", Workshop.WEAPON_TEXT.get(h.weapon, ""))), h.hp]
	_caption.add_theme_color_override("font_color", neon.lightened(0.35))
	_name.text = tr(h.title)
	_name.add_theme_color_override("font_color", neon.lightened(0.25))
	_desc.text = tr(h.desc)
	if SaveData.hero == hero_id:
		WatchUi.set_cta(_cta, tr("Выбран"), "", false)
	elif owned:
		WatchUi.set_cta(_cta, tr("Выбрать"))
	else:
		var cost := Heroes.price()
		if SaveData.shells >= cost and confirm:
			var sub := tr("ракушек хватает")
			if Heroes.others_locked(hero_id) > 0:
				sub = tr("остальные герои подорожают до %d") % Heroes.price_after(Heroes.bought_count() + 1)
			WatchUi.set_cta(_cta, tr("Купить за %d") % cost, sub)
			UiFx.bump(_cta, 1.05)
		elif SaveData.shells >= cost:
			WatchUi.set_cta(_cta, tr("Открыть · %d") % cost, tr("ракушек хватает"))
		else:
			var missing := cost - SaveData.shells
			var nights := ceili(float(missing) / NIGHT_INCOME)
			var sub := tr("не хватает %d") % missing
			if nights <= 5:
				sub += " · " + tr("примерно %d %s") % [nights, WatchUi.plural(nights, tr("ночь"), tr("ночи"), tr("ночей"))]
			WatchUi.set_cta(_cta, tr("Открыть · %d") % cost, sub, false)
	_medals.queue_redraw()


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


## Герой занимает всю сцену и немного выходит за неё вверх: над головой у картинки пустое место.
func _layout() -> void:
	var s := _stage.size
	if _figure:
		var h := s.y * (1.2 if s.y < 420.0 else 1.12)
		var w := h * HeroPortrait.SIZE.x / HeroPortrait.SIZE.y
		_figure.position = Vector2((s.x - w) / 2.0, s.y - h * 0.985)
		_figure.size = Vector2(w, h)
	var g := s.y * 1.25
	_glow.position = Vector2((s.x - g) / 2.0, s.y * 0.5 - g / 2.0)
	_glow.size = Vector2(g, g)


## Тонкие стрелки по краям сцены: видны, только если в ту сторону есть герой.
func _draw_deco() -> void:
	var ids := Heroes.LIST.map(func(h: Dictionary) -> String: return h.id)
	var i := ids.find(hero_id)
	var s := _stage.size
	var nudge := sin(_t * 2.4) * 4.0
	for dir in [-1, 1]:
		if i + dir < 0 or i + dir >= ids.size():
			continue
		var col := Color(Heroes.LIST[i + dir].neon, 0.75)
		var x: float = (26.0 if dir < 0 else s.x - 26.0) + dir * nudge
		var y := s.y * 0.5
		var pts := PackedVector2Array([Vector2(x - dir * 14.0, y - 26.0), Vector2(x, y), Vector2(x - dir * 14.0, y + 26.0)])
		_deco.draw_polyline(pts, Color(col, 0.18), 9.0, true)
		_deco.draw_polyline(pts, col, 3.0, true)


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
			elif absf(dx) < 14.0:
				# Касание у края листает, как стрелка.
				if e.position.x < _stage.size.x * 0.22:
					step(-1)
				elif e.position.x > _stage.size.x * 0.78:
					step(1)


## Ряд медальонов: все герои сразу. Кольцо в цвете героя, закрытые приглушены, выбранный в вахту — с галочкой.
class Medals extends Control:
	signal picked(id: String)
	const STEP := 118.0
	const R := 38.0
	var current := ""
	var _t := 0.0
	var _pics: Array = []

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 124)
		for h in Heroes.LIST:
			var pic := TextureRect.new()
			var tex: Texture2D = load(h.get("sheet", h.sprite))
			if h.has("sheet"):
				var cell := AtlasTexture.new()
				cell.atlas = tex
				cell.region = Rect2(0, 0, 256, 256)
				tex = cell
			pic.texture = tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_SCALE
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(pic)
			_pics.append(pic)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _center(i: int) -> Vector2:
		var n := Heroes.LIST.size()
		return Vector2(size.x / 2.0 + (i - (n - 1) / 2.0) * STEP, size.y / 2.0 - 6.0)

	func _draw() -> void:
		for i in Heroes.LIST.size():
			var h: Dictionary = Heroes.LIST[i]
			var c := _center(i)
			var neon: Color = h.neon
			var on: bool = h.id == current
			var owned: bool = SaveData.hero_owned(h.id)
			var r := R * (1.16 if on else 1.0)
			if on:
				var pulse := 0.5 + 0.5 * sin(_t * 2.6)
				draw_texture_rect(HeroStage.GLOW, Rect2(c - Vector2.ONE * r * 2.3, Vector2.ONE * r * 4.6), false, Color(neon, 0.4 + 0.15 * pulse))
			draw_circle(c, r, Color(0.02, 0.045, 0.09, 0.92))
			draw_circle(c, r, Color(neon, 0.10 if on else 0.04))
			# Герой сверху, как в бою: отдельной картинкой поверх кольца.
			var pic: TextureRect = _pics[i]
			var side := r * (3.5 if h.has("sheet") else 1.75)
			pic.position = c - Vector2.ONE * side / 2.0
			pic.size = Vector2.ONE * side
			pic.modulate = Color.WHITE if owned else Color(0.5, 0.52, 0.6)
			draw_arc(c, r, 0.0, TAU, 48, Color(neon, 1.0 if on else (0.6 if owned else 0.28)), 3.0 if on else 2.0, true)
			if SaveData.hero == h.id:
				var at := c + Vector2(r * 0.72, -r * 0.72)
				draw_circle(at, 12.0, Color(0.02, 0.045, 0.09))
				draw_texture_rect(WatchUi.CHECK, Rect2(at - Vector2.ONE * 12.0, Vector2.ONE * 24.0), false)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			for i in Heroes.LIST.size():
				if e.position.distance_to(_center(i)) < STEP / 2.0:
					picked.emit(Heroes.LIST[i].id)
					return
