class_name Workshop
extends CanvasLayer
## Мастерская: три вкладки. «Бонусы» — вечные улучшения за ракушки (плитки из SaveData.PERKS),
## «Герои» — выбор и покупка героя (Heroes.LIST), «Магазин» — сундук дня, ракушки, «Без рекламы».
## Всё собирается кодом.

signal closed
signal tab_requested(id: String)  ## нажата вкладка внизу («Маяк» — закрыть мастерскую)

const SHELL := preload("res://art/sprites/seashell.svg")
const GLOW := preload("res://art/fx/glow.tres")
const WEAPON_TEXT := {"harpoon": "Гарпуны", "lightning": "Цепная молния", "aura": "Огненный круг", "bats": "Летучие мыши", "wave": "Песня-волна"}

var _tab := "perks"
var _shells: Label
var _scroll: ScrollContainer
var _content: Control
var _root: Control
var _title: Label
var _hint: Label
var _nav: NavBar


func _ready() -> void:
	_build()


func open(tab := "perks") -> void:
	_tab = tab
	_rebuild()
	_nav.set_dot("shop", Shop.chest_ready() and SaveData.tutorial_done)
	show()
	UiFx.pop_in(_root)
	_scroll.scroll_vertical = 0


## Переключиться на вкладку, не закрывая мастерскую.
func show_tab(tab: String) -> void:
	_switch(tab)


## В бою первая вкладка ведёт назад к итогам ночи, а не в главное меню.
func set_home_text(text: String) -> void:
	_nav.set_home_text(text)


func close() -> void:
	hide()
	closed.emit()


func _build() -> void:
	UiTheme.add_backdrop(self)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	_root = margin
	SafeArea.apply_margin.call_deferred(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	# Шапка: название вкладки слева, ракушки справа.
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 72
	box.add_child(head)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 46)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	var chip := UiTheme.shell_chip()
	head.add_child(chip)
	_shells = chip.get_meta("label")
	_hint = _label("", 23, Color(0.78, 0.88, 1, 0.62))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_hint)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_scroll)

	_nav = NavBar.new()
	_nav.custom_minimum_size.y = NavBar.HEIGHT
	_nav.selected.connect(func(id: String) -> void:
		if id == "home":
			close()
		else:
			_switch(id)
			tab_requested.emit(id))
	box.add_child(_nav)


func _switch(tab: String) -> void:
	if tab == _tab:
		return
	_tab = tab
	_rebuild()
	_scroll.scroll_vertical = 0
	UiFx.stagger(_content.get_children(), 0.04, 0.0)


func _rebuild() -> void:
	_shells.text = str(SaveData.shells)
	_nav.set_active(_tab)
	_title.text = {"perks": tr("Бонусы"), "heroes": tr("Герои"), "shop": tr("Магазин")}[_tab]
	_hint.text = {"perks": tr("Улучшения навсегда. Действуют каждую ночь."),
			"heroes": tr("У каждого героя своё оружие."), "shop": tr("Ракушки, сундук дня и игра без рекламы.")}[_tab]
	if _content:
		_content.queue_free()
	if _tab == "perks":
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		for p in SaveData.PERKS:
			grid.add_child(_make_perk(p))
		_content = grid
	elif _tab == "heroes":
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 16)
		for h in Heroes.LIST:
			list.add_child(_make_hero(h))
		_content = list
	else:
		_content = _make_shop()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	UiFx.touch_scroll(_scroll)


## Стеклянная плитка. strong — выбранный герой: кромка ярче, в его цвете.
func _tile(col: Color, strong := false) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UiTheme.glass(30, 0.6, 16)
	if strong:
		style.border_color = Color(col, 0.85)
		style.shadow_color = Color(col, 0.3)
		style.shadow_size = 18
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


func _make_perk(p: Dictionary) -> Control:
	var lvl := SaveData.level_of(p.id)
	var cost := SaveData.next_cost(p.id)
	var max_lvl: int = p.costs.size()
	var col := UpgradeIcon.color_of(p.id)
	var card := _tile(col)
	card.get_theme_stylebox("panel").content_margin_left = 10
	card.get_theme_stylebox("panel").content_margin_right = 10
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var icon := UpgradeIcon.new()
	icon.id = p.id
	icon.icon_size = 108.0
	icon.glow = false
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var title := _label(p.title, 23, Color(1, 1, 1))
	title.custom_minimum_size.y = 58
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	var change := _label(_change_text(p.id, lvl, lvl >= max_lvl), 19, Color(0.5, 0.9, 1))
	change.custom_minimum_size.y = 48
	change.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(change)
	var pips := Pips.new()
	pips.bars = true
	pips.level = lvl
	pips.max_level = max_lvl
	pips.color = Color(0.5, 0.9, 1)
	box.add_child(pips)

	if SaveData.test_mode:
		# Тестовый режим: уровень бонуса можно свободно убавлять и прибавлять.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		for step in [-1, 1]:
			var b := Button.new()
			b.text = "−" if step < 0 else "+"
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 76)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.theme_type_variation = &"PrimaryButton" if step > 0 else &""
			b.disabled = (lvl <= 0) if step < 0 else (lvl >= max_lvl)
			b.pressed.connect(_shift.bind(p.id, step))
			row.add_child(b)
		box.add_child(row)
		return card

	var buy := Button.new()
	buy.focus_mode = Control.FOCUS_NONE
	buy.custom_minimum_size = Vector2(0, 64)
	buy.add_theme_font_size_override("font_size", 24)
	if cost < 0:
		buy.text = tr("Макс.").to_upper()
		buy.disabled = true
	else:
		_outline_price(buy)
		buy.disabled = SaveData.shells < cost
		_price(buy, cost)
	buy.pressed.connect(_buy.bind(p.id))
	box.add_child(buy)
	return card


## Кнопка цены в стекле: янтарная кромка и прозрачная янтарная заливка.
func _outline_price(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(32)
		box.set_border_width_all(2)
		box.anti_aliasing_size = 1.5
		box.bg_color = Color(1, 0.78, 0.35, 0.22 if st.begins_with("pressed") or st == "hover_pressed" else 0.13)
		box.border_color = Color(1, 0.78, 0.35, 0.7)
		if st == "disabled":
			box.bg_color = Color(1, 1, 1, 0.03)
			box.border_color = Color(1, 1, 1, 0.12)
		b.add_theme_stylebox_override(st, box)
	b.set_meta("outline", true)


## Цена на кнопке: ракушка и число рядом, вместе по центру.
func _price(button: Button, cost: int) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = 0 if button.has_meta("outline") else -6
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate.a = 0.6 if button.disabled else 1.0
	button.add_child(row)
	row.add_child(_picture(SHELL, 30 if button.has_meta("outline") else 36))
	var num := Label.new()
	num.text = str(cost)
	# Обычный шрифт без обводки и с разрядкой: тёмные цифры на жёлтой кнопке не слипаются.
	var font := FontVariation.new()
	font.base_font = ThemeDB.get_project_theme().default_font
	font.spacing_glyph = 2
	num.add_theme_font_override("font", font)
	num.add_theme_font_size_override("font_size", 28 if button.has_meta("outline") else 34)
	num.add_theme_constant_override("outline_size", 0)
	# На неактивной (тёмной) кнопке тёмные цифры не видны — делаем их светлыми.
	var num_col := button.get_theme_color("font_color", "PrimaryButton")
	if button.has_meta("outline"):
		num_col = Color(1, 0.8, 0.4)
	num.add_theme_color_override("font_color", Color(1, 1, 1, 0.8) if button.disabled else num_col)
	row.add_child(num)


func _make_hero(h: Dictionary) -> Control:
	var owned: bool = SaveData.hero_owned(h.id)
	var chosen: bool = SaveData.hero == h.id
	var neon: Color = h.neon
	var card := _tile(neon, chosen)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	# Портрет: свечение цвета героя и сам герой, закрытый — тёмным силуэтом.
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(170, 170)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var glow := _picture(GLOW, 0)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(neon, 0.55 if owned else 0.15)
	portrait.add_child(glow)
	var sprite := _picture(load(h.sprite), 0)
	sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	sprite.modulate = Color.WHITE if owned else Color(0.16, 0.18, 0.26)
	portrait.add_child(sprite)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var name_label := _label(h.title, 34, neon.lightened(0.4))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.theme_type_variation = &"TitleLabel"
	text.add_child(name_label)
	var weapon := _label("%s  ·  ♥ %d" % [tr(WEAPON_TEXT.get(h.weapon, "")), h.hp], 22, Color(0.6, 1.0, 0.82))
	weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(weapon)
	var desc := _label(h.desc, 20, Color(1, 1, 1, 0.75))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(desc)

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 76)
	if chosen:
		btn.text = tr("Выбран")
		btn.disabled = true
	elif owned:
		btn.text = tr("Выбрать")
		btn.theme_type_variation = &"PrimaryButton"
	else:
		btn.theme_type_variation = &"PrimaryButton"
		btn.disabled = SaveData.shells < Heroes.price()
		_price(btn, Heroes.price())
	btn.pressed.connect(_choose.bind(h.id))
	text.add_child(btn)
	# Ведьму и Сирену можно купить и за деньги, не копя ракушки.
	var product := "hero_" + str(h.id)
	if not owned and Shop.PRODUCTS.has(product):
		var money := Button.new()
		money.focus_mode = Control.FOCUS_NONE
		money.custom_minimum_size = Vector2(0, 68)
		money.text = tr("или купить за %s") % Shop.price_of(product)
		money.pressed.connect(_buy_product.bind(product))
		text.add_child(money)
	return card


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0:
		tr.custom_minimum_size = Vector2(side, side)
	return tr


func _label(t: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## Что именно даст следующий уровень, в цифрах.
func _change_text(id: String, lvl: int, maxed: bool) -> String:
	var now := ""
	var next := ""
	match id:
		"hp":
			return (tr("Сердец: %d") % (5 + lvl)) if maxed else tr("Сердец: %d → %d") % [5 + lvl, 6 + lvl]
		"power":
			return (tr("Урон: +%d") % lvl) if maxed else tr("Урон: +%d → +%d") % [lvl, lvl + 1]
		"crit":
			now = "%d%%" % (lvl * 8); next = "%d%%" % ((lvl + 1) * 8)
			return (tr("Двойной урон: %s") % now) if maxed else tr("Двойной урон: %s → %s") % [now, next]
		"speed":
			now = "+%d%%" % (lvl * 5); next = "+%d%%" % ((lvl + 1) * 5)
			return (tr("Скорость: %s") % now) if maxed else tr("Скорость: %s → %s") % [now, next]
		"start":
			return (tr("Улучшений сразу: %d") % lvl) if maxed else tr("Улучшений сразу: %d → %d") % [lvl, lvl + 1]
		"bubble":
			return tr("Щит уже на старте") if maxed else tr("Щит с первой секунды")
		"regen":
			if maxed:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[lvl]
			if lvl == 0:
				return tr("Сердце раз в %d с") % SaveData.REGEN_EVERY[1]
			return tr("Сердце раз в %d → %d с") % [SaveData.REGEN_EVERY[lvl], SaveData.REGEN_EVERY[lvl + 1]]
		"pull":
			now = "+%d%%" % (lvl * 15); next = "+%d%%" % ((lvl + 1) * 15)
			return (tr("Радиус сбора: %s") % now) if maxed else tr("Радиус сбора: %s → %s") % [now, next]
		"luck":
			now = "+%d%%" % (lvl * 10); next = "+%d%%" % ((lvl + 1) * 10)
			return (tr("Ракушек: %s") % now) if maxed else tr("Ракушек: %s → %s") % [now, next]
	return ""


func _buy(id: String) -> void:
	if not UiFx.tap_ok(_scroll) or not SaveData.buy(id):
		return
	Sound.play("levelup", -4.0)
	Settings.vibrate(50, 0.6)
	var index := SaveData.PERKS.map(func(p): return p.id).find(id)
	_rebuild_keep_scroll(index)


func _shift(id: String, step: int) -> void:
	if not UiFx.tap_ok(_scroll):
		return
	SaveData.shift_level(id, step)
	Sound.play("levelup" if step > 0 else "shell", -6.0)
	_rebuild_keep_scroll(SaveData.PERKS.map(func(p): return p.id).find(id))


func _choose(id: String) -> void:
	if not UiFx.tap_ok(_scroll):
		return
	if not SaveData.hero_owned(id):
		_confirm_hero(id)
		return
	_take_hero(id)


## Перед покупкой предупредить: остальные герои после неё подорожают.
func _confirm_hero(id: String) -> void:
	var h := Heroes.get_hero(id)
	var cost := Heroes.price()
	var text := tr("Цена: %d ракушек.") % cost
	if Heroes.others_locked(id) > 0:
		text += "\n" + tr("После покупки остальные герои подорожают до %d ракушек.") % Heroes.price_after(Heroes.bought_count() + 1)
	var dlg := UiDialog.new()
	add_child(dlg)
	dlg.setup(tr("Открыть героя «%s»?") % tr(h.title), text, Color(h.neon).lightened(0.4))
	dlg.add_choice(tr("Купить за %d") % cost, true, _take_hero.bind(id))
	dlg.add_choice(tr("Отмена"), false, func() -> void: pass)
	dlg.open()


func _take_hero(id: String) -> void:
	var bought: bool = not SaveData.hero_owned(id)
	if not SaveData.choose_hero(id, Heroes.price()):
		return
	Sound.play("levelup" if bought else "shell", -4.0)
	var index := Heroes.LIST.map(func(h): return h.id).find(id)
	_rebuild_keep_scroll(index)


# --- Магазин -------------------------------------------------------------

func _make_shop() -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)

	# Сундук дня: раз в сутки ракушки за ролик.
	var ready := Shop.chest_ready()
	var chest_btn := tr("Завтра будет новый")
	if ready:
		chest_btn = tr("Открыть") if SaveData.no_ads else tr("▶  Открыть за рекламу")
	list.add_child(_offer(UpgradeIcon.texture_of("start"), Color(1.0, 0.75, 0.35), tr("Сундук дня"),
			tr("Каждый день бесплатно: от %d до %d ракушек.") % [Shop.chest_amount(), Shop.chest_amount() * 2],
			chest_btn, ready, not ready, _open_chest))

	for id in ["shells_small", "shells_medium", "shells_large"]:
		var p: Dictionary = Shop.PRODUCTS[id]
		list.add_child(_offer(SHELL, Color(1.0, 0.55, 0.7), p.title, tr("+%d ракушек") % p.shells,
				Shop.price_of(id), true, false, _buy_product.bind(id)))

	var no_ads := SaveData.no_ads
	list.add_child(_offer(UpgradeIcon.texture_of("shield"), Color(0.4, 0.85, 1.0), tr("Без рекламы"),
			tr("Все награды сразу, без роликов: удвоение ракушек, второй шанс и сундук дня."),
			tr("Куплено") if no_ads else Shop.price_of("no_ads"), not no_ads, no_ads, _buy_product.bind("no_ads")))

	if not Shop.is_live():
		var note := _label(tr("Покупки и реклама пока тестовые: деньги не списываются, вместо ролика заставка."), 20, Color(1, 1, 1, 0.5))
		list.add_child(note)
	return list


## Плитка магазина: значок слева, название, описание и кнопка.
func _offer(icon: Texture2D, col: Color, title: String, desc: String, btn_text: String,
		primary: bool, disabled: bool, action: Callable) -> Control:
	var card := _tile(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(120, 120)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(holder)
	var glow := _picture(GLOW, 0)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(col, 0.4)
	holder.add_child(glow)
	var pic := _picture(icon, 0)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 14
	pic.offset_top = 14
	pic.offset_right = -14
	pic.offset_bottom = -14
	holder.add_child(pic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	var t := _label(title, 30, col.lightened(0.4))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.theme_type_variation = &"TitleLabel"
	text.add_child(t)
	var d := _label(desc, 21, Color(1, 1, 1, 0.75))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(d)
	var b := Button.new()
	b.text = btn_text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.disabled = disabled
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	b.pressed.connect(func() -> void:
		if UiFx.tap_ok(_scroll):
			action.call())
	text.add_child(b)
	return card


func _buy_product(id: String) -> void:
	Shop.buy(id, func(ok: bool) -> void:
		if ok:
			Settings.vibrate(50, 0.6)
			Sound.play("levelup", -4.0)
			_rebuild_keep_scroll(-1))


func _open_chest() -> void:
	Shop.open_chest(func(amount: int) -> void:
		if amount <= 0:
			return
		Sound.play("levelup", -4.0)
		_rebuild_keep_scroll(-1)
		var dlg := UiDialog.new()
		add_child(dlg)
		dlg.setup(tr("Сундук дня"), tr("Внутри %d ракушек! Новый сундук будет завтра.") % amount)
		dlg.add_choice(tr("Забрать"), true, func() -> void: pass)
		dlg.open())


## Пересобрать вкладку, не сбивая прокрутку, и подсветить изменившуюся плитку.
func _rebuild_keep_scroll(index: int) -> void:
	var pos := _scroll.scroll_vertical
	_rebuild()
	UiFx.bump(_shells, 1.3)
	await get_tree().process_frame
	_scroll.scroll_vertical = pos
	if index >= 0 and index < _content.get_child_count():
		var tile := _content.get_child(index) as Control
		tile.pivot_offset = tile.size / 2.0
		tile.modulate = Color(1.8, 1.6, 1.2)
		tile.scale = Vector2(1.06, 1.06)
		var tw := tile.create_tween().set_ignore_time_scale().set_parallel()
		tw.tween_property(tile, "modulate", Color.WHITE, 0.5)
		tw.tween_property(tile, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
