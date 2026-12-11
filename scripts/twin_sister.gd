class_name TwinSister
extends Node2D
## Вторая из Близняшек: бежит зеркально герою по другую сторону маяка (он в центре арены)
## и стреляет по тем, кто ближе к ней. Сердца общие: кто коснулся сестры, ранит героя.

const FLARE := Color(0.62, 0.82, 1.0)
const SHEET := preload("res://art/heroes/twin_b_top.png")
const HIT_RADIUS := 18.0

var player: Player

var _facing := PI
var _aim_hold := 0.0
var _cooldown := 0.35  ## первый выстрел чуть позже сестры, чтобы залпы шли вразнобой
var _atk := 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	var mirror := -player.global_position
	global_position = mirror if Arena.on_land(mirror, 10.0) else Arena.shore_point(mirror)
	_atk = maxf(_atk - delta, 0.0)
	_aim_hold -= delta
	var v := -player.velocity
	if _aim_hold <= 0.0 and v.length() > 10.0:
		_facing = lerp_angle(_facing, v.angle(), minf(1.0, delta * 10.0))
	if player.hp > 0:
		_cooldown -= delta
		if _cooldown <= 0.0:
			var target := _nearest_enemy()
			if target:
				_cooldown = player.weapon_interval(player.weapon_slot("harpoon"))
				_atk = Player.ATK_TIME
				_facing = global_position.direction_to(target.global_position).angle()
				_aim_hold = 0.5
				player.fire_from(global_position, target, FLARE)
		for e in get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en and not en._dead and global_position.distance_to(en.global_position) <= en.radius + HIT_RADIUS:
				player.take_damage(en.contact_damage)
				break
	queue_redraw()


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var reach: float = player.weapon_slot("harpoon").get("range", 520.0)
	var best_dist := reach * reach
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		var d := global_position.distance_squared_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _draw() -> void:
	var blink := player._invulnerable > 0.0 and int(player._invulnerable * 20.0) % 2 == 0
	draw_texture_rect(Player.GLOW, Rect2(-90, -90, 180, 180), false, Color(0.62, 0.82, 1.0, 0.2))
	Player.draw_heart(self, player._clock, PI)
	draw_set_transform(Vector2.ZERO, _facing, Vector2.ONE)
	# Шагает в противофазе с сестрой.
	Player.draw_sheet(self, SHEET, Player.sheet_frame(player._clock + 1.2, player._walk + PI, player.velocity.length() > 10.0, _atk), 0.35 if blink else 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
