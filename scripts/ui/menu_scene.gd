class_name MenuScene
extends Control
## Сцена главного меню «Вахта»: небо и море главы, силуэт босса на горизонте, острова,
## маяк с живым лучом и дорожка света на воде. Картинки рисует tools/menu_art/make.js.

const U := 720.0 / 390.0  ## макет нарисован на экране шириной 390, игра — 720
const BG_SIZE := Vector2(720.0, 720.0 * 2603.0 / 1080.0)
const BG_HORIZON := BG_SIZE.y * 460.0 / 940.0  ## где на картинке фона линия горизонта
const LIGHTHOUSE := preload("res://art/menu/lighthouse.png")
const BEAM := preload("res://art/menu/beam.png")
const ISLANDS := preload("res://art/menu/islands.png")
const SILHOUETTE := preload("res://shaders/silhouette.gdshader")
## Цвет островов и силуэта босса по главам.
const ISLAND := [Color("0c1f40"), Color("2a1f55"), Color("0b2224"), Color("5f8fb5"), Color("150c36"),
		Color("3a1230"), Color("04181a"), Color("1a0806"), Color("0c1c08"), Color("0c1238")]
## Зарево у горизонта по главам: им подсвечен босс.
const GLOW := [Color("4dd9ff"), Color("ff7ab8"), Color("7dffd0"), Color("bfeaff"), Color("9a5cff"),
		Color("ffb05c"), Color("5cffc0"), Color("ff8a2e"), Color("c8f04a"), Color("a8b4ff")]

## Глаза босса на его рисунке: левый, правый (в долях картинки) и размер. У Кракена глаз один.
const EYES := [
	[Vector2(0.394, 0.522), Vector2(0.602, 0.522), 0.04], [Vector2(0.385, 0.518), Vector2(0.611, 0.518), 0.042],
	[Vector2(0.39, 0.19), Vector2(0.515, 0.19), 0.028], [Vector2(0.325, 0.32), Vector2(0.675, 0.32), 0.026],
	[Vector2(0.5, 0.44), Vector2(0.5, 0.44), 0.085], [Vector2(0.374, 0.436), Vector2(0.622, 0.436), 0.042],
	[Vector2(0.462, 0.155), Vector2(0.535, 0.155), 0.022], [Vector2(0.455, 0.11), Vector2(0.54, 0.11), 0.02],
	[Vector2(0.464, 0.239), Vector2(0.532, 0.239), 0.024], [Vector2(0.431, 0.387), Vector2(0.565, 0.387), 0.032]]

var horizon := 760.0
var k := U  ## масштаб деталей сцены: U на высоких экранах, меньше на коротких
var lamp := Vector2.ZERO  ## где горит лампа маяка, в координатах экрана

var _chapter := -1
var _bg: TextureRect
var _bg_old: TextureRect
var _boss_glow: TextureRect
var _boss_clip: Control
var _boss: TextureRect
var _islands: TextureRect
var _halo: TextureRect
var _core: TextureRect
var _beam_l: TextureRect
var _beam_r: TextureRect
var _tower: TextureRect
var _shimmer: Shimmer
var _boss_shown := true


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_old = _pic(null)
	_bg = _pic(null)
	_boss_glow = _pic(_radial(Color(1, 1, 1, 0.3)))
	_boss_clip = Control.new()
	_boss_clip.clip_contents = true
	_boss_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_clip)
	_boss = TextureRect.new()
	_boss.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SILHOUETTE
	_boss.material = mat
	_boss_clip.add_child(_boss)
	_islands = _pic(ISLANDS)
	_shimmer = Shimmer.new()
	add_child(_shimmer)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = _pic(_radial(Color(1.0, 0.85, 0.54, 0.42)))
	_halo.material = add
	_beam_l = _pic(BEAM)
	_beam_l.material = add
	_beam_r = _pic(BEAM)
	_beam_r.material = add
	_tower = _pic(LIGHTHOUSE)
	_core = _pic(_radial(Color(1, 1, 1, 0.95)))
	_core.material = add


func _pic(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## Круглое мягкое пятно света.
static func _radial(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([color, Color(color, color.a * 0.4), Color(color, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


## Расставить сцену: горизонт на высоте hz, детали в масштабе scale_k (1 — как на макете).
func layout(hz: float, scale_k: float) -> void:
	horizon = hz
	k = U * scale_k
	var f := maxf(1.0, hz / BG_HORIZON * 1.02)
	for bg: TextureRect in [_bg, _bg_old]:
		bg.size = BG_SIZE * f
		bg.position = Vector2(-(BG_SIZE.x * f - 720.0) / 2.0, hz - BG_HORIZON * f)
	_boss_glow.position = Vector2(-20 * k, hz - 150 * k)
	_boss_glow.size = Vector2(210, 190) * k
	_boss_clip.position = Vector2(0, hz - 140 * k)
	_boss_clip.size = Vector2(190, 140) * k
	_boss.position = Vector2(14, 14) * k
	_boss.size = Vector2(150, 150) * k
	_islands.size = Vector2(720, 50 * U)
	_islands.position = Vector2(0, hz - 46 * U)
	var base := Vector2(535, hz + 30 * k)
	_tower.size = Vector2(300, 330) * k
	_tower.position = base - Vector2(150, 318) * k
	lamp = _tower.position + Vector2(150, 63.6) * k
	_halo.size = Vector2(340, 340) * k
	_halo.position = lamp - _halo.size / 2.0
	_core.size = Vector2(76, 76) * k
	_core.position = lamp - _core.size / 2.0
	for beam: TextureRect in [_beam_l, _beam_r]:
		beam.size = Vector2(400, 140) * k
		beam.pivot_offset = Vector2(6, 70) * k
		beam.position = lamp - beam.pivot_offset
	_beam_l.scale = Vector2(0.95, 1.0)
	_beam_r.scale = Vector2(0.53, 1.0)
	_shimmer.position = Vector2(base.x, base.y + 4 * k)
	_shimmer.k = k


## Показать главу: её небо, острова и босса (если он ещё не побеждён).
func set_chapter(ch: int, boss_alive: bool) -> void:
	ch = clampi(ch, 0, ISLAND.size() - 1)
	_boss_shown = boss_alive
	_boss_clip.visible = boss_alive
	_boss_glow.visible = boss_alive
	if ch == _chapter:
		return
	var first := _chapter < 0
	_chapter = ch
	_bg_old.texture = _bg.texture
	_bg.texture = load("res://art/menu/bg_ch%d.jpg" % ch)
	if not first:
		# Небо новой главы проявляется поверх старого.
		_bg.modulate.a = 0.0
		create_tween().tween_property(_bg, "modulate:a", 1.0, 0.35)
	_islands.modulate = ISLAND[ch]
	_boss_glow.modulate = GLOW[ch]
	var boss: Dictionary = Boss.KINDS[Nights.CHAPTERS[ch].boss]
	_boss.texture = load(boss.texture)
	var mat := _boss.material as ShaderMaterial
	# В светлой ледяной главе силуэт темнее айсбергов, иначе он теряется в небе.
	var body: Color = Color("1d4468") if ch == 3 else ISLAND[ch].lerp(GLOW[ch], 0.12)
	mat.set_shader_parameter("body", body)
	mat.set_shader_parameter("eye_a", EYES[ch][0])
	mat.set_shader_parameter("eye_b", EYES[ch][1])
	mat.set_shader_parameter("eye_r", EYES[ch][2])


func _process(_delta: float) -> void:
	# Луч медленно ходит и дышит, как настоящий.
	var t := Time.get_ticks_msec() / 1000.0
	var sway := sin(t * 0.45) * 0.05
	_beam_l.rotation = deg_to_rad(168.0) + sway
	_beam_r.rotation = deg_to_rad(-12.0) + sway
	var breath := 0.9 + 0.1 * sin(t * 1.7)
	_beam_l.modulate = Color(1.0, 0.95, 0.77, 0.6 * breath)
	_beam_r.modulate = Color(1.0, 0.95, 0.77, 0.36 * breath)
	_halo.modulate.a = breath
	if _boss_shown:
		# Босс едва заметно покачивается в тумане.
		_boss.position.y = (14 + sin(t * 0.6) * 2.5) * k


## Дорожка света от лампы на воде: короткие штрихи, которые мерцают.
class Shimmer extends Control:
	var k := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for i in 16:
			var w := (10.0 + i * 2.2 + 7.0 * sin(t * 1.3 + i * 1.7)) * k
			var y := (i * 4.4) * k
			var x := sin(t * 0.9 + i * 0.8) * 3.0 * k
			var a := (0.75 - i * 0.042) * (0.75 + 0.25 * sin(t * 2.1 + i))
			draw_rect(Rect2(x - w / 2.0, y, w, 1.8 * k), Color(1.0, 0.91, 0.63, a))
