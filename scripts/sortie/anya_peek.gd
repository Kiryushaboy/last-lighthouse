class_name AnyaPeek
extends Node2D
## Пасхалка вылазки: маскот Анемоня выглядывает из-за камня, машет щупальцами и ждёт.
## Подбежать — в первый раз она пугливо отпрыгивает («ой!»), во второй отдаёт ракушки и прячется.
## Не подошли за WAIT секунд — тихо прячется сама. Бой не останавливает, врагам не мешает.
## Выходит редко: SortieRun бросает жребий PEEK_CHANCE в каждой части вылазки.

const GLOW := preload("res://art/fx/glow.tres")
const WAIT := 11.0
const SIZE := 70.0  ## поперечник спрайта в мире
const CATCH := 62.0
const SCARE := 150.0
const GIFTS := 3  ## ракушки-подарки
const GIFT_VALUE := 5  ## ракушек в каждой

var main: Node
var _t := 0.0
var _scale := 0.0
var _hop := 0.0  ## высота подскока
var _scared := false
var _leaving := false
var _face_dir := Vector2.RIGHT


func _ready() -> void:
	z_index = 2
	Fx.ring(global_position, Mascot.PINK, 90.0, 0.5, 6.0)
	Sound.play("xp", -6.0)
	var tw := create_tween()
	tw.tween_property(self, "_scale", 1.15, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_scale", 1.0, 0.15)
	if main.tips:
		main.tips.say("peek")
	Analytics.design("Mascot:Peek:Shown")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _leaving or not is_instance_valid(main) or not is_instance_valid(main.player):
		return
	var hero: Vector2 = main.player.global_position
	_face_dir = _face_dir.slerp(global_position.direction_to(hero), clampf(delta * 6.0, 0.0, 1.0))
	var d := global_position.distance_to(hero)
	if not _scared and d < SCARE:
		_scared = true
		_jump_away(hero)
	elif _scared and d < CATCH:
		_give()
	elif _t > WAIT or main._over or main.sortie.resting or main.sortie.boss_out:
		_hide(false)


## Ой! Отпрыгивает в сторону от героя (если там можно стоять), но недалеко.
func _jump_away(hero: Vector2) -> void:
	var away := hero.direction_to(global_position)
	for a: float in [0.9, -0.9, 0.0, 1.6, -1.6]:
		var to := global_position + away.rotated(a) * 110.0
		if SortieIsland.walkable(to, 30.0):
			var tw := create_tween()
			tw.tween_property(self, "global_position", to, 0.4).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_method(func(k: float) -> void: _hop = sin(k * PI) * 34.0, 0.0, 1.0, 0.4)
			Fx.text(global_position + Vector2(0, -50), main.tr("Ой!"), Mascot.PINK)
			Sound.play("xp", -8.0)
			return


func _give() -> void:
	for i in GIFTS:
		var at := global_position + Vector2.RIGHT.rotated(TAU * i / GIFTS + 0.4) * 46.0
		main.call_deferred("_spawn_gem", at, GIFT_VALUE, true)
	Fx.burst(global_position, Mascot.PINK, 18, 300.0, 5.0)
	Fx.burst(global_position, Mascot.MINT, 10, 220.0, 4.0)
	Fx.text(global_position + Vector2(0, -56), "♥", Mascot.PINK, true)
	Sound.play("shell")
	if main.tips:
		main.tips.say("peek_caught")
	Analytics.design("Mascot:Peek:Caught")
	_hide(true)


## Прячется: подпрыгивает (если отдала подарок) и уменьшается в точку.
func _hide(happy: bool) -> void:
	_leaving = true
	var tw := create_tween()
	if happy:
		tw.tween_method(func(k: float) -> void: _hop = sin(k * PI) * 40.0, 0.0, 1.0, 0.35)
	tw.tween_property(self, "_scale", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if _scale <= 0.01:
		return
	var s := SIZE * _scale
	var pulse := 0.8 + 0.2 * sin(_t * 4.0)
	draw_texture_rect(GLOW, Rect2(Vector2(-s, -s) * 1.1, Vector2(s, s) * 2.2), false, Color(Mascot.PINK, 0.35 * pulse))
	# Тень на земле, сама Анемоня чуть выше, когда подпрыгивает.
	draw_set_transform(Vector2(6, 8), 0.0, Vector2(1.0, 0.8))
	draw_circle(Vector2.ZERO, s * 0.36, Color(0, 0, 0, 0.4))
	# Машет щупальцами: покачивается и «дышит».
	var wob := sin(_t * 7.0) * 0.18
	var sq := 1.0 + 0.06 * sin(_t * 9.0)
	draw_set_transform(Vector2(0, -_hop), _face_dir.angle() + wob, Vector2(sq, 1.0 / sq) * _scale)
	var tex := Mascot.TOP
	draw_texture_rect(tex, Rect2(Vector2(-SIZE, -SIZE) / 2.0 * 1.15, Vector2(SIZE, SIZE) * 1.15), false)
