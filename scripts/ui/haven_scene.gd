class_name HavenScene
extends Node2D
## Сцена главного экрана «Тихая гавань»: островок у маяка, вид сверху.
## Неподвижная часть (море, берег, домик, причал, костёр) — одна картинка; поверх неё живут луч маяка,
## 12 фонарей по берегу (счёт побед в вылазке), костёр, выбранный герой, буй и сундук.
## Картинки рисует tools/menu_art/make_haven.js. Координаты ниже — в единицах островка (как в макете).

const K := 1.81  ## сколько точек экрана в одной единице островка при scale = 1
const LAMPS := 12
const LAMP_SHIFT := 0.1644  ## фонари стоят так, чтобы причал оказался ровно между двумя
const LH := Vector2(-8, -34)  ## маяк
const HERO := Vector2(-8, 48)
const HOUSE := Vector2(-78, 52)
const FIRE := Vector2(16, 52)
const CHEST := Vector2(-14, 104)
const BUOY := Vector2(128, -196)

const BASE := preload("res://art/menu/haven/base.jpg")
const LAMP_ON := preload("res://art/menu/haven/lamp_on.png")
const LAMP_OFF := preload("res://art/menu/haven/lamp_off.png")
const LIGHTHOUSE := preload("res://art/menu/haven/lighthouse.png")
const BEAM := preload("res://art/menu/haven/beam.png")
const GLOW := preload("res://art/menu/haven/glow.png")
const BUOY_PIC := preload("res://art/menu/haven/buoy.png")
const CHEST_PIC := preload("res://art/menu/haven/chest.png")

var buoy: Sprite2D
var chest: Sprite2D
var _beam: Sprite2D
var _fire: Sprite2D
var _hero: Sprite2D
var _lamps: Array[Sprite2D] = []
var _lit := -1
var _t := 0.0


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sprite(BASE, Vector2.ZERO)
	chest = _sprite(CHEST_PIC, CHEST)
	for i in LAMPS:
		_lamps.append(_sprite(LAMP_OFF, lamp_point(i)))
	_beam = _sprite(BEAM, LH)
	_beam.centered = false
	_beam.offset = Vector2(-10, -160)
	_beam.material = add
	_beam.rotation = 0.12
	_sprite(LIGHTHOUSE, LH)
	_fire = _sprite(GLOW, FIRE)
	_fire.material = add
	_hero = Sprite2D.new()
	_hero.region_enabled = true
	_hero.region_rect = Rect2(0, 0, 256, 256)
	_hero.position = HERO * K
	_hero.scale = Vector2.ONE * 0.4 * K
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_hero)
	buoy = _sprite(BUOY_PIC, BUOY)


func _sprite(tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = at * K
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)
	return s


## Точка берега под углом a (0 — вправо, по часовой), k — доля пути от центра к кромке.
static func shore(a: float, k := 1.0) -> Vector2:
	var r := 150.0 * (1.0 + 0.10 * sin(2.0 * a + 1.0) + 0.07 * sin(3.0 * a + 2.3) + 0.035 * sin(5.0 * a + 0.7)) * k
	return Vector2(cos(a) * r, sin(a) * r * 1.1)


## Где стоит фонарь номер i: первый вверху, дальше по часовой стрелке.
static func lamp_point(i: int) -> Vector2:
	return shore(-PI / 2.0 + LAMP_SHIFT + float(i) / LAMPS * TAU, 0.9)


## Точка островка на экране (в координатах слоя сцены).
func to_screen(at: Vector2) -> Vector2:
	return position + at * K * scale.x


## Сколько фонарей горит. flash — последний только что зажгли: он вспыхивает.
func set_lit(n: int, flash := false) -> void:
	n = clampi(n, 0, LAMPS)
	if n == _lit:
		return
	_lit = n
	for i in LAMPS:
		_lamps[i].texture = LAMP_ON if i < n else LAMP_OFF
		_lamps[i].scale = Vector2.ONE * (1.3 if i < n else 1.0)
	if flash and n > 0:
		var lamp := _lamps[n - 1]
		lamp.scale = Vector2.ONE * 3.2
		lamp.modulate = Color(2.0, 1.8, 1.4)
		var tw := create_tween().set_parallel()
		tw.tween_property(lamp, "scale", Vector2.ONE * 1.3, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.5)
		tw.tween_property(lamp, "modulate", Color.WHITE, 1.2).set_delay(0.5)


## У костра стоит выбранный герой.
func set_hero(id: String) -> void:
	var sheet: String = Heroes.get_hero(id).get("sheet", "")
	_hero.texture = load(sheet) if sheet != "" else null


func _process(delta: float) -> void:
	_t += delta
	# Луч медленно кружит, костёр мерцает, буй покачивается на волне.
	_beam.rotation += delta * 0.16
	var f := 0.82 + 0.12 * sin(_t * 7.3) + 0.08 * sin(_t * 12.1 + 1.0)
	_fire.modulate = Color(1, 1, 1, f)
	_fire.scale = Vector2.ONE * (0.95 + 0.08 * sin(_t * 5.1))
	buoy.position = BUOY * K + Vector2(0, sin(_t * 1.1) * 4.0)
	buoy.rotation = sin(_t * 0.9) * 0.06
	for i in _lit:
		_lamps[i].self_modulate = Color(1, 1, 1, 0.9 + 0.1 * sin(_t * 2.0 + i * 1.7))
