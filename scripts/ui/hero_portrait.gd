class_name HeroPortrait
extends Control
## Герой в полный рост с живой анимацией: картинку двигает шейдер shaders/portrait_<id>.gdshader,
## поверх светятся отдельные слои (мыши, ноты, рыбки, сердце) и поднимаются искры.
## Картинки и слои лежат в art/heroes/portrait/<id>/, размер картинки 636x948.

const SIZE := Vector2(636, 948)
const FOUNT := {"keeper": [330.0, 225.0], "lamp": [324.0, 172.0]}  ## центр и ширина фонтана искр, если круг не по центру
const GLOW := preload("res://art/fx/glow.tres")
## Слои: [имя файла, x, y, ширина, высота] в координатах картинки.
const LAYERS := {
	"witch": [["bat0", 340.5, 28.5, 92, 64], ["bat1", 448.5, 93.8, 81, 59], ["bat2", 157.5, 102.8, 74, 56], ["bat3", 429.0, 156.0, 134, 78], ["bat4", 134.2, 198.8, 95, 68], ["bat5", 471.0, 283.5, 71, 58]],
	"siren": [["fish0", 453.0, 148.5, 70, 52], ["fish1", 160.5, 419.2, 74, 56], ["fish2", 448.5, 448.5, 85, 64], ["note0", 169.5, 181.5, 42, 54], ["note1", 189.0, 148.5, 50, 55], ["arcs", 108.0, 95.2, 122, 212]],
	"keeper": [["gull0", 417.8, 186.0, 93, 49], ["gull1", 475.5, 168.8, 52, 38], ["gull2", 463.5, 229.5, 56, 37], ["s0", 210.8, 152.2, 49, 50], ["s1", 197.2, 181.5, 38, 40], ["s2", 158.2, 441.8, 52, 55], ["s3", 186.0, 422.2, 37, 38], ["s4", 423.8, 425.2, 41, 43]],
	"mechanic": [["b0", 146.2, 111.0, 62, 80], ["b1", 135.8, 389.2, 61, 85], ["b2", 430.5, 448.5, 70, 77], ["n0", 195.8, 144.8, 57, 56], ["n1", 435.0, 408.8, 59, 58], ["n2", 144.0, 479.2, 45, 46], ["s0", 127.5, 162.0, 48, 47], ["s1", 185.2, 373.5, 47, 44], ["s2", 480.8, 396.0, 47, 47]],
	"lamp": [["f0", 177.0, 269.2, 52, 65], ["f1", 471.8, 210.8, 66, 81], ["f2", 210.0, 675.8, 54, 74], ["s0", 465.0, 188.2, 46, 50], ["s2", 186.8, 393.0, 42, 44], ["s3", 378.0, 409.5, 43, 45], ["s4", 495.8, 526.5, 52, 56]],
	"twins": [["heart", 267.8, 183.8, 108, 97], ["s0", 286.5, 86.2, 44, 50], ["s1", 318.0, 118.5, 35, 38], ["s4", 314.2, 600.0, 44, 48], ["s5", 293.2, 699.0, 37, 40]],
}
const SPARK := {"witch": [Color(0.75, 0.6, 1.0), Color(1.0, 0.45, 0.85)], "siren": [Color(0.35, 0.95, 0.85), Color(0.35, 0.95, 0.85)],
	"twins": [Color(1.0, 0.35, 0.78), Color(0.62, 0.82, 1.0)],
	"keeper": [Color(1.0, 0.78, 0.35), Color(0.31, 0.94, 0.82)], "mechanic": [Color(0.43, 0.84, 1.0), Color(1.0, 0.6, 0.3)],
	"lamp": [Color(1.0, 0.63, 0.19), Color(0.71, 1.0, 0.35)]}

var hero := "witch"
var locked := false

var _base: Control
var _fx: Control
var _tex: Texture2D
var _layers: Array = []
var _t := 0.0
var _seed: Array = []
var _stars := 0  ## сколько слоёв-звёздочек (s*) в конце списка: они мерцают по своему номеру


static func has(id: String) -> bool:
	return LAYERS.has(id)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = load("res://art/heroes/portrait/%s/base.png" % hero)
	for l in LAYERS[hero]:
		_layers.append([load("res://art/heroes/portrait/%s/%s.png" % [hero, l[0]]), l])
		if (l[0] as String).begins_with("s"):
			_stars += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 34:
		_seed.append([rng.randf() * TAU, 0.25 + rng.randf() * 0.75, rng.randf(), 120.0 + rng.randf() * 320.0, 1.0 + rng.randf() * 2.2, rng.randf() * TAU])
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/portrait_%s.gdshader" % hero)
	mat.set_shader_parameter("locked", 1.0 if locked else 0.0)
	_base.material = mat
	_base.draw.connect(func(): _base.draw_texture_rect(_tex, _rect(), false))
	add_child(_base)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = add
	_fx.draw.connect(_draw_fx)
	_fx.visible = not locked
	add_child(_fx)
	resized.connect(func(): _base.queue_redraw())


func _process(delta: float) -> void:
	_t += delta
	if _fx.visible and is_visible_in_tree():
		_fx.queue_redraw()


## Куда ложится картинка: вписана по высоте и ширине, по центру.
func _rect() -> Rect2:
	var k := minf(size.x / SIZE.x, size.y / SIZE.y)
	return Rect2((size - SIZE * k) / 2.0, SIZE * k)


func _draw_fx() -> void:
	var r := _rect()
	var k := r.size.x / SIZE.x
	var ph := _t / 3.0 * TAU
	# Искры (у Сирены — пузырьки) поднимаются от круга под ногами.
	var cols: Array = SPARK[hero]
	for i in _seed.size():
		var s: Array = _seed[i]
		var u := fposmod(_t / 3.0 + s[2], 1.0)
		var at := Vector2(float(FOUNT.get(hero, [318.0])[0]) + cos(s[0]) * s[1] * float(FOUNT.get(hero, [0, 235.0])[1]) + sin(ph + s[5]) * 8.0, 866.0 + sin(s[0]) * s[1] * 38.0 - u * s[3])
		var al := pow(sin(u * PI), 1.3) * 0.8
		var col: Color = cols[0] if (at.x < 318.0 or hero != "twins") and (i % 3 != 0 or hero == "siren" or hero == "twins") else cols[1]
		if hero == "siren":
			_fx.draw_arc(r.position + at * k, (2.0 + s[4] * 1.6) * k, 0.0, TAU, 12, Color(col, al), 1.2, true)
		else:
			_fx.draw_circle(r.position + at * k, s[4] * 2.6 * k, Color(col, al * 0.35))
			_fx.draw_circle(r.position + at * k, s[4] * 0.9 * k, Color(1, 1, 1, al))
	if hero == "lamp":
		_draw_fireflies(r, k, ph)
	for i in _layers.size():
		var tex: Texture2D = _layers[i][0]
		var l: Array = _layers[i][1]
		var name: String = l[0]
		var c := Vector2(l[1] + l[3] / 2.0, l[2] + l[4] / 2.0)
		var off := Vector2.ZERO
		var sc := Vector2.ONE
		var rot := 0.0
		var al := 1.0
		var reps := 1
		if name.begins_with("bat"):
			var big: bool = l[3] > 100
			var flap := sin(ph * (3.0 if big else 4.0) + i * 1.3)
			off = Vector2(sin(ph + i * 1.7) * (4.0 if big else 10.0) + sin(ph + i) * 3.0, cos(ph + i * 2.3) * (5.0 if big else 8.0) - flap * 1.5)
			sc = Vector2(1.0 - 0.16 * (flap * 0.5 + 0.5), 1.0 + 0.07 * flap)
			rot = deg_to_rad(sin(ph + i) * (4.0 if big else 9.0))
			reps = 2
		elif name.begins_with("fish"):
			off = Vector2(sin(ph + i * 1.9) * (11.0 + i * 2.0), cos(ph + i * 2.4) * 6.0)
			sc = Vector2(1.0 + 0.06 * sin(ph * 3.0 + i), 1.0)
		elif name.begins_with("note"):
			for j in 2:
				var u := fposmod(_t / 3.0 + (i + j * 2) * 0.25, 1.0)
				var o := Vector2(-22.0 * u + sin(ph + i * 2.0) * 5.0 - 21.0 * j, 22.0 - 60.0 * u - 15.0 * j)
				_layer(tex, r, k, c + o, Vector2.ONE * (0.8 + 0.35 * u), sin(ph + i) * 0.22, minf(1.0, pow(sin(u * PI), 0.8) * 1.15))
			continue
		elif name == "arcs":
			for j in 2:
				var u := fposmod(_t / 3.0 * 2.0 + j * 0.5, 1.0)
				var pivot := Vector2(251, 214)
				var s := 0.8 + 0.32 * u
				_layer(tex, r, k, pivot + (c - pivot) * s, Vector2.ONE * s, 0.0, minf(1.0, sin(u * PI) * 1.15))
			continue
		elif name.begins_with("gull"):
			var gf := sin(ph * 3.0 + i * 1.4)
			off = Vector2(sin(ph + i * 2.1) * 10.5, cos(ph + i * 1.3) * 6.0 - gf * 1.5)
			sc = Vector2(1.0, 1.0 - 0.28 * (gf * 0.5 + 0.5))
			rot = sin(ph + i) * 0.08
			reps = 2
		elif hero == "mechanic" and name.begins_with("b"):
			# Молнии-болты мигают и дёргаются ступеньками, как разряд.
			var stp := floorf(_t * 8.0 + i * 2.3)
			var on := 1.0 if _rnd(stp + i * 31.0) > 0.3 else 0.25
			off = Vector2((_rnd(stp * 3.0 + i) - 0.5) * 3.8, sin(ph + i * 2.0) * 3.0)
			_layer(tex, r, k, c + off, sc, (_rnd(stp + i) - 0.5) * 0.12, on)
			_layer(tex, r, k, c + off, sc, 0.0, on * 0.7)
			continue
		elif hero == "mechanic" and name.begins_with("n"):
			var ni := i - 3
			off = Vector2(sin(ph + ni * 2.1) * 3.8, cos(ph + ni * 1.3) * 6.0)
			rot = ph * (1.0 if ni % 2 == 1 else -1.0)
		elif name.begins_with("f"):
			# Парящие огни Фонарщицы: плавно плывут и тянутся, без рывков.
			var fk := 1.0 + 0.10 * sin(ph * 2.0 + i * 2.1) + 0.05 * sin(ph * 5.0 + i)
			off = Vector2(sin(ph + i * 1.3 + 1.0) * 3.8, sin(ph + i * 2.1) * 7.5)
			_layer(tex, r, k, c + off, Vector2(1.0 / sqrt(fk), fk), sin(ph * 2.0 + i) * 0.07, 1.0)
			_layer(tex, r, k, c + off, Vector2.ONE, 0.0, 0.45)
			continue
		elif name == "heart":
			var hu := fposmod(_t, 1.0)
			var beat := exp(-pow((hu - 0.08) / 0.05, 2.0)) + 0.7 * exp(-pow((hu - 0.28) / 0.06, 2.0))
			off = Vector2(0, sin(ph) * 3.0)
			sc = Vector2.ONE * (1.0 + 0.16 * beat)
			reps = 2
		else:
			var si := i if hero == "twins" else i - (_layers.size() - _stars)
			var tw := 0.5 + 0.5 * sin(ph * (1 + si % 2) + si * 1.7)
			sc = Vector2.ONE * ((0.6 + 0.6 * tw) if hero == "lamp" else (0.5 + 0.8 * tw))
			rot = tw * (0.5 if hero == "lamp" else 0.6)
			al = minf(1.0, 0.25 + 0.9 * tw)
		for n in reps:
			_layer(tex, r, k, c + off, sc, rot, al)


func _layer(tex: Texture2D, r: Rect2, k: float, center: Vector2, sc: Vector2, rot: float, al: float) -> void:
	_fx.draw_set_transform(r.position + center * k, rot, sc * k)
	_fx.draw_texture_rect(tex, Rect2(-tex.get_size() / 2.0, tex.get_size()), false, Color(1, 1, 1, al))
	_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _rnd(i: float) -> float:
	return fposmod(sin(i * 127.1 + 3.3) * 43758.5453, 1.0)


## Светлячки Фонарщицы по-настоящему летают: каждый по своей петле вокруг неё и мигает.
func _draw_fireflies(r: Rect2, k: float, ph: float) -> void:
	for i in 16:
		var sp := float(i % 3 + 1)
		var a := ph * sp * (1.0 if i % 2 == 1 else -1.0) + _rnd(i + 400.0) * TAU
		var rx := 128.0 + _rnd(i + 410.0) * 142.0
		var ry := 45.0 + _rnd(i + 420.0) * 52.0
		var cy := 248.0 + _rnd(i + 430.0) * 390.0
		var at := Vector2(324.0 + cos(a) * rx + sin(ph * 2.0 + i) * 7.5, cy + sin(a) * ry + sin(ph + i * 1.7) * 10.5)
		var bl := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(ph * (2 + i % 2) + i * 2.4), 2.0)
		var front := 1.0 if sin(a) > -0.2 else 0.35
		var rs := (15.0 * front + 4.5) * k
		_fx.draw_texture_rect(GLOW, Rect2(r.position + at * k - Vector2(rs, rs), Vector2(rs, rs) * 2.0), false, Color(0.78, 1.0, 0.42, bl * front))
		_fx.draw_circle(r.position + at * k, 1.8 * k * (0.6 + 0.4 * front), Color(1.0, 1.0, 0.9, bl * front))
