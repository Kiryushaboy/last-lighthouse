class_name TabPill
extends Panel
## Светящаяся плашка активной вкладки: одна на весь ряд, плавно переезжает к выбранной.
## Общая для переключателя вкладок Магазина и нижней панели, чтобы они вели себя одинаково.
## Кладётся в слой (обычный Control) под рядом кнопок: слой и ряд занимают одно и то же место.

const MOVE := 0.24  ## секунд на переезд

var _target: Control
var _tween: Tween


static func make(radius: int) -> TabPill:
	var p := TabPill.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.24, 0.42)
	st.border_color = WatchUi.CYAN
	st.set_border_width_all(3)
	st.set_corner_radius_all(radius)
	st.shadow_color = Color(WatchUi.CYAN, 0.35)
	st.shadow_size = 12
	st.anti_aliasing_size = 1.5
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	return p


## Слой для плашки: ставится в тот же контейнер перед рядом кнопок.
static func layer(pill: TabPill) -> Control:
	var l := Control.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(pill)
	return l


## Переехать к кнопке. animate=false — встать сразу (первый показ).
func go(target: Control, animate := true) -> void:
	if _target and not _target.resized.is_connected(_snap):
		pass
	if _target and _target != target and _target.resized.is_connected(_snap):
		_target.resized.disconnect(_snap)
	var first := _target == null or not visible or target.size.x <= 0.0
	_target = target
	if not target.resized.is_connected(_snap):
		target.resized.connect(_snap)
	if _tween:
		_tween.kill()
	if first or not animate:
		_snap()
		return
	_tween = create_tween().set_ignore_time_scale().set_parallel()
	_tween.tween_property(self, "position", target.position, MOVE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "size", target.size, MOVE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _snap() -> void:
	if not _target or _target.size.x <= 0.0:
		return
	if _tween and _tween.is_running():
		return
	position = _target.position
	size = _target.size
	visible = true


## Плавно сменить цвет надписи и яркость значка вкладки.
static func tint(label: Label, icon: Control, on: bool, off_alpha: float, animate: bool) -> void:
	var col := Color.WHITE if on else Color(0.5, 0.565, 0.706)
	var a := 1.0 if on else off_alpha
	if not animate or not label.is_inside_tree():
		label.add_theme_color_override("font_color", col)
		icon.modulate.a = a
		return
	var from := label.get_theme_color("font_color")
	var tw := label.create_tween().set_ignore_time_scale().set_parallel()
	tw.tween_method(func(c: Color) -> void: label.add_theme_color_override("font_color", c), from, col, MOVE * 0.8)
	tw.tween_property(icon, "modulate:a", a, MOVE * 0.8)
