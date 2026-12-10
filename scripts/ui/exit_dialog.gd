class_name ExitDialog
extends CanvasLayer
## Вопрос «Выйти из игры?» по кнопке «Назад» на главном экране. Маяк остаётся виден под затемнением.
## Золотая кнопка оставляет в игре, выход — тихой ссылкой под ней. Собирается кодом.

var _dim: ColorRect
var _box: VBoxContainer


func _ready() -> void:
	layer = 20
	hide()
	_dim = WatchUi.dim(self, 0.9)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	add_child(margin)
	SafeArea.apply_margin.call_deferred(margin)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 14)
	margin.add_child(_box)
	_box.add_child(WatchUi.caption(tr("Последний маяк"), 21, WatchUi.CYAN))
	(_box.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(WatchUi.title(tr("Выйти из игры?"), 56))
	var sub := WatchUi.text(tr("Маяк будет ждать вашей вахты."), 26, WatchUi.SOFT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(sub)
	_box.add_child(WatchUi.spacer(26))
	var stay := WatchUi.cta(tr("Остаться"))
	stay.pressed.connect(close)
	_box.add_child(stay)
	_box.add_child(WatchUi.spacer(6))
	var quit := WatchUi.link(tr("Выйти"), Color(1.0, 0.56, 0.69))
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(App.quit_game)
	_box.add_child(quit)


func open() -> void:
	show()
	_dim.modulate.a = 0.0
	_box.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(_dim, "modulate:a", 1.0, 0.2)
	t.tween_property(_box, "modulate:a", 1.0, 0.2)


func close() -> void:
	hide()
