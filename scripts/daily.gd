extends Node
## Причины зайти завтра. Автозагрузка «Daily».
##
## 1. Задания дня: три задания, каждый день новые: лёгкое, среднее и «задание за ролик» (тоже лёгкое,
##    но награду за него дают после просмотра ролика; заменить его нельзя). За каждое — ракушки,
##    за все три — ещё BONUS. Ход считается по итогам ночей (main.gd зовёт report()).
## 2. Серия входов: календарь на 7 дней. Каждый день можно забрать награду; пропустил день —
##    серия начинается с первого. После седьмого дня круг идёт заново.
## День меняется в полночь по часам телефона. Всё хранится в SaveData.daily.

signal changed

## Награды серии входов по дням, в ракушках. За неделю 430.
const STREAK := [20, 30, 40, 50, 60, 80, 150]
## Награда за все три задания дня.
const BONUS := 40
## Награды растут с главой, до которой дошёл игрок: +10% за главу (как и цены мастерской).
const CHAPTER_GROWTH := 0.1

## Задания: вид, цель, награда. С 0.48.2 цели рассчитаны на вылазку: одна часть — это около 150 врагов,
## 30 ракушек и 6 улучшений. Виды: play — сыграть раз, wins — выиграть, kills — враги, shells — ракушки в бою,
## levels — улучшения, clean — победа с потерей не больше 2 сердец, boss — побеждённые вожаки и боссы.
## Виды stars, tasks и beam_kills остались только в заданиях, выданных раньше (в вылазке их не выполнить).
const POOL := [
	# Лёгкие: хватает одного-двух заходов.
	[["play", 2, 20], ["kills", 150, 20], ["levels", 10, 20], ["shells", 40, 20], ["boss", 2, 20]],
	# Средние: два-три захода.
	[["wins", 3, 30], ["kills", 400, 30], ["shells", 80, 30], ["clean", 1, 30]],
	# Задание за ролик: лёгкое, на один заход. Награда — после просмотра ролика.
	[["kills", 100, 40], ["levels", 6, 40], ["shells", 25, 40], ["boss", 1, 40]],
]
## Версия набора заданий: задания, выданные по старому набору, в тот же день меняются на новые.
const POOL_VERSION := 2
## Какая по счёту группа — «задание за ролик».
const AD_TIER := 2

const TEXT := {
	"play": "Сыграть %d раза",
	"wins": "Выиграть %d раза",
	"kills": "Победить %d врагов",
	"beam_kills": "Победить %d врагов в свете маяка",
	"shells": "Собрать %d ракушек в бою",
	"levels": "Взять %d улучшений",
	"clean": "Победить, потеряв не больше 2 сердец",
	"stars": "Получить %d звезды за ночи",
	"tasks": "Выполнить задание ночи %d раза",
	"boss": "Победить %d вожаков",
}


func _state() -> Dictionary:
	return SaveData.daily


## Номер сегодняшнего дня (дней с 1970 года по часам телефона). Тестовый режим может сдвигать день вперёд.
func day() -> int:
	var bias: int = Time.get_time_zone_from_system().bias * 60
	return int(floor((Time.get_unix_time_from_system() + bias) / 86400.0)) + int(_state().get("offset", 0))


## Сегодняшняя дата строкой ГГГГ-ММ-ДД (для сундука дня).
func today() -> String:
	return Time.get_date_string_from_unix_time(day() * 86400)


## Сколько секунд до новых заданий.
func seconds_to_reset() -> int:
	var bias: int = Time.get_time_zone_from_system().bias * 60
	return 86400 - posmod(int(Time.get_unix_time_from_system()) + bias, 86400)


# --- Задания дня ---------------------------------------------------------

## Три задания на сегодня: [{kind, goal, reward, progress, claimed}]. Новый день — новые задания.
func quests() -> Array:
	var s := _state()
	if s.get("day", -1) != day() or not s.has("quests"):
		s["day"] = day()
		s["quests"] = _roll(day())
		s["bonus"] = false
		s["rerolled"] = false
		s["v"] = POOL_VERSION
		SaveData.save_daily()
	_upgrade_old(s)
	_upgrade_pool(s)
	return s["quests"]


## Задания, выданные до 0.42.0, хранятся без задания за ролик и дожили бы так до полуночи.
## Третье (трудное) сразу меняем на сегодняшнее задание за ролик; первые два и их ход не трогаем.
## Если за трудное уже забрали награду, его оставляем: новое появится завтра.
func _upgrade_old(s: Dictionary) -> void:
	var list: Array = s["quests"]
	if list.size() <= AD_TIER or list.any(func(q: Dictionary) -> bool: return q.has("ad")):
		return
	var old: Dictionary = list[AD_TIER]
	if old.claimed:
		for q: Dictionary in list:
			q["ad"] = false
	else:
		var fresh: Dictionary = _roll(int(s["day"]))[AD_TIER]
		var used := [list[0].kind, list[1].kind]
		if fresh.kind in used:
			var options: Array = POOL[AD_TIER].filter(func(q: Array) -> bool: return not q[0] in used)
			fresh.kind = options[0][0]
			fresh.goal = options[0][1]
		list[AD_TIER] = fresh
		list[0]["ad"] = false
		list[1]["ad"] = false
	SaveData.save_daily()


## Задания, выданные до 0.48.2, рассчитаны на старые ночи. Те, за которые награда ещё не забрана,
## сразу меняем на сегодняшние из нового набора (ход по ним начинается заново), иначе правку увидели бы только завтра.
func _upgrade_pool(s: Dictionary) -> void:
	if int(s.get("v", 1)) >= POOL_VERSION:
		return
	var list: Array = s["quests"]
	var fresh := _roll(int(s["day"]))
	for i in mini(list.size(), fresh.size()):
		if not list[i].claimed:
			fresh[i].reward = list[i].reward
			list[i] = fresh[i]
	s["v"] = POOL_VERSION
	SaveData.save_daily()


## Набор заданий дня: по одному из каждой группы, виды не повторяются. У всех игроков в один день одинаковый.
func _roll(for_day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(for_day)
	var mult := 1.0 + CHAPTER_GROWTH * maxi(Nights.CHAPTERS.find(Nights.progress_chapter()), 0)
	var out := []
	var used := []
	for t in POOL.size():
		var tier: Array = POOL[t]
		var options := tier.filter(func(q: Array) -> bool: return not q[0] in used)
		var q: Array = options[rng.randi() % options.size()]
		used.append(q[0])
		# Награда округляется до 5, чтобы числа были ровными.
		out.append({"kind": q[0], "goal": q[1], "reward": int(round(q[2] * mult / 5.0)) * 5, "progress": 0, "claimed": false, "ad": t == AD_TIER})
	return out


## Награда за это задание выдаётся только после ролика?
func is_ad(q: Dictionary) -> bool:
	return q.get("ad", false)


## Задание закрыто полностью: выполнено, а у задания за ролик ещё и забрана награда (ролик посмотрен).
func quest_complete(q: Dictionary) -> bool:
	return quest_done(q) and (q.claimed or not is_ad(q))


## Замена задания за ролик: раз в день, только для невыполненного задания. Задание за ролик не меняется.
func can_reroll(index: int) -> bool:
	var q: Dictionary = quests()[index]
	return not is_ad(q) and not _state().get("rerolled", false) and not quest_done(q) and not q.claimed


## Заменить задание другим из той же группы (лёгкое на лёгкое и т.д.). Награда та же.
func reroll(index: int) -> void:
	if not can_reroll(index):
		return
	var list := quests()
	var used := list.map(func(q: Dictionary) -> String: return q.kind)
	var tier: Array = POOL[clampi(index, 0, POOL.size() - 1)]
	var options := tier.filter(func(q: Array) -> bool: return not q[0] in used)
	if options.is_empty():
		return
	var pick: Array = options[randi() % options.size()]
	var old: Dictionary = list[index]
	list[index] = {"kind": pick[0], "goal": pick[1], "reward": old.reward, "progress": 0, "claimed": false}
	_state()["rerolled"] = true
	SaveData.save_daily()
	changed.emit()


func quest_text(q: Dictionary) -> String:
	if q.kind == "boss" and q.goal == 1:
		return Lang.t("Победить вожака")
	var t := Lang.t(TEXT[q.kind])
	return t % q.goal if "%d" in t else t


func quest_done(q: Dictionary) -> bool:
	return q.progress >= q.goal


## Итог ночи: {kills, beam_kills, shells, levels, won, hits, stars, task, bosses}. Возвращает тексты заданий, выполненных этой ночью.
func report(run: Dictionary) -> Array:
	var gain := {
		"play": 1,
		"wins": 1 if run.get("won", false) else 0,
		"kills": run.get("kills", 0),
		"beam_kills": run.get("beam_kills", 0),
		"shells": run.get("shells", 0),
		"levels": run.get("levels", 0),
		"clean": 1 if run.get("won", false) and run.get("hits", 99) <= Nights.MAX_HITS_FOR_STAR else 0,
		"stars": run.get("stars", 0),
		"tasks": 1 if run.get("task", false) else 0,
		"boss": run.get("bosses", 0),
	}
	var finished := []
	for q: Dictionary in quests():
		if quest_done(q):
			continue
		q.progress = mini(q.progress + int(gain.get(q.kind, 0)), q.goal)
		if quest_done(q):
			finished.append(quest_text(q))
	SaveData.save_daily()
	changed.emit()
	return finished


## Забрать награду за задание (у задания за ролик — зовётся после просмотра ролика). Возвращает, сколько ракушек выдано (0 — нечего забирать).
func claim_quest(index: int) -> int:
	var q: Dictionary = quests()[index]
	if q.claimed or not quest_done(q):
		return 0
	q.claimed = true
	Analytics.design("Daily:Quest:%s" % q.kind.capitalize().replace(" ", ""), q.reward)
	return _give(q.reward)


func bonus_amount() -> int:
	var mult := 1.0 + CHAPTER_GROWTH * maxi(Nights.CHAPTERS.find(Nights.progress_chapter()), 0)
	return int(round(BONUS * mult / 5.0)) * 5


func bonus_claimed() -> bool:
	quests()
	return _state().get("bonus", false)


## Все три задания выполнены, а награда за это ещё не забрана?
func bonus_ready() -> bool:
	return not bonus_claimed() and quests().all(func(q: Dictionary) -> bool: return quest_complete(q))


func claim_bonus() -> int:
	if not bonus_ready():
		return 0
	_state()["bonus"] = true
	Analytics.design("Daily:AllQuests", bonus_amount())
	return _give(bonus_amount())


# --- Серия входов --------------------------------------------------------

## Сколько дней подряд уже забрано в текущей серии (пропуск дня обнуляет).
func streak() -> int:
	var s := _state()
	if day() - int(s.get("streak_day", -10)) > 1:
		return 0
	return int(s.get("streak", 0))


## Награду за сегодня ещё не забирали?
func streak_ready() -> bool:
	return day() > int(_state().get("streak_day", -10))


## Сколько клеток календаря (0..7) закрашено как забранные.
func streak_filled() -> int:
	var n := streak()
	if n > 0 and n % STREAK.size() == 0 and not streak_ready():
		return STREAK.size()
	return n % STREAK.size()


## Сколько ракушек за день календаря (0..6).
func streak_reward(index: int) -> int:
	return STREAK[index % STREAK.size()]


func claim_streak() -> int:
	if not streak_ready():
		return 0
	var n := streak()
	var s := _state()
	s["streak"] = n + 1
	s["streak_day"] = day()
	Analytics.design("Daily:Login:Day%d" % (n % STREAK.size() + 1))
	return _give(streak_reward(n))


# --- Общее ---------------------------------------------------------------

## Сколько наград сейчас можно забрать (для метки на кнопке меню).
func pending() -> int:
	var n := 1 if streak_ready() else 0
	for q: Dictionary in quests():
		if quest_done(q) and not q.claimed:
			n += 1
	if bonus_ready():
		n += 1
	return n


func _give(amount: int) -> int:
	SaveData.save_daily()
	SaveData.add_shells(amount)
	changed.emit()
	return amount


## Тестовый режим: «наступил следующий день» — новые задания, вход и сундук дня.
func debug_next_day() -> void:
	_state()["offset"] = int(_state().get("offset", 0)) + 1
	SaveData.save_daily()
	changed.emit()
