class_name StrataBand
extends Control
## Пласт морского дна между двумя главами на главном экране. Главы лежат слоями друг под другом:
## листаешь вниз — проходишь сквозь дно одной главы и выходишь к небу следующей. В пласте видны слои
## породы и то, что в них осталось: раковины, якорь, кости рыб, кристаллы. Сверху кромка в цвете
## верхней главы, снизу свисают сталактиты в цвете нижней. Посередине подпись главы, что лежит ниже.

const HEIGHT := 400.0
const FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const ROCK := Color(0.014, 0.026, 0.06)

var _upper := Color("4de6ff")
var _lower := Color("4de6ff")
var _caption := ""
var _title := ""
var _seed := 0
var _cap_font: FontVariation


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720, HEIGHT)
	_cap_font = FontVariation.new()
	_cap_font.base_font = ThemeDB.get_project_theme().default_font
	_cap_font.spacing_glyph = 4
	_cap_font.variation_embolden = 0.6


## Пласт между главой upper (сверху) и страницей lower (снизу; может быть бесконечной ночью).
func setup(upper: int, lower: int, caption: String, title: String) -> void:
	var last := Nights.CHAPTERS.size() - 1
	var key := upper * 100 + lower
	if key == _seed - 1 and caption.to_upper() == _caption and title == _title:
		return
	_seed = key + 1
	_upper = Nights.CHAPTERS[clampi(upper, 0, last)].theme.rim
	_lower = Nights.CHAPTERS[clampi(lower, 0, last)].theme.rim if lower <= last else Color("ffd56b")
	_caption = caption.to_upper()
	_title = title
	queue_redraw()


## Плавный шум по x: сумма трёх синусов со своими фазами для каждой линии.
func _wave(x: float, line: int, amp: float) -> float:
	var s := float(_seed * 7 + line * 13)
	return (sin(x * 0.011 + s) * 0.55 + sin(x * 0.027 + s * 1.7) * 0.3 + sin(x * 0.061 + s * 0.6) * 0.15) * amp


## Верхняя кромка дна: холмы и камни.
func _top(x: float) -> float:
	return 46.0 + _wave(x, 0, 26.0) + absf(sin(x * 0.045 + _seed)) * 10.0


## Нижняя кромка: свод пещеры со сталактитами.
func _bottom(x: float, rng_spikes: PackedFloat32Array) -> float:
	var y := HEIGHT - 64.0 + _wave(x, 9, 18.0)
	var i := 0
	while i < rng_spikes.size():
		var d := absf(x - rng_spikes[i])
		var w := rng_spikes[i + 2]
		if d < w:
			y += rng_spikes[i + 1] * pow(1.0 - d / w, 1.6)
		i += 3
	return minf(y, HEIGHT - 2.0)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 7919
	# Сталактиты: x, длина, полуширина.
	var spikes := PackedFloat32Array()
	var sx := rng.randf_range(10.0, 50.0)
	while sx < 720.0:
		spikes.append_array([sx, rng.randf_range(14.0, 58.0), rng.randf_range(9.0, 20.0)])
		sx += rng.randf_range(34.0, 96.0)
	var xs := PackedFloat32Array()
	var x := -4.0
	while x <= 724.0:
		xs.append(x)
		x += 6.0
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for px in xs:
		top.append(Vector2(px, _top(px)))
		bottom.append(Vector2(px, _bottom(px, spikes)))

	# Слои породы: границы между ними и свой оттенок у каждого.
	var bounds: Array[PackedVector2Array] = [top]
	var n := 4
	for i in range(1, n):
		var line := PackedVector2Array()
		var base := lerpf(70.0, HEIGHT - 96.0, float(i) / n)
		for px in xs:
			line.append(Vector2(px, base + _wave(px, i, 15.0) + (px - 360.0) * (0.05 if i % 2 == 0 else -0.04)))
		bounds.append(line)
	bounds.append(bottom)
	for i in n:
		var tint := _upper.lerp(_lower, (i + 0.5) / n)
		var shade := ROCK.lerp(tint, 0.035 + 0.03 * (i % 2)).lightened(0.012 * (i % 2))
		var deep := ROCK.lerp(tint, 0.015)
		for j in xs.size() - 1:
			var a := bounds[i][j]
			var b := bounds[i][j + 1]
			var c := bounds[i + 1][j + 1]
			var d := bounds[i + 1][j]
			draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([shade, shade, deep, deep]))

	# Крапинки и камешки в породе.
	for i in 150:
		var p := Vector2(rng.randf_range(0, 720), rng.randf_range(70, HEIGHT - 80))
		var tint := _upper.lerp(_lower, p.y / HEIGHT)
		if i % 6 == 0:
			draw_arc(p, rng.randf_range(3.0, 7.0), 0.0, TAU, 14, Color(tint, 0.2), 1.5, true)
		else:
			draw_circle(p, rng.randf_range(0.8, 2.0), Color(tint, rng.randf_range(0.12, 0.42)))

	# Находки в слоях: по краям, середина остаётся подписи.
	var kinds := [0, 1, 2, 3, 4, 5]
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	var spots := [Vector2(96, 132), Vector2(612, 118), Vector2(166, 286), Vector2(566, 276), Vector2(372, 104)]
	for i in spots.size():
		var at: Vector2 = spots[i] + Vector2(rng.randf_range(-22, 22), rng.randf_range(-12, 12))
		var tint := _upper.lerp(_lower, at.y / HEIGHT).lerp(Color.WHITE, 0.12)
		draw_set_transform(at, rng.randf_range(-0.5, 0.5), Vector2.ONE * rng.randf_range(0.85, 1.15))
		_find(kinds[i], tint)
	draw_set_transform(Vector2.ZERO)

	# Границы слоёв: тонкие светящиеся жилы.
	for i in range(1, n):
		var tint := _upper.lerp(_lower, float(i) / n)
		_glow_line(bounds[i], tint, 0.34, 2.0)
	_glow_line(top, _upper, 1.0, 3.0)
	_glow_line(bottom, _lower, 1.0, 3.0)

	# Подпись главы, которая лежит ниже.
	var mid := HEIGHT * 0.5 + 6.0
	var plate := ROCK
	var tw := maxf(FONT.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, 200.0)
	for g in 6:
		draw_rect(Rect2(360.0 - tw / 2.0 - 60.0 + g * 8.0, mid - 54.0 + g * 5.0, tw + 120.0 - g * 16.0, 104.0 - g * 10.0), Color(plate, 0.2))
	var cw := _cap_font.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(_cap_font, Vector2(360.0 - cw / 2.0, mid - 22.0), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, _lower.lerp(Color.WHITE, 0.35))
	var w := FONT.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(FONT, Vector2(360.0 - w / 2.0, mid + 24.0), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	# Стрелка вниз: глава лежит под пластом.
	var ay := mid + 50.0
	for g in 2:
		var wd := 9.0 if g == 0 else 3.0
		var col := Color(_lower, 0.2 if g == 0 else 0.95)
		draw_polyline(PackedVector2Array([Vector2(346, ay), Vector2(360, ay + 12), Vector2(374, ay)]), col, wd, true)


func _glow_line(points: PackedVector2Array, color: Color, alpha: float, width: float) -> void:
	draw_polyline(points, Color(color, 0.07 * alpha), width + 14.0, true)
	draw_polyline(points, Color(color, 0.16 * alpha), width + 6.0, true)
	draw_polyline(points, Color(color.lerp(Color.WHITE, 0.25), alpha), width, true)


func _stroke(points: PackedVector2Array, color: Color) -> void:
	draw_polyline(points, Color(color, 0.1), 8.0, true)
	draw_polyline(points, Color(color, 0.62), 2.2, true)


func _ring(at: Vector2, r: float, color: Color, from := 0.0, to := TAU) -> void:
	draw_arc(at, r, from, to, 28, Color(color, 0.1), 8.0, true)
	draw_arc(at, r, from, to, 28, Color(color, 0.62), 2.2, true)


## Находка в породе, нарисованная линиями: 0 раковина, 1 якорь, 2 скелет рыбы, 3 кристаллы, 4 звезда, 5 штурвал.
func _find(kind: int, c: Color) -> void:
	match kind:
		0:
			var pts := PackedVector2Array()
			for i in 64:
				var a := i * 0.24
				pts.append(Vector2(cos(a), sin(a)) * (2.0 + i * 0.52))
			_stroke(pts, c)
			for i in 7:
				var a := 9.0 + i * 0.86
				var r := 2.0 + a / 0.24 * 0.52
				_stroke(PackedVector2Array([Vector2(cos(a), sin(a)) * r * 0.72, Vector2(cos(a), sin(a)) * r]), c)
		1:
			_ring(Vector2(0, -30), 6.0, c)
			_stroke(PackedVector2Array([Vector2(0, -24), Vector2(0, 30)]), c)
			_stroke(PackedVector2Array([Vector2(-13, -12), Vector2(13, -12)]), c)
			_ring(Vector2(0, 8), 23.0, c, 0.15, PI - 0.15)
			_stroke(PackedVector2Array([Vector2(-29, 6), Vector2(-23, 12), Vector2(-17, 5)]), c)
			_stroke(PackedVector2Array([Vector2(29, 6), Vector2(23, 12), Vector2(17, 5)]), c)
		2:
			_stroke(PackedVector2Array([Vector2(-30, 0), Vector2(26, 0)]), c)
			for i in 6:
				var bx := -20.0 + i * 8.0
				var h := 13.0 - absf(i - 2.0) * 2.4
				_stroke(PackedVector2Array([Vector2(bx + 4, -h), Vector2(bx, 0), Vector2(bx + 4, h)]), c)
			_stroke(PackedVector2Array([Vector2(26, 0), Vector2(40, -12), Vector2(36, 0), Vector2(40, 12), Vector2(26, 0)]), c)
			_stroke(PackedVector2Array([Vector2(-30, 0), Vector2(-40, -9), Vector2(-50, 0), Vector2(-40, 9), Vector2(-30, 0)]), c)
			draw_circle(Vector2(-41, -2), 2.0, Color(c, 0.8))
		3:
			for g: Array in [[0.0, 34.0, 9.0], [-0.6, 24.0, 7.0], [0.55, 27.0, 7.0], [-1.1, 15.0, 5.0], [1.05, 16.0, 5.0]]:
				var ang: float = g[0]
				var length: float = g[1]
				var half: float = g[2]
				var dir := Vector2(sin(ang), -cos(ang))
				var side := Vector2(dir.y, -dir.x) * half
				var tip := dir * length
				_stroke(PackedVector2Array([side, dir * (length - half) + side, tip, dir * (length - half) - side, -side]), c)
				_stroke(PackedVector2Array([Vector2.ZERO + dir * 3.0, tip]), Color(c, 0.5))
		4:
			var pts := PackedVector2Array()
			for i in 11:
				var a := -PI / 2.0 + i * TAU / 10.0
				pts.append(Vector2(cos(a), sin(a)) * (26.0 if i % 2 == 0 else 10.0))
			_stroke(pts, c)
			for i in 5:
				var a := -PI / 2.0 + i * TAU / 5.0
				draw_circle(Vector2(cos(a), sin(a)) * 14.0, 1.6, Color(c, 0.8))
			draw_circle(Vector2.ZERO, 2.2, Color(c, 0.8))
		5:
			_ring(Vector2.ZERO, 20.0, c)
			_ring(Vector2.ZERO, 6.0, c)
			for i in 8:
				var a := i * TAU / 8.0
				var d := Vector2(cos(a), sin(a))
				_stroke(PackedVector2Array([d * 6.0, d * 29.0]), c)
				draw_circle(d * 30.0, 2.4, Color(c, 0.8))
