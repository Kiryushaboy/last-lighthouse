class_name PerkIcon
extends Control
## Значок улучшения мастерской: неоновые линии, нарисованные кодом (как в образце
## upgrades-menu/masterskaya-novyy-nabor-v2.png). Рисунок задан в клетке 100×100.

const GROUP_COLORS := [Color("7ff5c8"), Color("ff9f6b"), Color("ffd56b")]  ## перед вылазкой, в бою, привал

var id := ""
var color := Color.WHITE
var dim := false  ## бледнее: улучшение ещё не куплено и на него не хватает ракушек


static func color_of(perk_id: String) -> Color:
	return GROUP_COLORS[int(SaveData.perk(perk_id).get("group", 0))]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var k := minf(size.x, size.y) / 100.0
	var a := 0.55 if dim else 1.0
	# Сначала широкое мягкое свечение, потом яркая тонкая линия.
	for pass_i in 3:
		var w: float = [15.0, 9.0, 4.6][pass_i] * k
		var c := Color(color, [0.1, 0.22, 1.0][pass_i] * a)
		if pass_i == 2:
			c = Color(color.lightened(0.25), a)
		for line: PackedVector2Array in _lines():
			var pts := PackedVector2Array()
			for p in line:
				pts.append(p * k)
			draw_polyline(pts, c, w, true)


func _lines() -> Array:
	match id:
		"heart":
			var heart := PackedVector2Array()
			for i in 41:
				var t := TAU * i / 40.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				heart.append(Vector2(50 + x * 2.0, 50 + y * 2.0))
			return [heart, _seg(50, 38, 50, 60), _seg(39, 49, 61, 49)]
		"pack":
			return [_poly([Vector2(28, 40), Vector2(72, 40), Vector2(78, 82), Vector2(22, 82)], true),
				_arc(Vector2(50, 40), 12.0, PI, TAU), _seg(40, 60, 60, 60), _seg(50, 51, 50, 69)]
		"xp":
			var star := PackedVector2Array()
			for i in 9:
				var ang := -PI / 2.0 + TAU * i / 8.0
				var r := 36.0 if i % 2 == 0 else 12.0
				star.append(Vector2(50, 50) + Vector2.from_angle(ang) * r)
			return [star, _arc(Vector2(50, 50), 5.0, 0.0, TAU)]
		"fourth":
			return [_card(31, 50, -14.0), _card(50, 46, 0.0), _card(69, 50, 14.0), _seg(50, 76, 50, 92), _seg(42, 84, 58, 84)]
		"reroll":
			return [_arc(Vector2(50, 50), 25.0, -PI * 0.95, -PI * 0.1), _arc(Vector2(50, 50), 25.0, PI * 0.05, PI * 0.9),
				_poly([Vector2(26, 22), Vector2(26, 36), Vector2(40, 36)], false),
				_poly([Vector2(74, 78), Vector2(74, 64), Vector2(60, 64)], false)]
		"boss":
			return [_poly([Vector2(20, 70), Vector2(16, 34), Vector2(34, 50), Vector2(50, 26), Vector2(66, 50),
				Vector2(84, 34), Vector2(80, 70)], true), _seg(22, 81, 78, 81), _arc(Vector2(50, 57), 5.0, 0.0, TAU)]
		"camp":
			return [_poly([Vector2(50, 14), Vector2(60, 30), Vector2(68, 44), Vector2(67, 58), Vector2(60, 68),
				Vector2(50, 72), Vector2(40, 68), Vector2(33, 58), Vector2(33, 46), Vector2(40, 34), Vector2(45, 42),
				Vector2(50, 30), Vector2(50, 14)], false), _seg(24, 86, 76, 76), _seg(24, 76, 76, 86)]
		"diver":
			var out := [_poly([Vector2(50, 82), Vector2(18, 48)], false), _poly([Vector2(50, 82), Vector2(82, 48)], false),
				_arc(Vector2(50, 50), 32.0, PI * 1.02, PI * 1.98)]
			for ang in [-0.6, -0.3, 0.0, 0.3, 0.6]:
				out.append(_seg(50, 82, 50 + sin(ang) * 58.0, 82 - cos(ang) * 58.0))
			return out
	return [_arc(Vector2(50, 50), 30.0, 0.0, TAU)]


func _seg(x1: float, y1: float, x2: float, y2: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x1, y1), Vector2(x2, y2)])


func _poly(pts: Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if closed:
		out.append(pts[0])
	return out


func _arc(c: Vector2, r: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(8, int(absf(to - from) * r / 4.0))
	for i in n + 1:
		out.append(c + Vector2.from_angle(lerpf(from, to, float(i) / n)) * r)
	return out


func _card(cx: float, cy: float, deg: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in [Vector2(-13, -20), Vector2(13, -20), Vector2(13, 20), Vector2(-13, 20), Vector2(-13, -20)]:
		out.append(Vector2(cx, cy) + (p as Vector2).rotated(deg_to_rad(deg)))
	return out
