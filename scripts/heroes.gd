class_name Heroes
extends RefCounted
## Герои: у каждого своё оружие и характеристики. Открываются за ракушки в меню «Герои».
## Все закрытые герои стоят одинаково, а каждая покупка поднимает цену следующего:
## 1000, 2500, 4000 — в сумме столько же, сколько раньше, но порядок выбирает игрок.

const PRICE_BASE := 1000  ## цена первого купленного героя
const PRICE_STEP := 1500  ## на столько дорожает каждый следующий

const LIST := [
	{"id": "keeper", "sprite": "res://art/sprites/player.svg", "title": "Смотритель", "weapon": "harpoon", "free": true,
		"desc": "Гарпуны в ближайшего врага. Надёжно и просто.",
		"hp": 5, "speed": 260.0, "damage": 1, "interval": 0.45, "pierce": 0,
		"tint": Color(1, 1, 1), "neon": Color(1.0, 0.75, 0.3)},
	{"id": "mechanic", "sprite": "res://art/sprites/mechanic.svg", "title": "Механик", "weapon": "lightning",
		"desc": "Молния бьёт мгновенно, но недалеко, и перескакивает ещё на двух врагов рядом, а одинокую цель бьёт дважды.",
		"hp": 5, "speed": 260.0, "damage": 1, "interval": 0.6, "pierce": 0, "range": 340.0,
		"tint": Color(1, 1, 1), "neon": Color(0.5, 0.8, 1.0)},
	{"id": "witch", "sprite": "res://art/sprites/witch.svg", "title": "Ведьма", "weapon": "bats",
		"desc": "Летучие мыши кружат рядом и сами бросаются на врагов поблизости.",
		"hp": 5, "speed": 285.0, "damage": 1, "interval": 0.55, "pierce": 0,
		"tint": Color(1, 1, 1), "neon": Color(0.75, 0.5, 1.0)},
	{"id": "siren", "sprite": "res://art/sprites/siren.svg", "title": "Сирена", "weapon": "wave",
		"desc": "Песня расходится кольцом: ранит и отбрасывает всех вокруг.",
		"hp": 5, "speed": 260.0, "damage": 2, "interval": 1.2, "pierce": 0,
		"tint": Color(1, 1, 1), "neon": Color(0.4, 0.95, 0.85)},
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
	player.damage = hero.damage
	player.fire_interval = hero.interval
	player.pierce = hero.pierce
	player.shoot_range = hero.get("range", 520.0)
	player.tint = hero.tint
	player.texture = load(hero.sprite)
	player.neon = hero.neon
