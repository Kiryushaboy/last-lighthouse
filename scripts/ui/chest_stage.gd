class_name ChestStage
extends VBoxContainer
## Вкладка «Сундук»: сундук дня стоит на сцене во весь экран, без плиток и рамок.
## Сверху название и что внутри, под сундуком дорожка дня из трёх сундуков и одна золотая кнопка.
## Сундук стоит ровно там же и того же размера, что в ChestOpening: открытие начинается с этого места.
##
## Сама сцена (свет, искры, сундук) живёт в отдельном слое на весь экран под содержимым окна:
## так её не обрезает прокрутка. host — куда этот слой положить, before — перед каким узлом.

signal act  ## нажата золотая кнопка

const GLOW := preload("res://art/fx/glow.tres")
const TEX := ChestOpening.TEX

var host: Node
var before: Node

var _tier := 0
var _ready_now := true
var _size: Vector2
var _scene: Control
var _rigs: Array[Node2D] = []
var _light: ColorRect
var _halo: Sprite2D
var _pool: Sprite2D
var _mouth: Sprite2D
var _seam: Sprite2D
var _lid_piv: Node2D
var _lock_piv: Node2D
var _lid_home := Vector2.ZERO
var _cta: Button
var _timer_label: Label
var _t := 0.0
var _spin := 0.0
var _shudder := 0.0
var _rot := 0.0
var _hop := 0.0
var _squash := Vector2.ONE


func _ready() -> void:
	_size = get_viewport().get_visible_rect().size
	_ready_now = Ads.chest_ready()
	_tier = Ads.chest_tier()
	var col: Color = ChestOpening.TIER_COLOR[_tier]
	var compact := _size.y < 1420.0
	_build_scene(col)

	# Над сундуком: название, что внутри и дорожка дня. Под сундуком только кнопка: вокруг него свободно.
	add_theme_constant_override("separation", 0)
	add_child(WatchUi.spacer(6 if compact else 40))
	var left := Ads.CHESTS_PER_DAY - Ads.chests_today()
	if not _ready_now:
		var cap := WatchUi.caption(tr("Новые сундуки через"), 22, WatchUi.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(cap)
		add_child(WatchUi.spacer(6))
	var name_l := WatchUi.title(tr(ChestOpening.TIER_NAME[_tier]) if _ready_now else _clock(), 54 if compact else 64,
			col.lightened(0.25) if _ready_now else Color(1, 1, 1, 0.8))
	add_child(name_l)
	if not _ready_now:
		_timer_label = name_l
	else:
		add_child(WatchUi.spacer(6 if compact else 12))
		var r := Ads.chest_range(_tier)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		row.add_child(WatchUi.text(tr("внутри %d–%d") % [r.x, r.y], 30, WatchUi.SOFT))
		row.add_child(WatchUi.picture(ChestOpening.SHELL_FX, 40))
	add_child(WatchUi.spacer(14 if compact else 40))
	add_child(_make_track())

	# Место сундука: касание — сундук отзывается.
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.gui_input.connect(_on_room_input)
	add_child(room)

	_cta = WatchUi.cta("")
	if _ready_now:
		WatchUi.set_cta(_cta, tr("Открыть"), tr("за ролик · осталось %d из %d") % [left, Ads.CHESTS_PER_DAY])
	else:
		WatchUi.set_cta(_cta, tr("Все сундуки открыты"), "", false)
	_cta.pressed.connect(func() -> void: act.emit())
	add_child(_cta)
	add_child(WatchUi.spacer(10 if compact else 40))
	tree_exiting.connect(func() -> void:
		if is_instance_valid(_scene):
			_scene.queue_free())


## Пока идёт открытие, сундук на сцене не нужен: тот же сундук рисует ChestOpening.
func hide_chest() -> void:
	for r in _rigs:
		r.visible = false
	_light.visible = false


# --- Сцена ------------------------------------------------------------------

func _ground() -> Vector2:
	return Vector2(_size.x / 2, _size.y * 0.655)


func _p(x: float, y: float) -> Vector2:
	return Vector2(x - ChestOpening.ART.x / 2, y - ChestOpening.GROUND_Y) * TEX


func _sprite(tex: Texture2D, parent: Node, additive := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = m
	parent.add_child(s)
	return s


func _layer(part: String, parent: Node, x: float, y: float) -> Sprite2D:
	var s := _sprite(load("res://art/chest/%s_%s.svg" % [ChestOpening.TIER_FILE[_tier], part]), parent)
	s.centered = false
	s.offset = -Vector2(x, y) * TEX
	return s


func _rig() -> Node2D:
	var n := Node2D.new()
	_scene.add_child(n)
	_rigs.append(n)
	return n


func _build_scene(col: Color) -> void:
	_scene = Control.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_scene)
	host.move_child(_scene, before.get_index())
	_scene.modulate.a = 0.0
	_scene.create_tween().tween_property(_scene, "modulate:a", 1.0, 0.3)
	var k := 1.0 if _ready_now else 0.35  # открыты все: сцена притушена

	# Тёмный зал: свет только от сундука.
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.color = Color(0.004, 0.01, 0.035, 0.55)
	_scene.add_child(dark)

	var embers := CPUParticles2D.new()
	embers.amount = 40
	embers.lifetime = 6.0
	embers.texture = GLOW
	var em := CanvasItemMaterial.new()
	em.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	embers.material = em
	embers.position = Vector2(_size.x / 2, _size.y + 40)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(_size.x * 0.6, 40)
	embers.direction = Vector2.UP
	embers.spread = 12
	embers.gravity = Vector2(0, -12)
	embers.initial_velocity_min = 40
	embers.initial_velocity_max = 120
	embers.scale_amount_min = 0.06
	embers.scale_amount_max = 0.22
	embers.preprocess = 4.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), Color(col.lightened(0.4), 0.8 * k), Color(col, 0.0)])
	embers.color_ramp = g
	_scene.add_child(embers)

	var rb := _rig()
	var shadow := _sprite(GLOW, rb)
	shadow.modulate = Color(0, 0, 0.02, 0.8)
	shadow.position = _p(240, 398)
	shadow.scale = Vector2(7.6, 1.0) * TEX
	_pool = _sprite(GLOW, rb, true)
	_pool.position = _p(240, 398)
	_pool.scale = Vector2(11, 1.5) * TEX
	_pool.modulate = Color(col, 0.4 * k)
	_halo = _sprite(GLOW, rb, true)
	_halo.position = _p(240, 210)
	_halo.scale = Vector2(9, 7.5) * TEX
	_halo.modulate = Color(col, 0.28 * k)

	_light = ColorRect.new()
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/chest_light.gdshader")
	lm.set_shader_parameter("color", col)
	lm.set_shader_parameter("rays", 0.1 * k)
	lm.set_shader_parameter("glow", 0.3 * k)
	lm.set_shader_parameter("column", 0.0)
	lm.set_shader_parameter("aspect", _size.x / _size.y)
	_light.material = lm
	_scene.add_child(_light)

	var rm := _rig()
	_mouth = _sprite(GLOW, rm, true)
	_mouth.position = _p(240, ChestOpening.SEAM_Y)
	_mouth.scale = Vector2(6.4, 1.6) * TEX
	_mouth.modulate = Color(col.lightened(0.55), 0.0)

	var rf := _rig()
	_layer("body", rf, 240, ChestOpening.GROUND_Y)
	_lid_piv = Node2D.new()
	_lid_home = _p(240, ChestOpening.SEAM_Y)
	_lid_piv.position = _lid_home
	rf.add_child(_lid_piv)
	_layer("lid", _lid_piv, 240, ChestOpening.SEAM_Y)
	_lock_piv = Node2D.new()
	_lock_piv.position = _p(240, ChestOpening.SEAM_Y - 30)
	rf.add_child(_lock_piv)
	_layer("lock", _lock_piv, 240, ChestOpening.SEAM_Y - 30)
	_seam = _sprite(GLOW, rf, true)
	_seam.position = _p(240, ChestOpening.SEAM_Y + 22)
	_seam.scale = Vector2(6.0, 0.22) * TEX
	_seam.modulate = Color(col.lightened(0.5), 0.0)
	if not _ready_now:
		rf.modulate = Color(0.45, 0.5, 0.62)
	_apply()


func _apply() -> void:
	for r in _rigs:
		r.position = _ground() + Vector2(0, _hop)
		r.scale = _squash * ChestOpening.CHEST_SCALE / TEX
		r.rotation = _rot


func _process(delta: float) -> void:
	if not is_instance_valid(_scene):
		return
	_t += delta
	_spin += delta * 0.25
	var lm := _light.material as ShaderMaterial
	lm.set_shader_parameter("spin", _spin)
	lm.set_shader_parameter("center", (_ground() + Vector2(0, (ChestOpening.SEAM_Y - ChestOpening.GROUND_Y) * ChestOpening.CHEST_SCALE)) / _size)
	if _ready_now:
		# Дышит и иногда вздрагивает: внутри что-то есть.
		var b := sin(_t * 2.6) * 0.012
		_squash = Vector2(1.0 - b, 1.0 + b)
		_seam.modulate.a = 0.25 + 0.2 * (0.5 + 0.5 * sin(_t * 3.2))
		_shudder += delta
		if _shudder > 2.4:
			_shudder = 0.0
			_peek(7.0)
			_wobble(0.03)
	elif _timer_label:
		_timer_label.text = _clock()
	_apply()


func _clock() -> String:
	var sec := Daily.seconds_to_reset()
	return "%02d:%02d:%02d" % [sec / 3600, sec / 60 % 60, sec % 60]


func _peek(height: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_lid_piv, "position", _lid_home + Vector2(0, -height * TEX), 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_property(_mouth, "modulate:a", clampf(height / 34.0, 0.25, 1.0), 0.06)
	tw.chain().tween_interval(0.06)
	tw.chain().tween_property(_lid_piv, "position", _lid_home, 0.09).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_mouth, "modulate:a", 0.0, 0.12)


func _wobble(amp: float) -> void:
	var side := 1.0 if randf() < 0.5 else -1.0
	var tw := create_tween()
	tw.tween_property(self, "_rot", amp * side, 0.05)
	tw.tween_property(self, "_rot", -amp * 0.6 * side, 0.09)
	tw.tween_property(self, "_rot", amp * 0.3 * side, 0.08)
	tw.tween_property(self, "_rot", 0.0, 0.08)


## Касание по сундуку до ролика: он подпрыгивает и звякает замком, а кнопка напоминает о себе.
func _on_room_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or not _ready_now:
		return
	_shudder = 0.0
	_peek(16.0)
	_wobble(0.05)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _hop = -18.0 * 4.0 * v * (1.0 - v), 0.0, 1.0, 0.2)
	var sw := create_tween()
	var a := 0.4
	for i in 4:
		sw.tween_property(_lock_piv, "rotation", a, 0.07).set_trans(Tween.TRANS_SINE)
		a *= -0.6
	sw.tween_property(_lock_piv, "rotation", 0.0, 0.08)
	Sound.play("shell", -8.0)
	_cta.pivot_offset = _cta.size / 2.0
	UiFx.bump(_cta, 1.06)


# --- Дорожка дня ----------------------------------------------------------------

## Три сундука дня: открытые горят, сегодняшний обведён, следующие ждут.
func _make_track() -> Control:
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, 80)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var step := 150.0
	var done := Ads.chests_today()
	for i in Ads.CHESTS_PER_DAY:
		var tc: Color = ChestOpening.TIER_COLOR[i]
		if i > 0:
			var ln := ColorRect.new()
			ln.size = Vector2(step - 96, 3)
			ln.position = Vector2((i - 2) * step + 48, 38)
			ln.color = Color(tc, 0.9 if i <= done else 0.22)
			ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ln.set_anchors_preset(Control.PRESET_CENTER_TOP, true)
			ln.position = Vector2((i - 2) * step + 48, 38)
			track.add_child(ln)
		var ic := TextureRect.new()
		ic.texture = load("res://art/chest/%s_icon.svg" % ChestOpening.TIER_FILE[i])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.set_anchors_preset(Control.PRESET_CENTER_TOP, true)
		ic.size = Vector2(84, 74)
		ic.pivot_offset = ic.size / 2
		ic.position = Vector2((i - 1) * step - 42, 3)
		ic.modulate = Color.WHITE if i < done else Color(0.6, 0.66, 0.9, 0.45)
		track.add_child(ic)
		if i < done:
			var ok := WatchUi.picture(WatchUi.CHECK, 0)
			ok.size = Vector2(26, 26)
			ok.position = Vector2(60, 50)
			ic.add_child(ok)
		elif i == done:
			var gl := _sprite(GLOW, ic, true)
			gl.position = ic.size / 2
			gl.scale = Vector2(1.6, 1.45)
			gl.modulate = Color(tc, 0.4)
			gl.show_behind_parent = true
			ic.modulate = Color.WHITE
			var br := ic.create_tween().set_loops()
			br.tween_property(ic, "scale", Vector2(1.08, 1.08), 0.7).set_trans(Tween.TRANS_SINE)
			br.tween_property(ic, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	return track
