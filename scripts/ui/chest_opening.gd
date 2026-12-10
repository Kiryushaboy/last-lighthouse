class_name ChestOpening
extends CanvasLayer
## Открытие сундука за рекламу — отдельное «событие» на весь экран.
##
## Сундук падает сверху, крышка подпрыгивает от удара. Игрок трижды бьёт по нему: каждый удар
## сильнее прежнего — сундук подпрыгивает, крышка приоткрывается и захлопывается, из щели бьёт свет,
## замок сначала качается, потом повисает, на третьем ударе отлетает. Дальше разгон, стоп-кадр,
## взрыв света: крышка откидывается, ракушки фонтаном, счёт «+N» набегает и ракушки улетают в кошелёк.
## В конце дорожка дня из трёх сундуков. Иногда сундук прямо в руках становится реже.
## Всё собирается кодом. Ракушки к этому моменту уже начислены (Ads.open_chest), окно только показывает.
##
##   var c := ChestOpening.new(); add_child(c); c.play(result, on_closed)

signal finished

const TIER_COLOR := [Color(0.35, 0.88, 1.0), Color(0.74, 0.55, 1.0), Color(1.0, 0.76, 0.23)]
const TIER_NAME := ["Обычный сундук", "Редкий сундук", "Золотой сундук"]
const TIER_FILE := ["common", "rare", "epic"]
## Слои сундука (tools/make_chest.py) нарисованы в поле 480x420, шов крышки на y=200, дно на y=400.
## Импортируются в 2× для чёткости; координаты внутри сундука — в пикселях текстуры.
const TEX := 2.0
const ART := Vector2(480, 420)
const SEAM_Y := 200.0
const GROUND_Y := 400.0
const CHEST_SCALE := 1.08
const TAPS := 3
const GLOW := preload("res://art/fx/glow.tres")
const SHELL_FX := preload("res://art/chest/shell_fx.svg")
const SPARK := preload("res://art/chest/spark.svg")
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
var _opened_today := 1
var _taps := 0
var _idle_time := 0.0
var _shudder_time := 0.0
var _waiting_taps := false
var _trauma := 0.0
var _spin := 0.0
var _spin_speed := 0.25
var _zoom := 1.0
var _shown_shells := 0
var _coins_left := 0
var _coin_i := 0
var _count_shown := -1
var _on_closed: Callable
var _in_place := false

var _size: Vector2
var _root: Control
var _dim: ColorRect
var _stage: Control
var _light: ColorRect
var _ring: ColorRect
var _rigs: Array[Node2D] = []
var _shadow: Sprite2D
var _pool: Sprite2D
var _halo: Sprite2D
var _back: Sprite2D
var _mouth: Sprite2D
var _pile: Node2D
var _body: Sprite2D
var _lid_piv: Node2D
var _lid: Sprite2D
var _lock_piv: Node2D
var _lock: Sprite2D
var _seam: Sprite2D
var _embers: CPUParticles2D
var _motes: CPUParticles2D
var _sparks: CPUParticles2D
var _stars: CPUParticles2D
var _twinkle: CPUParticles2D
var _dust: CPUParticles2D
var _flash: ColorRect
var _shell_layer: Control
var _wallet: Control
var _wallet_label: Label
var _title: Label
var _big: Label
var _big_shell: Sprite2D
var _hint: Label
var _badge: Label
var _track: Control
var _track_icons: Array[TextureRect] = []
var _take: Button
var _hum: AudioStreamPlayer
var _flash_mats: Array[ShaderMaterial] = []
## Положение сундука складывается из частей, чтобы движения не мешали друг другу.
var _fall := 0.0  ## падение сверху
var _hop := 0.0  ## подпрыгивание (вверх — минус)
var _jit := Vector2.ZERO  ## дрожь
var _rig_scale := Vector2.ONE
var _rig_rot := 0.0
var _lid_home := Vector2.ZERO


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS


## result — словарь из Ads.open_chest: amount, tier, from_tier.
## in_place — сундук уже стоит на сцене вкладки (ChestStage): не падает сверху, а оживает на месте.
func play(result: Dictionary, on_closed := Callable(), in_place := false) -> void:
	_in_place = in_place
	_amount = int(result.get("amount", 0))
	_tier = int(result.get("tier", 0))
	_from_tier = int(result.get("from_tier", _tier))
	_opened_today = clampi(Ads.chests_today(), 1, Ads.CHESTS_PER_DAY)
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


func _tex(part: String, tier: int) -> Texture2D:
	return load("res://art/chest/%s_%s.svg" % [TIER_FILE[tier], part])


## Точка рисунка сундука (в его поле 480x420) в координатах рига: ноль — середина дна.
func _p(x: float, y: float) -> Vector2:
	return Vector2(x - ART.x / 2, y - GROUND_Y) * TEX


## Слой сундука с осью вращения в точке (x, y) рисунка.
func _layer(part: String, parent: Node, x: float, y: float, flash := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(part, _from_tier)
	s.centered = false
	s.offset = -Vector2(x, y) * TEX
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.set_meta("part", part)
	if flash:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/chest_flash.gdshader")
		s.material = m
		_flash_mats.append(m)
	parent.add_child(s)
	return s


func _rig_node() -> Node2D:
	var n := Node2D.new()
	_stage.add_child(n)
	_rigs.append(n)
	return n


func _full(parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _build() -> void:
	_size = get_viewport().get_visible_rect().size
	var col: Color = TIER_COLOR[_from_tier]
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)

	_dim = _full(_root)
	var dim_mat := ShaderMaterial.new()
	dim_mat.shader = _dim_shader()
	_dim.material = dim_mat

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_stage.pivot_offset = _ground() + Vector2(0, -190)

	# Искорки медленно поднимаются по всему экрану.
	_embers = _particles(_stage, 40, 6.0)
	_embers.position = Vector2(_size.x / 2, _size.y + 40)
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(_size.x * 0.6, 40)
	_embers.direction = Vector2.UP
	_embers.spread = 12
	_embers.gravity = Vector2(0, -12)
	_embers.initial_velocity_min = 40
	_embers.initial_velocity_max = 120
	_embers.scale_amount_min = 0.06
	_embers.scale_amount_max = 0.22
	_embers.preprocess = 4.0

	# Задний план сундука: тень, пятно света на земле, ореол, откинутая крышка.
	var rb := _rig_node()
	_shadow = _sprite(GLOW, rb)
	_shadow.modulate = Color(0, 0, 0.02, 0.8)
	_shadow.position = _p(240, 398)
	_pool = _sprite(GLOW, rb, true)
	_pool.position = _p(240, 398)
	_pool.scale = Vector2(11, 1.5) * TEX
	_pool.modulate = Color(col, 0.0)
	_halo = _sprite(GLOW, rb, true)
	_halo.position = _p(240, 210)
	_halo.scale = Vector2(9, 7.5) * TEX
	_halo.modulate = Color(col, 0.0)
	_back = _layer("back", rb, 240, SEAM_Y + 10, false)
	_back.position = _p(240, SEAM_Y + 10)
	_back.scale = Vector2(1, 0)

	_light = _full(_stage)
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/chest_light.gdshader")
	_light.material = lm

	# Нутро: свет из сундука и горка ракушек (видны в щель и когда крышка откинута).
	var rm2 := _rig_node()
	_mouth = _sprite(GLOW, rm2, true)
	_mouth.position = _p(240, SEAM_Y)
	_mouth.scale = Vector2(6.4, 1.6) * TEX
	_mouth.modulate = Color(col.lightened(0.55), 0.0)
	_pile = Node2D.new()
	_pile.position = _p(240, SEAM_Y + 30)
	_pile.scale = Vector2(1, 0)
	rm2.add_child(_pile)
	var k := 0
	for d in [[-128, 6, -0.5, 0.9], [118, 2, 0.45, 0.95], [-66, -22, -0.22, 1.1], [58, -26, 0.25, 1.05], [-4, -40, 0.0, 1.25]]:
		var sh := _sprite(SHELL_FX, _pile)
		sh.position = Vector2(d[0], d[1]) * TEX
		sh.rotation = d[2]
		sh.scale = Vector2.ONE * d[3] * TEX * 0.72
		k += 1

	# Сам сундук: корпус, крышка (ось на шве), замок (ось на петле).
	var rf := _rig_node()
	_body = _layer("body", rf, 240, GROUND_Y)
	_lid_piv = Node2D.new()
	_lid_home = _p(240, SEAM_Y)
	_lid_piv.position = _lid_home
	rf.add_child(_lid_piv)
	_lid = _layer("lid", _lid_piv, 240, SEAM_Y)
	_lock_piv = Node2D.new()
	_lock_piv.position = _p(240, SEAM_Y - 30)
	rf.add_child(_lock_piv)
	_lock = _layer("lock", _lock_piv, 240, SEAM_Y - 30)
	_seam = _sprite(GLOW, rf, true)
	_seam.position = _p(240, SEAM_Y + 22)
	_seam.scale = Vector2(6.0, 0.22) * TEX
	_seam.modulate = Color(col.lightened(0.5), 0.0)

	_motes = _particles(_stage, 40, 1.1)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_motes.emission_ring_radius = 340
	_motes.emission_ring_inner_radius = 270
	_motes.gravity = Vector2.ZERO
	_motes.radial_accel_min = -520
	_motes.radial_accel_max = -380
	_motes.tangential_accel_min = 60
	_motes.tangential_accel_max = 140
	_motes.scale_amount_min = 0.08
	_motes.scale_amount_max = 0.24
	_motes.emitting = false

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

	# Звёздочки: разлетаются при взрыве и медленно гаснут.
	_stars = _particles(_stage, 46, 1.7)
	_stars.one_shot = true
	_stars.explosiveness = 0.95
	_stars.emitting = false
	_stars.texture = SPARK
	_stars.direction = Vector2.UP
	_stars.spread = 110
	_stars.gravity = Vector2(0, 260)
	_stars.initial_velocity_min = 300
	_stars.initial_velocity_max = 980
	_stars.damping_min = 240
	_stars.damping_max = 420
	_stars.angular_velocity_min = -220
	_stars.angular_velocity_max = 220
	_stars.scale_amount_min = 0.25
	_stars.scale_amount_max = 0.95
	_stars.scale_amount_curve = _bell()

	_dust = _particles(_stage, 36, 1.0)
	_dust.one_shot = true
	_dust.explosiveness = 1.0
	_dust.emitting = false
	_dust.material = null
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(200, 6)
	_dust.direction = Vector2.UP
	_dust.spread = 80
	_dust.gravity = Vector2(0, 60)
	_dust.initial_velocity_min = 120
	_dust.initial_velocity_max = 420
	_dust.damping_min = 300
	_dust.damping_max = 500
	_dust.scale_amount_min = 0.8
	_dust.scale_amount_max = 2.0
	_dust.color_ramp = _ramp(Color(0.75, 0.82, 0.95, 0.4), Color(0.6, 0.68, 0.85, 0.22), Color(0.5, 0.6, 0.8, 0))

	_ring = _full(_stage)
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/chest_ring.gdshader")
	_ring.material = rm
	_ring.visible = false

	# Ракушки летят под надписями.
	_shell_layer = Control.new()
	_shell_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shell_layer)

	# Кошелёк: ракушка и число, без плашки.
	_wallet = Control.new()
	_wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallet.size = Vector2(190, 60)
	_wallet.pivot_offset = Vector2(30, 30)
	_wallet.position = Vector2(_size.x - 214, SafeArea.insets(get_viewport()).x + 26)
	_wallet.modulate.a = 0.0
	_root.add_child(_wallet)
	var wg := _sprite(GLOW, _wallet, true)
	wg.position = Vector2(30, 30)
	wg.scale = Vector2(1.5, 1.5)
	wg.modulate = Color(1.0, 0.5, 0.9, 0.35)
	var ws := _sprite(SHELL_FX, _wallet)
	ws.position = Vector2(30, 30)
	ws.scale = Vector2(0.56, 0.56)
	_wallet_label = Label.new()
	_wallet_label.theme_type_variation = &"TitleLabel"
	_wallet_label.add_theme_font_size_override("font_size", 36)
	_wallet_label.position = Vector2(66, 4)
	_wallet_label.text = str(_shown_shells)
	_wallet.add_child(_wallet_label)

	_title = _label(tr(TIER_NAME[_from_tier]), 44, col.lightened(0.35))
	_title.position = Vector2(0, _size.y * 0.125)
	_big = _label("", 132, Color(1, 0.96, 0.82))
	_big.position = Vector2(-44, _size.y * 0.165)
	_big.add_theme_color_override("font_shadow_color", Color(col, 0.55))
	_big.add_theme_constant_override("shadow_outline_size", 26)
	_big.add_theme_constant_override("shadow_offset_x", 0)
	_big.add_theme_constant_override("shadow_offset_y", 0)
	_big_shell = _sprite(SHELL_FX, _big)
	_big_shell.scale = Vector2(1.05, 1.05)
	_twinkle = _particles(_root, 9, 1.2)
	_twinkle.texture = SPARK
	_twinkle.position = Vector2(_size.x / 2, _size.y * 0.165 + 92)
	_twinkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_twinkle.emission_rect_extents = Vector2(230, 90)
	_twinkle.gravity = Vector2.ZERO
	_twinkle.angular_velocity_min = -60
	_twinkle.angular_velocity_max = 60
	_twinkle.scale_amount_min = 0.2
	_twinkle.scale_amount_max = 0.6
	_twinkle.scale_amount_curve = _bell()
	_twinkle.emitting = false
	_badge = _label(tr("Редкость повышена!"), 46, Color(1, 1, 1))
	_badge.position = Vector2(0, _size.y * 0.2)
	_hint = _label(tr("Коснитесь сундука"), 34, Color(1, 1, 1, 0.9))
	_hint.position = Vector2(0, _size.y * 0.8)
	for l in [_title, _big, _badge, _hint]:
		l.modulate.a = 0.0
	_build_track()

	_take = Button.new()
	_take.text = tr("Забрать")
	_take.theme_type_variation = &"PrimaryButton"
	_take.focus_mode = Control.FOCUS_NONE
	_take.size = Vector2(_size.x * 0.62, 96)
	_take.position = Vector2(_size.x * 0.19, _size.y * 0.865)
	_take.pivot_offset = _take.size / 2
	_take.add_theme_font_size_override("font_size", 36)
	_take.modulate.a = 0.0
	_take.visible = false
	_take.pressed.connect(_close)
	_root.add_child(_take)

	_flash = _full(_root)
	_flash.color = Color(1, 1, 1, 0)

	_hum = AudioStreamPlayer.new()
	var hs := SFX.hum as AudioStreamOggVorbis
	hs.loop = true
	_hum.stream = hs
	_hum.volume_db = -60
	add_child(_hum)

	_fall = 0.0 if _in_place else -_size.y
	_set_color(col)
	_apply_rig()
	_update_light(0, 0, 0)


## Дорожка дня: три сундука, открытые горят, следующий манит.
func _build_track() -> void:
	_track = Control.new()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.position = Vector2(_size.x / 2, _size.y * 0.745)
	_track.modulate.a = 0.0
	_root.add_child(_track)
	var step := 170.0
	for i in Ads.CHESTS_PER_DAY - 1:
		var ln := ColorRect.new()
		ln.size = Vector2(step - 112, 3)
		ln.position = Vector2((i - 1) * step + 56, -1)
		ln.color = Color(TIER_COLOR[i + 1], 0.9 if i + 1 < _opened_today else 0.22)
		ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.add_child(ln)
	for i in Ads.CHESTS_PER_DAY:
		var ic := TextureRect.new()
		ic.texture = load("res://art/chest/%s_icon.svg" % TIER_FILE[i])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ic.size = Vector2(100, 88)
		ic.pivot_offset = ic.size / 2
		ic.position = Vector2((i - 1) * step, 0) - ic.size / 2
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var opened := i < _opened_today - 1
		ic.modulate = Color(1, 1, 1, 1.0) if opened else Color(0.6, 0.66, 0.9, 0.45)
		_track.add_child(ic)
		_track_icons.append(ic)
		if i == _opened_today and i < Ads.CHESTS_PER_DAY:
			# Следующий сундук слегка светится: за ним стоит вернуться.
			var g := _sprite(GLOW, ic, true)
			g.position = ic.size / 2
			g.scale = Vector2(1.9, 1.7)
			g.modulate = Color(TIER_COLOR[i], 0.35)
			g.show_behind_parent = true
			ic.modulate = Color(1, 1, 1, 0.8)
			var br := create_tween().set_loops()
			br.tween_property(ic, "scale", Vector2(1.08, 1.08), 0.7).set_trans(Tween.TRANS_SINE)
			br.tween_property(ic, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func _dim_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
uniform vec4 tint : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float lift = 0.0;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.5)) * vec2(0.75, 1.0);
	float v = smoothstep(0.75, 0.05, length(d));
	vec3 c = mix(vec3(0.004, 0.008, 0.03), vec3(0.02, 0.04, 0.11) + tint.rgb * (0.05 + 0.12 * lift), v);
	COLOR = vec4(c, k);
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


## Кривая «появился и растаял» для звёздочек.
func _bell() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.2, 1))
	c.add_point(Vector2(1, 0))
	return c


# --- Каждый кадр ------------------------------------------------------------

## Точка на земле под серединой сундука, на экране.
func _ground() -> Vector2:
	return Vector2(_size.x / 2, _size.y * 0.655)


func _unit() -> float:
	return CHEST_SCALE / TEX


func _apply_rig() -> void:
	var c := _ground() + Vector2(_jit.x, _fall + _hop + _jit.y)
	for r in _rigs:
		r.position = c
		r.scale = _rig_scale * _unit()
		r.rotation = _rig_rot
	# Тень остаётся на земле и сжимается, пока сундук в воздухе.
	var air := clampf(-(_fall + _hop) / 300.0, 0.0, 1.0)
	_shadow.global_position = _stage.get_global_transform() * (_ground() + Vector2(0, -4))
	_shadow.scale = Vector2(7.6, 1.0) * TEX * (1.0 - 0.45 * air) / maxf(_rig_scale.y, 0.3) * Vector2(1, _rig_scale.y)
	_shadow.modulate.a = 0.8 * (1.0 - 0.6 * air)


## Где на экране «рот» сундука (шов крышки).
func _mouth_pos() -> Vector2:
	return _ground() + Vector2(0, _fall + _hop + (SEAM_Y - GROUND_Y) * CHEST_SCALE * _rig_scale.y)


func _process(delta: float) -> void:
	if _root == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	_trauma = maxf(_trauma - delta * 1.8, 0.0)
	var t := _trauma * _trauma
	_stage.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 34.0 * t
	_stage.rotation = randf_range(-1, 1) * 0.018 * t
	_stage.scale = Vector2(_zoom, _zoom)
	_spin += delta * _spin_speed
	(_light.material as ShaderMaterial).set_shader_parameter("spin", _spin)
	var mouth := _mouth_pos() / _size
	for m in [_light.material, _ring.material]:
		(m as ShaderMaterial).set_shader_parameter("center", mouth)
		(m as ShaderMaterial).set_shader_parameter("aspect", _size.x / _size.y)
	_motes.position = _ground() + Vector2(0, -190)
	_sparks.position = _mouth_pos() + Vector2(0, 20)
	_stars.position = _mouth_pos()
	_dust.position = _ground()
	var pulse := 0.5 + 0.5 * sin(now * 3.2)
	if _waiting_taps:
		_idle_time += delta
		_shudder_time += delta
		# Дышит: чуть приседает и тянется.
		var b := sin(now * 2.6) * 0.012
		_rig_scale = Vector2(1.0 - b, 1.0 + b)
		_seam.modulate.a = (0.25 + 0.2 * pulse) + _taps * 0.2
		_hint.modulate.a = 0.55 + 0.45 * pulse
		# Иногда вздрагивает: что-то рвётся наружу.
		if _shudder_time > 1.5 - 0.35 * _taps:
			_shudder_time = 0.0
			_peek(7.0 + 5.0 * _taps, false)
			_wobble(0.035 + 0.02 * _taps)
	_apply_rig()


func _update_light(rays: float, column: float, glow: float) -> void:
	var m := _light.material as ShaderMaterial
	m.set_shader_parameter("rays", rays)
	m.set_shader_parameter("column", column)
	m.set_shader_parameter("glow", glow)


func _light_param(name: String) -> float:
	return float((_light.material as ShaderMaterial).get_shader_parameter(name))


func _tween_light(tw: Tween, name: String, to: float, dur: float) -> MethodTweener:
	return tw.tween_method(func(v: float) -> void: (_light.material as ShaderMaterial).set_shader_parameter(name, v),
			_light_param(name), to, dur)


func _set_color(col: Color) -> void:
	(_light.material as ShaderMaterial).set_shader_parameter("color", col)
	(_ring.material as ShaderMaterial).set_shader_parameter("color", col.lightened(0.3))
	(_dim.material as ShaderMaterial).set_shader_parameter("tint", col)
	_embers.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.4), 0.8), Color(col, 0.0))
	_motes.color_ramp = _ramp(Color(col, 0.0), Color(col.lightened(0.5), 1.0), Color(1, 1, 1, 0.0))
	_sparks.color_ramp = _ramp(Color(1, 1, 1, 1), Color(col.lightened(0.3), 1), Color(col, 0))
	_stars.color_ramp = _ramp(Color(1, 1, 1, 1), Color(col.lightened(0.55), 1), Color(col, 0))
	_twinkle.color_ramp = _ramp(Color(1, 1, 1, 1), Color(col.lightened(0.6), 1), Color(col.lightened(0.3), 0))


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


func _flash_chest_set(v: float, col := Color.WHITE) -> void:
	for m in _flash_mats:
		m.set_shader_parameter("flash_color", col)
		m.set_shader_parameter("flash", v)


func _flash_chest(a: float, dur: float, col := Color.WHITE) -> void:
	create_tween().tween_method(_flash_chest_set.bind(col), a, 0.0, dur).set_ease(Tween.EASE_OUT)


func _shockwave(max_r: float, dur: float, width := 0.025, delay := 0.0) -> void:
	if delay > 0.0:
		await _wait(delay)
	_ring.visible = true
	var m := _ring.material as ShaderMaterial
	m.set_shader_parameter("width", width)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("radius", v), 0.02, max_r, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var col := m.get_shader_parameter("color") as Color
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("color", Color(col, v)), 1.0, 0.0, dur)


# --- Движения сундука ---------------------------------------------------------

func _set_scale(v: Vector2) -> void:
	_rig_scale = v


func _set_rot(v: float) -> void:
	_rig_rot = v


## Сжатие-растяжение с упругим возвратом (сундук держит объём: шире — значит ниже).
func _squash(from: Vector2, dur := 0.5) -> void:
	create_tween().tween_method(_set_scale, from, Vector2.ONE, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


## Подпрыгивает на height пикселей и приземляется.
func _jump(height: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _hop = -height * 4.0 * v * (1.0 - v), 0.0, 1.0, dur)
	return tw


## Качается из стороны в сторону и затихает.
func _wobble(amp: float) -> void:
	var tw := create_tween()
	var side := 1.0 if randf() < 0.5 else -1.0
	tw.tween_method(_set_rot, 0.0, amp * side, 0.05)
	tw.tween_method(_set_rot, amp * side, -amp * 0.6 * side, 0.09)
	tw.tween_method(_set_rot, -amp * 0.6 * side, amp * 0.3 * side, 0.08)
	tw.tween_method(_set_rot, amp * 0.3 * side, 0.0, 0.08)


## Крышка приподнимается (из щели бьёт свет) и захлопывается.
func _peek(height: float, slam := true) -> void:
	var up := _lid_home + Vector2(0, -height * TEX)
	var tilt := randf_range(0.02, 0.05) * (1.0 if randf() < 0.5 else -1.0) * minf(height / 20.0, 1.6)
	var a := clampf(height / 34.0, 0.25, 1.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_lid_piv, "position", up, 0.07).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_lid_piv, "rotation", tilt, 0.07)
	tw.tween_property(_mouth, "modulate:a", a, 0.06)
	tw.set_parallel(false)
	tw.tween_interval(0.05 + height * 0.002)
	tw.set_parallel()
	tw.tween_property(_lid_piv, "position", _lid_home, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_lid_piv, "rotation", 0.0, 0.09)
	tw.tween_property(_mouth, "modulate:a", 0.0, 0.12)
	if slam:
		tw.set_parallel(false)
		tw.tween_callback(func() -> void:
			_shake(0.12)
			_sfx("impact", -14.0, 1.9)
			# Крышка чуть вминается при ударе о корпус.
			_lid_piv.scale = Vector2(1.03, 0.94)
			create_tween().tween_property(_lid_piv, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK))


## Замок качается на петле.
func _swing_lock(amp: float, rest := 0.0) -> void:
	var tw := create_tween()
	var a := amp
	var d := 0.07
	for i in 5:
		tw.tween_property(_lock_piv, "rotation", rest + a, d).set_trans(Tween.TRANS_SINE)
		a *= -0.62
		d += 0.012
	tw.tween_property(_lock_piv, "rotation", rest, d).set_trans(Tween.TRANS_SINE)


## Замок срывает: летит дугой, кувыркается и гаснет.
func _throw_lock() -> void:
	var home := _lock_piv.position
	var side := 1.0 if randf() < 0.5 else -1.0
	var v := Vector2(side * 620, -1500) * TEX
	var g := 4600.0 * TEX
	var r0 := _lock_piv.rotation
	_lock.offset += Vector2(0, -50) * TEX  # крутится вокруг своей середины
	_lock.position += Vector2(0, 50) * TEX
	var tw := create_tween().set_parallel()
	tw.tween_method(func(t: float) -> void:
		_lock_piv.position = home + v * t + Vector2(0, g * t * t * 0.5)
		_lock_piv.rotation = r0 + side * 13.0 * t, 0.0, 0.85, 0.85)
	tw.tween_property(_lock_piv, "modulate:a", 0.0, 0.25).set_delay(0.6)


# --- Сценарий ---------------------------------------------------------------

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	var col: Color = TIER_COLOR[_from_tier]
	Sound.duck_music(true)
	# Затемнение.
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: (_dim.material as ShaderMaterial).set_shader_parameter("k", v), 0.0, 1.0, 0.3)
	tw.tween_property(_wallet, "modulate:a", 1.0, 0.3)
	await _wait(0.2)

	if _in_place:
		# Сундук уже стоит на сцене: вздрагивает и загорается, дальше всё решают касания игрока.
		await _wait(0.15)
		_sfx("impact", -7.0, 1.25)
		_shake(0.3, 60)
		_flash_chest(0.6, 0.25)
		_shockwave(0.45, 0.5, 0.014)
		_squash(Vector2(1.14, 0.86), 0.55)
		_jump(22.0, 0.22)
	else:
		# Падение сверху: вытягивается в полёте, бьётся о землю.
		_sfx("whoosh", -2.0)
		_rig_scale = Vector2(0.84, 1.2)
		_rig_rot = -0.14
		tw = create_tween().set_parallel()
		tw.tween_method(func(v: float) -> void: _fall = v, -_size.y * 0.85, 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_method(_set_rot, -0.14, 0.0, 0.3)
		await tw.finished
		_sfx("impact", 0.0)
		_shake(0.7, 140)
		_flash_screen(0.3, 0.3, col.lightened(0.6))
		_flash_chest(0.7, 0.25)
		_dust.restart()
		_dust.emitting = true
		_shockwave(0.7, 0.55, 0.018)
		_squash(Vector2(1.28, 0.7), 0.6)
	# Вторичное движение: крышка и замок подпрыгивают от удара чуть позже корпуса.
	_peek(22.0)
	_swing_lock(0.35)
	var tl := create_tween().set_parallel()
	_tween_light(tl, "glow", 0.3, 0.6)
	_tween_light(tl, "rays", 0.1, 0.8)
	tl.tween_property(_halo, "modulate:a", 0.28, 0.6)
	tl.tween_property(_pool, "modulate:a", 0.4, 0.6)
	tl.tween_property(_title, "modulate:a", 1.0, 0.4)
	await _wait(0.6)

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
	_shudder_time = 0.0
	_waiting_taps = false
	var col: Color = TIER_COLOR[_from_tier]
	var k := float(_taps) / TAPS
	# Удар: мгновенно вминается и белеет, на пару кадров всё замирает — так удар «весит».
	_sfx("tap%d" % _taps, -1.0)
	_shake(0.25 + 0.15 * _taps, 40 + 35 * _taps)
	_rig_scale = Vector2(1.14 + 0.06 * _taps, 0.86 - 0.07 * _taps)
	_flash_chest_set(1.0)
	_sparks.amount = 26 + 22 * _taps
	_sparks.initial_velocity_max = 520 + 180 * _taps
	_sparks.restart()
	_sparks.emitting = true
	_shockwave(0.28 + 0.14 * _taps, 0.4, 0.012)
	if _taps == 1:
		create_tween().tween_property(_hint, "modulate:a", 0.0, 0.2)
	await _wait(0.045 + 0.015 * _taps)
	# Отдача: подпрыгивает, крышку подбрасывает, из щели бьёт свет.
	_flash_chest(0.9, 0.22, col.lightened(0.7))
	_squash(Vector2(0.9 - 0.03 * _taps, 1.12 + 0.05 * _taps), 0.55)
	_jump(14.0 + 16.0 * _taps, 0.2 + 0.03 * _taps)
	_wobble(0.04 + 0.025 * _taps)
	_peek(16.0 + 13.0 * _taps)
	var tw := create_tween().set_parallel()
	_tween_light(tw, "column", 0.3 * _taps, 0.06)
	_tween_light(tw, "column", 0.0, 0.3).set_delay(0.1)
	_tween_light(tw, "rays", 0.1 + 0.25 * k, 0.2)
	_tween_light(tw, "glow", 0.3 + 0.3 * k, 0.2)
	tw.tween_property(_halo, "modulate:a", 0.28 + 0.3 * k, 0.2)
	tw.tween_property(_pool, "modulate:a", 0.4 + 0.3 * k, 0.2)
	tw.tween_property(self, "_zoom", 1.0 + 0.05 * _taps, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_method(func(v: float) -> void: (_dim.material as ShaderMaterial).set_shader_parameter("lift", v), (k - 1.0 / TAPS), k, 0.3)
	_spin_speed = 0.25 + 0.5 * k
	_motes.speed_scale = 1.0 + k
	match _taps:
		1:
			_swing_lock(0.5)
		2:
			# Замок надломлен: повис набок.
			_swing_lock(0.6, 0.42)
			create_tween().tween_property(_lock_piv, "position:y", _lock_piv.position.y + 10 * TEX, 0.12)
		3:
			_throw_lock()
	await _wait(0.3)
	# Повышение редкости — на втором ударе, чтобы оставалось ещё одно «вау».
	if _taps == 2 and _tier != _from_tier:
		await _upgrade()
	if _taps >= TAPS:
		_hint.visible = false
		_open()
	else:
		_waiting_taps = true


func _upgrade() -> void:
	await _wait(0.15)
	var col: Color = TIER_COLOR[_tier]
	_sfx("upgrade", 0.0)
	# Набирает свет, раздувается — и перекрашивается во вспышке.
	var tw := create_tween().set_parallel()
	tw.tween_method(_set_scale, Vector2.ONE, Vector2(1.14, 1.14), 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_flash_chest_set, 0.0, 1.0, 0.32)
	await tw.finished
	_from_tier = _tier
	for s in [_body, _lid, _lock, _back]:
		s.texture = _tex(s.get_meta("part"), _tier)
	_set_color(col)
	_title.text = tr(TIER_NAME[_tier])
	_title.add_theme_color_override("font_color", col.lightened(0.35))
	_big.add_theme_color_override("font_shadow_color", Color(col, 0.55))
	_halo.modulate = Color(col, _halo.modulate.a + 0.15)
	_pool.modulate = Color(col, _pool.modulate.a)
	_mouth.modulate = Color(col.lightened(0.55), _mouth.modulate.a)
	_seam.modulate = Color(col.lightened(0.5), _seam.modulate.a)
	_flash_screen(0.8, 0.45, col.lightened(0.5))
	_flash_chest(1.0, 0.4)
	_shake(0.5, 120)
	_shockwave(0.6, 0.5)
	_stars.amount = 26
	_stars.restart()
	_stars.emitting = true
	_squash(Vector2(1.3, 1.3), 0.6)
	_jump(26.0, 0.24)
	tw = create_tween().set_parallel()
	_badge.scale = Vector2(2.2, 2.2)
	_badge.add_theme_color_override("font_color", col.lightened(0.5))
	tw.tween_property(_badge, "modulate:a", 1.0, 0.12)
	tw.tween_property(_badge, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_title.scale = Vector2(1.4, 1.4)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await _wait(0.95)
	create_tween().tween_property(_badge, "modulate:a", 0.0, 0.3)


func _open() -> void:
	var col: Color = TIER_COLOR[_tier]
	# Разгон: встаёт на цыпочки, дрожит всё сильнее, крышка гремит, свет рвётся наружу.
	_sfx("riser", -1.0)
	_motes.speed_scale = 2.6
	var charge := 0.75
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void:
		_jit = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 8.0 * v * v
		_rig_scale = Vector2(1.0 - 0.07 * v, 1.0 + 0.11 * v)
		_lid_piv.position = _lid_home + Vector2(randf_range(-2, 2), -randf_range(2, 16) * v) * TEX
		_lid_piv.rotation = randf_range(-0.03, 0.03) * v
		_mouth.modulate.a = 0.35 + 0.65 * v * randf_range(0.7, 1.0)
		_flash_chest_set(0.5 * v * v), 0.0, 1.0, charge)
	_tween_light(tw, "glow", 1.0, charge)
	_tween_light(tw, "rays", 0.6, charge)
	tw.tween_property(self, "_spin_speed", 2.6, charge)
	tw.tween_property(self, "_zoom", 1.22, charge).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_title, "modulate:a", 0.0, 0.3)
	if Settings.sound_on:
		tw.tween_property(_hum, "volume_db", -6.0, charge)
	await tw.finished
	# Стоп-кадр: глубокий присед, тишина, свет гаснет — вдох перед взрывом.
	_jit = Vector2.ZERO
	_lid_piv.position = _lid_home
	_lid_piv.rotation = 0.0
	_mouth.modulate.a = 0.0
	_rig_scale = Vector2(1.3, 0.62)
	_flash_chest_set(1.0)
	_hum.stop()
	_motes.emitting = false
	_update_light(0.0, 0.0, 0.15)
	_halo.modulate.a = 0.1
	await _wait(0.13)

	# Взрыв.
	_sfx("open", 0.0)
	_flash_screen(1.0, 0.6)
	_flash_chest(1.0, 0.35)
	_shake(1.0, 260)
	_shockwave(1.15, 0.75, 0.03)
	_shockwave(0.8, 0.7, 0.014, 0.12)
	_sparks.amount = 90
	_sparks.initial_velocity_max = 1400
	_sparks.restart()
	_sparks.emitting = true
	_stars.amount = 46
	_stars.restart()
	_stars.emitting = true
	_spin_speed = 0.7
	_squash(Vector2(0.8, 1.34), 0.75)
	_jump(70.0, 0.34).tween_callback(func() -> void:
		_shake(0.3, 60)
		_dust.restart()
		_dust.emitting = true
		_sfx("impact", -9.0, 1.3))
	# Крышка откидывается: передняя сторона уходит в шов, изнанка встаёт за корпусом и пружинит.
	tw = create_tween().set_parallel()
	tw.tween_property(_lid_piv, "scale:y", 0.0, 0.06).set_ease(Tween.EASE_IN)
	tw.tween_property(_lid_piv, "position:y", _lid_home.y - 14 * TEX, 0.06)
	tw.tween_property(_back, "scale:y", 1.0, 0.5).set_delay(0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	tw.tween_property(_pile, "scale:y", 1.0, 0.45).set_delay(0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_mouth, "modulate:a", 0.75, 0.1)
	tw.tween_property(_mouth, "scale", Vector2(6.4, 2.4) * TEX, 0.3)
	tw.tween_property(_seam, "modulate:a", 0.0, 0.2)
	tw.tween_property(_halo, "modulate:a", 0.65, 0.25)
	tw.tween_property(_pool, "modulate:a", 0.95, 0.25)
	_tween_light(tw, "column", 1.0, 0.18)
	_tween_light(tw, "rays", 1.0, 0.25)
	_tween_light(tw, "glow", 0.7, 0.6)
	# Камера отлетает назад с перелётом.
	var tz := create_tween()
	tz.tween_property(self, "_zoom", 0.95, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tz.tween_property(self, "_zoom", 1.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_launch_shells()
	await _wait(0.28)

	# Награда: число влетает и набегает от нуля, на последней цифре — удар и фанфара.
	_set_count(0)
	_big.scale = Vector2(0.3, 0.3)
	tw = create_tween().set_parallel()
	tw.tween_property(_big, "modulate:a", 1.0, 0.1)
	tw.tween_property(_big, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var count_time := clampf(_amount * 0.035, 0.5, 1.0)
	tw.tween_method(_set_count, 0, _amount, count_time).set_delay(0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await _wait(0.12 + count_time + 0.05)
	_sfx("fanfare", -1.0)
	_shake(0.35, 80)
	_flash_screen(0.25, 0.35, col.lightened(0.6))
	_shockwave(0.5, 0.5, 0.012)
	_twinkle.emitting = true
	_big.scale = Vector2(1.45, 1.45)
	create_tween().tween_property(_big, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_title.position.y = _size.y * 0.1
	create_tween().tween_property(_title, "modulate:a", 1.0, 0.3)
	await _wait(0.55)
	# Число медленно дышит, сундук довольно покачивается.
	var br := create_tween().set_loops()
	br.tween_property(_big, "scale", Vector2(1.05, 1.05), 0.8).set_trans(Tween.TRANS_SINE)
	br.tween_property(_big, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	var bs := create_tween().set_loops()
	bs.tween_method(_set_scale, Vector2.ONE, Vector2(1.02, 0.98), 0.9).set_trans(Tween.TRANS_SINE)
	bs.tween_method(_set_scale, Vector2(1.02, 0.98), Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	await _wait(1.0)
	_spin_speed = 0.3
	var ts := create_tween().set_parallel()
	_tween_light(ts, "column", 0.4, 1.2)
	_tween_light(ts, "rays", 0.32, 1.2)
	_show_track()


## Дорожка дня: сегодняшний сундук «встаёт на место», под ней — что дальше.
func _show_track() -> void:
	var left := Ads.CHESTS_PER_DAY - _opened_today
	_hint.visible = true
	_hint.text = tr("Следующий: %s") % tr(TIER_NAME[_opened_today]) if left > 0 else tr("Все сундуки дня открыты. Новые завтра")
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", TIER_COLOR[_opened_today].lightened(0.4) if left > 0 else Color(1, 1, 1, 0.8))
	_hint.position.y = _size.y * 0.79
	_take.visible = true
	_take.scale = Vector2(0.8, 0.8)
	var ts := create_tween().set_parallel()
	ts.tween_property(_track, "modulate:a", 1.0, 0.3)
	ts.tween_property(_hint, "modulate:a", 0.85, 0.3).set_delay(0.35)
	ts.tween_property(_take, "modulate:a", 1.0, 0.25).set_delay(0.5)
	ts.tween_property(_take, "scale", Vector2.ONE, 0.4).set_delay(0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await _wait(0.3)
	var ic := _track_icons[_opened_today - 1]
	ic.modulate = Color.WHITE
	ic.scale = Vector2(1.9, 1.9)
	create_tween().tween_property(ic, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_sfx("tap%d" % _opened_today, -8.0, 1.2)
	var g := _sprite(GLOW, ic, true)
	g.position = ic.size / 2
	g.scale = Vector2(3.4, 3.0)
	g.modulate = Color(TIER_COLOR[_opened_today - 1], 0.9)
	g.show_behind_parent = true
	create_tween().tween_property(g, "modulate:a", 0.3, 0.6)


func _set_count(v: int) -> void:
	if v == _count_shown:
		return
	_count_shown = v
	var txt := "+%d" % v
	_big.text = txt
	var w := _big.get_theme_font("font").get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 132).x
	_big_shell.position = Vector2(_big.size.x / 2 + w / 2 + 62, _big.size.y / 2 - 4)
	if v > 0:
		_coin_i = (_coin_i + 1) % 3
		_sfx("coin%d" % (_coin_i + 1), -9.0, 0.9 + 0.6 * float(v) / maxf(_amount, 1))


## Ракушки вылетают фонтаном из сундука, зависают и по одной летят в счётчик.
func _launch_shells() -> void:
	var n := clampi(_amount, 8, 26)
	_coins_left = n
	var from := _mouth_pos() + Vector2(0, 10)
	var to := _wallet.position + Vector2(30, 30)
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
	_wallet_label.text = str(_shown_shells)
	_coin_i = (_coin_i + 1) % 3
	_sfx("coin%d" % (_coin_i + 1), -13.0, 1.3 + (n - _coins_left) * 0.012)
	_wallet.scale = Vector2(1.22, 1.22)
	create_tween().tween_property(_wallet, "scale", Vector2.ONE, 0.14)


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
