class_name HavenScene
extends Node2D
## Сцена главного экрана «Тихая гавань»: островок у маяка, вид сверху.
## Неподвижная часть (море, берег, домик, причал, костёр) — одна картинка; поверх неё живут луч маяка,
## костёр, выбранный герой, буй и сундук. Фонарей по берегу нет (решено 14 дек: один путь до Кракена).
## Картинки рисует tools/menu_art/make_haven.js. Координаты ниже — в единицах островка (как в макете).

const K := 1.81  ## сколько точек экрана в одной единице островка при scale = 1
const LH := Vector2(-8, -34)  ## маяк
const HERO := Vector2(-8, 48)
const HOUSE := Vector2(-78, 52)
const FIRE := Vector2(16, 52)
const CHEST := Vector2(-14, 104)
const BUOY := Vector2(128, -196)

const BASE := preload("res://art/menu/haven/base.jpg")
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
var _t := 0.0


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sprite(BASE, Vector2.ZERO)
	chest = _sprite(CHEST_PIC, CHEST)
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


## Точка островка на экране (в координатах слоя сцены).
func to_screen(at: Vector2) -> Vector2:
	return position + at * K * scale.x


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
