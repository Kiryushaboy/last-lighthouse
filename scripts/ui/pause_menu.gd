class_name PauseMenu
extends CanvasLayer
## Пауза: какая ночь и сколько до рассвета, задания ночи со звёздами, настройки, одна золотая кнопка.
## Бой остаётся виден под затемнением. Собирается кодом.

signal resume_pressed
signal restart_pressed
signal menu_pressed
signal open_requested  ## нажали Esc, когда меню закрыто; решает Main

var _dim: ColorRect
var _box: VBoxContainer
var _caption: Label
var _sub: Label
var _goals: VBoxContainer
var _goals_line: Control
var _taken: HFlowContainer


func _ready() -> void:
	_build()
	visibility_changed.connect(_on_visibility_changed)


func _build() -> void:
	_dim = WatchUi.dim(self, 0.93)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	SafeArea.apply_margin.call_deferred(margin)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 22)
	margin.add_child(_box)

	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	_box.add_child(head)
	_caption = WatchUi.caption("", 21, WatchUi.CYAN)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_caption)
	head.add_child(WatchUi.title(tr("Пауза"), 76))
	_sub = WatchUi.text("", 26, WatchUi.SOFT)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_sub)

	_goals_line = WatchUi.line()
	_box.add_child(_goals_line)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override("separation", 12)
	_box.add_child(_goals)
	_box.add_child(WatchUi.line())

	_box.add_child(SettingsPanel.new())

	# Значки взятых улучшений с цифрой уровня — видно, чем вы уже прокачались.
	_taken = HFlowContainer.new()
	_taken.alignment = FlowContainer.ALIGNMENT_CENTER
	_taken.add_theme_constant_override("h_separation", 10)
	_box.add_child(_taken)

	_box.add_child(WatchUi.spacer(4))
	var resume := WatchUi.cta(tr("Продолжить"))
	resume.pressed.connect(resume_pressed.emit)
	_box.add_child(resume)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 30)
	_box.add_child(links)
	var restart := WatchUi.link(tr("Начать заново"))
	restart.pressed.connect(restart_pressed.emit)
	links.add_child(restart)
	var to_menu := WatchUi.link(tr("Выйти к маяку"))
	to_menu.pressed.connect(menu_pressed.emit)
	links.add_child(to_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			resume_pressed.emit()
		else:
			open_requested.emit()
		get_viewport().set_input_as_handled()


## Окно проявляется каждый раз, когда его показывают.
func _on_visibility_changed() -> void:
	if visible:
		_dim.modulate.a = 0.0
		create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.2)
		UiFx.stagger(_box.get_children(), 0.04, 0.0)


## Что за ночь и что осталось сделать. goals — строки [текст, состояние]: 1 выполнено, 0 в процессе,
## -1 провалено. Пустой список (обучение, бесконечная ночь) прячет блок заданий.
func set_info(caption: String, sub: String, goals: Array) -> void:
	_caption.text = caption
	_sub.text = sub
	_sub.visible = sub != ""
	for c in _goals.get_children():
		c.queue_free()
	_goals.visible = not goals.is_empty()
	_goals_line.visible = not goals.is_empty()
	for g in goals:
		var row := WatchUi.goal(g[1] > 0, g[0], false)
		if g[1] < 0:
			row.modulate.a = 0.45
		_goals.add_child(row)


func show_upgrades(taken: Dictionary) -> void:
	for c in _taken.get_children():
		c.queue_free()
	_taken.visible = not taken.is_empty()
	for id: String in Upgrades.WEAPON_ORDER + Upgrades.amulet_ids():
		var lvl: int = taken.get(id, 0)
		if lvl == 0:
			continue
		var icon := UpgradeIcon.new()
		icon.id = id
		icon.icon_size = 64.0
		icon.glow = false
		var badge := Label.new()
		badge.text = str(lvl)
		badge.add_theme_font_size_override("font_size", 21)
		badge.add_theme_color_override("font_color", WatchUi.GOLD)
		badge.position = Vector2(46, 38)
		icon.add_child(badge)
		_taken.add_child(icon)
