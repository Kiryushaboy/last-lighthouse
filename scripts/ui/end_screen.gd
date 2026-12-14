class_name EndScreen
extends CanvasLayer
## Экран конца ночи в подаче «Вахты»: звёзды в лучах рассвета, условия звёзд, крупно ракушки,
## одна золотая кнопка и второстепенные действия текстом. Бой остаётся виден под затемнением.

signal restart_pressed
signal workshop_pressed
signal menu_pressed
signal next_pressed

var _dim: ColorRect
var _box: VBoxContainer
var _rays: Rays
var _caption: Label
var _title: Label
var _stars: BigStars
var _checks: VBoxContainer
var _shell_row: HBoxContainer
var _shells: Label
var _stats: Label
var _double: Button  ## «Удвоить ракушки» за рекламу, один раз
var _daily: Label  ## «Задание дня выполнено», если этой ночью закрыто задание
var _cta: Button
var _again: Button
var _run_shells := 0
var _next_mode := false  ## золотая кнопка ведёт в следующую ночь (иначе «Ещё раз»)


func _ready() -> void:
	_build()
	visibility_changed.connect(_on_visibility_changed)


func _build() -> void:
	_dim = WatchUi.dim(self, 0.94)
	_rays = Rays.new()
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rays)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)
	SafeArea.apply_margin.call_deferred(margin)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 16)
	margin.add_child(_box)

	_caption = WatchUi.caption("", 21, WatchUi.CYAN)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_caption)
	_title = WatchUi.title("", 72)
	_box.add_child(_title)
	_stars = BigStars.new()
	_box.add_child(_stars)
	_checks = VBoxContainer.new()
	_checks.add_theme_constant_override("separation", 10)
	_box.add_child(_checks)
	_box.add_child(WatchUi.line())

	_shell_row = HBoxContainer.new()
	_shell_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_shell_row.add_theme_constant_override("separation", 16)
	_box.add_child(_shell_row)
	_shells = WatchUi.title("+0", 84)
	_shell_row.add_child(_shells)
	_shell_row.add_child(ShellMark.after(_shells))
	_stats = WatchUi.text("", 23, WatchUi.MUTED)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_stats)
	_double = WatchUi.pill("", WatchUi.MINT)
	_double.add_theme_font_size_override("font_size", 26)
	_double.pressed.connect(_on_double)
	_box.add_child(_double)
	_daily = WatchUi.text("", 23, WatchUi.GOLD)
	_daily.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_daily.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_daily)

	_box.add_child(WatchUi.spacer(6))
	_cta = WatchUi.cta("")
	_cta.pressed.connect(func() -> void:
		if _next_mode:
			next_pressed.emit()
		else:
			restart_pressed.emit())
	_box.add_child(_cta)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 6)
	_box.add_child(links)
	_again = WatchUi.link(tr("Ещё раз"))
	_again.pressed.connect(restart_pressed.emit)
	links.add_child(_again)
	var workshop := WatchUi.link(tr("Мастерская"))
	workshop.pressed.connect(workshop_pressed.emit)
	links.add_child(workshop)
	var to_menu := WatchUi.link(tr("К маяку"))
	to_menu.pressed.connect(menu_pressed.emit)
	links.add_child(to_menu)


## Показать кнопку удвоения, если за ночь что-то собрано.
func _offer_double(shells: int, allowed: bool) -> void:
	_run_shells = shells
	_double.visible = allowed and shells > 0
	_double.disabled = false
	_double.text = tr("▶  Удвоить ракушки за рекламу: +%d") % shells


func _on_double() -> void:
	_double.disabled = true
	Ads.rewarded("double", func(ok: bool) -> void:
		if not ok:
			_double.disabled = false
			return
		SaveData.add_shells(_run_shells)
		_shells.text = "+%d" % (_run_shells * 2)
		_double.hide()
		Sound.play("shell")
		UiFx.bump(_shell_row, 1.25))


func show_result(r: Dictionary) -> void:
	var won: bool = r.won
	var tutorial: bool = r.get("tutorial", false)
	# Задания дня, закрытые этой ночью: награда ждёт в главном меню.
	var done: Array = r.get("daily", [])
	_daily.visible = not done.is_empty()
	_daily.text = "\n".join(done.map(func(t: String) -> String: return tr("✓ Задание дня: %s") % t)) \
			+ tr("\nНаграда ждёт в главном меню")
	for c in _checks.get_children():
		c.queue_free()
	if r.endless:
		_show_endless(r)
		return
	if r.get("sortie", false):
		_show_sortie(r)
		return
	_set_title(tr("Рассвет! Маяк устоял") if won else tr("Маяк погас"), won)
	_caption.text = tr("Ночь %d · %s") % [r.night + 1, tr(r.title)]
	if tutorial:
		_set_title(tr("Вахта сдана! Вы готовы") if won else tr("Маяк погас. Бывает!"), won)
		_caption.text = tr("Обучение · %s") % tr(r.title)
	_stars.visible = not tutorial
	_checks.visible = not tutorial
	_rays.center_y = -1.0
	# Три условия звёзд — видно, чего не хватило.
	var lines := [
		tr("Победить босса") if r.get("boss_night", false) else tr("Пережить ночь"),
		tr("Потерять не больше %d сердец (потеряно %d)") % [Nights.MAX_HITS_FOR_STAR, r.hits],
		r.get("task_line", r.task),
	]
	for i in 3:
		_checks.add_child(WatchUi.goal(r.stars[i], lines[i]))
	var s := int(r.survived)
	var shells: int = r.shells
	var stats := tr("Продержались %d:%02d · уровень %d") % [s / 60, s % 60, r.level]
	if r.star_bonus != 0:
		stats += (tr("\nиз них %d — подарок старого смотрителя") if tutorial else tr("\nиз них %d — за новые звёзды")) % r.star_bonus
	_stats.text = stats

	_next_mode = won and r.has_next
	_again.visible = _next_mode
	if _next_mode:
		WatchUi.set_cta(_cta, tr("Следующая ночь"), "" if tutorial else _next_hint(r.night + 1))
	else:
		WatchUi.set_cta(_cta, tr("Ещё раз"))
	show()
	_stars.set_stars(r.stars, true)
	_light_rays(won and not tutorial)
	# Ракушки досчитываются на глазах — приятно смотреть на награду.
	_offer_double(shells, not tutorial)
	_shells.text = "+0"
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_interval(0.8)
	tw.tween_method(func(v: float): _shells.text = "+%d" % int(v), 0.0, float(shells), clampf(shells * 0.03, 0.3, 1.2))
	tw.tween_callback(func(): UiFx.bump(_shell_row, 1.2))


## Подпись под «Следующая ночь»: номер ночи и сколько осталось до босса главы.
func _next_hint(next: int) -> String:
	var text := tr("Ночь %d") % (next + 1)
	var per := Nights.NIGHTS_PER_CHAPTER
	var left := (next / per) * per + per - 1 - next
	var boss: Dictionary = Boss.KINDS.get(Nights.chapter_of(next).boss, {})
	if boss.is_empty():
		return text
	if left <= 0:
		return "%s · %s %s" % [text, tr(boss.title), tr("этой ночью")]
	return "%s · %s %s" % [text, tr(boss.title),
			tr("через %d %s") % [left, WatchUi.plural(left, tr("ночь"), tr("ночи"), tr("ночей"))]]


## Итог вылазки: без звёзд. Победа — часть пройдена, поражение — ракушки всё равно остаются.
func _show_sortie(r: Dictionary) -> void:
	var won: bool = r.won
	_set_title(tr("%s пройден!") % r.part if won else tr("Тьма взяла верх"), won)
	_caption.text = tr("Вылазка · %s") % r.part
	_stars.hide()
	_checks.show()
	var s := int(r.survived)
	_checks.add_child(WatchUi.goal(true, tr("Побеждено врагов: %d") % r.kills, false))
	_checks.add_child(WatchUi.goal(true, tr("Тьма дошла до %d · в бою %d:%02d") % [r.darkness, s / 60, s % 60], false))
	_checks.add_child(WatchUi.goal(true, tr("Собранные ракушки остаются у вас"), false))
	if won:
		_checks.add_child(WatchUi.goal(true, tr("На островке горит фонарей: %d из 12") % SaveData.lanterns, false))
	_stats.text = tr("Уровень %d") % r.level + ("\n" + tr("Глубь острова и маяк — в следующей сборке") if won else "")
	_next_mode = false
	_again.hide()
	WatchUi.set_cta(_cta, tr("Ещё раз"))
	show()
	_light_rays(won)
	var shells: int = r.shells
	_offer_double(shells, true)
	_shells.text = "+%d" % shells
	if won:
		UiFx.bump(_title, 1.3)


## Итог бесконечной ночи: счётчики и рекорды вместо звёзд.
func _show_endless(r: Dictionary) -> void:
	var new_record: bool = r.records[0] or r.records[1]
	_set_title(tr("Новый рекорд!") if new_record else tr("Маяк погас"), new_record)
	_caption.text = tr("Бесконечная ночь")
	_stars.hide()
	_checks.show()
	var s := int(r.survived)
	var b := int(SaveData.best_time)
	var lines := [
		[tr("Продержались %d:%02d (рекорд %d:%02d)") % [s / 60, s % 60, b / 60, b % 60], r.records[0]],
		[tr("Побеждено врагов: %d (рекорд %d)") % [r.kills, SaveData.best_kills], r.records[1]],
	]
	for line in lines:
		_checks.add_child(WatchUi.goal(line[1], line[0], false))
	_stats.text = tr("Уровень %d") % r.level
	_next_mode = false
	_again.hide()
	WatchUi.set_cta(_cta, tr("Ещё раз"))
	show()
	_light_rays(new_record)
	var shells: int = r.shells
	_offer_double(shells, true)
	_shells.text = "+%d" % shells
	if new_record:
		UiFx.bump(_title, 1.3)


## Длинный заголовок уменьшаем, чтобы он помещался в одну строку.
func _set_title(text: String, good: bool) -> void:
	_title.text = text
	_title.add_theme_color_override("font_color", Color("ffe08a") if good else Color(1, 0.5, 0.55))
	var fs := 72
	while fs > 40 and WatchUi.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 590.0:
		fs -= 2
	_title.add_theme_font_size_override("font_size", fs)


## Лучи рассвета за звёздами (или за заголовком, если звёзд нет): проявляются после раскладки.
func _light_rays(on: bool) -> void:
	_rays.modulate.a = 0.0
	if not on:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var target: Control = _stars if _stars.visible else _title
	_rays.center_y = target.global_position.y + target.size.y * 0.6
	_rays.queue_redraw()
	create_tween().set_ignore_time_scale().tween_property(_rays, "modulate:a", 1.0, 0.8)


func _on_visibility_changed() -> void:
	if visible:
		_dim.modulate.a = 0.0
		create_tween().set_ignore_time_scale().tween_property(_dim, "modulate:a", 1.0, 0.25)
		UiFx.stagger(_box.get_children(), 0.05, 0.0)


## Веер тёплых лучей: медленно поворачивается.
class Rays extends Control:
	var center_y := -1.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		if center_y >= 0.0 and is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if center_y < 0.0:
			return
		var c := Vector2(size.x / 2.0, center_y)
		draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(c - Vector2(300, 300), Vector2(600, 600)), false,
				Color(1.0, 0.71, 0.18, 0.2))
		var n := 9
		for i in n:
			var a := -PI / 2.0 + (i - (n - 1) / 2.0) * 0.36 + sin(_t * 0.3 + i) * 0.03
			var w := 0.055 if i % 2 == 0 else 0.03
			var far := 640.0
			var alpha := 0.11 if i % 2 == 0 else 0.07
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * far, c + Vector2.from_angle(a + w) * far]),
					PackedColorArray([Color(1.0, 0.86, 0.5, alpha), Color(1.0, 0.8, 0.4, 0.0), Color(1.0, 0.8, 0.4, 0.0)]))


## Три крупные звезды веером. Полученные загораются по очереди с «бумом».
class BigStars extends Control:
	var filled: Array = [false, false, false]
	var _pop := [1.0, 1.0, 1.0]

	func _init() -> void:
		custom_minimum_size = Vector2(0, 200)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_stars(flags: Array, animate := false) -> void:
		filled = [false, false, false]
		queue_redraw()
		if not animate:
			filled = flags.duplicate()
			return
		var tw := create_tween().set_ignore_time_scale()
		tw.tween_interval(0.35)
		for i in 3:
			if flags[i]:
				tw.tween_callback(_light.bind(i))
				tw.tween_method(_set_pop.bind(i), 1.6, 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.12)

	func _set_pop(v: float, i: int) -> void:
		_pop[i] = v
		queue_redraw()

	func _light(i: int) -> void:
		filled[i] = true
		Sound.play("xp", -2.0)

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y / 2.0)
		for i in 3:
			var side: float = (176.0 if i == 1 else 140.0) * _pop[i]
			var at := c + Vector2((i - 1) * 160.0, -16.0 if i == 1 else 22.0)
			draw_set_transform(at, deg_to_rad((i - 1) * 14.0))
			if filled[i]:
				draw_texture_rect(preload("res://art/fx/glow.tres"), Rect2(-Vector2(side, side), Vector2(side, side) * 2.0), false,
						Color(1.0, 0.71, 0.18, 0.4))
			draw_texture_rect(WatchUi.STAR_ON if filled[i] else WatchUi.STAR_OFF,
					Rect2(-Vector2(side, side) / 2.0, Vector2(side, side)), false)
		draw_set_transform(Vector2.ZERO)
