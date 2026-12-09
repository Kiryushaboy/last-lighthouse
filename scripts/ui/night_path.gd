class_name NightPath
extends Control
## Дорожка ночей главы на воде: шесть огней змейкой уходят к боссу на горизонте.
## Пройденные ночи зелёные со звёздами, открытая золотая, закрытые тусклые, последняя — босс.
## Нажатие на открытую ночь выбирает её.

signal night_selected(night: int)
signal locked_pressed(night: int)

const U := MenuScene.U
## Место и радиус каждого огня на макете: x от левого края, y вниз от горизонта.
const SPOTS := [[58, 88, 17.0], [126, 80, 17.0], [194, 62, 18.0], [200, 32, 12.0], [148, 16, 10.5], [92, 5, 10.0]]
const FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const STAR_ON := preload("res://art/menu/icon_star_on.png")
const STAR_OFF := preload("res://art/menu/icon_star_off.png")
const EYE := preload("res://art/menu/icon_eye.png")
const GREEN := Color("7ff5c8")
const GOLD := Color("ffd56b")
const RED := Color("ff5a7a")

var chapter := 0
var selected := -1
var here := -1  ## ночь, на которой игрок остановился: у неё подпись «вы здесь»
var k := U
var _press := Vector2.INF


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func set_chapter(ch: int) -> void:
	chapter = ch
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _night(i: int) -> int:
	return chapter * Nights.NIGHTS_PER_CHAPTER + i


func _spot(i: int) -> Vector2:
	return Vector2(SPOTS[i][0], SPOTS[i][1]) * k


func _radius(i: int) -> float:
	return SPOTS[i][2] * k


## Центр огня ночи в координатах экрана (для подсказок рядом с ним).
func spot_of(night: int) -> Vector2:
	return global_position + _spot(night % Nights.NIGHTS_PER_CHAPTER)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
		elif _press != Vector2.INF:
			var moved: float = event.position.distance_to(_press)
			_press = Vector2.INF
			if moved < 24.0:
				_tap(event.position)


func _tap(at: Vector2) -> void:
	var best := -1
	var best_d := 52.0  # палец шире огня: берём ближайший в этом радиусе
	for i in SPOTS.size():
		var d := at.distance_to(_spot(i))
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	if Nights.is_unlocked(_night(best)):
		night_selected.emit(_night(best))
	else:
		locked_pressed.emit(_night(best))


## Плавная линия через все огни (и от левого края экрана к первому).
func _curve() -> PackedVector2Array:
	var pts: Array[Vector2] = [Vector2(-70, 76) * k, Vector2(-8, 80) * k]
	for i in SPOTS.size():
		pts.append(_spot(i))
	pts.append(_spot(5) + Vector2(-40, -6) * k)
	var out := PackedVector2Array()
	for i in range(1, pts.size() - 2):
		for step in 14:
			var t := step / 14.0
			out.append(pts[i].cubic_interpolate(pts[i + 1], pts[i - 1], pts[i + 2], t))
	out.append(pts[pts.size() - 2])
	return out


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var line := _curve()
	# Сколько огней уже пройдено подряд: до них линия горит.
	var lit := 0
	while lit < SPOTS.size() and SaveData.stars_of(_night(lit)) > 0:
		lit += 1
	var reach := lit if lit < SPOTS.size() and Nights.is_unlocked(_night(lit)) else lit - 1
	var lit_points := (reach + 1) * 14 + 1 if reach >= 0 else (15 if chapter == 0 or SaveData.stars_of(_night(0) - 1) > 0 else 0)
	# Пунктир до босса.
	var walked := 0.0
	for i in range(1, line.size()):
		walked += line[i].distance_to(line[i - 1])
		if walked >= 13.0 * k / U:
			walked = 0.0
			if i >= lit_points:
				draw_circle(line[i], 1.8 * k / U, Color(1, 1, 1, 0.32))
	if lit_points > 1:
		var done := line.slice(0, mini(lit_points, line.size()))
		draw_polyline(done, Color(GREEN, 0.18), 11.0 * k / U, true)
		draw_polyline(done, GREEN, 4.0 * k / U, true)
	for i in SPOTS.size():
		_draw_spot(i, t)


func _draw_spot(i: int, t: float) -> void:
	var night := _night(i)
	var c := _spot(i)
	var r := _radius(i)
	var done := SaveData.stars_of(night) > 0
	var open := Nights.is_unlocked(night)
	var boss := i == SPOTS.size() - 1 and not done
	var color := GREEN if done else (RED if boss else (GOLD if open else Color(0.56, 0.65, 0.82)))
	# Выбранная ночь: два кольца на воде расходятся от огня.
	if night == selected:
		var pulse := 1.0 + 0.06 * sin(t * 2.6)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.44))
		draw_arc(Vector2.ZERO, r * 2.4 * pulse, 0.0, TAU, 64, Color(color, 0.45), 2.6, true)
		draw_arc(Vector2.ZERO, r * 1.65 * pulse, 0.0, TAU, 64, Color(color, 0.9), 2.6, true)
		draw_set_transform(Vector2.ZERO)
	if done or open or boss:
		for g in 3:
			draw_circle(c, r + (3 - g) * 4.0, Color(color, 0.07 + g * 0.03))
	if done:
		draw_circle(c, r, Color("0b2d33"))
		draw_circle(c - Vector2(r, r) * 0.18, r * 0.62, Color(0.16, 0.48, 0.42, 0.75))
	elif boss:
		draw_circle(c, r, Color("1a0716"))
	elif open:
		draw_circle(c, r, Color("e08a10"))
		draw_circle(c - Vector2(0, r * 0.1), r * 0.88, Color("ffc24d"))
		draw_circle(c - Vector2(r, r) * 0.25, r * 0.4, Color(1.0, 0.96, 0.82, 0.8))
	else:
		draw_circle(c, r, Color("0a1a33"))
	draw_arc(c, r, 0.0, TAU, 48, Color(color, 1.0 if done or open or boss else 0.6), 2.6, true)
	if boss:
		var e := r * 1.5
		draw_texture_rect(EYE, Rect2(c - Vector2(e, e) / 2.0, Vector2(e, e)), false, Color(1, 1, 1, 1.0 if open else 0.7))
	else:
		var text := str(night + 1)
		var fs := int(r * 0.92)
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ink := Color("d6fff0") if done else (Color("2b1600") if open else Color(0.56, 0.65, 0.82))
		draw_string(FONT, c + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	# Звёзды пройденной ночи: под огнём, а у дальних мелких огней — над ним, чтобы не налезали на соседей.
	if done:
		var got := SaveData.stars_of(night)
		var s := maxf(13.0 * k, r * 0.78) if i < 3 else 10.0 * k
		var top := r + 3.0 * k if i < 3 else -r - s - 1.0 * k
		for j in 3:
			var at := c + Vector2((j - 1.5) * s * 1.05, top)
			draw_texture_rect(STAR_ON if j < got else STAR_OFF, Rect2(at, Vector2(s, s)), false)
