class_name Bullet
extends Area2D
## Снаряд: летит прямо, бьёт первого врага (или нескольких, если есть пробивание).

var direction := Vector2.RIGHT
var speed := 720.0
var damage := 1
var pierce := 0
var lifetime := 1.0
var flare := Color(0, 0, 0, 0)  ## не прозрачный — снаряд рисуется сигнальной ракетой этого цвета (Близняшки)

const TEXTURE := preload("res://art/sprites/harpoon.svg")
const GLOW := preload("res://art/fx/glow.tres")
const PEARL := Color(0.3, 1.0, 0.85)

var look := ""  ## "pearl" — жемчужина Сирены: тот же снаряд в другом облике

var storm := false  ## гарпун «Шквала» (суперверсия): крупнее, с длинным золотым следом

var _spent := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
	elif Arena.blocks(global_position):
		# Камень, дом или лодка: снаряд ударяется, а не пролетает насквозь.
		Fx.burst(global_position, Color(1.0, 0.9, 0.6), 5, 160.0, 3.0)
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _spent or not area is Enemy:
		return
	(area as Enemy).hit(damage)
	Fx.burst(global_position, flare if flare.a > 0.0 else (PEARL if look == "pearl" else Color(1.0, 0.9, 0.6)), 4, 200.0, 3.0)
	if look == "pearl":
		Fx.ring(global_position, PEARL, 22.0, 0.2, 3.0)
	if flare.a > 0.0:
		Fx.ring(global_position, flare, 26.0, 0.22, 3.0)
	if pierce > 0:
		pierce -= 1
	else:
		_spent = true
		queue_free()


func _draw() -> void:
	if flare.a > 0.0:
		# Сигнальная ракета: яркая точка в кольце своего цвета и длинный хвост.
		draw_colored_polygon(PackedVector2Array([Vector2(-78, 0), Vector2(-4, -4.5), Vector2(-4, 4.5)]), Color(flare, 0.45))
		draw_texture_rect(GLOW, Rect2(-26, -26, 52, 52), false, Color(flare, 0.7))
		draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 20, flare, 2.2, true)
		draw_circle(Vector2.ZERO, 4.2, Color.WHITE)
		return
	if look == "pearl":
		# Жемчужина: светлый шарик с бликом в бирюзовом ореоле и короткий водяной след.
		draw_colored_polygon(PackedVector2Array([Vector2(-54, 0), Vector2(-4, -5), Vector2(-4, 5)]), Color(PEARL, 0.4))
		draw_texture_rect(GLOW, Rect2(-24, -24, 48, 48), false, Color(PEARL, 0.65))
		draw_circle(Vector2.ZERO, 7.5, Color(0.86, 1.0, 0.97))
		draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 20, PEARL, 1.8, true)
		draw_circle(Vector2(2.5, -2.5), 2.2, Color.WHITE)
		return
	if storm:
		# «Шквал»: длинный двойной след и яркий золотой ореол вокруг гарпуна.
		draw_colored_polygon(PackedVector2Array([Vector2(-120, 0), Vector2(-6, -6.5), Vector2(-6, 6.5)]), Color(1.0, 0.8, 0.35, 0.3))
		draw_texture_rect(GLOW, Rect2(-36, -36, 72, 72), false, Color(1.0, 0.8, 0.35, 0.75))
		draw_arc(Vector2(4, 0), 12.0, -1.1, 1.1, 12, Color(1.0, 0.95, 0.75, 0.9), 2.0, true)
	# След: светлая полоса позади гарпуна (узел повёрнут по направлению полёта).
	var trail := PackedVector2Array([Vector2(-70, 0), Vector2(-6, -3.5), Vector2(-6, 3.5)])
	draw_colored_polygon(trail, Color(1.0, 0.9, 0.6, 0.35))
	draw_texture_rect(GLOW, Rect2(-22, -22, 44, 44), false, Color(1.0, 0.85, 0.5, 0.5))
	var size := TEXTURE.get_size() / Enemy.SVG_SCALE * 0.5
	draw_texture_rect(TEXTURE, Rect2(-size / 2.0, size), false)
