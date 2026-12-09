class_name NavBar
extends PanelContainer
## Нижние вкладки, как в обычных приложениях: «Маяк», «Бонусы», «Герои», «Сундук».
## Одинаковая панель в главном меню и в мастерской, поэтому переход выглядит как смена вкладки.

signal selected(id: String)

const ITEMS := [
	["home", "Маяк", "res://art/menu/icon_lighthouse.png"],
	["perks", "Бонусы", "res://art/menu/icon_bonus.png"],
	["heroes", "Герои", "res://art/menu/icon_hero.png"],
	["shop", "Сундук", "res://art/menu/icon_chest_gold.png"],
]
const HEIGHT := 124.0

var _tabs := {}
var _active := ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 24
	offset_right = -24
	offset_top = -HEIGHT - 24
	offset_bottom = -24
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Как в макете «Вахты»: тёмно-синяя плашка с тонкой кромкой, одинаковая во всех главах.
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.09, 0.19, 0.96)
	st.border_color = Color(0.16, 0.26, 0.43)
	st.set_border_width_all(3)
	st.set_corner_radius_all(50)
	st.set_content_margin_all(6)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 26
	st.shadow_offset = Vector2(0, -6)
	st.anti_aliasing_size = 1.5
	add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	for item in ITEMS:
		row.add_child(_make_tab(item[0], tr(item[1]), load(item[2])))


## Подписать первую вкладку иначе: в бою «Маяк» уводит назад к итогам ночи.
func set_home_text(text: String) -> void:
	(_tabs["home"].get_meta("label") as Label).text = text


func set_active(id: String) -> void:
	_active = id
	for key in _tabs:
		var b: Button = _tabs[key]
		var on: bool = key == id
		(b.get_meta("icon") as Control).modulate = Color(1, 1, 1, 1.0 if on else 0.72)
		var l := b.get_meta("label") as Label
		l.add_theme_color_override("font_color", Color(1, 1, 1) if on else Color(0.44, 0.51, 0.66))
		(b.get_meta("line") as Control).modulate.a = 1.0 if on else 0.0


## Красная точка на вкладке: что-то ждёт игрока (например, сундук дня).
func set_dot(id: String, on: bool) -> void:
	(_tabs[id].get_meta("dot") as Control).visible = on


func _make_tab(id: String, text: String, tex: Texture2D) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, HEIGHT - 12)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: selected.emit(id))
	UiFx.add_press_feedback(b)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(66, 62)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_constant_override("outline_size", 0)
	box.add_child(l)
	# Светящаяся чёрточка под активной вкладкой.
	var line := Panel.new()
	var ls := StyleBoxFlat.new()
	ls.bg_color = Color("4dd9ff")
	ls.set_corner_radius_all(4)
	ls.shadow_color = Color(0.3, 0.85, 1, 0.6)
	ls.shadow_size = 8
	line.add_theme_stylebox_override("panel", ls)
	line.custom_minimum_size = Vector2(60, 7)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	var dot := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 0.23, 0.36)
	st.set_corner_radius_all(10)
	st.shadow_color = Color(1, 0.23, 0.36, 0.6)
	st.shadow_size = 8
	dot.add_theme_stylebox_override("panel", st)
	dot.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dot.offset_left = 16
	dot.offset_right = 36
	dot.offset_top = 10
	dot.offset_bottom = 30
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	b.add_child(dot)
	b.set_meta("icon", icon)
	b.set_meta("label", l)
	b.set_meta("line", line)
	b.set_meta("dot", dot)
	_tabs[id] = b
	return b
