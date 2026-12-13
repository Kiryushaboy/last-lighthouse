class_name UpgradeIcon
extends Control
## Значок улучшения или бонуса: готовый рисунок из art/icons (их делает tools/make_icons.py)
## с мягким свечением своего цвета. Чуть «дышит», чтобы меню было живым.
## Предметы вылазки (оружие и амулеты) рисуются кодом тонкими светлыми линиями, как в макете
## экрана выбора (_draw_item); бонусы мастерской остаются рисунками из art/icons.

const GLOW := preload("res://art/fx/glow.tres")

## Предметы, у которых значок рисуется кодом.
const ITEMS := ["harpoon", "lightning", "bats", "wave", "lantern",
	"damage", "fire_rate", "multishot", "beam", "speed", "max_hp", "shield", "magnet"]

const COLORS := {
	# Амулеты: Точило и Часы — цвета из макета.
	"damage": Color("#ff8a65"), "fire_rate": Color("#ffd56b"), "multishot": Color("#ffb35c"),
	"pierce": Color(0.45, 0.7, 1.0), "speed": Color("#6bffb0"), "max_hp": Color("#ff6b8a"),
	"magnet": Color("#c58aff"), "beam": Color("#fff0a8"), "shield": Color("#6bc8ff"),
	# Оружие: Гарпуны и Молния — цвета из макета.
	"harpoon": Color("#4dd9ff"), "lightning": Color("#b388ff"), "bats": Color("#ff7fd1"),
	"wave": Color("#7ff5c8"), "lantern": Color("#c6ff6b"),
	# Бонусы мастерской.
	"hp": Color(1.0, 0.4, 0.5), "power": Color(1.0, 0.45, 0.35), "crit": Color(1.0, 0.6, 0.3),
	"start": Color(0.8, 0.55, 1.0), "bubble": Color(0.35, 0.85, 1.0), "regen": Color(0.4, 0.95, 0.55),
	"pull": Color(0.7, 0.55, 1.0), "luck": Color(1.0, 0.6, 0.75),
}

var id := ""
var icon_size := 110.0
var glow := true
var _t := 0.0
var _tex: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tex = null if ITEMS.has(id) else texture_of(id)
	_t = randf() * 6.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


static func color_of(upgrade_id: String) -> Color:
	if upgrade_id == "bats":  # спутники — в цвете своих существ
		match Upgrades.companion_kind():
			"gulls": return Color("#40f0d1")
			"nuts": return Color("#70d9ff")
			"flies": return Color("#b5ff59")
			"fish": return Color("#4dffd9")
	match Upgrades.skin(upgrade_id):  # свои облики оружия — в своих цветах
		"lamp": return Color("#ffcf5c")
		"coil": return Color("#70d9ff")
		"potion": return Color("#c773ff")
		"pearl": return Color("#4dffd9")
		"hex": return Color("#ff59c7")
	return COLORS.get(upgrade_id, Color.WHITE)


## Светлый оттенок цвета: им рисуются линии значка, полоски уровня и метки.
static func light_of(upgrade_id: String) -> Color:
	return color_of(upgrade_id).lerp(Color.WHITE, 0.35)


static func texture_of(upgrade_id: String) -> Texture2D:
	var path := "res://art/icons/%s.svg" % upgrade_id
	return load(path) if ResourceLoader.exists(path) else null


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size / 2.0
	var pulse := 0.5 + 0.5 * sin(_t * 2.4)
	if glow:
		var g := s * 0.82
		draw_texture_rect(GLOW, Rect2(c - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(color_of(id), 0.3 + 0.2 * pulse))
	if _tex:
		var k := s * (0.94 + 0.03 * pulse)
		draw_texture_rect(_tex, Rect2(c - Vector2(k, k) / 2.0, Vector2(k, k)), false)
	elif ITEMS.has(id):
		_draw_item(c, s)


## Значок предмета в квадрате 32×32 (как viewBox макета): линии толщиной 2.2, скруглённые концы.
func _draw_item(c: Vector2, s: float) -> void:
	var k := s / 32.0
	var o := c - Vector2(16, 16) * k
	var col := light_of(id)
	var w := maxf(1.5, 2.2 * k)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	var line := func(pts: Array, closed := false) -> void:
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(P.call(p[0], p[1]))
		if closed:
			pv.append(pv[0])
		for i in pv.size() - 1:  # отрезками: у ломаной на острых углах торчат шипы
			draw_line(pv[i], pv[i + 1], col, w, true)
		for p in pv:  # круглые концы и стыки
			draw_circle(p, w / 2.0, col)
	var bez := func(a: Array, b: Array, cc: Array, d: Array) -> Array:
		var pts := []
		for i in 13:
			var t := i / 12.0
			var u := 1.0 - t
			pts.append([u * u * u * a[0] + 3 * u * u * t * b[0] + 3 * u * t * t * cc[0] + t * t * t * d[0],
				u * u * u * a[1] + 3 * u * u * t * b[1] + 3 * u * t * t * cc[1] + t * t * t * d[1]])
		return pts
	var ring := func(cx: float, cy: float, r: float, from := 0.0, to := TAU) -> void:
		draw_arc(P.call(cx, cy), r * k, from, to, 32, col, w, true)
	match Upgrades.skin(id):
		"coil":  # катушка: витки и искра
			for y in [9.0, 14.0, 19.0, 24.0]:
				line.call(bez.call([8, y], [10, y + 3], [22, y + 3], [24, y]))
			line.call([[8, 9], [8, 24]])
			line.call([[24, 9], [24, 24]])
			line.call([[16, 2], [14, 5], [18, 5], [16, 8]])
			return
		"potion":  # склянка с пузырями
			line.call([[13, 4], [19, 4]])
			line.call([[14, 4], [14, 11], [7, 23], [9, 28], [23, 28], [25, 23], [18, 11], [18, 4]])
			line.call([[10, 20], [22, 20]])
			ring.call(14, 24, 1.3)
			ring.call(19, 23, 1)
			return
		"pearl":  # жемчужина в раковине
			ring.call(16, 14, 5)
			line.call(bez.call([4, 16], [6, 30], [26, 30], [28, 16]))
			line.call([[4, 16], [28, 16]])
			line.call([[10, 22], [9, 26]])
			line.call([[22, 22], [23, 26]])
			return
		"hex":  # порча: глаз в ромбе
			line.call([[16, 3], [28, 16], [16, 29], [4, 16]], true)
			line.call(bez.call([8, 16], [12, 10], [20, 10], [24, 16]) + bez.call([24, 16], [20, 22], [12, 22], [8, 16]))
			ring.call(16, 16, 2.2)
			return
	match id:
		"harpoon":
			line.call([[5, 27], [25, 7]])
			line.call([[18, 8], [25, 7], [24, 14]])
			line.call([[10, 22], [7, 19]])
			line.call([[13, 19], [10, 16]])
		"lightning":
			line.call([[18, 3], [8, 18], [15, 18], [13, 29], [24, 13], [17, 13]], true)
		"bats" when Upgrades.companion_kind() == "gulls":
			line.call([[3, 12], [9, 9], [16, 14], [23, 9], [29, 12]])
			line.call([[16, 14], [16, 19]])
			line.call([[8, 23], [12, 21], [16, 24], [20, 21], [24, 23]])
		"bats" when Upgrades.companion_kind() == "nuts":
			line.call([[26, 16], [21, 24.7], [11, 24.7], [6, 16], [11, 7.3], [21, 7.3]], true)
			ring.call(16, 16, 4)
		"bats" when Upgrades.companion_kind() == "flies":
			ring.call(16, 17, 3)
			line.call([[14, 14], [9, 8]])
			line.call([[18, 14], [23, 8]])
			for a in 6:
				var d := Vector2.RIGHT.rotated(TAU * a / 6.0 + 0.5)
				line.call([[16 + d.x * 8, 17 + d.y * 8], [16 + d.x * 11, 17 + d.y * 11]])
		"bats" when Upgrades.companion_kind() == "fish":
			line.call(bez.call([5, 16], [10, 8], [18, 8], [22, 16]))
			line.call(bez.call([5, 16], [10, 24], [18, 24], [22, 16]))
			line.call([[22, 16], [28, 10], [28, 22]], true)
			ring.call(10, 15, 1)
		"bats":
			line.call([[16, 11], [13, 9], [8, 10], [3, 8], [5, 13], [4, 18], [8, 16], [11, 19], [14, 17],
				[16, 21], [18, 17], [21, 19], [24, 16], [28, 18], [27, 13], [29, 8], [24, 10], [19, 9]], true)
			line.call([[14, 10], [13, 6]])
			line.call([[18, 10], [19, 6]])
		"wave":
			ring.call(16, 16, 3)
			for r in [8.0, 13.0]:
				ring.call(16, 16, r, -0.75, 0.75)
				ring.call(16, 16, r, PI - 0.75, PI + 0.75)
		"lantern":
			ring.call(16, 9, 4, PI, TAU)
			line.call([[10, 9], [22, 9], [22, 12], [10, 12]], true)
			line.call([[11, 12], [21, 12], [21, 24], [11, 24]], true)
			line.call([[16, 15], [14, 19], [16, 21], [18, 19]], true)
			line.call([[9, 24], [23, 24], [23, 27], [9, 27]], true)
		"damage":  # Точило
			line.call([[6, 22], [22, 6], [26, 10], [10, 26]], true)
			line.call([[9, 19], [13, 23]])
		"fire_rate":  # Песочные часы
			line.call([[9, 4], [23, 4]])
			line.call([[9, 28], [23, 28]])
			line.call(bez.call([10, 4], [10, 11], [16, 13], [16, 16]) + bez.call([16, 16], [16, 19], [10, 21], [10, 28]))
			line.call(bez.call([22, 4], [22, 11], [16, 13], [16, 16]) + bez.call([16, 16], [16, 19], [22, 21], [22, 28]))
			line.call([[13, 24], [19, 24]])
		"multishot":  # Рог
			line.call(bez.call([5, 21], [12, 21], [20, 16], [23, 5]) + [[28, 9]]
				+ bez.call([28, 9], [24, 21], [14, 27], [5, 27]), true)
			line.call([[9, 21], [9, 27]])
		"beam":  # Линза Френеля
			ring.call(16, 16, 12)
			ring.call(16, 16, 7.5)
			ring.call(16, 16, 3)
		"speed":  # Сапоги
			line.call([[12, 5], [20, 5], [20, 19], [27, 22], [27, 27], [10, 27], [10, 22], [12, 19]], true)
			line.call([[3, 12], [8, 12]])
			line.call([[2, 17], [7, 17]])
		"max_hp":  # Сердце моря
			var heart := []
			for i in 33:
				var t := TAU * i / 32.0
				heart.append([16 + 0.78 * 16 * pow(sin(t), 3),
					15 - 0.78 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))])
			line.call(heart)
		"shield":  # Пузырь
			ring.call(16, 16, 12)
			ring.call(16, 16, 7.5, PI + 0.3, PI + 1.3)
		"magnet":
			ring.call(16, 15, 10, 0, PI)
			ring.call(16, 15, 4, 0, PI)
			line.call([[6, 15], [6, 4], [12, 4], [12, 15]])
			line.call([[20, 15], [20, 4], [26, 4], [26, 15]])
			line.call([[6, 9], [12, 9]])
			line.call([[20, 9], [26, 9]])
