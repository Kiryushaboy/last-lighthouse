extends Node
## Прогресс между забегами: ракушки и уровни вечных бонусов мастерской.
## Автозагрузка «SaveData», хранится в user://save.cfg на устройстве.

signal changed

const PATH := "user://save.cfg"

## Бонусы мастерской. Цена уровня n = costs[n].
## Всё вместе стоит ~10 000 ракушек: это полторы-две недели обычной игры (0.29.0; в 0.28.0 было ~7700, до того ~6000).
## Через сколько секунд «Второе дыхание» лечит одно сердце, по уровням.
const REGEN_EVERY := [0, 60, 45, 30]

const PERKS := [
	{"id": "hp", "title": "Крепкое здоровье", "desc": "+1 жизнь на старте", "costs": [25, 50, 90, 145, 210, 310, 455, 650]},
	{"id": "power", "title": "Сила оружия", "desc": "+1 к урону любого оружия", "costs": [105, 235, 415, 675, 1040, 1560]},
	{"id": "crit", "title": "Меткий удар", "desc": "+8% шанс двойного урона", "costs": [40, 80, 130, 210, 310]},
	{"id": "speed", "title": "Удобные сапоги", "desc": "+5% к скорости", "costs": [30, 65, 115, 180, 260]},
	{"id": "start", "title": "Опытный", "desc": "+1 случайное улучшение на старте", "costs": [105, 210, 390]},
	{"id": "bubble", "title": "Запасной пузырь", "desc": "Щит с самого начала вылазки", "costs": [325]},
	{"id": "regen", "title": "Второе дыхание", "desc": "Сердце восстанавливается само", "costs": [130, 260, 455]},
	{"id": "pull", "title": "Морской магнит", "desc": "+15% к радиусу сбора", "costs": [40, 80, 130]},
	{"id": "luck", "title": "Удачливый ныряльщик", "desc": "+10% ракушек за вылазку", "costs": [80, 155, 260]},
]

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
