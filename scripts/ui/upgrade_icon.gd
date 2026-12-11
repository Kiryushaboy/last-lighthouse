class_name UpgradeIcon
extends Control
## Значок улучшения или бонуса: готовый рисунок из art/icons (их делает tools/make_icons.py)
## с мягким свечением своего цвета. Чуть «дышит», чтобы меню было живым.
## У оружия рисунка нет: его значок рисуется кодом (_draw_weapon).

const GLOW := preload("res://art/fx/glow.tres")

const COLORS := {
	"damage": Color(1.0, 0.45, 0.35), "fire_rate": Color(1.0, 0.75, 0.3), "multishot": Color(1.0, 0.85, 0.4),
	"pierce": Color(0.45, 0.7, 1.0), "speed": Color(0.35, 0.95, 0.65), "max_hp": Color(1.0, 0.4, 0.5),
	"magnet": Color(0.7, 0.55, 1.0), "beam": Color(1.0, 0.85, 0.4), "shield": Color(0.35, 0.85, 1.0),
	# Оружие: тот же цвет, что у неона его героя.
	"harpoon": Color(1.0, 0.75, 0.3), "lightning": Color(0.5, 0.8, 1.0), "bats": Color(0.75, 0.5, 1.0),
	"wave": Color(0.4, 0.95, 0.85), "lantern": Color(0.71, 1.0, 0.35),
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
	_tex = texture_of(id)
	_t = randf() * 6.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


static func color_of(upgrade_id: String) -> Color:
	return COLORS.get(upgrade_id, Color.WHITE)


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
	elif Upgrades.is_weapon(id):
		_draw_weapon(c, s * (0.36 + 0.01 * pulse))


## Значок оружия кодом: светлая фигура с тёмной обводкой в цвете оружия, r — половина размера.
func _draw_weapon(c: Vector2, r: float) -> void:
	var col := color_of(id)
	var light := col.lerp(Color.WHITE, 0.35)
	var w := maxf(2.0, r * 0.14)
	match id:
		"harpoon":
			# Наискось древко с наконечником и оперением.
			var a := c + Vector2(-r, r) * 0.8
			var b := c + Vector2(r, -r) * 0.8
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			draw_line(a, b - d * r * 0.3, light, w * 1.3, true)
			draw_colored_polygon(PackedVector2Array([b + d * r * 0.15, b - d * r * 0.5 + n * r * 0.32,
				b - d * r * 0.3, b - d * r * 0.5 - n * r * 0.32]), light)
			for k in 2:
				var p := a + d * r * (0.15 + 0.25 * k)
				draw_line(p, p - d * r * 0.25 + n * r * 0.3, col, w, true)
				draw_line(p, p - d * r * 0.25 - n * r * 0.3, col, w, true)
		"lightning":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.25, -1.0) * r, c + Vector2(-0.55, 0.1) * r,
				c + Vector2(-0.05, 0.1) * r, c + Vector2(-0.3, 1.0) * r, c + Vector2(0.55, -0.15) * r,
				c + Vector2(0.05, -0.15) * r]), light)
		"bats":
			# Мышь: тело и два зубчатых крыла.
			var wing := PackedVector2Array([c + Vector2(0, -0.15) * r, c + Vector2(0.45, -0.55) * r,
				c + Vector2(1.0, -0.35) * r, c + Vector2(0.85, 0.05) * r, c + Vector2(0.62, -0.05) * r,
				c + Vector2(0.5, 0.25) * r, c + Vector2(0.28, 0.08) * r, c + Vector2(0.1, 0.3) * r])
			draw_colored_polygon(wing, light)
			var mirror := PackedVector2Array()
			for p in wing:
				mirror.append(Vector2(2.0 * c.x - p.x, p.y))
			draw_colored_polygon(mirror, light)
			draw_circle(c + Vector2(0, 0.02) * r, r * 0.24, light)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.2, -0.15) * r, c + Vector2(-0.12, -0.42) * r,
				c + Vector2(-0.02, -0.18) * r]), light)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.2, -0.15) * r, c + Vector2(0.12, -0.42) * r,
				c + Vector2(0.02, -0.18) * r]), light)
		"wave":
			# Певица в центре и два кольца песни.
			draw_circle(c, r * 0.22, light)
			for k in 2:
				var rr := r * (0.5 + 0.38 * k)
				draw_arc(c, rr, -PI * 0.8, -PI * 0.2, 16, Color(light, 1.0 - 0.3 * k), w, true)
				draw_arc(c, rr, PI * 0.2, PI * 0.8, 16, Color(light, 1.0 - 0.3 * k), w, true)
		"lantern":
			# Фонарь: ручка, крышка, светящееся стекло и донце.
			draw_arc(c + Vector2(0, -0.72) * r, r * 0.22, PI, TAU, 12, light, w, true)
			draw_rect(Rect2(c + Vector2(-0.42, -0.62) * r, Vector2(0.84, 0.2) * r), light)
			draw_rect(Rect2(c + Vector2(-0.32, -0.42) * r, Vector2(0.64, 0.95) * r), Color(col, 0.55))
			draw_circle(c + Vector2(0, 0.05) * r, r * 0.2, Color.WHITE)
			draw_rect(Rect2(c + Vector2(-0.32, -0.42) * r, Vector2(0.64, 0.95) * r), light, false, w)
			draw_rect(Rect2(c + Vector2(-0.42, 0.53) * r, Vector2(0.84, 0.2) * r), light)
