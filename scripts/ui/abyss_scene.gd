class_name AbyssScene
extends Control
## Сцена главного экрана «Бездна под маяком»: небо и вода главы в разрезе, маяк на скале с живым лучом,
## герой у маяка, свет, который уходит в глубину до текущей ночи, твари по сторонам (в свете они
## проступают в цвете, ниже видны только силуэты) и босс главы на дне.
## Картинки рисует tools/menu_art/make_abyss.js и кладёт в art/menu/abyss.

const U := 720.0 / 390.0  ## макет нарисован на экране шириной 390, игра — 720
const DIR := "res://art/menu/abyss/"
const BG_SIZE := Vector2(720.0, 720.0 * 2020.0 / 780.0)
const BG_SURFACE := BG_SIZE.y * 320.0 / 1010.0  ## где на картинке фона поверхность воды
const AXIS := 236.0 * U  ## ось маяка и столба света
const BEAM := preload("res://art/menu/beam.png")
const SILHOUETTE := preload("res://shaders/silhouette.gdshader")
## Цвет кромки босса и его глаз по главам.
const BOSS_COLOR := [Color("ff5a3a"), Color("ff3b6b"), Color("3fe0a0"), Color("7fd0ff"), Color("b06cff"),
		Color("ff7ad9"), Color("5cffc0"), Color("ff6a2a"), Color("c8f04a"), Color("a8b4ff")]
## Насколько ниже обычного стоит босс главы (в единицах макета): у кого голова наверху рисунка.
const BOSS_DROP := [10, 0, 40, 22, 0, 0, 10, 22, 10, 10]
## Места тварей: x, глубина под поверхностью, размер (в единицах макета). Слева и справа от столба света.
const SLOTS := [[96, 60, 46], [318, 128, 50], [70, 166, 52], [316, 236, 54]]

var surface := 484.0  ## высота поверхности воды на экране
var k := U  ## масштаб маяка, буя и героя
var kd := 1.0  ## насколько сжата глубина на коротких экранах
var lamp := Vector2.ZERO
var light := 0.0  ## до какой глубины (в пикселях от поверхности) дошёл свет
static var style := "A"  ## живая вода: "A" водопад света, "B" ещё и стайки рыбок, "" старый фон со скалами
var snap := false  ## менять главу сразу, без проявления фона (когда страницы листаются)

var _chapter := -1
var _bg: TextureRect
var _bg_old: TextureRect
var _boss_glow: TextureRect
var _boss: TextureRect
var _creatures: Control
var _cone: Cone
var _tower: TextureRect
var _halo: TextureRect
var _core: TextureRect
var _beam: TextureRect
var _hero_box: Control
var _hero: Control
var _hero_id := ""
var _dim: TextureRect
var _dim_tail: ColorRect
var _boss_shown := true
var _boss_y := 0.0
var _light_tween: Tween
var _bg_tween: Tween
var _ledge: Node2D
var _crit: Array = []
var _sea: SeaLife  ## [картинка в свете, картинка в темноте, узел, глубина центра]


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bg_old = _pic(null)
	_bg = _pic(null)
	if style != "":
		_sea = SeaLife.new()
		_sea.fish = style == "B"
		add_child(_sea)
	_boss_glow = _pic(null)
	_boss = _pic(null)
	_boss.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var mat := ShaderMaterial.new()
	mat.shader = SILHOUETTE
	mat.set_shader_parameter("body", Color(0, 0, 0, 1))
	_boss.material = mat
	_cone = Cone.new()
	_cone.material = add
	add_child(_cone)
	_creatures = Control.new()
	_creatures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_creatures)
	_ledge = Node2D.new()
	var rock := Polygon2D.new()
	var pts := PackedVector2Array()
	for p: Array in [[-4, 14], [20, 8], [50, 6], [84, 9], [104, 14], [110, 20], [100, 27], [70, 31], [40, 36], [14, 46], [-4, 58]]:
		pts.append(Vector2(p[0], p[1]) * U)
	rock.polygon = pts
	rock.color = Color(0.016, 0.03, 0.07)
	_ledge.add_child(rock)
	var rim := Line2D.new()
	rim.points = pts
	rim.width = 2.0
	rim.antialiased = true
	_ledge.add_child(rim)
	add_child(_ledge)
	_dim = _pic(_fade())
	_dim_tail = ColorRect.new()
	_dim_tail.color = Color(0.004, 0.008, 0.03, 0.9)
	_dim_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim_tail)
	_halo = _pic(MenuScene._radial(Color(1.0, 0.85, 0.54, 0.42)))
	_halo.material = add
	_beam = _pic(BEAM)
	_beam.material = add
	_tower = _pic(null)
	_core = _pic(MenuScene._radial(Color(1, 1, 1, 0.9)))
	_core.material = add
	_hero_box = Control.new()
	_hero_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero_box)


func _pic(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## Затемнение дна: на нём лежат кнопка и нижняя панель.
static func _fade() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.004, 0.008, 0.03, 0.0), Color(0.004, 0.008, 0.03, 0.82), Color(0.004, 0.008, 0.03, 0.9)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 8
	tex.height = 128
	return tex


## Глубина отметки ночи i (0..5) в пикселях от поверхности.
func depth_of(i: int) -> float:
	return DepthPath.DEPTHS[clampi(i, 0, 5)] * U * kd


## Расставить сцену: поверхность воды на высоте y, детали в масштабе scale_k, глубина сжата в depth_k раз.
func layout(y: float, scale_k: float, depth_k: float) -> void:
	surface = y
	k = U * scale_k
	kd = depth_k
	var full := get_viewport_rect().size if is_inside_tree() else Vector2(720, 1560)
	var f := maxf(1.0, y / BG_SURFACE)
	for bg: TextureRect in [_bg, _bg_old]:
		bg.size = BG_SIZE * f
		bg.position = Vector2(-(BG_SIZE.x * f - 720.0) / 2.0, y - BG_SURFACE * f)
	# Маяк: на картинке 290x176, вода на высоте 164, лампа в точке (134, 53), ось башни x=136.
	_tower.size = Vector2(290, 176) * k
	_tower.position = Vector2(AXIS - 136.0 * k, y - 164.0 * k)
	lamp = _tower.position + Vector2(136, 53) * k
	_halo.size = Vector2(150, 150) * k
	_halo.position = lamp - _halo.size / 2.0
	_core.size = Vector2(34, 34) * k
	_core.position = lamp - _core.size / 2.0
	_beam.size = Vector2(300, 90) * k
	_beam.pivot_offset = Vector2(4, 45) * k
	_beam.position = lamp - _beam.pivot_offset
	_hero_box.position = Vector2(AXIS - 76.0 * k, y - 86.0 * k)
	_hero_box.size = Vector2(74.0 * 636.0 / 948.0, 74.0) * k
	if _hero:
		_hero.size = _hero_box.size
	_cone.position = Vector2(AXIS, y)
	_dim.position = Vector2(0, full.y - 230.0 * U)
	_dim.size = Vector2(720, 230.0 * U)
	# Ниже экрана дно остаётся тёмным: его видно, когда главы листаются.
	_dim_tail.position = Vector2(0, full.y)
	_dim_tail.size = Vector2(720, 300)
	if _sea:
		_sea.position = Vector2(0, y)
		_sea.size = Vector2(720, full.y + 400.0 - y)
		_sea.axis = AXIS
		_creatures.hide()
		_ledge.hide()
	_place_boss()
	_place_creatures()


## Уступ скалы, на котором лежит сундук: y — где у сундука дно.
func set_ledge(y: float) -> void:
	_ledge.position = Vector2(0, y - 16.0 * U)
	if _sea:
		_sea.chest = Vector2(87.0 * U, y - surface - 40.0 * U)


## Герой у маяка: тот, кого игрок выбрал.
func set_hero(id: String) -> void:
	if style != "":
		return  # в живой воде героя у маяка нет: экран чище
	if id == _hero_id:
		return
	_hero_id = id
	if _hero:
		_hero.queue_free()
		_hero = null
	var portrait := String(Heroes.get_hero(id).get("portrait", ""))
	if portrait == "" or not HeroPortrait.has(portrait):
		return
	var p := HeroPortrait.new()
	p.hero = portrait
	p.size = _hero_box.size
	_hero_box.add_child(p)
	_hero = p


## Показать главу: её небо, воду, тварей и босса (если он ещё не побеждён).
func set_chapter(ch: int, boss_alive: bool) -> void:
	ch = clampi(ch, 0, BOSS_COLOR.size() - 1)
	_boss_shown = boss_alive
	_boss.visible = boss_alive
	_boss_glow.visible = boss_alive
	if ch == _chapter:
		return
	var first := _chapter < 0
	_chapter = ch
	_bg_old.texture = _bg.texture
	_bg.texture = load(DIR + ("sea_ch%d.jpg" if _sea else "bg_ch%d.jpg") % ch)
	if _sea:
		var th: Dictionary = Nights.CHAPTERS[ch].theme
		var foam: Color = th.foam
		_sea.set_colors(foam.lerp(Color.WHITE, 0.35), [foam, (th.rim as Color).lerp(Color.WHITE, 0.3), Color("ffd56b")] as Array[Color])
	if _bg_tween:
		_bg_tween.kill()
	_bg.modulate.a = 1.0
	if not first and not snap:
		_bg.modulate.a = 0.0
		_bg_tween = create_tween()
		_bg_tween.tween_property(_bg, "modulate:a", 1.0, 0.35)
	_tower.texture = load(DIR + "lighthouse_ch%d.png" % ch)
	_boss_glow.texture = load(DIR + "boss_ch%d.png" % ch)
	(_ledge.get_child(1) as Line2D).default_color = (BOSS_COLOR[ch] as Color).lerp(Color(0.3, 0.75, 1.0), 0.6)
	var boss: Dictionary = Boss.KINDS[Nights.CHAPTERS[ch].boss]
	_boss.texture = load(boss.texture)
	var mat := _boss.material as ShaderMaterial
	mat.set_shader_parameter("eye", (BOSS_COLOR[ch] as Color).lerp(Color.WHITE, 0.15))
	mat.set_shader_parameter("eye_a", MenuScene.EYES[ch][0])
	mat.set_shader_parameter("eye_b", MenuScene.EYES[ch][1])
	mat.set_shader_parameter("eye_r", MenuScene.EYES[ch][2])
	_place_boss()
	# Твари главы: те, кто приходит в ночь босса, без повторов.
	for c: Array in _crit:
		(c[2] as Node).queue_free()
	_crit.clear()
	var night: Dictionary = Nights.get_night(ch * Nights.NIGHTS_PER_CHAPTER + Nights.NIGHTS_PER_CHAPTER - 1)
	var seen := {}
	for e: Array in night.enemies:
		var id := String(e[0])
		if seen.has(id) or _crit.size() >= SLOTS.size() or not ResourceLoader.exists(DIR + id + ".png"):
			continue
		seen[id] = true
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_creatures.add_child(t)
		_crit.append([load(DIR + id + ".png"), load(DIR + id + "_dark.png"), t, 0.0])
	_place_creatures()
	_light_creatures()


func _place_boss() -> void:
	if _chapter < 0:
		return
	var side := 300.0 * U
	_boss_y = surface + depth_of(5) - (146.0 - BOSS_DROP[_chapter]) * U
	_boss.size = Vector2(side, side)
	_boss.position = Vector2(-14.0 * U, _boss_y)
	_boss_glow.size = Vector2(340, 340) * U
	_boss_glow.position = _boss.position - Vector2(20, 20) * U


func _place_creatures() -> void:
	for i in _crit.size():
		var slot: Array = SLOTS[i]
		var side: float = (slot[2] + 20.0) * U  # на картинке вокруг твари поле под свечение
		var t: TextureRect = _crit[i][2]
		t.size = Vector2(side, side)
		t.position = Vector2(slot[0] * U - 10.0 * U, surface + slot[1] * U * kd - 10.0 * U)
		t.pivot_offset = t.size / 2.0
		_crit[i][3] = slot[1] * U * kd + slot[2] * U / 2.0


func _light_creatures() -> void:
	for c: Array in _crit:
		var lit: bool = c[3] < light + 10.0 * U
		# Твари — только тёмные силуэты с кромкой: в свете маяка они видны ясно, ниже едва угадываются.
		(c[2] as TextureRect).texture = c[1]
		(c[2] as TextureRect).modulate.a = 1.0 if lit else 0.4


## Спрятать тварей справа, которые попали бы под подпись у выбранной ночи.
func keep_clear(depth: float) -> void:
	for i in _crit.size():
		var slot: Array = SLOTS[i]
		var mid: float = _crit[i][3]
		(_crit[i][2] as TextureRect).visible = not (slot[0] > 236 and absf(mid - depth) < 44.0 * U * kd + 16.0)


## Свет дошёл до глубины depth (в пикселях от поверхности). Плавно, если сцена уже показана.
func set_light(depth: float, animate := true) -> void:
	if _light_tween:
		_light_tween.kill()
	if animate and is_inside_tree() and absf(depth - light) > 1.0:
		_light_tween = create_tween()
		_light_tween.tween_method(_apply_light, light, depth, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_apply_light(depth)


func _apply_light(depth: float) -> void:
	light = depth
	_cone.depth = depth
	if _sea:
		_sea.light = depth
	_cone.queue_redraw()
	_light_creatures()


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var breath := 0.9 + 0.1 * sin(t * 1.7)
	_beam.rotation = deg_to_rad(-13.0) + sin(t * 0.45) * 0.05
	_beam.modulate = Color(1.0, 0.95, 0.77, 0.62 * breath)
	_halo.modulate.a = breath
	_cone.modulate.a = 0.88 + 0.12 * sin(t * 1.3)
	if _boss_shown:
		var dy := sin(t * 0.6) * 4.0
		_boss.position.y = _boss_y + dy
		_boss_glow.position.y = _boss_y - 20.0 * U + dy
	for i in _crit.size():
		var node: TextureRect = _crit[i][2]
		var slot: Array = SLOTS[i]
		node.position.y = surface + slot[1] * U * kd - 10.0 * U + sin(t * 0.9 + i * 1.9) * 5.0
		node.rotation = sin(t * 0.7 + i * 2.3) * 0.05


## Столб света от маяка вниз: два конуса, широкий мягкий и узкий яркий.
class Cone extends Control:
	var depth := 0.0
	var _spot := MenuScene._radial(Color(1.0, 0.84, 0.42, 0.3))

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if depth < 4.0:
			return
		var u := AbyssScene.U
		var top := Color(1.0, 0.95, 0.77, 0.34)
		var mid := Color(1.0, 0.86, 0.45, 0.13)
		var end := Color(1.0, 0.84, 0.42, 0.0)
		var w0 := 9.0 * u
		var w1 := (44.0 * u + depth * 0.24)
		var h := depth + 50.0 * u
		_cone(w0, w1, h, top, mid, end)
		_cone(3.0 * u, 14.0 * u + depth * 0.08, depth + 20.0 * u, Color(1.0, 0.98, 0.9, 0.4), Color(1.0, 0.9, 0.6, 0.14), end)
		# Пятно света там, куда он дошёл.
		var r := 120.0 * u
		draw_texture_rect(_spot, Rect2(Vector2(-r, depth - r * 0.8), Vector2(r * 2.0, r * 1.6)), false)

	func _cone(w0: float, w1: float, h: float, top: Color, mid: Color, end: Color) -> void:
		var wm := lerpf(w0, w1, 0.7)
		var soft := Color(top, 0.0)
		# Мягкие края: по бокам каждой полосы цвет уходит в ноль.
		for side in [-1.0, 1.0]:
			draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(side * w0, 0), Vector2(side * wm, h * 0.7), Vector2(0, h * 0.7)]),
				PackedColorArray([top, soft, Color(mid, 0.0), mid]))
			draw_polygon(PackedVector2Array([Vector2(0, h * 0.7), Vector2(side * wm, h * 0.7), Vector2(side * w1, h), Vector2(0, h)]),
				PackedColorArray([mid, Color(mid, 0.0), end, end]))
