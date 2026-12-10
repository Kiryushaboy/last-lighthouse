class_name ExitDialog
extends CanvasLayer
## Вопрос «Выйти из игры?» по кнопке «Назад» на главном экране: небольшое окошко посреди экрана,
## маяк остаётся виден вокруг. Касание мимо окошка или «Остаться» закрывает вопрос. Собирается кодом.

var _dim: ColorRect
var _panel: PanelContainer


func _ready() -> void:
	layer = 20
	hide()
	_dim = WatchUi.dim(self, 0.62)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.035, 0.075, 0.155, 0.97)
	st.border_color = Color(WatchUi.CYAN, 0.45)
	st.set_border_width_all(3)
	st.set_corner_radius_all(40)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 36
	st.content_margin_bottom = 34
	st.shadow_color = Color(WatchUi.CYAN, 0.14)
	st.shadow_size = 22
	st.anti_aliasing_size = 1.5
	_panel.add_theme_stylebox_override("panel", st)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	_panel.add_child(box)
	box.add_child(WatchUi.title(tr("Выйти из игры?"), 36))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var quit := WatchUi.pill(tr("Выйти"), Color(0.5, 0.66, 0.95))
	var stay := WatchUi.pill(tr("Остаться"), WatchUi.GOLD)
	for b: Button in [quit, stay]:
		b.custom_minimum_size = Vector2(216, 80)
		b.add_theme_font_size_override("font_size", 26)
		row.add_child(b)
	quit.pressed.connect(App.quit_game)
	stay.pressed.connect(close)


func open() -> void:
	show()
	_dim.modulate.a = 0.0
	_panel.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(_dim, "modulate:a", 1.0, 0.18)
	t.tween_property(_panel, "modulate:a", 1.0, 0.18)


func close() -> void:
	hide()
