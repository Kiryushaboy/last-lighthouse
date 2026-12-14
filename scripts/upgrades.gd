class_name Upgrades
extends RefCounted
## Предметы вылазки: оружие и амулеты. Новый уровень даёт выбор из трёх карточек:
## новое оружие, усиление того, что уже есть, или новый амулет.
## Мест 2 под оружие (первое занято оружием героя) и 3 под амулеты.
## У каждой карточки понятное «что делает» и точные числа: «Урон: 1 → 2».
## Новый амулет = запись в AMULETS + ветка в apply() и describe().
## Новое оружие = запись в WEAPONS + стрельба в Player.

## Предметы, которых сейчас не предлагают: в вылазке маяк острова погашен, и «Линза Френеля» бесполезна.
static var banned: Array = []

const WEAPON_SLOTS := 2
const AMULET_SLOTS := 3
const WEAPON_MAX := 5  ## оружие качается до 5 уровня
const AMULET_MAX := 3  ## амулет до 3

## Оружие. Числа для второго места; оружие героя берёт числа героя (Heroes.LIST).
const WEAPONS := {
	"harpoon": {"title": "Гарпуны", "what": "Гарпуны в ближайшего врага",
		"damage": 1, "interval": 0.45, "range": 520.0},
	"lightning": {"title": "Молния", "what": "Бьёт мгновенно и перескакивает на врагов рядом",
		"damage": 1, "interval": 0.6, "range": 340.0},
	"bats": {"title": "Летучие мыши", "what": "Кружат рядом и сами бросаются на врагов",
		"damage": 1, "interval": 0.55, "range": 320.0},
	"wave": {"title": "Песня", "what": "Кольцо ранит и отбрасывает всех вокруг",
		"damage": 2, "interval": 1.2, "range": 320.0},
	"lantern": {"title": "Фонари", "what": "Фонарь разливается пятном жгучего света",
		"damage": 1, "interval": 1.5, "range": 400.0},
}
## Буст «Спутники» у каждого героя свой: название и слова — по тому, кто кружит рядом с героем.
## Числа у всех одни (это оружие "bats"). one — «отдых … после удара», many — «… в стае».
const COMPANIONS := {
	"gulls": {"title": "Чайки", "what": "Кружат рядом и сами пикируют на врагов", "new": "Кружат и пикируют на врагов: чаек %d",
		"count": "Чаек в стае: %d → %d", "rest": "Отдых чайки после удара: %.1f с → %.1f с"},
	"nuts": {"title": "Заводные гайки", "what": "Кружат рядом и сами бьют врагов искрой", "new": "Кружат и бьют врагов искрой: гаек %d",
		"count": "Заводных гаек: %d → %d", "rest": "Отдых гайки после удара: %.1f с → %.1f с"},
	"flies": {"title": "Светлячки", "what": "Кружат рядом и сами жгут врагов светом", "new": "Кружат и жгут врагов светом: светлячков %d",
		"count": "Светлячков в рое: %d → %d", "rest": "Отдых светлячка после удара: %.1f с → %.1f с"},
	"fish": {"title": "Летучие рыбки", "what": "Кружат рядом и сами бросаются на врагов", "new": "Кружат и бросаются на врагов: рыбок %d",
		"count": "Рыбок в стайке: %d → %d", "rest": "Отдых рыбки после удара: %.1f с → %.1f с"},
}


## Свои вторые оружия героя: что ему предлагают во второй слот и в каком облике (SKINS).
## Облик "" — обычный вид оружия. Героям, которых тут нет, предлагают всё оружие, как раньше.
const SECOND := {
	"keeper": {"bats": "", "lantern": "lamp"},
	"mechanic": {"bats": "", "lantern": "coil"},
	"siren": {"bats": "", "harpoon": "pearl"},
	"witch": {"lightning": "hex", "lantern": "potion"},
}
## Облики: то же оружие с теми же числами, но свой вид, название и слова на карточке.
## new — строка нового оружия (урон), multi — строка шага «шире / больше».
const SKINS := {
	"lamp": {"title": "Фонарь смотрителя", "what": "Ставит фонарь: вокруг него жгучий свет",
		"new": "Круг жгучего света: урон %d", "multi": "Свет фонаря: %d%% → %d%%"},
	"coil": {"title": "Катушка", "what": "Ставит катушку: вокруг неё бьёт током",
		"new": "Круг тока: урон %d", "multi": "Поле катушки: %d%% → %d%%"},
	"potion": {"title": "Зелье", "what": "Лужа зелья жжёт всех, кто в ней",
		"new": "Лужа жгучего зелья: урон %d", "multi": "Лужа зелья: %d%% → %d%%"},
	"pearl": {"title": "Жемчужины", "what": "Жемчужины в ближайшего врага",
		"new": "Жемчужина в ближайшего врага: урон %d", "multi": "Жемчужин за бросок: %d → %d"},
	"hex": {"title": "Порча", "what": "Бьёт мгновенно и перескакивает с врага на врага",
		"new": "Перескакивает по врагам: %d цели", "multi": "Перескоков порчи: %d → %d"},
}

static var _hero := ""


## Облик оружия id у героя в бою: "" — обычный.
static func skin(id: String) -> String:
	companion_kind()  # если герой ещё не задан, берём выбранного в меню
	return SECOND.get(_hero, {}).get(id, "")


## Предлагают ли герою это оружие вторым.
static func offered(id: String) -> bool:
	companion_kind()
	return not SECOND.has(_hero) or SECOND[_hero].has(id)


## Чьи спутники у выбранного героя: "bats" — мыши (Ведьма и герои без своих спутников).
## В бою его задаёт Heroes.apply: в бой может выйти не тот герой, что выбран в меню.
static var _kind := ""


static func set_hero(hero: Dictionary) -> void:
	_kind = Player.kind_of(hero.get("orbit", ""), hero.weapon)
	_hero = hero.id


## Сколько спутников на 1 уровне: у Ведьмы мыши — главное оружие, их больше.
static func _bats() -> int:
	return Player.BATS_HERO if Heroes.get_hero(_hero if _hero != "" else Heroes.current().id).weapon == "bats" else Player.BATS


static func companion_kind() -> String:
	if _kind == "":
		set_hero(Heroes.current())
	return _kind


const WEAPON_ORDER := ["harpoon", "lightning", "bats", "wave", "lantern"]

## Что даёт каждый следующий уровень оружия (индекс = новый уровень).
## damage: +1 урона, multi: +1 снаряд (у мышей мышь, у песни и фонаря шире), rate: чаще, pierce: насквозь.
const WEAPON_STEPS := {
	"harpoon": ["", "", "damage", "multi", "rate", "pierce"],
	"_": ["", "", "damage", "multi", "rate", "damage"],
}
const WEAPON_RATE := 0.8  ## интервал оружия на уровне «rate» умножается на это

## Суперверсии: оружие на последнем уровне вместе с амулетом превращается в усиленное.
## Пока одна: гарпуны 5 уровня + «Рог» = «Шквал» (второй залп следом за первым, пробивает ещё двоих).
const SUPERS := {
	"harpoon": {"amulet": "multishot", "title": "Шквал гарпунов", "text": "Шквал гарпунов: два залпа подряд, пробивают ещё двоих",
		"hint": "★ С амулетом «Рог»: Шквал гарпунов", "hint_amulet": "★ С гарпунами 5 ур.: Шквал гарпунов"},
}
const SUPER_PIERCE := 2
const SUPER_DELAY := 0.13  ## через сколько секунд летит второй залп

## Амулеты: бывшие карточки улучшений, ставшие предметами. Урон, скорость атаки и снаряды
## действуют на всё оружие сразу.
const AMULETS := [
	{"id": "damage", "title": "Точило", "what": "Всё оружие бьёт сильнее"},
	{"id": "fire_rate", "title": "Песочные часы", "what": "Всё оружие бьёт чаще"},
	{"id": "multishot", "title": "Рог", "what": "Больше снарядов у всего оружия"},
	{"id": "beam", "title": "Линза Френеля", "what": "Луч маяка шире. В луче враги медленнее и получают ×2 урона"},
	{"id": "speed", "title": "Сапоги", "what": "Бегаете быстрее"},
	{"id": "max_hp", "title": "Сердце моря", "what": "Лишнее сердце, и одно сразу лечит"},
	{"id": "shield", "title": "Пузырь", "what": "Пузырь гасит один удар и восстанавливается"},
	{"id": "magnet", "title": "Магнит", "what": "Опыт и ракушки летят к вам издалека"},
]

## Шаги амулетов по уровням (индекс = сколько раз уже взят).
const FIRE_STEP := 0.8  ## интервал всего оружия умножается на это
const SHIELD_RECHARGE := [0.0, 12.0, 8.0, 5.0]
const SPEED_PCT := [100, 115, 130, 145]
const MAGNET_PCT := [100, 160, 220, 280]
const BEAM_DEG := [30, 40, 53, 70]  ## полная ширина луча


## Какое оружие сейчас готово стать суперверсией (и ещё не стало): его id или "".
static func super_ready(taken: Dictionary, player: Player) -> String:
	for id: String in SUPERS:
		if int(taken.get(id, 0)) >= WEAPON_MAX and int(taken.get(SUPERS[id].amulet, 0)) >= 1 \
				and player.has_weapon(id) and not player.weapon_slot(id).get("super", false):
			return id
	return ""


static func super_text(id: String) -> String:
	return SUPERS[id].text


## Строка-подсказка на карточке: этот выбор соберёт суперверсию. Пусто — не соберёт.
static func _super_hint(id: String, level: int, player: Player) -> String:
	if player == null:
		return ""
	if SUPERS.has(id) and level + 1 == WEAPON_MAX and player.projectiles > 0:
		return "\n" + Lang.t(SUPERS[id].hint)
	for w: String in SUPERS:
		if SUPERS[w].amulet == id and level == 0 and int(player.weapon_slot(w).get("level", 0)) >= WEAPON_MAX:
			return "\n" + Lang.t(SUPERS[w].hint_amulet)
	return ""


static func is_weapon(id: String) -> bool:
	return WEAPONS.has(id)


static func max_level(id: String) -> int:
	return WEAPON_MAX if is_weapon(id) else AMULET_MAX


static func info(id: String) -> Dictionary:
	if is_weapon(id):
		var w: Dictionary = WEAPONS[id]
		if id == "bats" and COMPANIONS.has(companion_kind()):
			w = COMPANIONS[companion_kind()]
		elif SKINS.has(skin(id)):
			w = SKINS[skin(id)]
		return {"id": id, "kind": "weapon", "title": Lang.t(w.title), "what": Lang.t(w.what)}
	for a in AMULETS:
		if a.id == id:
			return {"id": id, "kind": "amulet", "title": Lang.t(a.title), "what": Lang.t(a.what)}
	return {}


static func amulet_ids() -> Array:
	return AMULETS.map(func(a): return a.id)


## Шаг оружия id при переходе на уровень level.
static func weapon_step(id: String, level: int) -> String:
	var steps: Array = WEAPON_STEPS.get(id, WEAPON_STEPS["_"])
	return steps[level] if level < steps.size() else ""


## Применить следующий уровень. level — каким он стал (1..max_level).
static func apply(id: String, player: Player, level: int) -> void:
	if is_weapon(id):
		if level == 1:
			player.add_weapon(id)
		else:
			player.level_weapon(id, weapon_step(id, level))
		return
	match id:
		"damage":
			player.damage += 1
		"fire_rate":
			player.rate_mult *= FIRE_STEP
		"multishot":
			player.projectiles += 1
		"shield":
			player.set_shield(SHIELD_RECHARGE[level])
		"speed":
			player.speed *= float(SPEED_PCT[level]) / SPEED_PCT[level - 1]
		"max_hp":
			player.max_hp += 1
			player.heal(1)
		"magnet":
			player.pickup_radius *= float(MAGNET_PCT[level]) / MAGNET_PCT[level - 1]
		"beam":
			var beam := player.get_tree().get_first_node_in_group("beam") as Beam
			if beam:
				beam.half_width_deg = BEAM_DEG[level] / 2.0
		_:
			push_warning("Неизвестный предмет: %s" % id)


## Что изменится, если взять предмет ещё раз: «Урон: 1 → 2». level — сколько раз уже взят.
static func describe(id: String, level: int, player: Player) -> String:
	return _describe(id, level, player) + _super_hint(id, level, player)


static func _describe(id: String, level: int, player: Player) -> String:
	if is_weapon(id):
		return _describe_weapon(id, level, player)
	var n := level + 1
	match id:
		"damage":
			var d := player.damage if player else 0
			return Lang.t("Урон всего оружия: +%d → +%d") % [d, d + 1]
		"fire_rate":
			var now := 1.0 / (player.rate_mult if player else 1.0)
			return Lang.t("Скорость атаки: +%d%% → +%d%%") % [roundi((now - 1.0) * 100.0), roundi((now / FIRE_STEP - 1.0) * 100.0)]
		"multishot":
			var p := player.projectiles if player else 0
			return Lang.t("Снарядов у всего оружия: +%d → +%d") % [p, p + 1]
		"shield":
			if level == 0:
				return Lang.t("Восстановление щита: %d с") % SHIELD_RECHARGE[n]
			return Lang.t("Восстановление щита: %d с → %d с") % [SHIELD_RECHARGE[level], SHIELD_RECHARGE[n]]
		"speed":
			return Lang.t("Скорость: %d%% → %d%%") % [SPEED_PCT[level], SPEED_PCT[n]]
		"max_hp":
			var hp_max := player.max_hp if player else 5
			return Lang.t("Сердец: %d → %d") % [hp_max, hp_max + 1]
		"magnet":
			return Lang.t("Радиус сбора: %d%% → %d%%") % [MAGNET_PCT[level], MAGNET_PCT[n]]
		"beam":
			return Lang.t("Ширина луча: %d° → %d°") % [BEAM_DEG[level], BEAM_DEG[n]]
	return ""


static func _describe_weapon(id: String, level: int, player: Player) -> String:
	if level == 0:  # новое оружие: что делает и одно число, как в макете
		var d: int = WEAPONS[id].damage + (player.damage if player else 0)
		if SKINS.has(skin(id)):
			return Lang.t(SKINS[skin(id)]["new"]) % (3 if id == "lightning" else d)
		match id:
			"lightning":
				return Lang.t("Бьёт цепью по врагам: %d цели") % 3
			"bats":
				if COMPANIONS.has(companion_kind()):
					return Lang.t(COMPANIONS[companion_kind()]["new"]) % _bats()
				return Lang.t("Кружат и бросаются на врагов: мышей %d") % _bats()
			"wave":
				return Lang.t("Кольцо ранит и отбрасывает всех: урон %d") % d
			"lantern":
				return Lang.t("Пятно жгучего света: урон %d") % d
		return Lang.t("Гарпун в ближайшего врага: урон %d") % d
	var w: Dictionary = player.weapon_slot(id) if player else {}
	if w.is_empty():
		w = {"damage": WEAPONS[id].damage, "interval": WEAPONS[id].interval, "projectiles": 1, "pierce": 0}
	var bonus_d := player.damage if player else 0
	var bonus_p := player.projectiles if player else 0
	var rate := player.rate_mult if player else 1.0
	match weapon_step(id, level + 1):
		"damage":
			var d: int = w.damage + bonus_d
			return Lang.t("Урон: %d → %d") % [d, d + 1]
		"multi":
			var p: int = w.projectiles + bonus_p
			if SKINS.has(skin(id)):
				var line: String = Lang.t(SKINS[skin(id)].multi)
				match id:
					"lightning": return line % [p + 1, p + 2]
					"lantern": return line % [100 + (p - 1) * 20, 100 + p * 20]
				return line % [p, p + 1]
			match id:
				"lightning":
					return Lang.t("Перескоков молнии: %d → %d") % [p + 1, p + 2]
				"bats":
					if COMPANIONS.has(companion_kind()):
						return Lang.t(COMPANIONS[companion_kind()].count) % [_bats() + p - 1, _bats() + p]
					return Lang.t("Мышей в стае: %d → %d") % [_bats() + p - 1, _bats() + p]
				"wave":
					return Lang.t("Дальность песни: %d%% → %d%%") % [100 + (p - 1) * 20, 100 + p * 20]
				"lantern":
					return Lang.t("Пятно света: %d%% → %d%%") % [100 + (p - 1) * 20, 100 + p * 20]
			return Lang.t("Гарпунов за выстрел: %d → %d") % [p, p + 1]
		"rate":
			var iv: float = w.interval * rate
			if id == "bats":
				if COMPANIONS.has(companion_kind()):
					return Lang.t(COMPANIONS[companion_kind()].rest) % [iv, iv * WEAPON_RATE]
				return Lang.t("Отдых мыши после укуса: %.1f с → %.1f с") % [iv, iv * WEAPON_RATE]
			if id in ["wave", "lantern"]:
				return Lang.t("Пауза между ударами: %.1f с → %.1f с") % [iv, iv * WEAPON_RATE]
			return Lang.t("Ударов в секунду: %.1f → %.1f") % [1.0 / iv, 1.0 / (iv * WEAPON_RATE)]
		"pierce":
			return Lang.t("Пробивает врагов: %d → %d") % [w.pierce, w.pierce + 1]
	return ""


## Что взято, по порядку взятия: [id оружия, id амулетов]. Первое оружие — героя. taken: id → уровень.
static func held(taken: Dictionary) -> Array:
	var weapons: Array[String] = []
	var amulets: Array[String] = []
	for id: String in taken:
		if taken[id] <= 0:
			continue
		if is_weapon(id):
			weapons.append(id)
		elif id in amulet_ids():
			amulets.append(id)
	return [weapons, amulets]


## Выбирает до count случайных карточек: усиления взятого, новое оружие, если есть свободное место,
## и новые амулеты, если есть свободное место. taken: id → уровень (оружие героя уже 1).
## avoid — что было в прошлых вариантах («Перебор»): его ставим в конец, если хватает другого.
static func pick_choices(taken: Dictionary, count: int, avoid: Array = []) -> Array:
	var h := held(taken)
	var available: Array = []
	for id in WEAPON_ORDER:
		var lvl: int = taken.get(id, 0)
		if (lvl > 0 and lvl < WEAPON_MAX) or (lvl == 0 and h[0].size() < WEAPON_SLOTS and offered(id)):
			available.append(id)
	for id in amulet_ids():
		if id in banned:
			continue
		var lvl: int = taken.get(id, 0)
		if (lvl > 0 and lvl < AMULET_MAX) or (lvl == 0 and h[1].size() < AMULET_SLOTS):
			available.append(id)
	available.shuffle()
	var fresh: Array = available.filter(func(id): return not id in avoid)
	var rest: Array = available.filter(func(id): return id in avoid)
	return (fresh + rest).slice(0, count).map(func(id): return info(id))
