class_name WatchUi
extends RefCounted
## Общие детали экранов в стиле главного меню «Вахта»: без рамок-карточек, одна золотая кнопка,
## тонкие светящиеся линии вместо плашек, значки из art/menu.

const U := 720.0 / 390.0
const TITLE_FONT := preload("res://ui/fonts/RussoOne-Regular.ttf")
const PLAY := preload("res://art/menu/play.png")
const PLAY_OFF := preload("res://art/menu/play_off.png")
const SHELL := preload("res://art/menu/icon_shell.png")
const CHECK := preload("res://art/menu/icon_check.png")
const STAR_ON := preload("res://art/menu/icon_star_on.png")
const STAR_OFF := preload("res://art/menu/icon_star_off.png")
const PLAY_ICON := preload("res://art/menu/icon_play.png")
const CYAN := Color("4dd9ff")
const SKY := Color("7fe3ff")
const GOLD := Color("ffd56b")
const MINT := Color("7ff5c8")
const VIOLET := Color("b388ff")
const MUTED := Color(0.56, 0.64, 0.78)
const SOFT := Color(0.73, 0.79, 0.91)
const NIGHT := Color(0.016, 0.035, 0.08)


## Затемнение поверх боя или меню. Возвращает слой, чтобы его можно было проявлять.
static func dim(parent: Node, alpha := 0.86) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(NIGHT, alpha)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(d)
	return d


## Главная золотая кнопка: заголовок и мелкая строка под ним. Надписи — в метах "title" и "sub".
static func cta(title: String, sub := "") -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(610, 137)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pic := picture(PLAY, 0)
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.position = Vector2(-40, -40) * U
	pic.size = Vector2(410, 154) * U
	b.add_child(pic)
	var t := Label.new()
	t.add_theme_font_override("font", TITLE_FONT)
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color("2b1600"))
	t.add_theme_constant_override("outline_size", 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var s := Label.new()
	s.add_theme_font_size_override("font_size", 23)
	s.add_theme_color_override("font_color", Color(0.17, 0.09, 0.0, 0.8))
	s.add_theme_constant_override("outline_size", 0)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.position = Vector2(0, 84)
	s.size = Vector2(610, 30)
	b.add_child(s)
	var shell := picture(SHELL, 0)
	shell.size = Vector2(64, 64)
	shell.visible = false
	b.add_child(shell)
	b.set_meta("pic", pic)
	b.set_meta("title", t)
	b.set_meta("sub", s)
	b.set_meta("shell", shell)
	set_cta(b, title, sub)
	UiFx.add_press_feedback(b)
	return b


## shell — после заголовка стоит ракушка: цена пишется «сумма, затем ракушка».
static func set_cta(b: Button, title: String, sub := "", on := true, shell := false) -> void:
	var t: Label = b.get_meta("title")
	var s: Label = b.get_meta("sub")
	t.text = title
	s.text = sub
	t.position = Vector2(0, 14 if sub != "" else 0)
	t.size = Vector2(610, 74 if sub != "" else 126)
	# Длинный заголовок уменьшаем, чтобы он помещался в кнопку.
	var fs := 44
	while fs > 28 and TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 540.0:
		fs -= 2
	t.add_theme_font_size_override("font_size", fs)
	var icon: TextureRect = b.get_meta("shell")
	icon.visible = shell
	if shell:
		var w := TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		# Число и ракушка читаются одним словом: ракушка ростом с цифру, вплотную к ней.
		var side := 64.0 * fs / 44.0
		var place := shell_rect(Vector2(305.0 + w / 2.0, t.position.y + t.size.y / 2.0 + 1.0), side, 12.0)
		var shift := (place.position.x + side * (1.0 - SHELL_PAD) - (305.0 + w / 2.0)) / 2.0
		t.position.x = -shift
		icon.size = place.size
		icon.position = place.position - Vector2(shift, 0)
		icon.modulate.a = 1.0 if on else 0.6
	(b.get_meta("pic") as TextureRect).texture = PLAY if on else PLAY_OFF
	b.disabled = not on


## У картинки ракушки прозрачные поля: видимая часть занимает середину. Чтобы ракушка стояла
## вплотную к числу и на одной высоте с цифрами, место считаем по видимой части.
const SHELL_PAD := 0.18      ## доля поля слева и справа
const SHELL_CENTER := 0.52   ## где по высоте середина видимой ракушки

## Прямоугольник ракушки со стороной side: видимый край в gap пикселях правее точки at,
## середина по высоте на at.y.
static func shell_rect(at: Vector2, side: float, gap: float) -> Rect2:
	return Rect2(at.x + gap - side * SHELL_PAD, at.y - side * SHELL_CENTER, side, side)


## Заголовок экрана шрифтом названия.
static func title(text: String, font_size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Мелкая подпись заглавными буквами с разрядкой.
static func caption(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.uppercase = true
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 3
	font.variation_embolden = 0.6
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func text(t: String, font_size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func picture(tex: Texture2D, side: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		t.custom_minimum_size = Vector2(side, side)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return t


static func spacer(height: int, width := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Тонкая светящаяся линия во всю ширину: делит экран вместо рамок.
static func line(color := CYAN) -> Control:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	grad.colors = PackedColorArray([Color(color, 0.0), Color(color, 0.3), Color(color, 0.3), Color(color, 0.0)])
	var tex := GradientTexture1D.new()
	tex.gradient = grad
	tex.width = 64
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Второстепенное действие: просто текст, без рамки.
static func link(t: String, color := SOFT, font_size := 27) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, color)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	var st := StyleBoxEmpty.new()
	st.content_margin_left = 18
	st.content_margin_right = 18
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, st)
	UiFx.add_press_feedback(b)
	return b


## Кнопка-таблетка с тонкой кромкой (награда за ролик и подобное). Слева можно поставить значок.
static func pill(t: String, color: Color, icon: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 92)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, color.lightened(0.45))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	if icon:
		b.icon = icon
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.add_theme_constant_override("h_separation", 14)
		b.add_theme_color_override("icon_normal_color", color.lightened(0.45))
		b.add_theme_color_override("icon_hover_color", color.lightened(0.45))
		b.add_theme_color_override("icon_pressed_color", color.lightened(0.45))
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color.darkened(0.82), 0.82)
	st.border_color = Color(color, 0.66)
	st.set_border_width_all(3)
	st.set_corner_radius_all(46)
	st.content_margin_left = 40
	st.content_margin_right = 40
	st.shadow_color = Color(color, 0.2)
	st.shadow_size = 14
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, st)
	UiFx.add_press_feedback(b)
	return b


## Круглая кнопка «✕».
static func close_button() -> Button:
	var b := Button.new()
	b.text = "✕"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(74, 74)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", Color(0.81, 0.88, 1))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.1, 0.2, 0.9)
	st.border_color = Color(1, 1, 1, 0.18)
	st.set_border_width_all(3)
	st.set_corner_radius_all(37)
	st.anti_aliasing_size = 1.5
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	UiFx.add_press_feedback(b)
	return b


## Плашка с ракушкой и числом в цветах меню. Число — в мете "label".
static func shell_chip() -> PanelContainer:
	var chip := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.1, 0.2, 0.9)
	st.border_color = Color(CYAN, 0.45)
	st.set_border_width_all(3)
	st.set_corner_radius_all(37)
	st.content_margin_left = 24
	st.content_margin_right = 14
	st.shadow_color = Color(CYAN, 0.16)
	st.shadow_size = 12
	st.anti_aliasing_size = 1.5
	chip.add_theme_stylebox_override("panel", st)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.custom_minimum_size.y = 74
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	chip.add_child(row)
	# Везде в игре: сначала сумма, затем ракушка.
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_constant_override("outline_size", 0)
	row.add_child(l)
	row.add_child(picture(SHELL, 48))
	chip.set_meta("label", l)
	return chip


## Строка условия звезды: звезда (горит или нет) и текст.
static func goal(done: bool, t: String, dim_undone := true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var star := picture(STAR_ON if done else STAR_OFF, 42)
	star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(star)
	var l := text(t, 27, Color.WHITE if done or not dim_undone else MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


## Русское склонение после числа: 1 ночь, 2 ночи, 5 ночей.
static func plural(n: int, one: String, few: String, many: String) -> String:
	var d := n % 10
	var h := n % 100
	if d == 1 and h != 11:
		return one
	if d >= 2 and d <= 4 and (h < 12 or h > 14):
		return few
	return many


## Кольцо прогресса с числом или галочкой внутри.
class Ring extends Control:
	var fraction := 0.0
	var color := Color("4dd9ff")
	var label := ""
	var done := false
	var faded := false

	func _init(side := 100.0) -> void:
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 8.0
		var a := 0.45 if faded else 1.0
		draw_circle(c, r + 2.0, Color(0.03, 0.07, 0.14, 0.9))
		draw_arc(c, r, 0.0, TAU, 64, Color(1, 1, 1, 0.11), 7.0, true)
		var f := 1.0 if done else clampf(fraction, 0.0, 1.0)
		if f > 0.0:
			var to := -PI / 2.0 + TAU * f
			draw_arc(c, r, -PI / 2.0, to, 64, Color(color, 0.22 * a), 13.0, true)
			draw_arc(c, r, -PI / 2.0, to, 64, Color(color, a), 7.0, true)
			if f < 1.0:
				draw_circle(c + Vector2(0, -r), 3.5, color)
				draw_circle(c + Vector2.from_angle(to) * r, 3.5, color)
		if done:
			var s := r * 0.95
			draw_texture_rect(WatchUi.CHECK, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(1, 1, 1, a))
		elif label != "":
			var font := WatchUi.TITLE_FONT
			var fs := 26
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
