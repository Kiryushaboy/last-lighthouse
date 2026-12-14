extends Node
## Прогресс между забегами: ракушки и уровни вечных бонусов мастерской.
## Автозагрузка «SaveData», хранится в user://save.cfg на устройстве.

signal changed

const PATH := "user://save.cfg"

## Улучшения мастерской (0.56.0). Цена уровня n = costs[n]. Всё вместе 3 260 ракушек: примерно 8–10 дней игры.
## Не повторяют предметы вылазки, а помогают собирать сборку в бою. group: 0 перед вылазкой, 1 в бою, 2 привал и добыча.
## steps — что даёт каждый уровень (для экрана: «сейчас → станет»).
const PERKS := [
	{"id": "heart", "group": 0, "title": "Крепкое сердце", "desc": "Начинаете с лишним сердцем",
		"steps": ["+1 сердце", "+2 сердца", "+3 сердца"], "costs": [50, 120, 250]},
	{"id": "pack", "group": 0, "title": "Сборы в дорогу", "desc": "Перед вылазкой сами выбираете предмет из трёх",
		"steps": ["1 предмет", "2 предмета"], "costs": [100, 250]},
	{"id": "xp", "group": 1, "title": "Яркая искра", "desc": "Искры дают больше опыта: предметы в бою приходят чаще",
		"steps": ["+8% опыта", "+16% опыта", "+24% опыта"], "costs": [60, 140, 280]},
	{"id": "fourth", "group": 1, "title": "Четвёртый вариант", "desc": "При новом уровне и на привале 4 предмета на выбор вместо 3",
		"steps": ["4 варианта"], "costs": [350]},
	{"id": "reroll", "group": 1, "title": "Перебор", "desc": "Не нравятся предметы? Смените все варианты",
		"steps": ["1 раз за вылазку", "2 раза за вылазку", "3 раза за вылазку"], "costs": [50, 120, 240]},
	{"id": "boss", "group": 1, "title": "Гроза вожаков", "desc": "Сильнее бьёте вожаков и Кракена",
		"steps": ["+8% урона", "+16% урона", "+24% урона"], "costs": [80, 180, 340]},
	{"id": "camp", "group": 2, "title": "Тёплый костёр", "desc": "На каждом привале лечит сердца",
		"steps": ["1 сердце", "2 сердца"], "costs": [90, 220]},
	{"id": "diver", "group": 2, "title": "Удачливый ныряльщик", "desc": "Больше ракушек за вылазку",
		"steps": ["+10% ракушек", "+20% ракушек", "+30% ракушек"], "costs": [40, 100, 200]},
]
const GROUPS := ["Перед вылазкой", "В бою", "На привале и добыча"]
const XP_STEP := 0.08  ## «Яркая искра»: +8% опыта за уровень
const BOSS_STEP := 0.08  ## «Гроза вожаков»: +8% урона по вожакам и Кракену за уровень

## Старая мастерская до 0.56.0: кто покупал, получает потраченные ракушки обратно целиком.
const OLD_PERK_COSTS := {
	"hp": [25, 50, 90, 145, 210, 310, 455, 650], "power": [105, 235, 415, 675, 1040, 1560],
	"crit": [40, 80, 130, 210, 310], "speed": [30, 65, 115, 180, 260], "start": [105, 210, 390],
	"bubble": [325], "regen": [130, 260, 455], "pull": [40, 80, 130], "luck": [80, 155, 260],
}

var shells := 0
var levels := {}  ## id бонуса -> купленный уровень
var stars := {}  ## звёзды старой кампании: в игре не нужны, из файла не стираем
## Ступень наград 0..9: до 0.50 сундук и задания дня росли с главой кампании. Глав больше нет,
## ступень закреплена по главе, до которой игрок дошёл; у новых игроков 0.
var reward_tier := 0
var lanterns := 0  ## сколько фонарей «Тихой гавани» зажжено: по одному за победу в вылазке (до 12)
var current_night := Nights.SORTIE  ## что играем: вылазку или обучение (не сохраняется)
var hero := "keeper"  ## выбранный герой
var heroes := ["keeper"]  ## открытые герои
## Тестовый режим (секретный код в меню): все герои открыты, бонусы меняются свободно.
var test_mode := false
var chest_day := ""  ## день, к которому относится chest_count, ГГГГ-ММ-ДД
var chest_count := 0  ## сколько сундуков за рекламу открыто в chest_day (до Ads.CHESTS_PER_DAY)
var daily := {}  ## задания дня и серия входов, см. scripts/daily.gd
## Вылазка, сохранённая на привале (scripts/main.gd save_camp): пусто — продолжать нечего.
var sortie_run := {}
var resume_sortie := false  ## меню просит продолжить с привала (не сохраняется, main берёт один раз)
var tutorial_done := false  ## обучение пройдено (или игрок уже играл до его появления)
var seen_mobs: Array = []  ## враги и вожаки, о которых уже рассказала табличка в вылазке
var _test_backup := {}  ## бонусы и герой до включения режима, чтобы вернуть при выключении
const TEST_CODE_HASH := "4021a7b089496e8071def7586497ef50876068d4de9a7b9b53f22ee3348baca7"


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		shells = cfg.get_value("progress", "shells", 0)
		levels = cfg.get_value("progress", "levels", {})
		stars = cfg.get_value("progress", "stars", {})
		lanterns = cfg.get_value("progress", "lanterns", 0)
		reward_tier = cfg.get_value("progress", "reward_tier", _tier_from_stars())
		hero = cfg.get_value("heroes", "current", "keeper")
		heroes = cfg.get_value("heroes", "owned", ["keeper"])
		test_mode = cfg.get_value("test", "on", false)
		# У тех, кто уже играл, обучение считаем пройденным.
		tutorial_done = cfg.get_value("progress", "tutorial_done", not stars.is_empty())
		seen_mobs = cfg.get_value("progress", "seen_mobs", [])
		_test_backup = cfg.get_value("test", "backup", {})
		chest_day = cfg.get_value("shop", "chest_day", "")
		# До 0.29: chest_day — день единственного сундука. Он уже открыт, считаем его первым.
		chest_count = cfg.get_value("shop", "chest_count", 1 if chest_day != "" else 0)
		daily = cfg.get_value("daily", "state", {})
		sortie_run = cfg.get_value("sortie", "run", {})
		_refund_removed_heroes()
		_refund_old_perks()
		_drop_removed_heroes()


## Героев Боцмана и Фонарщицу убрали в 0.13: кто их купил, получает ракушки обратно.
func _refund_removed_heroes() -> void:
	var refund := {"bosun": 150, "lamplighter": 450}
	var changed_any := false
	for id in refund:
		if id in heroes:
			heroes.erase(id)
			shells += refund[id]
			changed_any = true
	if refund.has(hero):
		hero = "keeper"
		changed_any = true
	if changed_any:
		_save()


## Старые улучшения мастерской убраны в 0.56.0: всё потраченное на них возвращается ракушками.
## В тестовом режиме уровни ненастоящие: возвращаем по сохранённым до него, а текущие просто стираем.
func _refund_old_perks() -> void:
	var real: Dictionary = _test_backup.get("levels", {}) if test_mode else levels
	var back := 0
	for id: String in OLD_PERK_COSTS:
		var costs: Array = OLD_PERK_COSTS[id]
		for i in mini(int(real.get(id, 0)), costs.size()):
			back += int(costs[i])
	var touched := back > 0
	for d: Dictionary in [levels, real]:
		for id: String in OLD_PERK_COSTS:
			if d.has(id):
				d.erase(id)
				touched = true
	if touched:
		shells += back
		_save()


## Фонарщицу в 0.48.5 заменила Сирена. Купленная Фонарщица просто пропадает, без возмещения (решение автора игры).
func _drop_removed_heroes() -> void:
	var touched := false
	for id in ["lamp", "twins"]:
		if id in heroes or hero == id:
			heroes.erase(id)
			if hero == id:
				hero = "keeper"
			touched = true
	if touched:
		_save()


## Глава старой кампании (0..9), до которой дошёл игрок: по первой не пройденной ночи, по 6 ночей в главе.
func _tier_from_stars() -> int:
	var night := 0
	while night < 59 and int(stars.get(night, 0)) > 0:
		night += 1
	return clampi(night / 6, 0, 9)


func level_of(id: String) -> int:
	return levels.get(id, 0)


func perk(id: String) -> Dictionary:
	for p in PERKS:
		if p.id == id:
			return p
	return {}


## Цена следующего уровня или -1, если бонус прокачан до конца.
func next_cost(id: String) -> int:
	var costs: Array = perk(id).costs
	var lvl := level_of(id)
	return costs[lvl] if lvl < costs.size() else -1


func buy(id: String) -> bool:
	var cost := next_cost(id)
	if cost < 0 or shells < cost:
		return false
	shells -= cost
	levels[id] = level_of(id) + 1
	_save()
	return true


## Включить тестовый режим по коду. Возвращает false, если код неверный.
func enter_test_code(code: String) -> bool:
	if code.strip_edges().sha256_text() != TEST_CODE_HASH:
		return false
	if not test_mode:
		_test_backup = {"levels": levels.duplicate(), "hero": hero}
		test_mode = true
		for p in PERKS:
			levels[p.id] = p.costs.size()
		_save()
	return true


## Выключить тестовый режим: бонусы и герой возвращаются к тому, что было до него.
func leave_test_mode() -> void:
	if not test_mode:
		return
	test_mode = false
	levels = _test_backup.get("levels", {})
	hero = _test_backup.get("hero", "keeper")
	if not hero in heroes:
		hero = "keeper"
	_test_backup = {}
	_save()


## Тестовый режим: поднять или опустить уровень бонуса бесплатно.
func shift_level(id: String, step: int) -> void:
	levels[id] = clampi(level_of(id) + step, 0, perk(id).costs.size())
	_save()


func set_tutorial_done(done: bool) -> void:
	tutorial_done = done
	_save()


## Табличка нового врага показана: больше о нём не рассказываем.
func mark_seen(kind: String) -> void:
	if not seen_mobs.has(kind):
		seen_mobs.append(kind)
		_save()


## Тестовый режим: всё обучение по ходу вылазки покажется заново.
func reset_intro() -> void:
	seen_mobs = []
	tutorial_done = false
	_save()


func hero_owned(id: String) -> bool:
	return test_mode or id in heroes


## Победа в вылазке зажигает ещё один фонарь на островке. Возвращает true, если фонарь новый.
func light_lantern() -> bool:
	if lanterns >= 12:
		return false
	lanterns += 1
	_save()
	return true


## Купить героя за ракушки (или просто выбрать, если уже открыт).
func choose_hero(id: String, cost: int) -> bool:
	if test_mode:
		hero = id
		_save()
		return true
	if not id in heroes:
		if shells < cost:
			return false
		shells -= cost
		heroes.append(id)
	hero = id
	_save()
	return true


func save_sortie(state: Dictionary) -> void:
	sortie_run = state
	_save()


func clear_sortie() -> void:
	if sortie_run.is_empty():
		return
	sortie_run = {}
	_save()


## Есть ли вылазка, которую можно продолжить с привала (её герой должен быть по-прежнему открыт).
func can_resume_sortie() -> bool:
	return not sortie_run.is_empty() and int(sortie_run.get("v", 0)) == 1 and hero_owned(sortie_run.get("hero", ""))


## Тестовый режим: сундук дня снова можно открыть.
func reset_chest() -> void:
	chest_day = ""
	chest_count = 0
	_save()


## Сохранить задания дня и серию входов (их меняет Daily).
func save_daily() -> void:
	_save()


func add_shells(amount: int) -> void:
	shells += amount
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "shells", shells)
	cfg.set_value("progress", "levels", levels)
	cfg.set_value("progress", "stars", stars)
	cfg.set_value("progress", "lanterns", lanterns)
	cfg.set_value("progress", "reward_tier", reward_tier)
	cfg.set_value("heroes", "current", hero)
	cfg.set_value("heroes", "owned", heroes)
	cfg.set_value("test", "on", test_mode)
	cfg.set_value("progress", "tutorial_done", tutorial_done)
	cfg.set_value("progress", "seen_mobs", seen_mobs)
	cfg.set_value("test", "backup", _test_backup)
	cfg.set_value("shop", "chest_day", chest_day)
	cfg.set_value("shop", "chest_count", chest_count)
	cfg.set_value("daily", "state", daily)
	cfg.set_value("sortie", "run", sortie_run)
	cfg.save(PATH)
	changed.emit()
