class_name UiTheme
extends RefCounted
## Интерфейс в цветах главы: рамки, свечение и фон окон берут цвета из Nights.CHAPTERS[].theme.
## Меняем общую тему проекта, поэтому перекрашиваются сразу все кнопки и окна.

static var chapter := -1
static var accent := Color(0.3, 0.85, 1.0)


## Перекрасить интерфейс под главу. Повторный вызов с той же главой ничего не делает.
static func apply(ch: int) -> void:
	ch = clampi(ch, 0, Nights.CHAPTERS.size() - 1)
	if ch == chapter:
		return
	chapter = ch
	var th: Dictionary = Nights.CHAPTERS[ch].theme
	accent = th.rim
	var base: Color = th.bg
	# Фон окон всегда тёмный, чтобы текст читался и в светлых главах (Ледяной север).
	var dark := Color.from_hsv(base.h, minf(base.s, 0.75), minf(base.v, 0.16) * 0.75 + 0.02)
	var theme := ThemeDB.get_project_theme()
	# Стиль «Ночное стекло»: полупрозрачные тёмные панели, тонкая светлая кромка с оттенком главы.
	var rim := accent.lerp(Color.WHITE, 0.55)
	var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	normal.bg_color = Color(dark.lightened(0.07), 0.72)
	normal.border_color = Color(rim, 0.24)
	var panel := theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	panel.bg_color = Color(dark, 0.88)
	panel.border_color = Color(rim, 0.2)
	var fill := theme.get_stylebox("fill", "ProgressBar") as StyleBoxFlat
	fill.bg_color = accent.lerp(Color(0.45, 0.95, 0.82), 0.5)
	fill.shadow_color = Color(fill.bg_color, 0.5)


## Тёмный цвет для плиток внутри окон.
static func tile_bg() -> Color:
	var panel := ThemeDB.get_project_theme().get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	return panel.bg_color.lightened(0.07)


## Светлая кромка стеклянных панелей в цвет главы.
static func rim() -> Color:
	return accent.lerp(Color.WHITE, 0.55)


## Стеклянная плашка: полупрозрачный тёмный фон и тонкая кромка.
static func glass(radius := 28, alpha := 0.62, margin := 14) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	var panel := ThemeDB.get_project_theme().get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	st.bg_color = Color(panel.bg_color.lightened(0.05), alpha)
	st.border_color = Color(rim(), 0.2)
	st.set_border_width_all(2)
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(margin)
	st.anti_aliasing_size = 1.5
	return st


## Фон полноэкранного окна: глубокая ночь и мягкое сияние сверху в цвет главы.
static func add_backdrop(parent: Node) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(accent.darkened(0.45), 0.55), Color(accent, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(1.1, 0.55)
	var glow := TextureRect.new()
	glow.texture = tex
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glow)


## Стеклянная плашка с ракушкой и числом. Число — в мете "label".
static func shell_chip() -> PanelContainer:
	var chip := PanelContainer.new()
	var st := glass(36, 0.6, 0)
	st.content_margin_left = 12
	st.content_margin_right = 24
	chip.add_theme_stylebox_override("panel", st)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.custom_minimum_size.y = 64
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	chip.add_child(row)
	var icon := TextureRect.new()
	icon.texture = preload("res://art/sprites/seashell.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(40, 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 30)
	row.add_child(l)
	chip.set_meta("label", l)
	return chip


## Круглая стеклянная кнопка «✕» для закрытия окна.
static func close_button() -> Button:
	var b := Button.new()
	b.text = "✕"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(64, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	var st := glass(32, 0.6, 0)
	for name in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(name, st)
	return b


## Заголовок окна в стиле «Ночное стекло»: крупно слева.
static func title_label(text: String, font_size := 46) -> Label:
	var l := Label.new()
	l.theme_type_variation = &"TitleLabel"
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
