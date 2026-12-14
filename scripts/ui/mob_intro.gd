class_name MobIntro
extends CanvasLayer
## Обучение по ходу вылазки. Когда игрок впервые встречает врага, бой замирает, свет падает
## на этого врага, и рядом три короткие строки: чем опасен, чем слаб и строка истории.
## Так же рассказывает о вещах самой игры (TOPICS): первая искра опыта.
## Каждая табличка показывается один раз за всю игру (SaveData.seen_mobs).
## Закрывается только касанием (сама не исчезает), но не раньше MIN_TIME секунд: случайное касание не пропустит текст.

signal closed

const MIN_TIME := 0.7
const SETTLE := 0.45  ## пока камера доезжает, текст ещё может сменить сторону
const GOLD := Color(1.0, 0.84, 0.4)
const CYAN := Color(0.37, 0.9, 1.0)
const BAD := Color(1.0, 0.48, 0.42)
const GOOD := Color(0.44, 0.94, 0.78)
const COLORS := {"bad": BAD, "good": GOOD, "gold": GOLD, "cyan": CYAN}

## Что сказать о враге. bad_word и good_word отдельно: «Опасна» и «Слаба» у медузы.
const MOBS := {
	"crab": {"name": "Краб", "bad_word": "Опасен", "good_word": "Слаб",
		"bad": "идёт стаей и бьёт вблизи.",
		"good": "медленный. Не стойте на месте, и он не догонит.",
		"story": "Раньше крабы боялись света маяка. Теперь маяк погас."},
	"jellyfish": {"name": "Медуза", "bad_word": "Опасна", "good_word": "Слаба",
		"bad": "быстрая, плывёт рывками.",
		"good": "хрупкая, а после рывка замирает.",
		"story": "В её куполе тлеет украденный свет."},
	"crab_king": {"name": "Краб-король", "bad_word": "Опасен", "good_word": "Слаб", "boss": true,
		"bad": "быстрый, удар снимает два сердца.",
		"good": "бьёт только вблизи. Держите дистанцию и кружите.",
		"story": "Сторожит проход в Глубь с той ночи, как погас маяк."},
	"squid": {"name": "Кальмар", "bad_word": "Опасен", "good_word": "Слаб",
		"bad": "держится поодаль и плюётся чернилами.",
		"good": "хрупкий. Подойдите ближе, и он не успеет отплыть.",
		"story": "Чернилами он гасит то, что ещё светится."},
	"puffer": {"name": "Рыба-ёж", "bad_word": "Опасна", "good_word": "Слаба",
		"bad": "погибая, разбрасывает шипы во все стороны.",
		"good": "медленная. Бейте издалека и не стойте рядом.",
		"story": "Раздулась от света, который проглотила."},
	"angler": {"name": "Удильщик", "bad_word": "Опасен", "good_word": "Слаб",
		"bad": "в темноте почти невидим, виден только огонёк.",
		"good": "рядом с вами проявляется, и бить его легко.",
		"story": "Свой огонёк он тоже у кого-то отнял."},
	"serpent": {"name": "Морской змей", "bad_word": "Опасен", "good_word": "Слаб", "boss": true,
		"bad": "замирает, сжимается и бросается по прямой.",
		"good": "бросок виден заранее. Отойдите вбок, и он промахнётся.",
		"story": "Свернулся вокруг пути к башне и не спит."},
	"kraken": {"name": "Кракен", "bad_word": "Опасен", "good_word": "Слаб", "boss": true,
		"bad": "бьёт щупальцем издалека, а ослабев, зовёт кальмаров.",
		"good": "круг удара маленький: шаг в сторону, и щупальце мимо.",
		"story": "Спал на погасшем огне. Вы его разбудили."},
}

## Таблички не о врагах. lines: значок, цвет, выделенное слово, пояснение.
const TOPICS := {
	"spark": {"tag": "ИСКРА СВЕТА", "name": "Опыт",
		"lines": [["gem", "good", "Подбирайте искры", "они падают из побеждённых врагов."],
			["bar", "gold", "Полоса сверху", "заполнится, и вы выберете улучшение.", false]],
		"story": "Это свет, который тварь унесла с собой."},
}

const SHADER := """shader_type canvas_item;
uniform vec2 screen = vec2(720.0, 1560.0);
uniform vec2 at = vec2(360.0, 600.0);
uniform float r = 90.0;
uniform vec4 box = vec4(-9999.0, -9999.0, 0.0, 0.0);
uniform float open = 1.0;
uniform vec4 glow : source_color = vec4(1.0, 0.84, 0.4, 1.0);
void fragment() {
	vec2 px = UV * screen;
	float d = length(px - at) - r;
	// Второе светлое окно — скруглённая полоса (например, полоса опыта).
	vec2 q = abs(px - box.xy) - box.zw + vec2(box.w);
	float d2 = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - box.w;
	float shade = min(smoothstep(0.0, 70.0, d), smoothstep(0.0, 26.0, d2)) * 0.85;
	float pulse = 0.5 + 0.5 * sin(TIME * 3.0);
	float line = max(smoothstep(3.4, 1.4, abs(d)), smoothstep(3.4, 1.4, abs(d2)));
	float halo = max(exp(-abs(d) * 0.07), exp(-abs(d2) * 0.12)) * (0.22 + 0.14 * pulse);
	float light = clamp(line + halo, 0.0, 1.0);
	vec3 col = mix(vec3(0.008, 0.02, 0.045), glow.rgb, light);
	COLOR = vec4(col, max(shade, light * 0.95) * open);
}"""

var _t := 0.0
var _closing := false
var _root: Control
var _mat: ShaderMaterial
var _box: VBoxContainer
var _tick: _Tick
var _who: Node2D
var _focus := Vector2.ZERO
var _radius := 90.0
var _below := true


static func knows(kind: String) -> bool:
	return MOBS.has(kind) or TOPICS.has(kind)


## Нужно ли рассказать об этом: о нём есть что сказать и игрок этого ещё не видел.
static func wanted(kind: String) -> bool:
	return knows(kind) and not SaveData.seen_mobs.has(kind)


## Табличка в общем виде: пометка, имя, строки и история.
static func _info_of(kind: String) -> Dictionary:
	if TOPICS.has(kind):
		return TOPICS[kind]
	var m: Dictionary = MOBS[kind]
	return {"tag": "ВОЖАК" if m.get("boss", false) else "НОВЫЙ ВРАГ", "name": m.name,
		"lines": [["bad", "bad", m.bad_word, m.bad], ["good", "good", m.good_word, m.good]], "story": m.story}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


## Показать табличку. who — о ком или о чём речь, radius — радиус светлого круга на экране,
## box — ещё одно светлое окно (прямоугольник на экране), если нужно.
func open(kind: String, who: Node2D, radius: float, box_rect := Rect2()) -> void:
	_who = who
	var focus := who.get_global_transform_with_canvas().origin
	var info := _info_of(kind)
	var screen := get_viewport().get_visible_rect().size
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("screen", screen)
	_mat.set_shader_parameter("at", focus)
	_mat.set_shader_parameter("r", radius)
	if box_rect.size.x > 0.0:
		var c := box_rect.get_center()
		_mat.set_shader_parameter("box", Vector4(c.x, c.y, box_rect.size.x / 2.0, box_rect.size.y / 2.0))
	dim.material = _mat
	_root.add_child(dim)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.position = Vector2(54, 0)
	box.size = Vector2(screen.x - 108.0, 0)
	_root.add_child(box)
	var tag := Label.new()
	tag.text = tr(info.tag)
	tag.add_theme_font_size_override("font_size", 25)
	tag.add_theme_color_override("font_color", CYAN)
	box.add_child(tag)
	var name_l := Label.new()
	name_l.theme_type_variation = &"TitleLabel"
	name_l.text = tr(info.name)
	name_l.add_theme_font_size_override("font_size", 64)
	name_l.add_theme_color_override("font_color", GOLD)
	box.add_child(name_l)
	for l: Array in info.lines:
		box.add_child(_gap(20))
		box.add_child(_line(tr(l[2]), tr(l[3]), COLORS[l[1]], l[0], 32, l.size() < 5))
	box.add_child(_gap(26))
	box.add_child(_story(tr(info.story)))
	# Анемоня шепчет своё про этого врага: коротко и смешно.
	if Mascot.QUIPS.has(kind):
		box.add_child(_gap(22))
		box.add_child(_anya(tr(Mascot.QUIPS[kind])))

	var tap := Label.new()
	tap.text = tr("Коснитесь, чтобы продолжить")
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tap.add_theme_font_size_override("font_size", 26)
	tap.add_theme_color_override("font_color", Color(0.56, 0.65, 0.74))
	tap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tap.position.y = screen.y - 110.0
	tap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tap)

	_tick = _Tick.new()
	_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tick)
	_root.move_child(_tick, 1)
	_box = box
	_radius = radius
	_focus = focus
	_layout()

	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.25)
	Sound.play("warning", -12.0)
	SaveData.mark_seen(kind)
	Analytics.design("Intro:%s:%s" % ["Topic" if TOPICS.has(kind) else "Mob", kind.capitalize().replace(" ", "")])


## Текст встаёт туда, где врага нет: под кругом, а если враг внизу экрана — над ним.
## Камера ещё доезжает до героя или вожака, поэтому круг каждый кадр идёт за врагом.
func _layout() -> void:
	if is_instance_valid(_who):
		_focus = _who.get_global_transform_with_canvas().origin
	_mat.set_shader_parameter("at", _focus)
	var screen := get_viewport().get_visible_rect().size
	var h := _box.get_combined_minimum_size().y
	if _t < SETTLE:
		_below = _focus.y + _radius + 110.0 + h < screen.y - 150.0
	var top: float
	if _below:
		top = clampf(maxf(_focus.y + _radius + 110.0, screen.y * 0.5), 150.0, screen.y - 150.0 - h)
		_tick.from = Vector2(_focus.x, _focus.y + _radius + 6.0)
		_tick.to = Vector2(_focus.x, top - 14.0)
	else:
		top = clampf(_focus.y - _radius - 110.0 - h, 150.0, screen.y)
		_tick.from = Vector2(_focus.x, _focus.y - _radius - 6.0)
		_tick.to = Vector2(_focus.x, top + h + 14.0)
	_box.position.y = top
	_tick.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _box and not _closing:
		_layout()


func _input(event: InputEvent) -> void:
	if _t < MIN_TIME:
		return
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	if _root:
		tw.tween_property(_root, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		closed.emit()
		queue_free())


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Строка «значок + цветное слово + пояснение» (её же берёт подсказка при выборе улучшения).
static func line(word: String, text: String, color: Color, icon: String, font_size := 32, colon := true) -> Control:
	var m := MobIntro.new()
	var row := m._line(word, text, color, icon, font_size, colon)
	m.free()
	return row


func _line(word: String, text: String, color: Color, icon: String, font_size := 32, colon := true) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	var ic := _Icon.new()
	ic.kind = icon
	ic.color = color
	ic.custom_minimum_size = Vector2(44, 44)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_color_override("default_color", Color(0.9, 0.94, 0.98))
	l.text = "[color=#%s]%s%s[/color] %s" % [color.to_html(false), word, ":" if colon else "", text]
	row.add_child(l)
	return row


## Реплика маскота Анемони: портрет и розовое имя.
func _anya(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	row.add_child(Mascot.Face.new(84.0))
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_size_override("normal_font_size", 28)
	l.add_theme_color_override("default_color", Color(0.9, 0.94, 0.98))
	l.text = "[color=#%s]%s:[/color] %s" % [Mascot.PINK.to_html(false), tr(Mascot.NAME), text]
	row.add_child(l)
	return row


## Строка истории: тише, с наклоном и золотой чертой слева.
func _story(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	var bar := ColorRect.new()
	bar.color = Color(GOLD, 0.55)
	bar.custom_minimum_size = Vector2(3, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 27)
	l.add_theme_color_override("font_color", Color(0.66, 0.74, 0.83))
	var f := FontVariation.new()
	f.base_font = l.get_theme_default_font()
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	l.add_theme_font_override("font", f)
	row.add_child(l)
	return row


## Значок строки: треугольник с восклицанием, мишень, искра, полоса, галочка, ячейка, амулет, уровни.
class _Icon extends Control:
	var kind := "bad"
	var color := Color.WHITE

	func _draw() -> void:
		match kind:
			"bad":
				draw_polyline(PackedVector2Array([Vector2(22, 4), Vector2(41, 38), Vector2(3, 38), Vector2(22, 4)]), color, 3.5, true)
				draw_line(Vector2(22, 16), Vector2(22, 27), color, 4.0, true)
				draw_circle(Vector2(22, 32.5), 2.4, color)
			"good":
				draw_arc(Vector2(22, 22), 17.0, 0.0, TAU, 40, color, 3.5, true)
				draw_arc(Vector2(22, 22), 8.0, 0.0, TAU, 24, color, 3.5, true)
				draw_circle(Vector2(22, 22), 2.4, color)
			"gem":
				var g := PackedVector2Array([Vector2(22, 4), Vector2(36, 22), Vector2(22, 40), Vector2(8, 22)])
				draw_colored_polygon(g, Color(color, 0.2))
				g.append(g[0])
				draw_polyline(g, color, 3.5, true)
			"bar":
				draw_style_box(_frame(7, 3.5), Rect2(3, 15, 38, 14))
				draw_style_box(_fill(3), Rect2(8, 19, 17, 6))
			"check":
				draw_arc(Vector2(22, 22), 17.0, 0.0, TAU, 40, color, 3.5, true)
				draw_polyline(PackedVector2Array([Vector2(14, 22), Vector2(20, 28), Vector2(31, 16)]), color, 4.0, true)
			"weapon":
				draw_style_box(_frame(9, 3.5), Rect2(5, 5, 34, 34))
				draw_line(Vector2(14, 30), Vector2(30, 14), color, 3.5, true)
				draw_polyline(PackedVector2Array([Vector2(21, 14), Vector2(30, 14), Vector2(30, 23)]), color, 3.5, true)
			"amulet":
				for i in 10:
					draw_arc(Vector2(22, 22), 17.0, TAU * i / 10.0, TAU * (i + 0.55) / 10.0, 6, color, 3.5, true)
				draw_circle(Vector2(22, 22), 6.0, color)
			"levels":
				draw_style_box(_fill(4), Rect2(3, 18, 11, 8))
				draw_style_box(_fill(4), Rect2(17, 18, 11, 8))
				draw_style_box(_frame(4, 2.5), Rect2(31, 18, 11, 8))

	func _frame(r: int, w: float) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0)
		st.border_color = color
		st.set_border_width_all(int(ceil(w)))
		st.set_corner_radius_all(r)
		st.anti_aliasing = true
		return st

	func _fill(r: int) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = color
		st.set_corner_radius_all(r)
		return st


## Тонкая золотая черта от круга к тексту.
class _Tick extends Control:
	var from := Vector2.ZERO
	var to := Vector2.ZERO

	func _draw() -> void:
		var n := 12
		for i in n:
			var a := from.lerp(to, float(i) / n)
			var b := from.lerp(to, float(i + 1) / n)
			draw_line(a, b, Color(1.0, 0.84, 0.4, 1.0 - float(i) / n), 4.0, true)
