class_name ShellMark
extends Control
## Ракушка рядом с числом. Ставится в строку сразу после надписи с числом и сама встаёт
## по цифрам: по высоте чуть выше цифры, низом на линии строки, а не по рамке картинки.
## У картинки ракушки прозрачные поля, поэтому всё считается по её видимой части.

const TEX := preload("res://art/menu/icon_shell.png")
## Видимая часть ракушки в долях картинки: слева, сверху, ширина, высота.
const VIS := Rect2(48.0 / 256.0, 59.0 / 256.0, 160.0 / 256.0, 151.0 / 256.0)
const GROW := 1.22   ## во сколько раз ракушка выше цифры
const DROP := 0.04   ## на какую долю высоты цифры ножка ракушки опускается ниже линии строки

var label: Label     ## надпись с числом, по которой равняемся
var dim := 1.0       ## прозрачность (недоступная цена тусклее)


static func after(l: Label) -> ShellMark:
	var m := ShellMark.new()
	m.label = l
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.resized.connect(m.queue_redraw)
	l.item_rect_changed.connect(m.queue_redraw)
	return m


## Высота цифры этим шрифтом (по самой цифре «0»).
static func digit_height(font: Font, fs: int) -> float:
	var ts := TextServerManager.get_primary_interface()
	var rids := font.get_rids()
	if not rids.is_empty():
		var size := Vector2i(fs, 0)
		var glyph := ts.font_get_glyph_index(rids[0], fs, 48, 0)
		var h := ts.font_get_glyph_size(rids[0], size, glyph).y
		if h > 2.0:
			return h - 2.0  # у растра глифа по пикселю поля сверху и снизу
	return fs * 0.7


## Где рисовать ракушку: left — левый край видимой части, base — линия строки (низ цифр).
static func rect_at(left: float, base: float, font: Font, fs: int) -> Rect2:
	var cap := digit_height(font, fs)
	var side := cap * GROW / VIS.size.y
	var bottom := base + cap * DROP
	return Rect2(left - side * VIS.position.x, bottom - side * VIS.end.y, side, side)


## Ширина видимой части ракушки для такого шрифта.
static func width_for(font: Font, fs: int) -> float:
	return digit_height(font, fs) * GROW / VIS.size.y * VIS.size.x


## Линия строки у надписи, выровненной по центру, от её верхнего края.
static func baseline_in(l: Label) -> float:
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	return (l.size.y - font.get_height(fs)) / 2.0 + font.get_ascent(fs)


func _get_minimum_size() -> Vector2:
	if not label:
		return Vector2.ZERO
	return Vector2(ceilf(width_for(label.get_theme_font("font"), label.get_theme_font_size("font_size"))), 0)


func _draw() -> void:
	if not label:
		return
	var base := label.position.y - position.y + baseline_in(label)
	draw_texture_rect(TEX, rect_at(0.0, base, label.get_theme_font("font"), label.get_theme_font_size("font_size")),
			false, Color(1, 1, 1, dim))
