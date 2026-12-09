class_name ChestOpening
extends CanvasLayer
## Открытие сундука за рекламу — отдельное «событие» на весь экран.
##
## Сундук падает сверху с ударом и пылью, гудит и светится щелями. Игрок трижды касается его:
## каждый удар — вспышка, искры, трещины на замке, звон выше прежнего. Иногда сундук прямо в руках
## становится реже (обычный → редкий → золотой). После третьего касания он копит силу, взрывается
## светом, крышка откидывается, ракушки фонтаном летят в счётчик, гремит фанфара.
## Всё собирается кодом. Ракушки к этому моменту уже начислены (Ads.open_chest), окно только показывает.
##
##   var c := ChestOpening.new(); add_child(c); c.play(result, on_closed)

signal finished

const TIER_COLOR := [Color(0.35, 0.88, 1.0), Color(0.8, 0.5, 1.0), Color(1.0, 0.72, 0.25)]
const TIER_NAME := ["Обычный сундук", "Редкий сундук", "Золотой сундук"]
const TIER_FILE := ["common", "rare", "epic"]
## Текстуры сундука импортируются в 2× (1024 px) для чёткости, координаты внутри сундука — в пикселях текстуры.
const TEX := 2.0
const SEAM := (262.0 - 256.0) * TEX  ## шов крышки относительно центра текстуры (см. tools/make_chest.py)
const CHEST_SCALE := 1.12  ## ширина сундука на экране = 512 * CHEST_SCALE
const TAPS := 3
const AUTO_TAP_AFTER := 4.0  ## если игрок не трогает сундук, он «стучит» сам
const GLOW := preload("res://art/fx/glow.tres")
const SHELL_FX := preload("res://art/chest/shell_fx.svg")
const SFX := {
	"whoosh": preload("res://audio/sfx/chest_whoosh_1.ogg"), "impact": preload("res://audio/sfx/chest_impact_1.ogg"),
	"hum": preload("res://audio/sfx/chest_hum_1.ogg"), "riser": preload("res://audio/sfx/chest_riser_1.ogg"),
	"open": preload("res://audio/sfx/chest_open_1.ogg"), "fanfare": preload("res://audio/sfx/chest_fanfare_1.ogg"),
	"upgrade": preload("res://audio/sfx/chest_upgrade_1.ogg"),
	"tap1": preload("res://audio/sfx/chest_tap_1.ogg"), "tap2": preload("res://audio/sfx/chest_tap_2.ogg"),
	"tap3": preload("res://audio/sfx/chest_tap_3.ogg"),
	"coin1": preload("res://audio/sfx/chest_coin_1.ogg"), "coin2": preload("res://audio/sfx/chest_coin_2.ogg"),
	"coin3": preload("res://audio/sfx/chest_coin_3.ogg"),
}

var _tier := 0
var _from_tier := 0
var _amount := 0
var _left_today := 0
var _taps := 0
var _idle_time := 0.0
var _waiting_taps := false
var _trauma := 0.0
var _spin := 0.0
var _spin_speed := 0.25
var _shown_shells := 0
var _coins_left := 0
var _coin_i := 0
var _on_closed: Callable

var _size: Vector2
var _root: Control
var _dim: ColorRect
var _stage: Control
var _light: ColorRect
var _ring: ColorRect
var _rig_back: Node2D
var _rig: Node2D
var _shadow: Sprite2D
var _base: Sprite2D
var _lid: Sprite2D
var _inner: Sprite2D
var _runes_base: Sprite2D
var _runes_lid: Sprite2D
var _crack: Sprite2D
var _seam: Sprite2D
var _halo: Sprite2D
var _embers: CPUParticles2D
var _motes: CPUParticles2D
var _sparks: CPUParticles2D
var _dust: CPUParticles2D
var _flash: ColorRect
var _shell_layer: Control
var _pool: Sprite2D
var _chip: Control
var _chip_label: Label
var _title: Label
var _big: Label
var _hint: Label
var _badge: Label
var _take: Button
var _hum: AudioStreamPlayer
var _flash_mat_base: ShaderMaterial
var _flash_mat_lid: ShaderMaterial
var _rig_pos := Vector2.ZERO  ## смещение сундука от его места (падение, дрожь)
var _rig_scale := Vector2.ONE
var _rig_rot := 0.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS


## result — словарь из Ads.open_chest: amount, tier, from_tier.
func play(result: Dictionary, on_closed := Callable()) -> void:
	_amount = int(result.get("amount", 0))
	_tier = int(result.get("tier", 0))
	_from_tier = int(result.get("from_tier", _tier))
	_left_today = Ads.CHESTS_PER_DAY - Ads.chests_today()
	_on_closed = on_closed
	_shown_shells = SaveData.shells - _amount
	_build()
	_run()


# --- Сборка сцены ---------------------------------------------------------

func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _sprite(tex: Texture2D, parent: Node, additive := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if additive:
		s.material = _add_mat()
	parent.add_child(s)
	return s


func _tex(part: String, tier := -1) -> Texture2D:
	if tier < 0:
		return load("res://art/chest/%s.svg" % part)
	return load("res://art/chest/%s_%s.svg" % [TIER_FILE[tier], part])


func _flash_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/chest_flash.gdshader")
	return m


func _build() -> void:
	_size = get_viewport().get_visible_rect().size
	var col: Color = TIER_COLOR[_from_tier]
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim_mat := ShaderMaterial.new()
	dim_mat.shader = _dim_shader()
	_dim.material = dim_mat
	_root.add_child(_dim)

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)

	# Пепел и искорки медленно поднимаются по всему экрану.
	_embers = _particles(_stage, 46, 6.0)
	_embers.position = Vector2(_size.x / 2, _size.y + 40)
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(_size.x * 0.6, 40)
	_embers.direction = Vector2.UP
	_embers.spread = 12
	_embers.gravity = Vector2(0, -12)
	_embers.initial_velocity_min = 40
	_embers.initial_velocity_max = 120
	_embers.scale_amount_min = 0.08
	_embers.scale_amount_max = 0.3
	_embers.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.4), 0.8), Color(col, 0.0))
	_embers.preprocess = 4.0

	_rig_back = Node2D.new()
	_stage.add_child(_rig_back)
	_shadow = _sprite(GLOW, _rig_back)
	_shadow.modulate = Color(0, 0, 0, 0.85)
	_shadow.position = Vector2(0, 236 * TEX)
	_shadow.scale = Vector2(7.0, 1.2) * TEX
	_inner = Sprite2D.new()
	_inner.texture = _tex("inner", _from_tier)
	_inner.centered = false
	_inner.offset = Vector2(-256, -262) * TEX
	_inner.position = Vector2(0, SEAM)
	_inner.scale = Vector2(1, 0)
	_inner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rig_back.add_child(_inner)

	_light = ColorRect.new()
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/chest_light.gdshader")
	_light.material = lm
	_stage.add_child(_light)

	_motes = _particles(_stage, 40, 1.1)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_motes.emission_ring_radius = 330
	_motes.emission_ring_inner_radius = 260
	_motes.gravity = Vector2.ZERO
	_motes.radial_accel_min = -520
	_motes.radial_accel_max = -380
	_motes.tangential_accel_min = 60
	_motes.tangential_accel_max = 140
	_motes.scale_amount_min = 0.1
	_motes.scale_amount_max = 0.28
	_motes.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.5), 1.0), Color(1, 1, 1, 0.0))
	_motes.emitting = false

	_rig = Node2D.new()
	_stage.add_child(_rig)
	_pool = _sprite(GLOW, _rig_back, true)
	_pool.position = Vector2(0, 228 * TEX)
	_pool.scale = Vector2(11, 2.2) * TEX
	_pool.modulate = Color(col, 0.0)
	_halo = _sprite(GLOW, _rig, true)
	_halo.scale = Vector2(9, 7) * TEX
	_halo.modulate = Color(col, 0.0)
	_base = _sprite(_tex("base", _from_tier), _rig)
	_flash_mat_base = _flash_mat()
	_base.material = _flash_mat_base
	_runes_base = _sprite(_tex("runes_base"), _rig, true)
	_runes_base.modulate = Color(col, 0.5)
	_crack = _sprite(_tex("crack"), _rig, true)
	_crack.modulate = Color(col.lightened(0.6), 0.0)
	_lid = Sprite2D.new()
	_lid.texture = _tex("lid", _from_tier)
	_lid.centered = false
	_lid.offset = Vector2(-256, -262) * TEX
	_lid.position = Vector2(0, SEAM)
	_lid.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flash_mat_lid = _flash_mat()
	_lid.material = _flash_mat_lid
	_rig.add_child(_lid)
	_runes_lid = Sprite2D.new()
	_runes_lid.texture = _tex("runes_lid")
	_runes_lid.centered = false
	_runes_lid.offset = Vector2(-256, -262) * TEX
	_runes_lid.material = _add_mat()
	_runes_lid.modulate = Color(col, 0.5)
	_lid.add_child(_runes_lid)
	_runes_lid.position = Vector2.ZERO
	# Свет из щели под крышкой.
	_seam = _sprite(GLOW, _rig, true)
	_seam.position = Vector2(0, SEAM)
	_seam.scale = Vector2(7.5, 0.35) * TEX
	_seam.modulate = Color(col.lightened(0.3), 0.0)

	_sparks = _particles(_stage, 90, 0.9)
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.emitting = false
	_sparks.texture = _streak()
	_sparks.particle_flag_align_y = true
	_sparks.direction = Vector2.UP
	_sparks.spread = 180
	_sparks.gravity = Vector2(0, 900)
	_sparks.initial_velocity_min = 380
	_sparks.initial_velocity_max = 900
	_sparks.damping_min = 120
	_sparks.damping_max = 260
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.2
	_sparks.color_ramp = _ramp(Color(1, 1, 1, 1), Color(col.lightened(0.3), 1), Color(col, 0))

	_dust = _particles(_stage, 36, 1.0)
	_dust.one_shot = true
	_dust.explosiveness = 1.0
	_dust.emitting = false
	_dust.material = null
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(220, 6)
	_dust.direction = Vector2.UP
	_dust.spread = 80
	_dust.gravity = Vector2(0, 60)
	_dust.initial_velocity_min = 120
	_dust.initial_velocity_max = 420
	_dust.damping_min = 300
	_dust.damping_max = 500
	_dust.scale_amount_min = 0.8
	_dust.scale_amount_max = 2.0
	_dust.color_ramp = _ramp(Color(0.75, 0.82, 0.95, 0.45), Color(0.6, 0.68, 0.85, 0.25), Color(0.5, 0.6, 0.8, 0))

	_ring = ColorRect.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/chest_ring.gdshader")
	_ring.material = rm
	_ring.visible = false
	_stage.add_child(_ring)

	# Ракушки летят под надписями.
	_shell_layer = Control.new()
	_shell_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shell_layer)
	# Надписи и счётчик — поверх, не трясутся.
	_chip = UiTheme.shell_chip()
	_chip_label = _chip.get_meta("label")
	_chip_label.text = str(_shown_shells)
	_root.add_child(_chip)
	_chip.position = Vector2(_size.x - 230, SafeArea.insets(get_viewport()).x)
	_chip.modulate.a = 0.0

	_title = _label(tr(TIER_NAME[_from_tier]), 46, col.lightened(0.35))
	_title.position = Vector2(0, _size.y * 0.13)
	_big = _label("", 120, Color(1, 0.93, 0.7))
	_big.position = Vector2(0, _size.y * 0.19)
	_big.add_theme_color_override("font_outline_color", Color(col.darkened(0.6), 0.9))
	_big.add_theme_constant_override("outline_size", 14)
	_badge = _label(tr("Редкость повышена!"), 46, Color(1, 1, 1))
	_badge.position = Vector2(0, _size.y * 0.33)
	_hint = _label(tr("Коснитесь сундука"), 34, Color(1, 1, 1, 0.9))
	_hint.position = Vector2(0, _size.y * 0.84)
	for l in [_title, _big, _badge, _hint]:
		l.modulate.a = 0.0

	_take = Button.new()
	_take.text = tr("Забрать")
	_take.theme_type_variation = &"PrimaryButton"
	_take.focus_mode = Control.FOCUS_NONE
	_take.size = Vector2(_size.x * 0.62, 96)
	_take.position = Vector2(_size.x * 0.19, _size.y * 0.83)
	_take.add_theme_font_size_override("font_size", 36)
	_take.modulate.a = 0.0
	_take.visible = false
	_take.pressed.connect(_close)
	_root.add_child(_take)

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	_root.add_child(_flash)

	_hum = AudioStreamPlayer.new()
	var hs := SFX.hum as AudioStreamOggVorbis
	hs.loop = true
	_hum.stream = hs
	_hum.volume_db = -60
	add_child(_hum)

	_rig_pos = Vector2(0, -_size.y)
	_apply_rig()
	_update_light(0, 0, 0)


func _dim_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.55)) * vec2(0.8, 1.0);
	float v = smoothstep(0.15, 0.85, length(d));
	COLOR = vec4(0.005, 0.01, 0.04, k * (0.95 + 0.05 * v));
}"""
	return sh


func _label(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(_size.x, font_size * 1.4)
	l.pivot_offset = l.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


func _particles(parent: Node, amount: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.texture = GLOW
	p.material = _add_mat()
	p.local_coords = false
	parent.add_child(p)
	return p


func _ramp(a: Color, b: Color, c: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([a, b, c])
	return g


## Узкая светящаяся черта для искр (вытягивается по скорости).
func _streak() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 10
	t.height = 56
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


# --- Каждый кадр ------------------------------------------------------------

func _chest_center() -> Vector2:
	return Vector2(_size.x / 2, _size.y * 0.56)


func _apply_rig() -> void:
	var c := _chest_center() + _rig_pos
	for r in [_rig, _rig_back]:
		r.position = c
		r.scale = _rig_scale * CHEST_SCALE / TEX
		r.rotation = _rig_rot


func _process(delta: float) -> void:
	if _root == null:
		return
	_trauma = maxf(_trauma - delta * 1.8, 0.0)
	var t := _trauma * _trauma
	_stage.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 34.0 * t
	_stage.rotation = randf_range(-1, 1) * 0.02 * t
	_spin += delta * _spin_speed
	(_light.material as ShaderMaterial).set_shader_parameter("spin", _spin)
	var mouth := (_chest_center() + _rig_pos + Vector2(0, SEAM / TEX * CHEST_SCALE * _rig_scale.y)) / _size
	for m in [_light.material, _ring.material]:
		(m as ShaderMaterial).set_shader_parameter("center", mouth)
		(m as ShaderMaterial).set_shader_parameter("aspect", _size.x / _size.y)
	_motes.position = _chest_center() + _rig_pos
	_sparks.position = _chest_center() + _rig_pos + Vector2(0, (SEAM / TEX + 30) * CHEST_SCALE)
	_dust.position = _chest_center() + Vector2(0, 230 * CHEST_SCALE)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.2)
	if _waiting_taps:
		_idle_time += delta
		_rig_pos.y = sin(Time.get_ticks_msec() / 1000.0 * 2.2) * 6.0
		_apply_rig()
		_runes_base.modulate.a = 0.35 + 0.35 * pulse + _taps * 0.12
		_runes_lid.modulate.a = _runes_base.modulate.a
		_hint.modulate.a = 0.55 + 0.45 * pulse
		if _idle_time > AUTO_TAP_AFTER:
			_idle_time = AUTO_TAP_AFTER - 0.9
			_tap()


func _update_light(rays: float, column: float, glow: float) -> void:
	var m := _light.material as ShaderMaterial
	m.set_shader_parameter("rays", rays)
	m.set_shader_parameter("column", column)
	m.set_shader_parameter("glow", glow)


func _light_param(name: String) -> float:
	return float((_light.material as ShaderMaterial).get_shader_parameter(name))


func _tween_light(tw: Tween, name: String, to: float, dur: float) -> void:
	tw.tween_method(func(v: float) -> void: (_light.material as ShaderMaterial).set_shader_parameter(name, v),
			_light_param(name), to, dur)


func _set_color(col: Color) -> void:
	(_light.material as ShaderMaterial).set_shader_parameter("color", col)
	(_ring.material as ShaderMaterial).set_shader_parameter("color", col.lightened(0.3))


# --- Звук и вибрация --------------------------------------------------------

func _sfx(name: String, db := 0.0, pitch := 1.0) -> void:
	if not Settings.sound_on:
		return
	var p := AudioStreamPlayer.new()
	p.stream = SFX[name]
	p.volume_db = db - 5.0  # звуки громкие и накладываются: общий запас
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _shake(amount: float, vibro_ms := 0) -> void:
	_trauma = minf(_trauma + amount, 1.0)
	if vibro_ms > 0:
		Settings.vibrate(vibro_ms, clampf(amount, 0.2, 1.0))


func _flash_screen(a: float, dur: float, col := Color.WHITE) -> void:
	_flash.color = Color(col, a)
	create_tween().tween_property(_flash, "color:a", 0.0, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _flash_chest(a: float, dur: float, col := Color.WHITE) -> void:
	for m in [_flash_mat_base, _flash_mat_lid]:
		m.set_shader_parameter("flash_color", col)
		m.set_shader_parameter("flash", a)
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("flash", v), a, 0.0, dur)


func _shockwave(max_r: float, dur: float, width := 0.025) -> void:
	_ring.visible = true
	var m := _ring.material as ShaderMaterial
	m.set_shader_parameter("width", width)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("radius", v), 0.02, max_r, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var col := m.get_shader_parameter("color") as Color
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("color", Color(col, v)), 1.0, 0.0, dur)


# --- Сценарий ---------------------------------------------------------------

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	var col: Color = TIER_COLOR[_from_tier]
	_set_color(col)
	Sound.duck_music(true)
	# Затемнение.
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: (_dim.material as ShaderMaterial).set_shader_parameter("k", v), 0.0, 1.0, 0.35)
	tw.tween_property(_chip, "modulate:a", 1.0, 0.35)
	await _wait(0.25)

	# Падение сверху: вытягивается в полёте, бьётся о землю.
	_sfx("whoosh", -2.0)
	_rig_scale = Vector2(0.86, 1.18)
	_rig_rot = -0.12
	tw = create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: _rig_pos.y = v; _apply_rig(), -_size.y * 0.8, 0.0, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(v: float) -> void: _rig_rot = v; _apply_rig(), -0.12, 0.0, 0.34)
	await tw.finished
	_sfx("impact", 0.0)
	_shake(0.75, 140)
	_flash_screen(0.35, 0.3)
	_dust.restart()
	_dust.emitting = true
	_shockwave(0.7, 0.55, 0.018)
	_set_color(col)
	tw = create_tween()
	tw.tween_method(func(v: Vector2) -> void: _rig_scale = v; _apply_rig(), Vector2(1.22, 0.8), Vector2.ONE, 0.5) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	var tl := create_tween().set_parallel()
	_tween_light(tl, "glow", 0.35, 0.6)
	_tween_light(tl, "rays", 0.25, 0.8)
	tl.tween_property(_halo, "modulate:a", 0.25, 0.6)
	tl.tween_property(_pool, "modulate:a", 0.35, 0.6)
	tl.tween_property(_seam, "modulate:a", 0.35, 0.6)
	tl.tween_property(_title, "modulate:a", 1.0, 0.4)
	await _wait(0.45)

	# Ждём касаний: сундук гудит, к нему стягиваются искорки.
	_motes.emitting = true
	if Settings.sound_on:
		_hum.play()
		create_tween().tween_property(_hum, "volume_db", -14.0, 0.8)
	_waiting_taps = true
	_idle_time = 0.0


func _on_input(e: InputEvent) -> void:
	var pressed: bool = (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
	if pressed and _waiting_taps:
		_tap()


func _tap() -> void:
	if not _waiting_taps or _taps >= TAPS:
		return
	_taps += 1
	_idle_time = 0.0
	var col: Color = TIER_COLOR[_from_tier]
	var k := float(_taps) / TAPS
	_sfx("tap%d" % _taps, -1.0)
	_shake(0.28 + 0.14 * _taps, 50 + 30 * _taps)
	_flash_chest(0.85, 0.22, col.lightened(0.6))
	_sparks.amount = 30 + 20 * _taps
	_sparks.initial_velocity_max = 520 + 160 * _taps
	_sparks.restart()
	_sparks.emitting = true
	_crack.modulate.a = k
	_rig_rot = randf_range(0.05, 0.1) * (1 if _taps % 2 else -1)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: Vector2) -> void: _rig_scale = v; _apply_rig(), Vector2(1.16, 0.88), Vector2.ONE, 0.35) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_method(func(v: float) -> void: _rig_rot = v; _apply_rig(), _rig_rot, 0.0, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_seam, "modulate:a", 0.35 + 0.65 * k, 0.15)
	tw.tween_property(_seam, "scale", Vector2(7.5 + 2 * k, 0.35 + 0.5 * k) * TEX, 0.15)
	tw.tween_property(_halo, "modulate:a", 0.25 + 0.3 * k, 0.2)
	_tween_light(tw, "rays", 0.25 + 0.35 * k, 0.2)
	_tween_light(tw, "glow", 0.35 + 0.3 * k, 0.2)
	_spin_speed = 0.25 + 0.5 * k
	_motes.speed_scale = 1.0 + k
	if _taps == 1:
		create_tween().tween_property(_hint, "modulate:a", 0.0, 0.2)
	# Повышение редкости — на втором касании, чтобы оставалось ещё одно «вау».
	if _taps == 2 and _tier != _from_tier:
		_waiting_taps = false
		await _upgrade()
		_waiting_taps = true
	if _taps >= TAPS:
		_waiting_taps = false
		_hint.visible = false
		_open()


func _upgrade() -> void:
	await _wait(0.25)
	var col: Color = TIER_COLOR[_tier]
	_sfx("upgrade", 0.0)
	_flash_chest(1.0, 0.5, Color.WHITE)
	var tw := create_tween()
	tw.tween_method(func(v: Vector2) -> void: _rig_scale = v; _apply_rig(), Vector2.ONE, Vector2(1.12, 1.12), 0.3).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_from_tier = _tier
	_base.texture = _tex("base", _tier)
	_lid.texture = _tex("lid", _tier)
	_inner.texture = _tex("inner", _tier)
	_set_color(col)
	_title.text = tr(TIER_NAME[_tier])
	_title.add_theme_color_override("font_color", col.lightened(0.35))
	for s in [_runes_base, _runes_lid]:
		s.modulate = Color(col, s.modulate.a)
	_halo.modulate = Color(col, _halo.modulate.a + 0.2)
	_seam.modulate = Color(col.lightened(0.3), _seam.modulate.a)
	_crack.modulate = Color(col.lightened(0.6), _crack.modulate.a)
	_embers.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.4), 0.8), Color(col, 0.0))
	_motes.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.5), 1.0), Color(1, 1, 1, 0.0))
	_sparks.color_ramp = _ramp(Color(1, 1, 1, 1), Color(col.lightened(0.3), 1), Color(col, 0))
	_flash_screen(0.75, 0.45, col.lightened(0.5))
	_shake(0.5, 120)
	_shockwave(0.6, 0.5)
	_sparks.amount = 70
	_sparks.restart()
	_sparks.emitting = true
	tw = create_tween().set_parallel()
	tw.tween_method(func(v: Vector2) -> void: _rig_scale = v; _apply_rig(), Vector2(1.25, 1.25), Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_badge.scale = Vector2(2.2, 2.2)
	_badge.add_theme_color_override("font_color", col.lightened(0.5))
	tw.tween_property(_badge, "modulate:a", 1.0, 0.15)
	tw.tween_property(_badge, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_title.scale = Vector2(1.4, 1.4)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await _wait(0.9)
	create_tween().tween_property(_badge, "modulate:a", 0.0, 0.4)


func _open() -> void:
	var col: Color = TIER_COLOR[_tier]
	await _wait(0.12)
	# Копит силу: дрожит всё сильнее, щель горит, свет крутится быстрее.
	_sfx("riser", -1.0)
	_motes.speed_scale = 2.5
	var charge := 0.7
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void:
		_rig_pos = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * v
		_rig_scale = Vector2.ONE * (1.0 + 0.08 * v)
		_apply_rig(), 0.0, 1.0, charge)
	tw.tween_property(_seam, "modulate:a", 1.0, charge)
	tw.tween_property(_seam, "scale", Vector2(11, 1.4) * TEX, charge)
	_tween_light(tw, "glow", 1.0, charge)
	tw.tween_property(self, "_spin_speed", 2.4, charge)
	tw.tween_method(func(v: float) -> void: _flash_chest_set(v), 0.0, 0.55, charge)
	if Settings.sound_on:
		tw.tween_property(_hum, "volume_db", -6.0, charge)
	await tw.finished
	# Стоп-кадр перед взрывом.
	await _wait(0.08)
	_rig_pos = Vector2.ZERO
	_flash_chest_set(0.0)
	_hum.stop()
	_motes.emitting = false
	_sfx("open", 0.0)
	_flash_screen(1.0, 0.7)
	_shake(1.0, 260)
	_shockwave(1.1, 0.8, 0.03)
	_sparks.amount = 90
	_sparks.initial_velocity_max = 1300
	_sparks.restart()
	_sparks.emitting = true
	_crack.modulate.a = 0.0
	_spin_speed = 0.6
	# Крышка откидывается назад: передняя сторона сжимается к шву, изнанка встаёт над сундуком.
	# Крышку срывает и уносит вверх, она кувыркается и тает.
	var side := -1.0 if randf() < 0.5 else 1.0
	tw = create_tween().set_parallel()
	tw.tween_property(_lid, "position", Vector2(side * 260, -1500) * TEX * 0.5, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_lid, "rotation", side * 2.6, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lid, "scale", Vector2(0.7, 0.7), 0.9)
	tw.tween_property(_lid, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tw.tween_property(_pool, "modulate:a", 0.9, 0.3)
	_inner.visible = false
	var tl := create_tween().set_parallel()
	tl.tween_method(func(v: Vector2) -> void: _rig_scale = v; _apply_rig(), Vector2(1.18, 0.86), Vector2.ONE, 0.6) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_tween_light(tl, "column", 1.0, 0.25)
	_tween_light(tl, "rays", 1.0, 0.3)
	_tween_light(tl, "glow", 0.75, 0.8)
	tl.tween_property(_seam, "modulate:a", 0.0, 0.3)
	tl.tween_property(_halo, "modulate:a", 0.6, 0.3)
	tl.tween_property(_runes_base, "modulate:a", 1.0, 0.2)
	_waiting_taps = false
	_launch_shells()
	await _wait(0.3)
	_sfx("fanfare", -1.0)
	_big.text = "+%d" % _amount
	_big.scale = Vector2(3.0, 3.0)
	tw = create_tween().set_parallel()
	tw.tween_property(_big, "modulate:a", 1.0, 0.12)
	tw.tween_property(_big, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_title, "position:y", _size.y * 0.1, 0.4).set_ease(Tween.EASE_OUT)
	await _wait(0.5)
	_shake(0.3)
	# Табличка медленно дышит.
	var br := create_tween().set_loops()
	br.tween_property(_big, "scale", Vector2(1.05, 1.05), 0.8).set_trans(Tween.TRANS_SINE)
	br.tween_property(_big, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(1.4)
	_spin_speed = 0.3
	var ts := create_tween().set_parallel()
	_tween_light(ts, "column", 0.45, 1.2)
	_tween_light(ts, "rays", 0.55, 1.2)
	var left := _left_today
	_hint.visible = true
	_hint.text = tr("Сегодня ещё %d за рекламу") % left if left > 0 else tr("Новые сундуки завтра")
	_hint.add_theme_font_size_override("font_size", 28)
	_hint.position.y = _size.y * 0.77
	_take.visible = true
	ts.tween_property(_take, "modulate:a", 1.0, 0.3)
	ts.tween_property(_hint, "modulate:a", 0.7, 0.3)


func _flash_chest_set(v: float) -> void:
	for m in [_flash_mat_base, _flash_mat_lid]:
		m.set_shader_parameter("flash_color", Color(1, 1, 1))
		m.set_shader_parameter("flash", v)


## Ракушки вылетают фонтаном из сундука, зависают и по одной летят в счётчик.
func _launch_shells() -> void:
	var n := clampi(_amount, 8, 26)
	_coins_left = n
	var from := _chest_center() + Vector2(0, (SEAM / TEX - 20) * CHEST_SCALE)
	var to := _chip.position + Vector2(36, 32)
	for i in n:
		var s := Sprite2D.new()
		s.texture = SHELL_FX
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.position = from
		s.scale = Vector2.ZERO
		s.rotation = randf_range(-PI, PI)
		_shell_layer.add_child(s)
		var g := _sprite(GLOW, s, true)
		g.scale = Vector2(3.0, 3.0)
		g.modulate = Color(1.0, 0.55, 0.9, 0.6)
		g.show_behind_parent = true
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var peak := from + Vector2(cos(ang), sin(ang)) * randf_range(170, 420)
		var hang := peak + Vector2(randf_range(-20, 20), randf_range(30, 70))
		var sc := randf_range(0.38, 0.6)
		var tw := create_tween()
		tw.tween_interval(i * 0.035)
		tw.set_parallel()
		tw.tween_property(s, "position", peak, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(s, "scale", Vector2(sc, sc), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(s, "rotation", s.rotation + randf_range(-6, 6), 1.1)
		tw.set_parallel(false)
		tw.tween_property(s, "position", hang, 0.35 + randf() * 0.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(i * 0.03)
		tw.set_parallel()
		tw.tween_method(_bezier.bind(s, hang, to), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "scale", Vector2(0.22, 0.22), 0.55).set_ease(Tween.EASE_IN)
		tw.set_parallel(false)
		tw.tween_callback(_shell_arrived.bind(s))


func _bezier(t: float, s: Sprite2D, a: Vector2, b: Vector2) -> void:
	var c := a.lerp(b, 0.5) + Vector2(-140 if a.x > b.x else 140, -60)
	s.position = a.lerp(c, t).lerp(c.lerp(b, t), t)


func _shell_arrived(s: Sprite2D) -> void:
	s.queue_free()
	_coins_left -= 1
	var total := SaveData.shells
	var start := total - _amount
	var n := clampi(_amount, 8, 26)
	_shown_shells = start + int(round(float(_amount) * (n - _coins_left) / n))
	_chip_label.text = str(_shown_shells)
	_coin_i = (_coin_i + 1) % 3
	_sfx("coin%d" % (_coin_i + 1), -8.0, 1.0 + (n - _coins_left) * 0.012)
	_chip.pivot_offset = _chip.size / 2
	_chip.scale = Vector2(1.15, 1.15)
	create_tween().tween_property(_chip, "scale", Vector2.ONE, 0.12)


func _close() -> void:
	_take.disabled = true
	Sound.duck_music(false)
	var tw := create_tween().set_parallel()
	tw.tween_property(_root, "modulate:a", 0.0, 0.3)
	await tw.finished
	finished.emit()
	if _on_closed.is_valid():
		_on_closed.call()
	queue_free()
