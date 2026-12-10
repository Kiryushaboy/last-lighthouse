extends Control
## Заставка при запуске. Это та же сцена, что в главном меню («Бездна под маяком»), только в темноте:
## зажигается лампа, луч маяка проходит по кругу, на вспышке загорается название, и поверх проявляется
## меню. Сцена стоит на тех же местах, поэтому переход без скачка, а её картинки уже загружены для меню.
## Название рисует tools/menu_art/make_splash.js.

const NEXT_SCENE := "res://scenes/menu.tscn"
const TITLE_RU := preload("res://art/splash/neon_title.png")
const TITLE_EN := preload("res://art/splash/neon_title_en.png")
const BEAM := preload("res://art/menu/beam.png")
const U := AbyssScene.U
const DIM := Color(0.34, 0.37, 0.5)  ## сцена до вспышки: ночь, видны только очертания
const SPARK := 0.3  ## лампа разгорается
const SWEEP_FROM := 0.3  ## луч пошёл по кругу
const SWEEP := 1.0
const FLASH := SWEEP_FROM + SWEEP / 2.0  ## луч смотрит на зрителя
const MIN_SHOW := 1.6  ## раньше не уходим, даже если меню уже загрузилось
const FADE_OUT := 0.35
const TILT := deg_to_rad(-13.0)  ## наклон луча, как в меню

var _stage: Control  ## всё, что на экране: при переходе остаётся поверх меню и гаснет
var _scene: AbyssScene
var _core: TextureRect
var _halo: TextureRect
var _beam: TextureRect
var _flash: ColorRect
var _title: TextureRect
var _shade: TextureRect
var _t := 0.0
var _leaving := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	# Меню грузим сразу, в фоне и в несколько потоков: заставка идёт, пока оно готовится.
	ResourceLoader.load_threaded_request(NEXT_SCENE, "", true)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var ch := mini(Nights.progress_chapter(), Nights.CHAPTERS.size() - 1)
	var boss_night := ch * Nights.NIGHTS_PER_CHAPTER + Nights.NIGHTS_PER_CHAPTER - 1
	_scene = AbyssScene.new()
	_stage.add_child(_scene)
	_scene.layout_like_menu(get_viewport())
	_scene.set_chapter(ch, SaveData.stars_of(boss_night) == 0)
	_scene.set_hero(SaveData.hero)
	_scene.set_light(0.0, false)
	_scene.modulate = Color.BLACK
	_scene._ledge.visible = false  # уступ под сундук ставит меню
	# Свой свет лампы и свой луч: у сцены они гаснут вместе с ней, а эти горят и в темноте.
	for own: Control in [_scene._halo, _scene._core, _scene._beam]:
		own.visible = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var k := _scene.k
	_halo = _picture(MenuScene._radial(Color(1.0, 0.85, 0.54, 0.42)), Vector2(150, 150) * k, add)
	_beam = _picture(BEAM, Vector2(300, 90) * k, add)
	_beam.pivot_offset = Vector2(4, 45) * k
	_beam.position = _scene.lamp - _beam.pivot_offset
	_beam.modulate.a = 0.0
	_core = _picture(MenuScene._radial(Color(1, 1, 1, 0.9)), Vector2(34, 34) * k, add)
	# Тёмная дымка под названием, чтобы оно читалось на светлой воде.
	_shade = _picture(MenuScene._radial(Color(0.0, 0.01, 0.04, 0.7)), Vector2(900, 520), null)
	_shade.modulate.a = 0.0
	var tex: Texture2D = TITLE_RU if Lang.is_ru() else TITLE_EN
	_title = _picture(tex, Vector2(660.0, 660.0 * tex.get_height() / tex.get_width()), null)
	_title.position = Vector2(30.0, _scene.surface + 56.0 * U * _scene.kd)
	_title.pivot_offset = _title.size / 2.0
	_title.modulate.a = 0.0
	_shade.position = _title.position + _title.size / 2.0 - _shade.size / 2.0
	# Твари, которые попали бы под название, на заставке не показываются.
	var box := Rect2(_title.position, _title.size).grow_individual(-40.0, -50.0, -40.0, -60.0)
	for c: Array in _scene._crit:
		var node: TextureRect = c[2]
		node.visible = not box.intersects(Rect2(node.position, node.size).grow(-10.0 * U))
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.material = add
	_flash.color = Color(1.0, 0.9, 0.66, 0.0)
	_stage.add_child(_flash)
	_show(0.0)


func _picture(tex: Texture2D, box: Vector2, mat: Material) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.material = mat
	tr.size = box
	tr.pivot_offset = box / 2.0
	tr.position = _scene.lamp - box / 2.0
	_stage.add_child(tr)
	return tr


func _process(delta: float) -> void:
	# Первый кадр после загрузки бывает длинным: не даём ему съесть начало заставки.
	_t += minf(delta, 0.05)
	_show(_t)
	# Уходим, когда и заставку показали, и меню уже загрузилось.
	if not _leaving and _t >= MIN_SHOW \
			and ResourceLoader.load_threaded_get_status(NEXT_SCENE) == ResourceLoader.THREAD_LOAD_LOADED:
		_leaving = true
		_go()


## Кадр заставки в момент t.
func _show(t: float) -> void:
	var clock := Time.get_ticks_msec() / 1000.0
	var breath := 0.9 + 0.1 * sin(clock * 1.7)
	# Лампа разгорается из точки.
	var spark := ease(clampf(t / SPARK, 0.0, 1.0), 0.4)
	_core.scale = Vector2.ONE * spark * (1.0 + 0.5 * _pulse(t, SPARK, 0.25))
	_halo.scale = Vector2.ONE * spark
	_halo.modulate.a = breath
	# Сцена проступает из черноты, а на вспышке загорается в полную силу.
	var dim := smoothstep(0.05, 0.6, t)
	var lit := smoothstep(FLASH - 0.08, FLASH + 0.22, t)
	_scene.modulate = Color.BLACK.lerp(DIM, dim).lerp(Color.WHITE, lit)
	_scene._hero_box.visible = t >= FLASH - 0.03  # портрет героя светится сам, в темноте его не видно
	# Луч идёт по кругу слева направо: посередине он смотрит на зрителя, короткий, широкий и яркий.
	var p := clampf((t - SWEEP_FROM) / SWEEP, 0.0, 1.0)
	p = p * p * (3.0 - 2.0 * p)
	var a := PI * (1.0 - p)
	var front := sin(a)
	_beam.rotation = TILT + sin(clock * 0.45) * 0.05 * p
	_beam.scale = Vector2(cos(a) if absf(cos(a)) > 0.02 else 0.02, 1.0 + 1.8 * front)
	_beam.modulate = Color(1.0, 0.95, 0.77, smoothstep(SWEEP_FROM - 0.05, SWEEP_FROM + 0.15, t) * (0.62 * breath + 0.38 * front))
	# Вспышка на весь экран, когда луч проходит через зрителя.
	_flash.color.a = 0.5 * (smoothstep(FLASH - 0.14, FLASH, t) if t < FLASH else 1.0 - smoothstep(FLASH, FLASH + 0.45, t))
	# Название загорается на вспышке.
	var shown := smoothstep(FLASH - 0.04, FLASH + 0.12, t)
	var settle := ease(clampf((t - FLASH) / 0.5, 0.0, 1.0), 0.3)
	_title.modulate = Color(1, 1, 1, shown * (0.94 + 0.06 * sin(clock * 2.3)))
	_title.scale = Vector2.ONE * lerpf(1.1, 1.0, settle)
	_shade.modulate.a = shown


## Короткий всплеск вокруг момента at: от 0 к 1 и обратно за время len.
func _pulse(t: float, at: float, len: float) -> float:
	return maxf(0.0, 1.0 - absf(t - at) / len)


## Меню встаёт под заставку, а она гаснет поверх него: сцена та же, поэтому видно только,
## как уходит название и появляются кнопки.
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
