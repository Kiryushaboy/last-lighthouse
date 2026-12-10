class_name DepthPath
extends Control
## Ночи главы как отметки глубины под маяком: шесть огней на столбе света уходят ко дну, где ждёт босс.
## Пройденные ночи золотые со звёздами, выбранная белая и крупная, закрытые тусклые, последняя — босс.
## Слева шкала глубины. Нажатие на открытую ночь выбирает её.

signal night_selected(night: int)
signal locked_pressed(night: int)

const U := AbyssScene.U
const DEPTHS := [54.0, 110.0, 172.0, 234.0, 290.0, 344.0]  ## глубина отметок на макете, от поверхности
const FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const STAR_ON := preload("res://art/menu/icon_star_on.png")
const STAR_OFF := preload("res://art/menu/icon_star_off.png")
const EYE := preload("res://art/menu/icon_eye.png")
const GOLD := Color("ffd56b")
const RED := Color("ff5a8a")
const DIM := Color(0.45, 0.54, 0.71)

var chapter := 0
var selected := -1
var here := -1  ## ночь, на которой игрок остановился
var kd := 1.0  ## насколько сжата глубина на коротких экранах
var here_text := ""  ## подпись у выбранной ночи: «вы здесь» или «выбрана»
var name_text := ""  ## имя выбранной ночи
var boss_title := ""
var boss_when := ""
var boss_color := RED
var metre_text := "%d м"
var _press := Vector2.INF
var _text_font: Font
var _cap_font: FontVariation


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_text_font = ThemeDB.get_project_theme().default_font
	_cap_font = FontVariation.new()
	_cap_font.base_font = _text_font
	_cap_font.spacing_glyph = 3
	_cap_font.variation_embolden = 0.6


func set_chapter(ch: int) -> void:
	chapter = ch
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _night(i: int) -> int:
	return chapter * Nights.NIGHTS_PER_CHAPTER + i


func _spot(i: int) -> Vector2:
	return Vector2(AbyssScene.AXIS, DEPTHS[i] * U * kd)


func _radius(i: int) -> float:
	return (19.0 if _night(i) == selected else 13.0) * U * clampf(kd + 0.12, 0.8, 1.0)


## До какой отметки дошёл свет: -1, если в этой главе ещё не были.
func reach() -> int:
	var lit := 0
	while lit < DEPTHS.size() and SaveData.stars_of(_night(lit)) > 0:
		lit += 1
	if lit < DEPTHS.size() and Nights.is_unlocked(_night(lit)):
		return lit
	return lit - 1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
		elif _press != Vector2.INF:
			var moved: float = event.position.distance_to(_press)
			_press = Vector2.INF
			if moved < 24.0:
				_tap(event.position)


## Палец начал листать главы: это уже не нажатие на ночь.
func cancel_press() -> void:
	_press = Vector2.INF


func _tap(at: Vector2) -> void:
	var best := -1
	var best_d := 56.0  # палец шире огня: берём ближайший в этом радиусе
	for i in DEPTHS.size():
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


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var r := reach()
	var x := AbyssScene.AXIS
	var lit_y := _spot(r).y if r >= 0 else 0.0
	# Сердцевина столба света до текущей ночи, ниже пунктир до дна.
	if r >= 0:
		draw_line(Vector2(x, 0), Vector2(x, lit_y), Color(1.0, 0.71, 0.18, 0.25), 12.0)
		draw_line(Vector2(x, 0), Vector2(x, lit_y), Color("fff3c4"), 5.0, true)
	var y := lit_y + 6.0
	while y < _spot(5).y:
		draw_line(Vector2(x, y), Vector2(x, minf(y + 9.0, _spot(5).y)), Color(DIM, 0.9), 3.0)
		y += 20.0
	# Шкала глубины слева.
	for i in DEPTHS.size():
		var on := i <= r
		var c := Color(0.9, 0.95, 1.0, 1.0) if on else Color(0.5, 0.58, 0.74, 0.7)
		var at := Vector2(15, _spot(i).y)
		draw_string(_cap_font, at + Vector2(0, 7), metre_text % ((i + 1) * 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, c)
		draw_line(at + Vector2(54, 0), at + Vector2(54 + (26 if on else 14), 0), c, 2.5)
	for i in DEPTHS.size():
		_draw_spot(i, t)


func _draw_spot(i: int, t: float) -> void:
	var night := _night(i)
	var c := _spot(i)
	var r := _radius(i)
	var done := SaveData.stars_of(night) > 0
	var open := Nights.is_unlocked(night)
	var now := night == selected
	var boss := i == DEPTHS.size() - 1 and not done
	var color := Color.WHITE if now and not boss else (GOLD if done else (boss_color if boss else (GOLD if open else DIM)))
	if now:
		var pulse := 1.0 + 0.07 * sin(t * 2.6)
		draw_arc(c, r * 1.42 * pulse, 0.0, TAU, 64, Color(color, 0.3), 5.0, true)
	if done or open or boss:
		for g in 3:
			draw_circle(c, r + (3 - g) * 5.0, Color(color, 0.06 + g * 0.03))
	if now and not boss:
		draw_circle(c, r, Color("ffe9a8"))
		draw_circle(c - Vector2(r, r) * 0.2, r * 0.6, Color(1, 1, 1, 0.85))
	elif done:
		draw_circle(c, r, Color("ffc23d"))
		draw_circle(c - Vector2(r, r) * 0.2, r * 0.55, Color(1.0, 0.95, 0.77, 0.8))
	elif boss and now:
		draw_circle(c, r, Color("ffd0dc"))
	else:
		draw_circle(c, r, Color(0.016, 0.035, 0.08, 0.92))
	draw_arc(c, r, 0.0, TAU, 48, Color(color, 1.0 if done or open or boss else 0.75), 3.5, true)
	if boss and not now:
		var e := r * 1.45
		draw_texture_rect(EYE, Rect2(c - Vector2(e, e) / 2.0, Vector2(e, e)), false, Color(1, 1, 1, 1.0 if open else 0.8))
	else:
		var text := str(night + 1)
		var fs := int(r * (0.92 if text.length() < 3 else 0.74))
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ink := Color("2b1600") if done or now else Color(color, 0.95)
		draw_string(FONT, c + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	var right := c.x + r + 14.0
	if now and i < DEPTHS.size() - 1:
		# Подпись выбранной ночи: «вы здесь» и её имя.
		_shadowed(_cap_font, Vector2(right + 6, c.y - 6), here_text.to_upper(), 19, Color("ffe08a"))
		_shadowed(_text_font, Vector2(right + 6, c.y + 22), name_text, 23, Color.WHITE)
	elif done and i < DEPTHS.size() - 1:
		var got := SaveData.stars_of(night)
		var s := 24.0
		for j in 3:
			draw_texture_rect(STAR_ON if j < got else STAR_OFF, Rect2(Vector2(right + j * s * 1.05, c.y - s / 2.0), Vector2(s, s)), false)
	if i == DEPTHS.size() - 1 and boss_title != "":
		var tint := boss_color.lerp(Color.WHITE, 0.35)
		var lines := _wrap(boss_title.to_upper(), 19, 720.0 - right - 16.0)
		var top := c.y - 6.0 - (lines.size() - 1) * 11.0
		for j in lines.size():
			_shadowed(_cap_font, Vector2(right + 6, top + j * 22.0), lines[j], 19, tint)
		_shadowed(_text_font, Vector2(right + 6, top + lines.size() * 22.0 + 4.0), boss_when, 22, Color(0.9, 0.88, 0.92))


func _shadowed(font: Font, at: Vector2, text: String, fs: int, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.01, 0.02, 0.06, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


## Разбить подпись на строки по словам, чтобы она не ушла за край экрана.
func _wrap(text: String, fs: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		var probe := word if line == "" else line + " " + word
		if line != "" and _cap_font.get_string_size(probe, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
			out.append(line)
			line = word
		else:
			line = probe
	if line != "":
		out.append(line)
	return out
