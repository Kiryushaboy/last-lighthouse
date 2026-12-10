extends Control
## Заставка при запуске: чёрный экран, неоновый маяк и название-вывеска. Меню грузится в фоне с первого
## кадра; когда оно готово, заставка гаснет поверх него. Три варианта подачи (на выбор):
## 1 «Вывеска» — маяк прорисовывается снизу вверх, название мигает и загорается, как неоновая трубка;
## 2 «Луч» — луч маяка проходит над головой и зажигает буквы там, где прошёл;
## 3 «Глаза» — в темноте открываются глаза тварей, вспышка маяка их разгоняет.
## Название рисует tools/menu_art/make_splash.js.

const NEXT_SCENE := "res://scenes/menu.tscn"
const BEAM := preload("res://art/menu/beam.png")
const SIGN := preload("res://shaders/splash_sign.gdshader")
const MIN_SHOW := 1.7  ## раньше не уходим, даже если меню уже загрузилось
const FADE_OUT := 0.35
const WARM := Color(1.0, 0.95, 0.77)

var variant := 1
var _stage: Control  ## всё, что на экране: при переходе остаётся поверх меню и гаснет
var _tower: TextureRect
var _tower_mat: ShaderMaterial
var _title: TextureRect
var _sign: ShaderMaterial
var _core: TextureRect
var _halo: TextureRect
var _beams: Array[TextureRect] = []
var _flash: TextureRect
var _horizon: TextureRect
var _eyes: Eyes
var _lamp := Vector2.ZERO
var _k := 2.0  ## масштаб маяка
var _add := CanvasItemMaterial.new()
var _t := 0.0
var _leaving := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	# Меню грузим сразу, в фоне и в несколько потоков: заставка идёт, пока оно готовится.
	ResourceLoader.load_threaded_request(NEXT_SCENE, "", true)
	if OS.get_environment("SPLASH") != "":
		variant = int(OS.get_environment("SPLASH"))
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(back)
	var full := get_viewport_rect().size
	# Едва заметное синее зарево, чтобы чёрный не был плоским.
	var haze := _pic(MenuScene._radial(Color(0.1, 0.2, 0.5, 0.2)), Vector2(1500, 1500), full / 2.0, null)
	haze.modulate.a = 0.8
	# Где стоит маяк (линия воды) и где название: в варианте «Луч» название над маяком.
	var water := full.y * (0.70 if variant == 2 else 0.43)
	var title_y := full.y * (0.33 if variant == 2 else 0.43) + (0.0 if variant == 2 else 215.0)
	_k = 1.75 if variant == 2 else 2.2
	var ch := mini(Nights.progress_chapter(), Nights.CHAPTERS.size() - 1)
	if variant == 3:
		_eyes = Eyes.new()
		_eyes.centre = Vector2(360.0, water - 60.0)
		_eyes.area = full
		_stage.add_child(_eyes)
	# Маяк: на картинке 290x176, вода на высоте 164, лампа в точке (134, 53).
	_lamp = Vector2(360.0, water - 111.0 * _k)
	_horizon = _pic(_line_tex(), Vector2(700, 3), Vector2(360.0, water + 2.0), _add)
	_tower = _pic(load(AbyssScene.DIR + "lighthouse_ch%d.png" % ch), Vector2(290, 176) * _k, Vector2.ZERO, null)
	_tower.position = Vector2(360.0 - 134.0 * _k, water - 164.0 * _k)
	_tower_mat = ShaderMaterial.new()
	_tower_mat.shader = SIGN
	_tower.material = _tower_mat
	_halo = _pic(MenuScene._radial(Color(1.0, 0.85, 0.54, 0.42)), Vector2(150, 150) * _k, _lamp, _add)
	for i in (1 if variant == 2 else 2):
		var b := _pic(BEAM, Vector2(300, 90) * _k * (3.2 if variant == 2 else 1.25), Vector2.ZERO, _add)
		b.pivot_offset = Vector2(b.size.x * 4.0 / 300.0, b.size.y / 2.0)
		b.position = _lamp - b.pivot_offset
		_beams.append(b)
	_core = _pic(MenuScene._radial(Color(1, 1, 1, 0.9)), Vector2(34, 34) * _k, _lamp, _add)
	var ru := Lang.is_ru()
	var tex: Texture2D = load("res://art/splash/neon_title%s%s.png" % ["_b" if variant == 3 else "", "" if ru else "_en"])
	_title = _pic(tex, Vector2(680.0, 680.0 * tex.get_height() / tex.get_width()), Vector2(360.0, title_y), null)
	_sign = ShaderMaterial.new()
	_sign.shader = SIGN
	_sign.set_shader_parameter("splits", Vector2(0.33, 0.75) if ru else Vector2(0.41, 0.74))
	_sign.set_shader_parameter("lamp", _lamp)
	_title.material = _sign
	_flash = _pic(MenuScene._radial(Color(1.0, 0.92, 0.7, 0.85)), Vector2(400, 400), _lamp, _add)
	_show(0.0)


func _pic(tex: Texture2D, box: Vector2, centre: Vector2, mat: Material) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.material = mat
	tr.size = box
	tr.pivot_offset = box / 2.0
	tr.position = centre - box / 2.0
	_stage.add_child(tr)
	return tr


## Светящаяся линия воды под островом: к краям сходит на нет.
func _line_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
	var c := Color(0.35, 0.85, 1.0)
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.5), Color(0.8, 0.97, 1.0, 0.95), Color(c, 0.5), Color(c, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 4
	return tex


func _process(delta: float) -> void:
	# Первый кадр после загрузки бывает длинным: не даём ему съесть начало заставки.
	_t += minf(delta, 0.05)
	_show(_t)
	if not _leaving and _t >= MIN_SHOW \
			and ResourceLoader.load_threaded_get_status(NEXT_SCENE) == ResourceLoader.THREAD_LOAD_LOADED:
		_leaving = true
		_go()


func _show(t: float) -> void:
	var clock := Time.get_ticks_msec() / 1000.0
	var breath := 0.9 + 0.1 * sin(clock * 1.7)
	_halo.modulate.a = breath
	match variant:
		2: _show_beam(t, breath)
		3: _show_eyes(t, breath)
		_: _show_sign(t, breath, clock)


## 1 «Вывеска»: маяк прорисовывается снизу вверх, зажигается лампа, название мигает и загорается.
func _show_sign(t: float, breath: float, clock: float) -> void:
	var rise := smoothstep(0.0, 0.6, t)
	_tower_mat.set_shader_parameter("rise", rise)
	_horizon.modulate.a = smoothstep(0.0, 0.25, t)
	_horizon.scale.x = ease(clampf(t / 0.45, 0.0, 1.0), 0.3)
	_lamp_on(t, 0.55)
	var glow := smoothstep(0.7, 1.0, t)
	for i in 2:
		var b := _beams[i]
		b.scale = Vector2((1.0 if i == 0 else -1.0) * lerpf(0.3, 1.0, ease(glow, 0.4)), 1.0)
		b.rotation = (-0.1 if i == 0 else 0.1) + sin(clock * 0.5 + i) * 0.03
		b.modulate = Color(WARM, 0.55 * glow * breath)
	# Верхняя строка мигает, как трубка при включении, потом горит ровно; за ней главная и подпись.
	var a := 0.0
	for step: Array in [[0.62, 0.7], [0.68, 0.0], [0.74, 0.9], [0.79, 0.15], [0.85, 1.0]]:
		if t >= step[0]:
			a = step[1]
	var b_on := 0.0
	for step: Array in [[0.95, 1.0], [1.0, 0.25], [1.06, 1.0]]:
		if t >= step[0]:
			b_on = step[1]
	b_on *= 1.0 + 0.35 * _pulse(t, 1.1, 0.25)
	_sign.set_shader_parameter("lines", Vector3(a, b_on, smoothstep(1.2, 1.5, t)))
	_flash.visible = false


## 2 «Луч»: луч идёт слева через верх направо и зажигает название там, где прошёл.
func _show_beam(t: float, breath: float) -> void:
	_tower_mat.set_shader_parameter("rise", 1.0)
	_tower.modulate = Color(1, 1, 1, smoothstep(0.0, 0.35, t))
	_horizon.modulate.a = smoothstep(0.0, 0.35, t)
	_lamp_on(t, 0.15)
	var p := smoothstep(0.25, 1.4, t)
	var ang := lerpf(-PI + 0.05, -0.32, p)
	var b := _beams[0]
	b.rotation = ang + sin(Time.get_ticks_msec() / 1000.0 * 0.5) * 0.03 * p
	b.scale = Vector2(1.0, 1.0)
	b.modulate = Color(WARM, smoothstep(0.2, 0.4, t) * (0.5 + 0.25 * sin(p * PI)) * breath)
	_sign.set_shader_parameter("by_beam", true)
	_sign.set_shader_parameter("beam", ang + 0.06)
	_flash.visible = false


## 3 «Глаза»: в темноте открываются глаза, вспышка маяка их разгоняет и зажигает название.
func _show_eyes(t: float, breath: float) -> void:
	const FLASH := 1.0
	_eyes.t = t
	_eyes.scare = clampf((t - FLASH + 0.05) / 0.3, 0.0, 1.0)
	_eyes.queue_redraw()
	var lit := smoothstep(FLASH - 0.05, FLASH + 0.1, t)
	_tower_mat.set_shader_parameter("rise", 1.0)
	_tower.modulate = Color(1, 1, 1, lit)
	_horizon.modulate.a = lit
	_lamp_on(t, FLASH - 0.12)
	# Вспышка расходится от лампы на весь экран.
	var f := clampf((t - FLASH + 0.08) / 0.55, 0.0, 1.0)
	_flash.visible = f > 0.0 and f < 1.0
	_flash.scale = Vector2.ONE * lerpf(0.2, 9.0, ease(f, 0.35))
	_flash.modulate.a = 1.0 - ease(f, 1.6)
	for i in 2:
		var b := _beams[i]
		b.scale = Vector2((1.0 if i == 0 else -1.0) * lerpf(0.2, 1.0, ease(lit, 0.4)), 1.0)
		b.rotation = -0.1 if i == 0 else 0.1
		b.modulate = Color(WARM, 0.55 * lit * breath)
	var settle := ease(clampf((t - FLASH) / 0.5, 0.0, 1.0), 0.3)
	_title.scale = Vector2.ONE * lerpf(1.08, 1.0, settle)
	_sign.set_shader_parameter("lines", Vector3(lit, lit * (1.0 + 0.4 * (1.0 - settle)), smoothstep(FLASH + 0.2, FLASH + 0.5, t)))


## Лампа разгорается из точки в момент at.
func _lamp_on(t: float, at: float) -> void:
	var spark := ease(clampf((t - at) / 0.25, 0.0, 1.0), 0.4)
	_core.scale = Vector2.ONE * spark * (1.0 + 0.6 * _pulse(t, at + 0.25, 0.2))
	_halo.scale = Vector2.ONE * spark


## Короткий всплеск вокруг момента at: от 0 к 1 и обратно за время len.
func _pulse(t: float, at: float, len: float) -> float:
	return maxf(0.0, 1.0 - absf(t - at) / len)


## Меню встаёт под заставку, а она гаснет поверх него.
func _go() -> void:
	set_process(false)
	var tree := get_tree()
	var layer := CanvasLayer.new()
	layer.layer = 90
	tree.root.add_child(layer)
	_stage.reparent(layer)
	var tw := layer.create_tween()
	tw.tween_property(_stage, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(layer.queue_free)
	tree.change_scene_to_packed(ResourceLoader.load_threaded_get(NEXT_SCENE) as PackedScene)


## Глаза тварей в темноте: пары светящихся глаз с узким зрачком, открываются по очереди и моргают.
class Eyes extends Control:
	## x, y (доли экрана), размер глаза, когда открылись, номер цвета.
	const PAIRS := [[0.2, 0.12, 26, 0.05, 1], [0.78, 0.2, 18, 0.2, 4], [0.12, 0.42, 16, 0.42, 2], [0.86, 0.5, 30, 0.12, 0],
			[0.26, 0.68, 34, 0.3, 4], [0.72, 0.76, 22, 0.5, 3], [0.5, 0.9, 44, 0.38, 1], [0.1, 0.86, 16, 0.6, 7],
			[0.9, 0.9, 18, 0.68, 6], [0.56, 0.08, 14, 0.55, 3], [0.9, 0.34, 13, 0.72, 5]]
	var t := 0.0
	var scare := 0.0  ## 0..1: вспышка — глаза жмурятся и отступают от света
	var centre := Vector2.ZERO
	var area := Vector2(720, 1560)
	var _glow := MenuScene._radial(Color(1, 1, 1, 0.5))

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in PAIRS.size():
			var e: Array = PAIRS[i]
			var open := clampf((t - e[3]) / 0.14, 0.0, 1.0)
			# Моргнуть разок через полсекунды после открытия.
			open *= 1.0 - AbyssSceneBlink.dip(t, e[3] + 0.45 + 0.07 * (i % 3))
			open *= 1.0 - scare
			if open <= 0.02:
				continue
			var r: float = e[2]
			var pos := Vector2(e[0], e[1]) * area
			pos += (pos - centre).normalized() * 70.0 * ease(scare, 0.5)
			var col: Color = AbyssScene.BOSS_COLOR[e[4]]
			for side in [-1.0, 1.0]:
				var c := pos + Vector2(side * r * 1.35, 0)
				draw_texture_rect(_glow, Rect2(c - Vector2(r, r) * 3.2, Vector2(r, r) * 6.4), false, Color(col, 0.55 * open))
				draw_set_transform(c, side * -0.12, Vector2(1.0, 0.62 * open))
				draw_circle(Vector2.ZERO, r, col)
				draw_circle(Vector2.ZERO, r * 0.78, col.lerp(Color.WHITE, 0.55))
				draw_set_transform(c, side * -0.12, Vector2(0.2, 0.55 * open))
				draw_circle(Vector2.ZERO, r, Color(0.02, 0.0, 0.04))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Провал яркости при моргании.
class AbyssSceneBlink:
	static func dip(t: float, at: float) -> float:
		return maxf(0.0, 1.0 - absf(t - at) / 0.08)
