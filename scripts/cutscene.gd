class_name Cutscene
extends CanvasLayer
## Сюжетная кат-сцена из кадров scripts/story.gd: фон главы, маяки, боссы, твари и текст
## с печатающимися буквами. Касание дописывает текст или листает дальше, «Пропустить» — сразу к концу.
## Работает и поверх паузы (финал после последнего босса). По окончании — сигнал finished.

signal finished

const TOWER_LIT := preload("res://art/story/tower_lit.png")
const TOWER_DARK := preload("res://art/story/tower_dark.png")
const BEAM := preload("res://art/splash/beam.png")
const GLOW := preload("res://art/fx/glow.tres")
const TITLE_RU := preload("res://art/splash/title.png")
const TITLE_EN := preload("res://art/splash/title_en.png")

const BG_SIZE := Vector2(1080, 2400)
const HORIZON := 0.62  ## где горизонт на фоне (доля высоты), как в tools/make_story.py
const TOWER_PX := 2.0  ## пикселей картинки маяка на единицу экрана 720
const TOWER_BASE := 0.903  ## где низ башни на картинке маяка (доля высоты)
const TOWER_LAMP := 0.3
const FADE := 0.6
const TYPE_SPEED := 42.0  ## букв в секунду
const GOLD := Color(1.0, 0.84, 0.4)
const EYE_RED := Color(1.0, 0.18, 0.22)

var overlay := false  ## поверх игры: в конце не в чёрное, а плавно открыть игру
var autoplay := true  ## кадры листаются сами; false — только касанием (снимки для проверки)

var _ids: Array = []
var _shots: Array = []
var _index := -1
var _music := ""

var _stage: Control  ## сюда кладутся кадры
var _shot: Control  ## текущий кадр
var _beams: Array[TextureRect] = []
var _lamp := Vector2.ZERO
var _t := 0.0
var _caption: PanelContainer
var _face: TextureRect
var _name: Label
var _text: Label
var _more: Label
var _skip: Button
var _typing: Tween
var _wait := 0.0  ## сколько ещё держать кадр после того, как текст напечатан
var _leaving := false
var _cover: ColorRect
var _root: Control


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
	var root := Control.new()
	_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_input)
	add_child(root)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	root.add_child(_stage)
	_build_caption(root)
	_build_skip(root)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cover)
	create_tween().tween_property(_cover, "color:a", 0.0, FADE)
	if _shots.is_empty():
		_finish.call_deferred()
		return
	_next_shot()


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


## Фон заполняет экран, обрезаясь по краям. Возвращает масштаб и левый верхний угол фона.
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


# --- Текст ---------------------------------------------------------------------------------------

func _build_caption(root: Control) -> void:
	var inset := SafeArea.insets(get_viewport())
	_caption = PanelContainer.new()
	_caption.anchor_left = 0.0
	_caption.anchor_right = 1.0
	_caption.anchor_top = 1.0
	_caption.anchor_bottom = 1.0
	_caption.offset_left = 24
	_caption.offset_right = -24
	_caption.offset_bottom = -inset.y - 28
	_caption.offset_top = _caption.offset_bottom - 250
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.8)
	sb.border_color = Color(GOLD, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(24)
	sb.shadow_color = Color(GOLD, 0.18)
	sb.shadow_size = 14
	_caption.add_theme_stylebox_override("panel", sb)
	root.add_child(_caption)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(row)
	_face = TextureRect.new()
	_face.custom_minimum_size = Vector2(104, 104)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 24)
	_name.add_theme_color_override("font_color", GOLD)
	col.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 30)
	_text.add_theme_constant_override("line_spacing", 4)
	_text.custom_minimum_size = Vector2(0, 124)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(_text)
	_more = Label.new()
	_more.text = "▼"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_font_size_override("font_size", 20)
	_more.add_theme_color_override("font_color", GOLD)
	_more.modulate.a = 0.0
	col.add_child(_more)


func _build_skip(root: Control) -> void:
	var inset := SafeArea.insets(get_viewport())
	_skip = Button.new()
	_skip.text = tr("Пропустить ▸▸")
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_right = -16
	_skip.offset_left = -260
	_skip.offset_top = inset.x
	_skip.offset_bottom = inset.x + 64
	_skip.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.modulate.a = 0.0
	_skip.pressed.connect(_finish)
	root.add_child(_skip)
	create_tween().tween_property(_skip, "modulate:a", 1.0, 0.4).set_delay(1.0)


func _show_text(shot: Dictionary) -> void:
	var speaker: Dictionary = Story.SPEAKERS.get(shot.get("speaker", ""), {})
	_face.visible = not speaker.is_empty()
	_name.visible = not speaker.is_empty()
	if not speaker.is_empty():
		_face.texture = load(speaker.face)
		_name.text = tr(speaker.name)
	_text.text = tr(shot.text)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if not speaker.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	_text.visible_ratio = 0.0
	_more.modulate.a = 0.0
	var chars := _text.text.length()
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, chars / TYPE_SPEED).set_delay(0.35)
	_typing.tween_callback(_typed)
	# Время на чтение после печати: чем длиннее текст, тем дольше.
	_wait = clampf(1.6 + chars * 0.03, 2.4, 5.5)
	var anim: float = shot.get("_anim", 0.0)
	_wait = maxf(_wait, anim - chars / TYPE_SPEED)
	_caption.modulate.a = 0.0
	create_tween().tween_property(_caption, "modulate:a", 1.0, 0.3)


func _typed() -> void:
	_typing = null
	var tw := _more.create_tween().set_loops(0)
	tw.tween_property(_more, "modulate:a", 1.0, 0.4)
	tw.tween_property(_more, "modulate:a", 0.25, 0.4)
	_more.set_meta("tw", tw)


func _process(delta: float) -> void:
	_t += delta
	_spin_beams()
	if _leaving or _index < 0 or _typing != null or not autoplay:
		return
	_wait -= delta
	if _wait <= 0.0:
		_next_shot()


func _on_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if not tap or _leaving:
		return
	if _typing != null:
		_typing.kill()
		_text.visible_ratio = 1.0
		_typed()
		_wait = maxf(_wait * 0.6, 1.2)
	else:
		_next_shot()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.is_action("ui_cancel"):
			_finish()
		elif event.is_action("ui_accept"):
			var e := InputEventMouseButton.new()
			e.pressed = true
			e.button_index = MOUSE_BUTTON_LEFT
			_on_input(e)


# --- Кадры ---------------------------------------------------------------------------------------

func _next_shot() -> void:
	if _leaving:
		return
	_index += 1
	if _index >= _shots.size():
		_finish()
		return
	var shot: Dictionary = _shots[_index].duplicate()
	var old := _shot
	_beams.clear()
	_shot = Control.new()
	_shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shot.modulate.a = 0.0
	_stage.add_child(_shot)
	shot["_anim"] = _build_shot(shot)
	var tw := create_tween()
	tw.tween_property(_shot, "modulate:a", 1.0, FADE if old else 0.3)
	if old:
		tw.tween_callback(old.queue_free)
	_show_text(shot)
	if _more.has_meta("tw"):
		(_more.get_meta("tw") as Tween).kill()
		_more.remove_meta("tw")


## Собрать кадр. Возвращает, сколько длится его анимация (кадр не уйдёт раньше).
func _build_shot(shot: Dictionary) -> float:
	var s := _size()
	var hz := _horizon_y()
	var u := _unit()
	var anim := 0.0
	# Фон медленно наплывает (камера чуть приближается).
	var bg := TextureRect.new()
	bg.texture = load("res://art/story/bg_%s.jpg" % shot.get("bg", "ch0"))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.pivot_offset = Vector2(s.x / 2.0, hz)
	_shot.add_child(bg)
	create_tween().tween_property(bg, "scale", Vector2(1.07, 1.07), 12.0).set_trans(Tween.TRANS_SINE)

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
		_add_actor(a[0], Vector2(s.x * a[1], s.y * a[2]), a[3])
	if has_boss:
		anim = maxf(anim, _add_boss(shot.boss, Vector2(s.x * (0.64 if tower != "" else 0.5), hz - 300), shot.get("sink", false)))
	if shot.has("chapter") or shot.has("title") or shot.get("logo", false):
		_add_title(shot)
	if shot.get("shake", false):
		_shake()
	return anim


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


func _glow(center: Vector2, radius: float, color: Color) -> TextureRect:
	var g := _tex_rect(GLOW, Vector2(radius, radius) * 2.0, center)
	g.modulate = color
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = add
	return g


## Маяк, стоящий основанием на точке base. kind: lit / dark / lightup.
func _add_tower(kind: String, base: Vector2, scale: float) -> float:
	var size := Vector2(TOWER_LIT.get_size()) / TOWER_PX * scale
	var pos := Vector2(base.x - size.x / 2.0, base.y - size.y * TOWER_BASE)
	_lamp = pos + Vector2(size.x / 2.0, size.y * TOWER_LAMP)
	var halo := _glow(_lamp, 260 * scale, Color(1, 0.8, 0.4, 0.55))
	_shot.add_child(halo)
	for lit in [false, true]:
		var t := TextureRect.new()
		t.texture = TOWER_LIT if lit else TOWER_DARK
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.size = size
		t.position = pos
		_shot.add_child(t)
		if lit:
			t.visible = kind != "dark"
			if kind == "lightup":
				t.modulate.a = 0.0
				halo.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_interval(1.2)
				tw.tween_callback(Sound.play.bind("levelup"))
				tw.tween_property(t, "modulate:a", 1.0, 0.5)
				tw.parallel().tween_property(halo, "modulate:a", 0.55, 0.5)
	if kind == "dark":
		halo.visible = false
		return 0.0
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 2:
		var b := TextureRect.new()
		b.texture = BEAM
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.material = add
		var length := _size().length() * 0.9
		b.size = Vector2(length, length * 0.42)
		b.pivot_offset = Vector2(0, b.size.y / 2.0)
		b.position = _lamp - b.pivot_offset
		_shot.add_child(b)
		_beams.append(b)
		if kind == "lightup":
			b.self_modulate.a = 0.0
			create_tween().tween_property(b, "self_modulate:a", 1.0, 0.5).set_delay(1.2)
	_spin_beams()
	return 2.4 if kind == "lightup" else 0.0


## Два луча медленно вращаются вокруг фонаря, как на заставке.
func _spin_beams() -> void:
	if _beams.is_empty():
		return
	var a := _t * 0.55 - 0.6
	for i in _beams.size():
		var ang := a + PI * i
		var b := _beams[i]
		var dir := Vector2(cos(ang), sin(ang) * 0.35)
		b.rotation = dir.angle()
		b.scale = Vector2(0.5 + 0.5 * dir.length(), 0.8 + 0.5 * maxf(sin(ang), 0.0))
		b.modulate.a = clampf(0.35 + 0.35 * sin(ang), 0.05, 0.8)


## Ряд из 10 маячков вдоль горизонта; от from до to они по одному загораются (или гаснут).
func _add_row(r: Array, hz: float, u: float) -> float:
	var from: int = r[0]
	var to: int = r[1]
	var s := _size()
	var n := Story.CHAPTER_COUNT
	var scale := 0.11 * u
	var size := Vector2(TOWER_LIT.get_size()) / TOWER_PX * scale
	var lamps: Array[Array] = []
	for i in n:
		var x := s.x * (0.07 + 0.86 * i / float(n - 1))
		# Ряд чуть уходит вдаль: крайние маячки ниже и крупнее, будто ближе к зрителю.
		var far := 1.0 - absf(i / float(n - 1) - 0.5) * 0.5
		var sz := size * (1.15 - 0.3 * far)
		var pos := Vector2(x - sz.x / 2.0, hz + 10 * u * (1.0 - far) - sz.y * TOWER_BASE + 4)
		var lamp := pos + Vector2(sz.x / 2.0, sz.y * TOWER_LAMP)
		var halo := _glow(lamp, sz.x * 0.9, Color(1, 0.8, 0.4, 0.8))
		_shot.add_child(halo)
		var dark := TextureRect.new()
		dark.texture = TOWER_DARK
		var lit := TextureRect.new()
		lit.texture = TOWER_LIT
		for t in [dark, lit]:
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.size = sz
			t.position = pos
			_shot.add_child(t)
		var on := i < from
		lit.modulate.a = 1.0 if on else 0.0
		halo.modulate.a = 1.0 if on else 0.0
		lamps.append([lit, halo])
	# Анимация: загораются слева направо, гаснут справа налево (первый — наш маяк — не гаснет).
	var order: Array = range(from, to) if to > from else range(from - 1, to - 1, -1)
	var delay := 0.9
	for i in order:
		var on := to > from
		var tw := create_tween()
		tw.tween_interval(delay)
		if on:
			tw.tween_callback(Sound.play.bind("xp", -4.0))
		tw.tween_property(lamps[i][0], "modulate:a", 1.0 if on else 0.0, 0.35)
		tw.parallel().tween_property(lamps[i][1], "modulate:a", 1.0 if on else 0.0, 0.35)
		if on:
			tw.parallel().tween_property(lamps[i][1], "scale", Vector2(1.8, 1.8), 0.2)
			tw.tween_property(lamps[i][1], "scale", Vector2.ONE, 0.3)
		delay += 0.35 if absi(to - from) > 2 else 0.6
	return delay + 0.8


## Пары красных глаз мерцают в темноте над морем и у воды.
func _add_eyes(count: int, hz: float) -> void:
	var s := _size()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 11
	for i in count:
		var c := Vector2(rnd.randf_range(0.06, 0.94) * s.x, rnd.randf_range(hz - 380, hz + 360))
		var sz := rnd.randf_range(9.0, 16.0)
		for side in [-1, 1]:
			var e := _glow(c + Vector2(side * sz * 1.1, 0), sz, EYE_RED)
			e.modulate.a = 0.0
			_shot.add_child(e)
			var tw := e.create_tween().set_loops(0)
			tw.tween_interval(rnd.randf_range(0.2, 1.8) if side < 0 else 0.2)
			tw.tween_property(e, "modulate:a", 1.0, 0.4)
			tw.tween_interval(rnd.randf_range(1.0, 2.5))
			tw.tween_property(e, "modulate:a", 0.0, 0.12)
			tw.tween_property(e, "modulate:a", 1.0, 0.12)
			tw.tween_interval(rnd.randf_range(0.6, 1.6))
			tw.tween_property(e, "modulate:a", 0.0, 0.5)


## Герой или тварь: всплывает и покачивается на волнах.
func _add_actor(sprite: String, center: Vector2, px: float) -> void:
	var a := _tex_rect(load("res://art/sprites/%s.svg" % sprite), Vector2(px, px), center)
	a.add_child(_glow_child(px, Color(0.5, 0.9, 1.0, 0.35)))
	_shot.add_child(a)
	a.modulate.a = 0.0
	a.position.y += 40
	var tw := create_tween()
	tw.tween_property(a, "modulate:a", 1.0, 0.6).set_delay(0.3)
	tw.parallel().tween_property(a, "position:y", a.position.y - 40, 0.8).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bob := a.create_tween().set_loops(0)
	bob.tween_property(a, "rotation", 0.08, 1.3).set_trans(Tween.TRANS_SINE)
	bob.tween_property(a, "rotation", -0.08, 1.3).set_trans(Tween.TRANS_SINE)


func _glow_child(px: float, color: Color) -> TextureRect:
	var g := _glow(Vector2(px, px) / 2.0, px * 0.8, color)
	g.show_behind_parent = true
	return g


## Босс главы поднимается из моря (или тонет в финале), под ним имя.
func _add_boss(kind: String, center: Vector2, sink: bool) -> float:
	var k: Dictionary = Boss.KINDS[kind]
	var px := 360.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = center
	_shot.add_child(holder)
	var theme_col: Color = Nights.CHAPTERS[_boss_chapter(kind)].theme.foam
	holder.add_child(_glow(Vector2.ZERO, px * 1.1, Color(theme_col, 0.5)))
	holder.add_child(_glow(Vector2.ZERO, px * 0.6, Color(1, 0.3, 0.3, 0.35)))
	var body := _tex_rect(load(k.texture), Vector2(px, px), Vector2.ZERO)
	holder.add_child(body)
	var name := Label.new()
	name.text = tr(k.title)
	name.theme_type_variation = &"TitleLabel"
	name.add_theme_font_size_override("font_size", 40)
	name.add_theme_color_override("font_color", Color(1, 0.55, 0.5))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.size = Vector2(500, 60)
	name.position = Vector2(-250, px * 0.5 + 6)
	holder.add_child(name)
	var bob := body.create_tween().set_loops(0)
	bob.tween_property(body, "position:y", body.position.y - 12, 1.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(body, "position:y", body.position.y + 12, 1.4).set_trans(Tween.TRANS_SINE)
	if sink:
		# Финал: Левиафан опускается в пучину и гаснет.
		var tw := create_tween()
		tw.tween_interval(0.8)
		tw.tween_callback(Sound.play.bind("slam"))
		tw.tween_property(holder, "position:y", center.y + 420, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "modulate:a", 0.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "rotation", 0.25, 2.6)
		return 3.6
	holder.modulate.a = 0.0
	holder.scale = Vector2(0.6, 0.6)
	holder.position.y += 200
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(Sound.play.bind("warning", -6.0))
	tw.tween_property(holder, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(holder, "position:y", center.y, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return 1.8


func _boss_chapter(kind: String) -> int:
	for i in Nights.CHAPTERS.size():
		if Nights.CHAPTERS[i].boss == kind:
			return i
	return 0


## «Глава N», название крупно (или логотип игры) вверху кадра.
func _add_title(shot: Dictionary) -> void:
	var s := _size()
	var top := SafeArea.insets(get_viewport()).x + 90
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	box.position = Vector2(20, top)
	box.size = Vector2(s.x - 40, 0)
	_shot.add_child(box)
	if shot.get("logo", false):
		var logo_tex: Texture2D = TITLE_RU if Lang.is_ru() else TITLE_EN
		var w := s.x * 0.92
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(w, w * logo_tex.get_height() / logo_tex.get_width())
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(logo)
		_pop(logo, 0.4)
		return
	if shot.has("chapter"):
		var ch := _label(tr("Глава %d") % shot.chapter, 30, Color(0.75, 0.93, 1.0))
		box.add_child(ch)
		_pop(ch, 0.25)
	if shot.has("title"):
		var t := _label(tr(shot.title), 68, GOLD)
		t.theme_type_variation = &"TitleLabel"
		t.add_theme_font_size_override("font_size", 68)
		t.add_theme_color_override("font_shadow_color", Color(1, 0.6, 0.15, 0.5))
		t.add_theme_constant_override("shadow_outline_size", 22)
		t.add_theme_constant_override("shadow_offset_x", 0)
		t.add_theme_constant_override("shadow_offset_y", 0)
		box.add_child(t)
		_pop(t, 0.45)
	if shot.has("subtitle"):
		var sub := _label(tr(shot.subtitle), 32, Color(1, 0.95, 0.85))
		box.add_child(sub)
		_pop(sub, 0.7)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _pop(c: Control, delay: float) -> void:
	c.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.5)


## Удар: кадр трясётся, телефон вибрирует.
func _shake() -> void:
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(Settings.vibrate.bind(120, 0.8))
	for i in 10:
		var amp := 14.0 * (1.0 - i / 10.0)
		tw.tween_property(_stage, "position", Vector2(randf_range(-amp, amp), randf_range(-amp, amp)), 0.04)
	tw.tween_property(_stage, "position", Vector2.ZERO, 0.05)


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	if _typing:
		_typing.kill()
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
