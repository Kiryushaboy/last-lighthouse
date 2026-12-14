class_name TipLine
extends CanvasLayer
## Строка-подсказка обучения: бой не останавливает, висит несколько секунд и уходит.
## Каждая подсказка показывается один раз за всю игру (SaveData.seen_mobs, ключ "tip_<имя>").
## Подсказки не накладываются: ждут своей очереди, а при табличке врага и выборе улучшения прячутся.
## Та же плашка — голос маскота Анемони (say): портрет вместо значка, реплика момента вылазки.

const SHOW_TIME := 5.0
const SAY_GAP := 22.0  ## Анемоня говорит не чаще, чем раз во столько секунд (кроме «поймал» в прятках)
const SAY_STALE := 8.0  ## реплика к моменту боя, не сказанная за это время, уже не к месту
const GOLD := Color(1.0, 0.84, 0.4)

## Значок, выделенное начало, продолжение, вторая строка тише.
const TIPS := {
	"shell": ["shell", "Ракушка.", "Остаётся у вас после вылазки.", "На ракушки улучшают героя в мастерской"],
	"hearts": ["heart", "Сердце потеряно.", "Кончатся сердца, и вылазка окончена.", "Не давайте врагам подойти вплотную"],
	"dark": ["dark", "Тьма сгущается.", "Врагов больше с каждой минутой.", "Чем дольше бой, тем труднее"],
	"goal": ["goal", "До вожака.", "Побеждайте врагов: счёт в углу сверху.", "Вожак сторожит путь дальше"],
	"camp": ["camp", "Привал.", "Сердце вернулось, тьма ждёт.", "Возьмите один предмет и идите дальше"],
}

var main: Node
var _queue: Array[String] = []
var _now := ""
var _left := 0.0
var _pill: PanelContainer
var _icon: _TipIcon
var _text: RichTextLabel
var _small: Label
var _face: Mascot.Face
var _said := {}  ## моменты, о которых Анемоня уже сказала в этой вылазке
var _say := {}  ## момент -> {line, camp, at}
var _say_cd := 0.0
var _clock := 0.0


static func key_of(tip: String) -> String:
	return "tip_" + tip


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pill = PanelContainer.new()
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.024, 0.063, 0.114, 0.94)
	st.border_color = Color(GOLD, 0.47)
	st.set_border_width_all(2)
	st.set_corner_radius_all(30)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 18
	_pill.add_theme_stylebox_override("panel", st)
	add_child(_pill)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	_pill.add_child(row)
	_icon = _TipIcon.new()
	_icon.custom_minimum_size = Vector2(60, 60)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	_face = Mascot.Face.new(92.0)
	_face.hide()
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("normal_font_size", 29)
	_text.add_theme_color_override("default_color", Color(0.9, 0.94, 0.98))
	col.add_child(_text)
	_small = Label.new()
	_small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_small.add_theme_font_size_override("font_size", 25)
	_small.add_theme_color_override("font_color", Color(0.66, 0.74, 0.83))
	col.add_child(_small)
	_pill.hide()


## Попросить показать подсказку. Уже виденную или стоящую в очереди не берём.
func push(tip: String) -> void:
	if not TIPS.has(tip) or SaveData.seen_mobs.has(key_of(tip)) or _queue.has(tip) or _now == tip:
		return
	_queue.append(tip)


## Анемоня говорит о моменте вылазки (Mascot.LINES). Каждый момент — раз за вылазку;
## once — раз за всю игру. camp — реплика для привала (у костра), иначе для боя.
func say(moment: String, camp := false, once := false) -> void:
	var key := key_of("anya_" + moment)
	var id := "say:" + moment
	if _said.has(moment) or _queue.has(id) or _now == id or (once and SaveData.seen_mobs.has(key)):
		return
	var text := Mascot.line(moment)
	if text == "":
		return
	_said[moment] = true
	_say[moment] = {"line": text, "camp": camp, "at": _clock, "once": once}
	if moment.begins_with("peek"):
		_queue.push_front(id)  # прятки — сейчас, а не в очередь за подсказками
		if _now.begins_with("say:peek"):
			_left = 0.0  # «поймал!» сменяет «ку-ку» сразу
	else:
		_queue.append(id)


func _is_camp(tip: String) -> bool:
	if tip.begins_with("say:"):
		return _say[tip.substr(4)].camp
	return tip == "camp"


func _process(delta: float) -> void:
	if not is_instance_valid(main):
		return
	_clock += delta
	_say_cd -= delta
	var camp: bool = main.sortie != null and main.sortie.resting
	# У костра говорит только подсказка привала, в бою — остальные.
	var blocked: bool = main._over or main._intro_open or main.upgrade_menu.visible or main.pause_menu.visible \
			or _story_open()
	if _now == "":
		# Реплики боя, которые так и не прозвучали вовремя, выбрасываем.
		for q in _queue.duplicate():
			if q.begins_with("say:") and not _say[q.substr(4)].camp and not _say[q.substr(4)].once \
					and _clock - float(_say[q.substr(4)].at) > SAY_STALE:
				_queue.erase(q)
		if blocked or _queue.is_empty():
			return
		var next := _queue[0]
		if _is_camp(next) != camp or (get_tree().paused and not camp):
			return
		if next.begins_with("say:") and _say_cd > 0.0 and not camp and not next.begins_with("say:peek"):
			return
		_queue.remove_at(0)
		_show(next, camp)
		return
	_pill.visible = not blocked
	if blocked:
		return
	_left -= delta
	if _left <= 0.0 or (_is_camp(_now) != camp):
		_hide()


## Открыта запись журнала или сюжет: плашка подождёт, чтобы не лечь под их текст.
func _story_open() -> bool:
	for c in main.get_children():
		if c is StoryCard:
			return true
	return false


func _show(tip: String, camp: bool) -> void:
	_now = tip
	_left = SHOW_TIME * (1.6 if camp else 1.0)
	var anya := tip.begins_with("say:")
	_icon.visible = not anya
	_face.visible = anya
	_small.visible = not anya
	if anya:
		var moment := tip.substr(4)
		_say_cd = SAY_GAP
		_left = SHOW_TIME * 0.8 * (1.4 if camp else 1.0)
		_text.text = "[color=#%s]%s:[/color] %s" % [Mascot.PINK.to_html(false), tr(Mascot.NAME), tr(_say[moment].line)]
		if _say[moment].once:
			SaveData.mark_seen(key_of("anya_" + moment))
		Analytics.design("Mascot:Say:%s" % moment.capitalize().replace(" ", ""))
	else:
		var t: Array = TIPS[tip]
		_icon.kind = t[0]
		_icon.queue_redraw()
		_text.text = "[color=#%s]%s[/color] %s" % [GOLD.to_html(false), tr(t[1]), tr(t[2])]
		_small.text = tr(t[3])
		SaveData.mark_seen(key_of(tip))
		Analytics.design("Intro:Tip:%s" % tip.capitalize())
	var screen := get_viewport().get_visible_rect().size
	_pill.custom_minimum_size = Vector2(screen.x - 80.0, 0)
	_pill.position = Vector2(40.0, screen.y * (0.64 if camp else 0.72))
	_pill.modulate.a = 0.0
	_pill.show()
	# Высота текста известна только после раскладки: ждём кадр и сжимаем плашку по тексту.
	await get_tree().process_frame
	await get_tree().process_frame
	_pill.size = Vector2(screen.x - 80.0, 0)
	create_tween().tween_property(_pill, "modulate:a", 1.0, 0.3)


func _hide() -> void:
	_now = ""
	var tw := create_tween()
	tw.tween_property(_pill, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		if _now == "":
			_pill.hide())


## Значок подсказки, нарисованный линиями.
class _TipIcon extends Control:
	var kind := "shell"

	func _draw() -> void:
		var s := size.x / 44.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		match kind:
			"shell":
				var c := Color(1.0, 0.56, 0.71)
				var pts := PackedVector2Array([Vector2(22, 38), Vector2(8, 26), Vector2(6, 14), Vector2(13, 8), Vector2(22, 6), Vector2(31, 8), Vector2(38, 14), Vector2(36, 26)])
				draw_colored_polygon(pts, Color(c, 0.2))
				pts.append(pts[0])
				draw_polyline(pts, c, 3.0, true)
				for x: float in [13.0, 22.0, 31.0]:
					draw_line(Vector2(22, 36), Vector2(x, 10), Color(c, 0.7), 2.0, true)
			"heart":
				var c := Color(1.0, 0.42, 0.45)
				var pts := PackedVector2Array([Vector2(22, 38), Vector2(6, 22), Vector2(5, 13), Vector2(11, 7), Vector2(17, 8), Vector2(22, 14), Vector2(27, 8), Vector2(33, 7), Vector2(39, 13), Vector2(38, 22)])
				draw_colored_polygon(pts, Color(c, 0.25))
				pts.append(pts[0])
				draw_polyline(pts, c, 3.0, true)
				draw_line(Vector2(15, 30), Vector2(29, 14), Color(0.02, 0.06, 0.11), 5.0, true)
			"dark":
				var c := Color(0.72, 0.55, 1.0)
				draw_circle(Vector2(22, 22), 16.0, Color(c, 0.9))
				draw_circle(Vector2(29, 17), 14.0, Color(0.024, 0.063, 0.114))
				draw_arc(Vector2(22, 22), 16.0, 0.0, TAU, 40, c, 2.5, true)
			"goal":
				var c := Color(1.0, 0.84, 0.4)
				draw_arc(Vector2(22, 22), 17.0, 0.0, TAU, 40, c, 3.0, true)
				draw_arc(Vector2(22, 22), 8.0, 0.0, TAU, 24, c, 3.0, true)
				draw_circle(Vector2(22, 22), 2.6, c)
			"camp":
				var c := Color(1.0, 0.7, 0.28)
				var pts := PackedVector2Array([Vector2(22, 5), Vector2(27, 13), Vector2(32, 20), Vector2(32, 27), Vector2(27, 33), Vector2(22, 34), Vector2(17, 33), Vector2(12, 27), Vector2(13, 20), Vector2(17, 16), Vector2(19, 20), Vector2(20, 12)])
				draw_colored_polygon(pts, Color(c, 0.25))
				pts.append(pts[0])
				draw_polyline(pts, c, 3.0, true)
				draw_line(Vector2(8, 40), Vector2(36, 40), c, 3.5, true)
