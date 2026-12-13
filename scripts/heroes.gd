class_name Heroes
extends RefCounted
## Герои: у каждого своё оружие и характеристики. Открываются за ракушки в меню «Герои».
## Все закрытые герои стоят одинаково, а каждая покупка поднимает цену следующего:
## 1500, 3500, 5500, 7500 (с 0.29.0; раньше 1000, 2500, 4000). Порядок выбирает игрок.

const PRICE_BASE := 1500  ## цена первого купленного героя
const PRICE_STEP := 2000  ## на столько дорожает каждый следующий

## story — мини-история для экрана «i», pros/cons — сильные и слабые стороны,
## stats — шкалы 1..5: урон, темп атаки, скорость, дальность.
const LIST := [
	{"id": "keeper",
		"story": "Маяк достался ему от отца вместе с гарпунным ружьём и одним правилом: огонь не гаснет. Когда из моря полезли твари, он просто остался на вахте.",
		"pros": ["Стреляет часто и дальше всех", "Надёжен в любую ночь"], "cons": ["Бьёт только одну цель", "Толпа легко окружает"], "stats": [2, 4, 3, 5],
		 "sprite": "res://art/sprites/player.svg", "title": "Смотритель", "weapon": "harpoon", "free": true,
		"desc": "Гарпуны в ближайшего врага. Надёжно и просто.",
		"hp": 5, "speed": 260.0, "damage": 1, "interval": 0.45, "pierce": 0, "portrait": "keeper",
		"sheet": "res://art/heroes/keeper_top.png", "orbit": "gulls",
		"tint": Color(1, 1, 1), "neon": Color(1.0, 0.75, 0.3)},
	{"id": "mechanic",
		"story": "Чинил на острове всё, от лебёдок до самого маяка. Когда свет погас, он собрал перчатку с катушкой, которая бьёт молнией, и пошёл чинить ночь.",
		"pros": ["Молния бьёт мгновенно и не промахивается", "Перескакивает на врагов рядом"], "cons": ["Бьёт недалеко", "Стреляет реже Смотрителя"], "stats": [3, 3, 3, 3],
		 "sprite": "res://art/sprites/mechanic.svg", "title": "Механик", "weapon": "lightning",
		"desc": "Молния бьёт мгновенно, но недалеко, и перескакивает ещё на двух врагов рядом, а одинокую цель бьёт дважды.",
		"hp": 5, "speed": 260.0, "damage": 1, "interval": 0.6, "pierce": 0, "range": 340.0, "portrait": "mechanic",
		"sheet": "res://art/heroes/mechanic_top.png", "orbit": "nuts",
		"tint": Color(1, 1, 1), "neon": Color(0.5, 0.8, 1.0)},
	{"id": "witch",
		"story": "Жила в заброшенной башне у скал и дружила только с летучими мышами. Свет маяка мешал ей спать, но тьма без него оказалась куда хуже.",
		"pros": ["Мыши сами находят врагов", "Самая быстрая на острове"], "cons": ["Мыши отдыхают после укуса", "Далёких врагов не достаёт"], "stats": [3, 4, 5, 3],
		 "sprite": "res://art/sprites/witch.svg", "title": "Ведьма", "weapon": "bats",
		"desc": "Летучие мыши кружат рядом и сами бросаются на врагов поблизости.",
		"hp": 5, "speed": 285.0, "damage": 1, "interval": 0.55, "pierce": 0,
		"sheet": "res://art/heroes/witch_top.png", "portrait": "witch",
		"tint": Color(1, 1, 1), "neon": Color(0.75, 0.5, 1.0)},
	{"id": "siren",
		"story": "Пела на причале для моряков, пока её голос не научился двигать волны. Теперь от её песни разбегается всё, что выползло из моря.",
		"pros": ["Ранит всех вокруг сразу", "Отбрасывает врагов от себя"], "cons": ["Поёт редко", "Достаёт только тех, кто рядом"], "stats": [4, 2, 3, 2],
		 "sprite": "res://art/sprites/siren.svg", "title": "Сирена", "weapon": "wave",
		"desc": "Песня расходится кольцом: ранит и отбрасывает всех вокруг.",
		"hp": 5, "speed": 260.0, "damage": 2, "interval": 1.2, "pierce": 0,
		"sheet": "res://art/heroes/siren_top.png", "portrait": "siren",
		"tint": Color(1, 1, 1), "neon": Color(0.4, 0.95, 0.85)},
	# Фонарщица: бросает фонарь, он разливается пятном света, которое жжёт всех внутри (LanternShot).
	{"id": "lamp",
		"story": "Каждый вечер она обходила набережную и зажигала фонари. Когда маяк погас и из тумана полезли твари, она сняла фонари со столбов и пошла к маяку сама.",
		"pros": ["Жжёт целую толпу разом", "Пятно света держит проход"], "cons": ["Бросает редко", "Трудно попасть по быстрым одиночкам"], "stats": [3, 2, 4, 3],
		 "sprite": "res://art/heroes/lamp_top.png", "title": "Фонарщица", "weapon": "lantern",
		"desc": "Бросает фонарь, и он разливается пятном жгучего света: враги горят, пока стоят в нём.",
		"hp": 5, "speed": 270.0, "damage": 1, "interval": 1.5, "pierce": 0, "range": 400.0,
		"sheet": "res://art/heroes/lamp_top.png", "portrait": "lamp", "orbit": "flies",
		"tint": Color(1, 1, 1), "neon": Color(0.71, 1.0, 0.35)},
	# Близняшки: вторая сестра бежит зеркально по другую сторону маяка и тоже стреляет. Сердца общие.
	{"id": "twins",
		"story": "Сёстры с сигнальной станции всю жизнь делили пополам всё: вахты, ракеты и даже одно сердце на двоих. Маяк они тоже защищают с двух сторон.",
		"pros": ["Стреляют сразу с двух сторон маяка", "Их трудно окружить"], "cons": ["Сердца общие: ранят одну, больно обеим", "За сестрой нужно следить"], "stats": [3, 3, 4, 5],
		 "sprite": "res://art/heroes/twin_a_top.png", "title": "Близняшки", "weapon": "harpoon", "twin": true,
		"weapon_text": "Сигнальные ракеты",
		"desc": "Сестра бежит зеркально по другую сторону маяка, стреляют обе. Сердца общие: ранят любую — больно обеим.",
		"hp": 5, "speed": 270.0, "damage": 1, "interval": 0.7, "pierce": 0,
		"sheet": "res://art/heroes/twin_a_top.png", "portrait": "twins",
		"tint": Color(1, 1, 1), "neon": Color(1.0, 0.35, 0.78)},
]


static func get_hero(id: String) -> Dictionary:
	for h in LIST:
		if h.id == id:
			return h
	return LIST[0]


## Сколько героев уже куплено (Смотритель бесплатный и не в счёт).
static func bought_count() -> int:
	var n := 0
	for id in SaveData.heroes:
		if not get_hero(id).get("free", false) and get_hero(id).id == id:
			n += 1
	return n


## Цена героя после n покупок.
static func price_after(n: int) -> int:
	return PRICE_BASE + PRICE_STEP * n


## Сколько сейчас стоит любой закрытый герой.
static func price() -> int:
	return price_after(bought_count())


## Остались ли закрытые герои кроме этого (чтобы предупредить о подорожании).
static func others_locked(except_id: String) -> int:
	var n := 0
	for h in LIST:
		if h.id != except_id and not h.get("free", false) and not h.id in SaveData.heroes:
			n += 1
	return n


static func current() -> Dictionary:
	return get_hero(SaveData.hero)


## Задать герою базовые характеристики до бонусов мастерской.
static func apply(hero: Dictionary, player: Player) -> void:
	player.weapon = hero.weapon
	player.max_hp = hero.hp
	player.hp = hero.hp
	player.speed = hero.speed
	# Общие прибавки обнуляем, а числа героя живут в его собственном оружии (первый слот).
	player.damage = 0
	player.projectiles = 0
	player.rate_mult = 1.0
	player.weapons.clear()
	player.add_weapon(hero.weapon, {"damage": hero.damage, "interval": hero.interval,
		"pierce": hero.pierce, "range": hero.get("range", 520.0), "hero": true})
	player.tint = hero.tint
	player.texture = load(hero.sprite)
	player.neon = hero.neon
	player.twin = hero.get("twin", false)
	player.orbit = hero.get("orbit", "")
	Upgrades.set_hero(hero)
	player.use_sheet(load(hero.sheet) if hero.has("sheet") else null)
