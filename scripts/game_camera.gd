class_name GameCamera
extends Camera2D
## Камера с тряской: сила берётся из Fx.trauma, смещение — плавный шум, а не дёрганый рандом.

const ZOOM := 2.0  ## бой крупно: герои и мобы вдвое больше, чем было до 0.47
const MAX_OFFSET := 26.0
const MAX_ROLL := 0.03

## Камера боя, которая сейчас на сцене: по ней враги понимают, видно ли их.
static var current: GameCamera

var _noise := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	_noise.frequency = 2.0
	ignore_rotation = false
	zoom = Vector2(ZOOM, ZOOM)
	current = self


## Видимая часть мира. Без экрана (бот баланса) — как у телефона 9:19.5.
func world_view() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	if DisplayServer.get_name() == "headless":
		size = Vector2(720, 1560)
	size /= zoom
	return Rect2(get_screen_center_position() - size / 2.0, size)


## Точка p видна на экране с отступом margin (в единицах мира; меньше нуля — чуть за краем).
static func sees(p: Vector2, margin := 0.0) -> bool:
	if not is_instance_valid(current):
		return true
	return current.world_view().grow(-margin).has_point(p)


func _process(delta: float) -> void:
	_t += delta * 30.0
	var k := Fx.trauma * Fx.trauma
	offset = Vector2(_noise.get_noise_2d(_t, 0.0), _noise.get_noise_2d(0.0, _t)) * MAX_OFFSET * k
	rotation = _noise.get_noise_2d(_t, _t) * MAX_ROLL * k
