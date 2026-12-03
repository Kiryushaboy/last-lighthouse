class_name Cutscene
extends CanvasLayer
## Сюжетная кат-сцена из кадров scripts/story.gd, подана как кино: чёрные полосы сверху и снизу,
## камера наезжает и плывёт, погода (дождь, снег, пепел, туман), молнии, силуэт босса со вспышкой,
## заставки глав, портрет смотрителя. Текст печатается, кадр листается только касанием.
## «Пропустить» — сразу к игре. Работает и поверх паузы (финал). По окончании — сигнал finished.

signal finished

const TOWER_LIT := preload("res://art/story/tower_lit.png")
const TOWER_DARK := preload("res://art/story/tower_dark.png")
const BEAM := preload("res://art/splash/beam.png")
const GLOW := preload("res://art/fx/glow.tres")
const TITLE_RU := preload("res://art/splash/title.png")
const TITLE_EN := preload("res://art/splash/title_en.png")
const TITLE_FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")

const BG_SIZE := Vector2(1080, 2400)
const HORIZON := 0.62  ## где горизонт на фоне (доля высоты), как в tools/make_story.py
const TOWER_PX := 2.0  ## пикселей картинки маяка на единицу экрана 720
const TOWER_BASE := 0.903  ## где низ башни на картинке маяка (доля высоты)
const TOWER_LAMP := 0.3
const FADE := 0.8
const TYPE_SPEED := 26.0  ## букв в секунду: спокойно, чтобы успевать читать
const CAMERA_TIME := 10.0
const GOLD := Color(1.0, 0.84, 0.4)
const EYE_RED := Color(1.0, 0.18, 0.22)
const BAR_TOP := 96.0
const BAR_BOTTOM := 250.0

var overlay := false  ## поверх игры: в конце не в чёрное, а плавно открыть игру
var autoplay := false  ## true — кадры листаются сами (для снимков); обычно только касанием

var _ids: Array = []
var _shots: Array = []
var _index := -1
var _music := ""

var _root: Control
var _stage: Control  ## сюда кладутся кадры
var _holder: Control  ## текущий кадр целиком
var _world: Control  ## картинка кадра, её двигает камера
var _fx: Control  ## погода поверх картинки
var _ui: Control  ## надписи кадра
var _beams: Array[TextureRect] = []
var _lamp := Vector2.ZERO
var _t := 0.0
var _shot_t := 0.0
var _bar_top: ColorRect
var _bar_bottom: Control
var _name: Label
var _text: Label
var _more: Label
var _skip: Button
var _flash: ColorRect
var _cover: ColorRect
var _typing: Tween
var _more_tween: Tween
var _wait := 0.0
var _ticks := 0
var _leaving := false


## ids — одна или несколько сцен подряд (например, пролог и первая глава).
## music — трек на время сцены ("" — оставить текущую музыку).
static func create(ids: Array, music := "") -> Cutscene:
	var c := Cutscene.new()
	c._ids = ids
	c._music = music
	for id in ids:
		c._shots.append_array(Story.shots(id))
	return c


## Музыка главы — та же, что зазвучит в её первой ночи, поэтому переход в бой без шва.
static func chapter_music(chapter: int) -> String:
	return Nights.music_of(chapter * Nights.NIGHTS_PER_CHAPTER)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _music != "":
		Sound.play_music(_music)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)
	var black := _rect(Color.BLACK)
	_root.add_child(black)
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	_root.add_child(_stage)
	_root.add_child(_vignette())
	_flash = _rect(Color(1, 1, 1, 0))
	_root.add_child(_flash)
	_build_bars()
	_build_skip()
	_cover = _rect(Color.BLACK)
	_root.add_child(_cover)
	create_tween().tween_property(_cover, "color:a", 0.0, 1.0)
	if _shots.is_empty():
		_finish.call_deferred()
		return
	_next_shot()


func _rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _bg_fit() -> Array:
	var s := _size()
	var k := maxf(s.x / BG_SIZE.x, s.y / BG_SIZE.y)
	return [k, (s - BG_SIZE * k) / 2.0]


func _horizon_y() -> float:
	var fit := _bg_fit()
	return fit[1].y + BG_SIZE.y * HORIZON * fit[0]


## Сколько пикселей экрана в одной единице картинок фона (фон рисовался под ширину 720 × 1.5).
func _unit() -> float:
	return _bg_fit()[0] * 1.5


## Тёмные края экрана, как в кино.
func _vignette() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.75))
	g.add_point(0.55, Color(0, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.15, 0.45)
	tex.width = 256
	tex.height = 256
	var v := TextureRect.new()
	v.texture = tex
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


# --- Кинорамка и текст ---------------------------------------------------------------------------

func _build_bars() -> void:
	var inset := SafeArea.insets(get_viewport())
	_bar_top = ColorRect.new()
	_bar_top.color = Color.BLACK
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_top.anchor_right = 1.0
	_bar_top.offset_bottom = BAR_TOP + inset.x - 36
	_root.add_child(_bar_top)
	# Нижняя полоса плавно переходит в картинку: сверху прозрачная, ниже чёрная.
	_bar_bottom = Control.new()
	_bar_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bottom.anchor_top = 1.0
	_bar_bottom.anchor_right = 1.0
	_bar_bottom.anchor_bottom = 1.0
	_bar_bottom.offset_top = -(BAR_BOTTOM + inset.y)
	_root.add_child(_bar_bottom)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.96))
	g.add_point(0.32, Color(0, 0, 0, 0.9))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 128
	var shade := TextureRect.new()
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_top = -90
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bottom.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 36
	box.offset_right = -36
	box.offset_top = 22
	box.offset_bottom = -inset.y - 8
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bottom.add_child(box)
	_name = Label.new()
	_name.add_theme_font_override("font", TITLE_FONT)
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_color", GOLD)
	_name.add_theme_color_override("font_shadow_color", Color(1, 0.6, 0.1, 0.45))
	_name.add_theme_constant_override("shadow_outline_size", 10)
	_name.add_theme_constant_override("shadow_offset_y", 0)
	box.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 33)
	_text.add_theme_constant_override("line_spacing", 6)
	_text.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	box.add_child(_text)
	_more = Label.new()
	_more.text = tr("коснитесь ▸")
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_font_size_override("font_size", 22)
	_more.add_theme_color_override("font_color", GOLD)
	_more.modulate.a = 0.0
	box.add_child(_more)
	# Полосы въезжают в кадр, как в начале фильма.
	var top_h := _bar_top.offset_bottom
	_bar_top.offset_bottom = 0
	_bar_bottom.position.y += BAR_BOTTOM
	var tw := create_tween().set_parallel()
	tw.tween_property(_bar_top, "offset_bottom", top_h, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bar_bottom, "position:y", _bar_bottom.position.y - BAR_BOTTOM, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _build_skip() -> void:
	var inset := SafeArea.insets(get_viewport())
	_skip = Button.new()
	_skip.text = tr("Пропустить ▸▸")
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 22)
	_skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_right = -12
	_skip.offset_left = -250
	_skip.offset_top = inset.x - 30
	_skip.offset_bottom = inset.x + 30
	_skip.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.modulate.a = 0.0
	_skip.pressed.connect(_finish)
	_root.add_child(_skip)
	create_tween().tween_property(_skip, "modulate:a", 1.0, 0.5).set_delay(1.5)


func _show_text(shot: Dictionary) -> void:
	var speaker: Dictionary = Story.SPEAKERS.get(shot.get("speaker", ""), {})
	_name.visible = not speaker.is_empty()
	if not speaker.is_empty():
		_name.text = tr(speaker.name)
	_text.text = tr(shot.text)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if not speaker.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	_text.visible_ratio = 0.0
	_ticks = 0
	_stop_more()
	if _typing:
		_typing.kill()
	var chars := _text.text.length()
	_typing = create_tween()
	_typing.tween_interval(0.6)
	_typing.tween_method(_type_to, 0.0, 1.0, chars / TYPE_SPEED)
	_typing.tween_callback(_typed)
	_wait = maxf(2.5, shot.get("_anim", 0.0) - chars / TYPE_SPEED) + chars * 0.04


## Буквы появляются по одной, с тихим стуком, как на печатной машинке.
func _type_to(ratio: float) -> void:
	_text.visible_ratio = ratio
	var shown := int(_text.text.length() * ratio)
	if shown / 5 > _ticks:
		_ticks = shown / 5
		Sound.play("click", -20.0)


func _typed() -> void:
	_typing = null
	_text.visible_ratio = 1.0
	_more_tween = _more.create_tween().set_loops(0)
	_more_tween.tween_property(_more, "modulate:a", 1.0, 0.5)
	_more_tween.tween_property(_more, "modulate:a", 0.3, 0.6)


func _stop_more() -> void:
	if _more_tween:
		_more_tween.kill()
		_more_tween = null
	_more.modulate.a = 0.0


func _process(delta: float) -> void:
	_t += delta
	_shot_t += delta
	_spin_beams()
	if not autoplay or _leaving or _index < 0 or _typing != null:
		return
	_wait -= delta
	if _wait <= 0.0:
		_next_shot()


func _on_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if tap:
		_tap()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.is_action("ui_cancel"):
			_finish()
		elif event.is_action("ui_accept"):
			_tap()


## Касание: дописать текст, а если он уже весь на экране — следующий кадр.
func _tap() -> void:
	if _leaving or _shot_t < 0.4:
		return
	if _typing != null:
		_typing.kill()
		_typed()
	else:
		_next_shot()


# --- Кадры ---------------------------------------------------------------------------------------

func _next_shot() -> void:
	if _leaving:
		return
	_index += 1
	if _index >= _shots.size():
		_finish()
		return
	var shot: Dictionary = _shots[_index].duplicate()
	_shot_t = 0.0
	if shot.has("music"):
		Sound.play_music(shot.music)
	var old := _holder
	_beams.clear()
	_holder = _layer(_stage)
	_world = _layer(_holder)
	_fx = _layer(_holder)
	_ui = _layer(_holder)
	_holder.modulate.a = 0.0
	shot["_anim"] = _build_shot(shot)
	var tw := create_tween()
	tw.tween_property(_holder, "modulate:a", 1.0, FADE if old else 0.5)
	if old:
		tw.tween_callback(old.queue_free)
	_show_text(shot)


func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Собрать кадр. Возвращает, сколько длится его анимация.
func _build_shot(shot: Dictionary) -> float:
	var s := _size()
	var hz := _horizon_y()
	var u := _unit()
	var anim := 0.0
	var bg := TextureRect.new()
	bg.texture = load("res://art/story/bg_%s.jpg" % shot.get("bg", "ch0"))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(bg)

	var has_boss := shot.has("boss")
	var tower: String = shot.get("tower", "")
	if tower != "":
		var tx := 0.24 if has_boss else 0.5
		var scale := 0.5 if has_boss else 0.72
		anim = maxf(anim, _add_tower(tower, Vector2(s.x * tx, hz + 6 * u), scale * u))
	if shot.has("row"):
		anim = maxf(anim, _add_row(shot.row, hz, u))
	if shot.has("eyes"):
		_add_eyes(shot.eyes, hz)
	for a in shot.get("actors", []):
		_add_actor(a[0], Vector2(s.x * a[1], s.y * a[2]), a[3], a[4] if a.size() > 4 else 1.0)
	if has_boss:
		var at := Vector2(s.x * (0.64 if tower != "" else 0.5), hz - 300)
		anim = maxf(anim, _add_boss(shot.boss, at, shot.get("reveal", true), shot.get("sink", false)))
	if shot.get("speaker", "") != "":
		_add_portrait(shot.speaker)
	if shot.has("fx"):
		_add_fx(shot.fx)
	if shot.has("chapter"):
		anim = maxf(anim, _add_chapter_card(shot))
	elif shot.has("title") or shot.get("logo", false):
		_add_title(shot)
	if shot.get("flash", false):
		_lightning(0.35)
	if shot.get("shake", false):
		_shake(0.6, 16.0)
	_camera(shot.get("camera", ""))
	return anim


## Камера: картинка кадра медленно наезжает, отъезжает или плывёт. Масштаб не меньше 1,
## чтобы края фона не показывались.
func _camera(kind: String) -> void:
	var s := _size()
	_world.pivot_offset = s / 2.0
	var from_s := 1.0
	var to_s := 1.08
	var from_p := Vector2.ZERO
	var to_p := Vector2.ZERO
	match kind:
		"push":
			from_s = 1.0
			to_s = 1.2
		"pull":
			from_s = 1.24
			to_s = 1.02
		"down":
			from_s = 1.24
			to_s = 1.2
			from_p = Vector2(0, s.y * 0.11)
			to_p = Vector2(0, -s.y * 0.04)
		"drift":
			from_s = 1.16
			to_s = 1.18
			from_p = Vector2(-s.x * 0.06, 0)
			to_p = Vector2(s.x * 0.06, 0)
	_world.scale = Vector2(from_s, from_s)
	_world.position = from_p
	var tw := _world.create_tween().set_parallel()
	tw.tween_property(_world, "scale", Vector2(to_s, to_s), CAMERA_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_world, "position", to_p, CAMERA_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _tex_rect(tex: Texture2D, size: Vector2, center: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = size
	r.position = center - size / 2.0
	r.pivot_offset = size / 2.0
	return r


func _add_mat() -> CanvasItemMaterial:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return add


func _glow(center: Vector2, radius: float, color: Color) -> TextureRect:
	var g := _tex_rect(GLOW, Vector2(radius, radius) * 2.0, center)
	g.modulate = color
	g.material = _add_mat()
	return g


# --- Маяки ---------------------------------------------------------------------------------------

## Маяк, стоящий основанием на точке base. kind: lit / dark / lightup.
func _add_tower(kind: String, base: Vector2, scale: float) -> float:
	var size := Vector2(TOWER_LIT.get_size()) / TOWER_PX * scale
	var pos := Vector2(base.x - size.x / 2.0, base.y - size.y * TOWER_BASE)
	_lamp = pos + Vector2(size.x / 2.0, size.y * TOWER_LAMP)
	var halo := _glow(_lamp, 300 * scale, Color(1, 0.8, 0.4, 0.6))
	_world.add_child(halo)
	var dark := _tower_rect(TOWER_DARK, pos, size)
	var lit := _tower_rect(TOWER_LIT, pos, size)
	_world.add_child(dark)
	_world.add_child(lit)
	if kind == "dark":
		lit.visible = false
		halo.visible = false
		return 0.0
	var light_at := 1.6 if kind == "lightup" else 0.0
	if kind == "lightup":
		lit.modulate.a = 0.0
		halo.modulate.a = 0.0
		var tw := lit.create_tween()
		# Фонарь мигает, будто огонь разгорается, и вспыхивает.
		tw.tween_interval(light_at - 0.6)
		for i in 3:
			tw.tween_property(lit, "modulate:a", 0.5, 0.06)
			tw.tween_property(lit, "modulate:a", 0.0, 0.12)
		tw.tween_callback(Sound.play.bind("levelup"))
		tw.tween_callback(_flash_once.bind(0.5, Color(1, 0.9, 0.6)))
		tw.tween_property(lit, "modulate:a", 1.0, 0.25)
		tw.parallel().tween_property(halo, "modulate:a", 0.6, 0.25)
		tw.parallel().tween_property(halo, "scale", Vector2(2.2, 2.2), 0.25)
		tw.tween_property(halo, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	# Ореол фонаря дышит.
	var breathe := halo.create_tween().set_loops(0)
	breathe.tween_property(halo, "self_modulate:a", 0.7, 1.2).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(halo, "self_modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	for i in 2:
		var b := TextureRect.new()
		b.texture = BEAM
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.material = _add_mat()
		var length := _size().length() * 1.0
		b.size = Vector2(length, length * 0.42)
		b.pivot_offset = Vector2(0, b.size.y / 2.0)
		b.position = _lamp - b.pivot_offset
		_world.add_child(b)
		_beams.append(b)
		if kind == "lightup":
			b.self_modulate.a = 0.0
			b.create_tween().tween_property(b, "self_modulate:a", 1.0, 0.6).set_delay(light_at)
	_spin_beams()
	return light_at + 1.2


func _tower_rect(tex: Texture2D, pos: Vector2, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size = size
	t.position = pos
	return t


func _spin_beams() -> void:
	if _beams.is_empty():
		return
	var a := _t * 0.6 - 0.6
	for i in _beams.size():
		var ang := a + PI * i
		var b := _beams[i]
		if not is_instance_valid(b):
			continue
		var dir := Vector2(cos(ang), sin(ang) * 0.35)
		b.rotation = dir.angle()
		b.scale = Vector2(0.5 + 0.5 * dir.length(), 0.8 + 0.5 * maxf(sin(ang), 0.0))
		b.modulate.a = clampf(0.4 + 0.4 * sin(ang), 0.05, 0.85)


## Ряд из 10 маячков вдоль горизонта; от from до to они по одному загораются (или гаснут).
func _add_row(r: Array, hz: float, u: float) -> float:
	var from: int = r[0]
	var to: int = r[1]
	var s := _size()
	var n := Story.CHAPTER_COUNT
	var size := Vector2(TOWER_LIT.get_size()) / TOWER_PX * 0.11 * u
	var lamps: Array[Array] = []
	for i in n:
		var x := s.x * (0.07 + 0.86 * i / float(n - 1))
		var far := 1.0 - absf(i / float(n - 1) - 0.5) * 0.5
		var sz := size * (1.15 - 0.3 * far)
		var pos := Vector2(x - sz.x / 2.0, hz + 10 * u * (1.0 - far) - sz.y * TOWER_BASE + 4)
		var lamp := pos + Vector2(sz.x / 2.0, sz.y * TOWER_LAMP)
		var halo := _glow(lamp, sz.x * 1.1, Color(1, 0.8, 0.4, 0.9))
		_world.add_child(halo)
		_world.add_child(_tower_rect(TOWER_DARK, pos, sz))
		var lit := _tower_rect(TOWER_LIT, pos, sz)
		_world.add_child(lit)
		# Над горящим маяком в небо бьёт тонкий столб света.
		var ray := _glow(lamp + Vector2(0, -sz.y * 0.9), sz.x * 0.5, Color(1, 0.85, 0.5, 0.5))
		ray.scale = Vector2(0.35, 3.0)
		_world.add_child(ray)
		var on := i < from
		for c in [lit, halo, ray]:
			c.modulate.a = (c.modulate.a if on else 0.0)
		lamps.append([lit, halo, ray, Color(1, 0.8, 0.4, 0.9), Color(1, 0.85, 0.5, 0.5)])
	var order: Array = range(from, to) if to > from else range(from - 1, to - 1, -1)
	var on := to > from
	var delay := 1.0
	var step := 0.32 if absi(to - from) > 2 else 0.7
	for i in order:
		var lit: TextureRect = lamps[i][0]
		var halo: TextureRect = lamps[i][1]
		var ray: TextureRect = lamps[i][2]
		var tw := lit.create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(Sound.play.bind("xp" if on else "hit", -3.0 if on else -6.0))
		tw.tween_property(lit, "modulate:a", 1.0 if on else 0.0, 0.3)
		tw.parallel().tween_property(halo, "modulate:a", lamps[i][3].a if on else 0.0, 0.3)
		tw.parallel().tween_property(ray, "modulate:a", lamps[i][4].a if on else 0.0, 0.3)
		tw.parallel().tween_property(halo, "scale", Vector2(2.4, 2.4), 0.15)
		tw.tween_property(halo, "scale", Vector2.ONE, 0.4)
		delay += step
	if not on and order.size() > 0:
		# Последний погасший — удар и тряска.
		var last := create_tween()
		last.tween_interval(delay)
		last.tween_callback(_shake.bind(0.5, 10.0))
	return delay + 0.6


# --- Твари и боссы -------------------------------------------------------------------------------

func _add_eyes(count: int, hz: float) -> void:
	var s := _size()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 11
	for i in count:
		var c := Vector2(rnd.randf_range(0.06, 0.94) * s.x, rnd.randf_range(hz - 420, hz + 340))
		var sz := rnd.randf_range(8.0, 16.0)
		var start := 0.4 + i * 0.07
		for side in [-1, 1]:
			var e := _glow(c + Vector2(side * sz * 1.15, 0), sz, EYE_RED)
			e.modulate.a = 0.0
			_world.add_child(e)
			var tw := e.create_tween()
			tw.tween_interval(start)
			tw.tween_property(e, "modulate:a", 1.0, 0.25)
			var loop := e.create_tween().set_loops(0)
			loop.tween_interval(start + rnd.randf_range(1.5, 3.0))
			loop.tween_property(e, "modulate:a", 0.0, 0.08)
			loop.tween_property(e, "modulate:a", 1.0, 0.1)
			loop.tween_interval(rnd.randf_range(1.0, 2.0))


## Тварь выныривает из воды и медленно надвигается.
## alpha < 1 — тварь спит в глубине: еле видна и не надвигается.
func _add_actor(sprite: String, center: Vector2, px: float, alpha := 1.0) -> void:
	var a := _tex_rect(load("res://art/sprites/%s.svg" % sprite), Vector2(px, px), center)
	var g := _glow(Vector2(px, px) / 2.0, px * 0.8, Color(1.0, 0.35, 0.4, 0.35))
	g.show_behind_parent = true
	a.add_child(g)
	_world.add_child(a)
	a.modulate.a = 0.0
	var y := a.position.y
	a.position.y += 60
	var delay := randf_range(0.3, 1.2)
	var tw := a.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(a, "modulate:a", alpha, 0.4 if alpha >= 1.0 else 2.0)
	tw.parallel().tween_property(a, "position:y", y, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if alpha >= 1.0:
		tw.tween_property(a, "scale", Vector2(1.25, 1.25), 8.0).set_trans(Tween.TRANS_SINE)
	else:
		a.modulate = Color(0.55, 0.45, 0.8, 0.0)
		g.modulate.a = 0.15
	var bob := a.create_tween().set_loops(0)
	bob.tween_property(a, "rotation", 0.1, 1.1).set_trans(Tween.TRANS_SINE)
	bob.tween_property(a, "rotation", -0.1, 1.1).set_trans(Tween.TRANS_SINE)


## Босс: из моря поднимается чёрный силуэт, потом молния — и он во всей красе, имя ударом.
func _add_boss(kind: String, center: Vector2, reveal: bool, sink: bool) -> float:
	var k: Dictionary = Boss.KINDS[kind]
	var px := 400.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = center
	_world.add_child(holder)
	var col: Color = Nights.CHAPTERS[_boss_chapter(kind)].theme.foam
	var aura := _glow(Vector2.ZERO, px * 1.2, Color(col, 0.55))
	holder.add_child(aura)
	var red := _glow(Vector2.ZERO, px * 0.7, Color(1, 0.25, 0.25, 0.4))
	holder.add_child(red)
	var body := _tex_rect(load(k.texture), Vector2(px, px), Vector2.ZERO)
	holder.add_child(body)
	var name := Label.new()
	name.text = tr(k.title)
	name.add_theme_font_override("font", TITLE_FONT)
	name.add_theme_font_size_override("font_size", 50)
	name.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
	name.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.02))
	name.add_theme_constant_override("outline_size", 12)
	name.add_theme_color_override("font_shadow_color", Color(1, 0.2, 0.2, 0.55))
	name.add_theme_constant_override("shadow_outline_size", 26)
	name.add_theme_constant_override("shadow_offset_y", 0)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.size = Vector2(620, 70)
	name.position = Vector2(-310, px * 0.5 + 4)
	name.pivot_offset = name.size / 2.0
	holder.add_child(name)
	var sub := Label.new()
	sub.text = tr(k.subtitle)
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color(1, 0.9, 0.85, 0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(620, 36)
	sub.position = Vector2(-310, px * 0.5 + 72)
	holder.add_child(sub)
	# Босс дышит.
	var breathe := body.create_tween().set_loops(0)
	breathe.tween_property(body, "scale", Vector2(1.04, 0.97), 1.3).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(body, "scale", Vector2(0.98, 1.03), 1.3).set_trans(Tween.TRANS_SINE)
	if sink:
		var tw := holder.create_tween()
		tw.tween_interval(1.2)
		tw.tween_callback(Sound.play.bind("slam"))
		tw.tween_callback(_shake.bind(1.2, 12.0))
		tw.tween_property(holder, "position:y", center.y + 520, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "modulate:a", 0.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "rotation", 0.3, 3.0)
		return 4.4
	if not reveal:
		return 0.0
	# Сначала только тень с горящими глазами-аурой.
	body.modulate = Color(0, 0, 0, 1)
	name.modulate.a = 0.0
	sub.modulate.a = 0.0
	aura.modulate.a = 0.0
	red.modulate = Color(1, 0.1, 0.1, 0.5)
	holder.position.y += 260
	holder.scale = Vector2(0.75, 0.75)
	var tw := holder.create_tween()
	tw.tween_interval(0.3)
	tw.tween_callback(Sound.play.bind("warning", -4.0))
	tw.tween_property(holder, "position:y", center.y, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "scale", Vector2.ONE, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_flash_once(0.95, Color.WHITE)
		Sound.play("slam", 2.0)
		Settings.vibrate(200, 1.0)
		_shake(0.7, 22.0))
	tw.tween_property(body, "modulate", Color.WHITE, 0.12)
	tw.parallel().tween_property(aura, "modulate:a", 0.55, 0.3)
	tw.parallel().tween_property(holder, "scale", Vector2(1.15, 1.15), 0.12)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	name.scale = Vector2(2.2, 2.2)
	var tn := name.create_tween()
	tn.tween_interval(2.45)
	tn.tween_property(name, "modulate:a", 1.0, 0.15)
	tn.parallel().tween_property(name, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tn.tween_property(sub, "modulate:a", 1.0, 0.5)
	return 3.4


func _boss_chapter(kind: String) -> int:
	for i in Nights.CHAPTERS.size():
		if Nights.CHAPTERS[i].boss == kind:
			return i
	return 0


## Портрет говорящего крупно слева над текстом, в золотом сиянии.
func _add_portrait(speaker: String) -> void:
	var sp: Dictionary = Story.SPEAKERS.get(speaker, {})
	if sp.is_empty():
		return
	var s := _size()
	var inset := SafeArea.insets(get_viewport())
	var px := 230.0
	var center := Vector2(150, s.y - BAR_BOTTOM - inset.y - px * 0.42)
	var g := _glow(center, px * 0.95, Color(GOLD, 0.45))
	_ui.add_child(g)
	var face := _tex_rect(load(sp.face), Vector2(px, px), center)
	_ui.add_child(face)
	for c in [g, face]:
		c.modulate.a = 0.0 if c == face else c.modulate.a
	var x := face.position.x
	face.position.x -= 120
	var tw := face.create_tween()
	tw.tween_interval(0.2)
	tw.tween_property(face, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(face, "position:x", x, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Погода и вспышки ----------------------------------------------------------------------------

func _add_fx(kind: String) -> void:
	var s := _size()
	match kind:
		"rain":
			var p := _particles(320, 0.7, _streak_tex())
			p.emission_rect_extents = Vector2(s.x * 0.8, 10)
			p.position = Vector2(s.x * 0.6, -40)
			p.direction = Vector2(-0.28, 1)
			p.spread = 3
			p.initial_velocity_min = 1500
			p.initial_velocity_max = 1900
			p.particle_flag_align_y = true
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.2
			p.color = Color(0.75, 0.9, 1.0, 0.55)
		"snow":
			var p := _particles(140, 9.0, GLOW)
			_fill_screen(p)
			p.direction = Vector2(-0.3, 1)
			p.initial_velocity_min = 40
			p.initial_velocity_max = 110
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.3
			p.color = Color(1, 1, 1, 0.9)
		"embers", "sparks":
			var p := _particles(90 if kind == "embers" else 60, 6.0, GLOW)
			p.emission_rect_extents = Vector2(s.x * 0.6, 40)
			p.position = Vector2(s.x / 2.0, s.y * 0.8)
			p.direction = Vector2(0.1, -1)
			p.spread = 25
			p.initial_velocity_min = 60
			p.initial_velocity_max = 170
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.3
			p.color = Color(1, 0.55, 0.2) if kind == "embers" else Color(1, 0.88, 0.5)
			p.preprocess = 4.0
			(p.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		"ash":
			var p := _particles(110, 8.0, GLOW)
			_fill_screen(p)
			p.direction = Vector2(0.4, 1)
			p.initial_velocity_min = 30
			p.initial_velocity_max = 80
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.14
			p.color = Color(1, 0.6, 0.35, 0.8)
		"motes", "spores":
			var p := _particles(70, 7.0, GLOW)
			_fill_screen(p)
			p.direction = Vector2(0, -1)
			p.spread = 180
			p.initial_velocity_min = 8
			p.initial_velocity_max = 30
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.18
			p.color = Color(0.8, 0.5, 1.0) if kind == "motes" else Color(0.85, 1.0, 0.4)
			(p.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		"fog":
			_add_fog()
		"burst":
			# Украденный огонь вырывается наружу: взрыв золотых искр, потом они медленно оседают.
			var p := _particles(220, 3.2, GLOW)
			p.emitting = false
			p.one_shot = true
			p.explosiveness = 0.9
			p.preprocess = 0.0
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 30
			p.position = Vector2(s.x / 2.0, _horizon_y() - 260)
			p.direction = Vector2(0, -1)
			p.spread = 180
			p.initial_velocity_min = 180
			p.initial_velocity_max = 650
			p.damping_min = 120
			p.damping_max = 200
			p.gravity = Vector2(0, 90)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.45
			p.color = Color(1, 0.85, 0.45)
			(p.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			var tw := p.create_tween()
			tw.tween_interval(0.8)
			tw.tween_callback(func():
				p.emitting = true
				Sound.play("levelup")
				_flash_once(0.7, GOLD)
				_shake(0.4, 8.0))
			var rest := _particles(60, 6.0, GLOW)
			rest.emission_rect_extents = Vector2(s.x * 0.6, s.y * 0.3)
			rest.position = Vector2(s.x / 2.0, s.y * 0.35)
			rest.direction = Vector2(0, 1)
			rest.spread = 40
			rest.initial_velocity_min = 10
			rest.initial_velocity_max = 40
			rest.scale_amount_min = 0.08
			rest.scale_amount_max = 0.2
			rest.color = Color(1, 0.85, 0.45)
			(rest.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func _particles(amount: int, lifetime: float, tex: Texture2D) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.texture = tex
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.gravity = Vector2.ZERO
	p.preprocess = lifetime
	p.local_coords = false
	var mat := CanvasItemMaterial.new()
	p.material = mat
	# Частицы проявляются и тают, а не возникают из ниоткуда.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.15, Color(1, 1, 1, 1))
	ramp.add_point(0.8, Color(1, 1, 1, 1))
	p.color_ramp = ramp
	_fx.add_child(p)
	return p


func _fill_screen(p: CPUParticles2D) -> void:
	var s := _size()
	p.emission_rect_extents = s * 0.6
	p.position = s / 2.0


## Тонкая полоска для капель дождя.
func _streak_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 1))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 3
	t.height = 64
	return t


## Полосы тумана медленно ползут через кадр.
func _add_fog() -> void:
	var s := _size()
	var hz := _horizon_y()
	for i in 4:
		var f := _tex_rect(GLOW, Vector2(s.x * 1.6, 260 + i * 40), Vector2(s.x * (0.2 + 0.4 * (i % 2)), hz - 140 + i * 110))
		f.modulate = Color(0.9, 0.95, 1.0, 0.2)
		_fx.add_child(f)
		var dx := s.x * (0.35 if i % 2 == 0 else -0.35)
		f.create_tween().tween_property(f, "position:x", f.position.x + dx, 14.0).set_trans(Tween.TRANS_SINE)


func _flash_once(strength: float, color: Color) -> void:
	_flash.color = Color(color, strength)
	_flash.create_tween().tween_property(_flash, "color:a", 0.0, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Молния: две вспышки подряд и гром.
func _lightning(delay: float) -> void:
	var tw := _flash.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		_flash.color = Color(0.85, 0.95, 1.0, 0.85)
		Sound.play("slam", -2.0)
		Settings.vibrate(90, 0.6))
	tw.tween_property(_flash, "color:a", 0.0, 0.12)
	tw.tween_property(_flash, "color:a", 0.6, 0.05)
	tw.tween_property(_flash, "color:a", 0.0, 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _shake(time: float, amp: float) -> void:
	var tw := _stage.create_tween()
	var steps := int(time / 0.04)
	for i in steps:
		var a := amp * (1.0 - i / float(steps))
		tw.tween_property(_stage, "position", Vector2(randf_range(-a, a), randf_range(-a, a)), 0.04)
	tw.tween_property(_stage, "position", Vector2.ZERO, 0.05)


# --- Надписи -------------------------------------------------------------------------------------

## Заставка главы: «ГЛАВА 3» вразрядку, название ударом, по бокам расходятся золотые линии.
func _add_chapter_card(shot: Dictionary) -> float:
	var s := _size()
	var top := SafeArea.insets(get_viewport()).x + BAR_TOP + 40
	var spaced := FontVariation.new()
	spaced.base_font = TITLE_FONT
	spaced.spacing_glyph = 10
	var ch := _label(tr("Глава %d") % shot.chapter, 30, Color(0.75, 0.93, 1.0))
	ch.text = ch.text.to_upper()
	ch.add_theme_font_override("font", spaced)
	ch.position = Vector2(0, top)
	ch.size = Vector2(s.x, 44)
	_ui.add_child(ch)
	ch.modulate.a = 0.0
	ch.create_tween().tween_property(ch, "modulate:a", 1.0, 0.6).set_delay(0.3)
	var t := _big_title(tr(shot.title), 74, Vector2(0, top + 44), s.x)
	t.modulate.a = 0.0
	t.scale = Vector2(1.8, 1.8)
	var tw := t.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func():
		Sound.play("slam", -3.0)
		_flash_once(0.35, GOLD))
	tw.tween_property(t, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var line_y := top + 44 + t.size.y + 4
	for side in [-1, 1]:
		var line := ColorRect.new()
		line.color = GOLD
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.size = Vector2(s.x * 0.36, 3)
		line.position = Vector2(s.x / 2.0 + (0.0 if side > 0 else -line.size.x), line_y)
		line.pivot_offset = Vector2(0.0 if side > 0 else line.size.x, 1.5)
		line.scale = Vector2(0, 1)
		line.material = _add_mat()
		_ui.add_child(line)
		line.create_tween().tween_property(line, "scale:x", 1.0, 0.7).set_delay(1.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	return 1.8


func _big_title(text: String, font_size: int, pos: Vector2, width: float) -> Label:
	var t := _label(text, font_size, GOLD)
	t.add_theme_font_override("font", TITLE_FONT)
	t.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.0))
	t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_shadow_color", Color(1, 0.55, 0.1, 0.6))
	t.add_theme_constant_override("shadow_outline_size", 30)
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", 0)
	t.position = pos
	t.size = Vector2(width, font_size * 1.3)
	t.pivot_offset = t.size / 2.0
	_ui.add_child(t)
	return t


## Крупная надпись (финал) или название игры (пролог).
func _add_title(shot: Dictionary) -> void:
	var s := _size()
	var top := SafeArea.insets(get_viewport()).x + BAR_TOP + 30
	if shot.get("logo", false):
		var tex: Texture2D = TITLE_RU if Lang.is_ru() else TITLE_EN
		var w := s.x * 0.94
		var logo := _tex_rect(tex, Vector2(w, w * tex.get_height() / tex.get_width()), Vector2(s.x / 2.0, top + w * tex.get_height() / tex.get_width() / 2.0))
		_ui.add_child(logo)
		logo.modulate.a = 0.0
		logo.scale = Vector2(1.5, 1.5)
		var tw := logo.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func():
			Sound.play("slam")
			_flash_once(0.6, GOLD)
			_shake(0.4, 10.0))
		tw.tween_property(logo, "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(logo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		return
	var t := _big_title(tr(shot.title), 84, Vector2(0, top), s.x)
	t.modulate.a = 0.0
	t.scale = Vector2(1.6, 1.6)
	var tw := t.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		Sound.play("win", -4.0)
		_flash_once(0.5, GOLD))
	tw.tween_property(t, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if shot.has("subtitle"):
		var sub := _label(tr(shot.subtitle), 34, Color(1, 0.95, 0.85))
		sub.position = Vector2(0, top + 112)
		sub.size = Vector2(s.x, 50)
		_ui.add_child(sub)
		sub.modulate.a = 0.0
		sub.create_tween().tween_property(sub, "modulate:a", 1.0, 0.6).set_delay(1.2)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	if _typing:
		_typing.kill()
	# Досмотрели или пропустили — видно, цепляют ли кат-сцены.
	var how := "Watched" if _index >= _shots.size() - 1 else "Skipped"
	for id in _ids:
		Analytics.design("Story:%s:%s" % [str(id).capitalize().replace(" ", ""), how])
	for id in _ids:
		Settings.mark_story_seen(id)
	var tw := create_tween()
	if overlay:
		tw.tween_property(_root, "modulate:a", 0.0, FADE)
	else:
		tw.tween_property(_cover, "color:a", 1.0, FADE)
	tw.tween_callback(func():
		finished.emit()
		queue_free())
