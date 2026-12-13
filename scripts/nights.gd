class_name Nights
extends RefCounted
## Кампания «Маяки побережья»: 10 глав по 6 ночей, ночь длится 3 минуты, последняя ночь главы — с боссом (на 2:30).
## Ночь = запись в LIST. Звёзды: ★ пережить, ★★ потерять не больше 2 сердец, ★★★ задание ночи.

const MAX_HITS_FOR_STAR := 2
const ENDLESS := 99  ## номер «Бесконечной ночи» в SaveData.current_night

## Бесконечная ночь: открывается после первой главы. Времени нет, каждые 2 минуты событие, каждые 5 — спрут.
const ENDLESS_NIGHT := {"title": "Бесконечная ночь", "time": 0, "endless": true,
	"enemies": [["crab", 0, 1.0], ["jellyfish", 30, 0.5], ["squid", 90, 0.3], ["shell", 150, 0.2],
		["puffer", 240, 0.2], ["eel", 330, 0.3], ["narwhal", 450, 0.2], ["angler", 600, 0.3],
		["seahorse", 720, 0.3], ["ghost", 840, 0.3], ["ember", 960, 0.2], ["weed", 1080, 0.2], ["wisp", 1200, 0.3]],
	"hp": 2.0, "speed": 1.15, "spawn": 1.3, "task": ["kills", 0]}
## Обучение при первом запуске: ночь на минуту, по ходу подсказки старого смотрителя.
const TUTORIAL := 98
const TUTORIAL_NIGHT := {"title": "Первая вахта", "time": 60, "tutorial": true,
	"enemies": [["crab", 0, 1.0], ["jellyfish", 20, 0.4]],
	"hp": 0.8, "speed": 0.9, "spawn": 1.0, "task": ["kills", 40]}
## Вылазка на остров «Причал» (сборка 1: Берег). Отдельный вход, 60 ночей не трогает.
## Ход вылазки (тьма, вожаки, привалы) ведёт scripts/sortie/sortie_run.gd.
const SORTIE := 97
const SORTIE_NIGHT := {"title": "Вылазка", "time": 0, "sortie": true,
	"enemies": [["crab", 0, 1.0], ["jellyfish", 25, 0.6]],
	"hp": 1.0, "speed": 1.0, "spawn": 1.0, "task": ["kills", 120]}
const EVENT_EVERY := 120.0
const EVENT_LENGTH := 45.0
const BOSS_EVERY := 300.0

const NIGHTS_PER_CHAPTER := 6
const ENDLESS_AFTER := 5  ## бесконечная ночь открывается после первой главы (ночь 6)

## Главы: название, время суток, музыка, босс главы и цвета моря/острова (theme).
const CHAPTERS := [
	{"title": "Старый причал", "music": ["battle", "chapter1", "chapter2"], "boss_music": "boss", "time_of_day": "Ночь", "boss": "crab_king",
		"theme": {"deep": Color(0.0, 0.02, 0.06), "shallow": Color(0.02, 0.09, 0.17), "foam": Color(0.3, 0.9, 1.0), "island": Color(0.09, 0.11, 0.17), "island_top": Color(0.12, 0.14, 0.21), "rock": Color(0.17, 0.2, 0.29), "rim": Color(0.3, 0.9, 1.0), "bg": Color(0.06, 0.08, 0.12), "fog": Color(0.22, 0.27, 0.36)}},
	{"title": "Туманная бухта", "music": ["chapter2", "chapter1", "battle"], "boss_music": "boss2", "time_of_day": "Рассвет", "boss": "octopus",
		"theme": {"deep": Color(0.06, 0.04, 0.11), "shallow": Color(0.24, 0.15, 0.27), "foam": Color(1.0, 0.72, 0.8), "island": Color(0.17, 0.12, 0.2), "island_top": Color(0.22, 0.16, 0.26), "rock": Color(0.3, 0.22, 0.33), "rim": Color(1.0, 0.66, 0.74), "bg": Color(0.13, 0.09, 0.16), "fog": Color(0.42, 0.32, 0.42)}},
	{"title": "Штормовое море", "music": ["chapter3", "battle", "chapter2"], "boss_music": "boss", "time_of_day": "Гроза", "boss": "serpent",
		"theme": {"deep": Color(0.01, 0.03, 0.04), "shallow": Color(0.05, 0.13, 0.14), "foam": Color(0.6, 1.0, 0.85), "island": Color(0.08, 0.11, 0.12), "island_top": Color(0.11, 0.15, 0.16), "rock": Color(0.18, 0.24, 0.25), "rim": Color(0.55, 1.0, 0.8), "bg": Color(0.04, 0.06, 0.07), "fog": Color(0.2, 0.27, 0.28)}},
	{"title": "Ледяной север", "music": ["chapter4", "chapter3", "chapter1"], "boss_music": "boss2", "time_of_day": "Полярный день", "boss": "whale",
		"theme": {"deep": Color(0.04, 0.14, 0.24), "shallow": Color(0.2, 0.42, 0.55), "foam": Color(0.92, 0.98, 1.0), "island": Color(0.55, 0.65, 0.75), "island_top": Color(0.72, 0.8, 0.88), "rock": Color(0.85, 0.92, 0.97), "rim": Color(0.8, 0.97, 1.0), "bg": Color(0.14, 0.24, 0.33), "fog": Color(0.75, 0.82, 0.88)}},
	{"title": "Бездна", "music": ["chapter5", "chapter4", "battle"], "boss_music": "boss", "time_of_day": "Глубокая ночь", "boss": "kraken",
		"theme": {"deep": Color(0.0, 0.0, 0.01), "shallow": Color(0.04, 0.01, 0.09), "foam": Color(0.75, 0.4, 1.0), "island": Color(0.06, 0.04, 0.1), "island_top": Color(0.09, 0.06, 0.14), "rock": Color(0.15, 0.1, 0.22), "rim": Color(0.72, 0.4, 1.0), "bg": Color(0.02, 0.01, 0.04), "fog": Color(0.12, 0.08, 0.18)}},
	{"title": "Коралловый риф", "music": ["chapter6", "chapter5", "chapter2"], "boss_music": "boss2", "time_of_day": "Закат", "boss": "jelly_queen",
		"theme": {"deep": Color(0.07, 0.02, 0.07), "shallow": Color(0.3, 0.12, 0.16), "foam": Color(1.0, 0.75, 0.45), "island": Color(0.2, 0.11, 0.13), "island_top": Color(0.27, 0.15, 0.16), "rock": Color(0.4, 0.22, 0.2), "rim": Color(1.0, 0.6, 0.3), "bg": Color(0.14, 0.07, 0.08), "fog": Color(0.45, 0.28, 0.26)}},
	{"title": "Кладбище кораблей", "music": ["chapter7", "chapter6", "chapter3"], "boss_music": "boss", "time_of_day": "Полночь", "boss": "ghost_ship",
		"theme": {"deep": Color(0.0, 0.03, 0.03), "shallow": Color(0.03, 0.14, 0.12), "foam": Color(0.5, 1.0, 0.8), "island": Color(0.07, 0.12, 0.12), "island_top": Color(0.1, 0.16, 0.16), "rock": Color(0.16, 0.25, 0.24), "rim": Color(0.4, 1.0, 0.75), "bg": Color(0.03, 0.07, 0.07), "fog": Color(0.18, 0.3, 0.28)}},
	{"title": "Огненные острова", "music": ["chapter8", "chapter7", "chapter4"], "boss_music": "boss2", "time_of_day": "Зарево", "boss": "lava_turtle",
		"theme": {"deep": Color(0.05, 0.01, 0.0), "shallow": Color(0.22, 0.06, 0.02), "foam": Color(1.0, 0.6, 0.2), "island": Color(0.13, 0.08, 0.07), "island_top": Color(0.18, 0.11, 0.09), "rock": Color(0.3, 0.16, 0.12), "rim": Color(1.0, 0.42, 0.15), "bg": Color(0.1, 0.04, 0.03), "fog": Color(0.35, 0.18, 0.12)}},
	{"title": "Саргассово море", "music": ["chapter9", "chapter8", "chapter5"], "boss_music": "boss", "time_of_day": "Сумерки", "boss": "hydra",
		"theme": {"deep": Color(0.02, 0.04, 0.01), "shallow": Color(0.1, 0.16, 0.05), "foam": Color(0.85, 1.0, 0.45), "island": Color(0.1, 0.13, 0.07), "island_top": Color(0.14, 0.18, 0.09), "rock": Color(0.22, 0.28, 0.14), "rim": Color(0.75, 0.95, 0.3), "bg": Color(0.05, 0.08, 0.03), "fog": Color(0.26, 0.32, 0.16)}},
	{"title": "Око бури", "music": ["chapter10", "chapter9", "chapter6"], "boss_music": "boss2", "time_of_day": "Перед рассветом", "boss": "leviathan",
		"theme": {"deep": Color(0.01, 0.02, 0.09), "shallow": Color(0.06, 0.12, 0.34), "foam": Color(1.0, 0.95, 0.6), "island": Color(0.1, 0.12, 0.24), "island_top": Color(0.14, 0.17, 0.32), "rock": Color(0.24, 0.28, 0.46), "rim": Color(1.0, 0.88, 0.4), "bg": Color(0.05, 0.06, 0.16), "fog": Color(0.26, 0.3, 0.5)}},
]

## Враги: тип, с какой секунды, вес (как часто). Множители: hp, speed, spawn (сколько врагов).
## modifier: "" | "fog" (туман, видно недалеко) | "storm" (луч крутится быстрее, волны)
##           | "swarm" (вдвое больше врагов, но слабее) | "dark" (луч вдвое уже)
## task: см. task_text() — у каждой главы по очереди: враги, враги одного вида, луч, ракушки, уровень, босс на время.
const LIST := [
	{"title": "Старый причал", "chapter": 0, "time": 180, "enemies": [["crab", 0, 1.0]],
		"hp": 0.92, "speed": 1.000, "spawn": 1.00, "task": ["kills", 130]},
	{"title": "Мелководье", "chapter": 0, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 35, 0.4]],
		"hp": 0.98, "speed": 1.003, "spawn": 1.01, "task": ["enemy", 25, "jellyfish"]},
	{"title": "Скалистый берег", "chapter": 0, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 20, 0.5]],
		"hp": 1.04, "speed": 1.006, "spawn": 1.03, "task": ["beam_kills", 30]},
	{"title": "Рыбацкие сети", "chapter": 0, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 20, 0.5], ["squid", 90, 0.2]],
		"hp": 1.11, "speed": 1.009, "spawn": 1.04, "task": ["shells", 5]},
	{"title": "Крабовый рой", "chapter": 0, "time": 180, "modifier": "swarm", "enemies": [["crab", 0, 1.0], ["jellyfish", 35, 0.3]],
		"hp": 1.18, "speed": 1.012, "spawn": 1.06, "task": ["level", 7]},
	{"title": "Хозяин причала", "chapter": 0, "time": 180, "boss_at": 150, "enemies": [["crab", 0, 1.0], ["jellyfish", 20, 0.5], ["squid", 55, 0.25]],
		"hp": 1.26, "speed": 1.015, "spawn": 1.07, "task": ["boss_fast", 45]},
	{"title": "Первый туман", "chapter": 1, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["puffer", 25, 0.3]],
		"hp": 1.13, "speed": 1.018, "spawn": 1.09, "task": ["kills", 135]},
	{"title": "Тихая бухта", "chapter": 1, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 35, 0.15], ["puffer", 25, 0.3]],
		"hp": 1.21, "speed": 1.021, "spawn": 1.10, "task": ["enemy", 10, "puffer"]},
	{"title": "Молочная мгла", "chapter": 1, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 1.0], ["squid", 0, 0.2], ["jellyfish", 35, 0.4], ["puffer", 25, 0.3]],
		"hp": 1.29, "speed": 1.024, "spawn": 1.12, "task": ["beam_kills", 40]},
	{"title": "Затонувшая лодка", "chapter": 1, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.17], ["puffer", 25, 0.3]],
		"hp": 1.38, "speed": 1.027, "spawn": 1.14, "task": ["shells", 5]},
	{"title": "Чернильный туман", "chapter": 1, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 1.0], ["squid", 0, 0.3], ["jellyfish", 35, 0.4], ["puffer", 25, 0.3]],
		"hp": 1.48, "speed": 1.030, "spawn": 1.15, "task": ["level", 8]},
	{"title": "Спрут из тумана", "chapter": 1, "time": 180, "boss_at": 150, "modifier": "fog", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.17], ["puffer", 25, 0.3]],
		"hp": 1.58, "speed": 1.033, "spawn": 1.17, "task": ["boss_fast", 45]},
	{"title": "Первые волны", "chapter": 2, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["shell", 35, 0.15], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 1.43, "speed": 1.036, "spawn": 1.18, "task": ["kills", 145]},
	{"title": "Штормовой мыс", "chapter": 2, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.15], ["shell", 55, 0.2], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 1.56, "speed": 1.039, "spawn": 1.20, "task": ["enemy", 20, "eel"]},
	{"title": "Девятый вал", "chapter": 2, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 1.0], ["shell", 0, 0.3], ["squid", 35, 0.15], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 1.70, "speed": 1.042, "spawn": 1.21, "task": ["beam_kills", 40]},
	{"title": "Бронированный риф", "chapter": 2, "time": 180, "enemies": [["crab", 0, 1.0], ["shell", 0, 0.45], ["jellyfish", 35, 0.4], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 1.84, "speed": 1.045, "spawn": 1.23, "task": ["shells", 5]},
	{"title": "Великая буря", "chapter": 2, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.15], ["shell", 35, 0.25], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 2.00, "speed": 1.048, "spawn": 1.24, "task": ["level", 9]},
	{"title": "Морской змей", "chapter": 2, "time": 180, "boss_at": 150, "modifier": "storm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.15], ["shell", 35, 0.2], ["eel", 10, 0.45], ["puffer", 70, 0.2]],
		"hp": 2.17, "speed": 1.051, "spawn": 1.25, "task": ["boss_fast", 50]},
	{"title": "Ледяная кромка", "chapter": 3, "time": 180, "enemies": [["crab", 0, 1.0], ["shell", 0, 0.3], ["jellyfish", 20, 0.4], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 1.97, "speed": 1.054, "spawn": 1.27, "task": ["kills", 160]},
	{"title": "Северное сияние", "chapter": 3, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.3], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 2.14, "speed": 1.057, "spawn": 1.28, "task": ["enemy", 10, "narwhal"]},
	{"title": "Торосы", "chapter": 3, "time": 180, "modifier": "swarm", "enemies": [["crab", 0, 1.0], ["shell", 20, 0.3], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 2.32, "speed": 1.060, "spawn": 1.30, "task": ["beam_kills", 50]},
	{"title": "Белая мгла", "chapter": 3, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 1.0], ["squid", 0, 0.4], ["shell", 35, 0.3], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 2.52, "speed": 1.063, "spawn": 1.31, "task": ["shells", 5]},
	{"title": "Полярный день", "chapter": 3, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.35], ["shell", 20, 0.3], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 2.72, "speed": 1.066, "spawn": 1.33, "task": ["level", 10]},
	{"title": "Ледяной кит", "chapter": 3, "time": 180, "boss_at": 150, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.35], ["shell", 35, 0.3], ["narwhal", 25, 0.25], ["eel", 70, 0.25]],
		"hp": 2.95, "speed": 1.069, "spawn": 1.34, "task": ["boss_fast", 50]},
	{"title": "Сумеречная зона", "chapter": 4, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 20, 0.35], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 2.66, "speed": 1.072, "spawn": 1.36, "task": ["kills", 175]},
	{"title": "Огни глубин", "chapter": 4, "time": 180, "enemies": [["crab", 0, 1.0], ["squid", 0, 0.45], ["shell", 20, 0.3], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 2.85, "speed": 1.075, "spawn": 1.38, "task": ["enemy", 25, "angler"]},
	{"title": "Чёрная вода", "chapter": 4, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["shell", 20, 0.35], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 3.05, "speed": 1.078, "spawn": 1.39, "task": ["beam_kills", 50]},
	{"title": "Холодный ключ", "chapter": 4, "time": 180, "modifier": "swarm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.4], ["squid", 20, 0.3], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 3.25, "speed": 1.081, "spawn": 1.41, "task": ["shells", 6]},
	{"title": "Край бездны", "chapter": 4, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 0, 0.4], ["shell", 20, 0.35], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 3.47, "speed": 1.084, "spawn": 1.42, "task": ["level", 10]},
	{"title": "Последний маяк", "chapter": 4, "time": 180, "boss_at": 150, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.5], ["squid", 0, 0.4], ["shell", 20, 0.35], ["angler", 0, 0.5], ["narwhal", 55, 0.2], ["puffer", 90, 0.2]],
		"hp": 3.70, "speed": 1.087, "spawn": 1.44, "task": ["boss_fast", 55]},
	{"title": "Розовая отмель", "chapter": 5, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3]],
		"hp": 3.29, "speed": 1.090, "spawn": 1.45, "task": ["kills", 190]},
	{"title": "Коралловый сад", "chapter": 5, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3], ["eel", 70, 0.25]],
		"hp": 3.51, "speed": 1.093, "spawn": 1.46, "task": ["enemy", 30, "seahorse"]},
	{"title": "Стая коньков", "chapter": 5, "time": 180, "modifier": "swarm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3], ["eel", 70, 0.25], ["squid", 55, 0.25]],
		"hp": 3.75, "speed": 1.096, "spawn": 1.48, "task": ["beam_kills", 55]},
	{"title": "Жемчужная лагуна", "chapter": 5, "time": 180, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3], ["eel", 70, 0.25], ["squid", 55, 0.25]],
		"hp": 4.00, "speed": 1.099, "spawn": 1.50, "task": ["shells", 7]},
	{"title": "Жгучий прилив", "chapter": 5, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3], ["eel", 70, 0.25], ["squid", 55, 0.25]],
		"hp": 4.25, "speed": 1.102, "spawn": 1.51, "task": ["level", 10]},
	{"title": "Королева медуз", "chapter": 5, "time": 180, "boss_at": 150, "enemies": [["crab", 0, 1.0], ["jellyfish", 0, 0.6], ["seahorse", 0, 0.55], ["puffer", 35, 0.3], ["eel", 70, 0.25], ["squid", 55, 0.25]],
		"hp": 4.52, "speed": 1.105, "spawn": 1.52, "task": ["boss_fast", 55]},
	{"title": "Сломанные мачты", "chapter": 6, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3]],
		"hp": 4.01, "speed": 1.108, "spawn": 1.54, "task": ["kills", 200]},
	{"title": "Ржавый якорь", "chapter": 6, "time": 180, "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3], ["shell", 35, 0.3]],
		"hp": 4.28, "speed": 1.111, "spawn": 1.55, "task": ["enemy", 30, "ghost"]},
	{"title": "Огни святого Эльма", "chapter": 6, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3], ["shell", 35, 0.3], ["seahorse", 70, 0.25]],
		"hp": 4.55, "speed": 1.114, "spawn": 1.57, "task": ["beam_kills", 60]},
	{"title": "Сундук мертвеца", "chapter": 6, "time": 180, "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3], ["shell", 35, 0.3], ["seahorse", 70, 0.25]],
		"hp": 4.84, "speed": 1.117, "spawn": 1.58, "task": ["shells", 8]},
	{"title": "Мёртвый штиль", "chapter": 6, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3], ["shell", 35, 0.3], ["seahorse", 70, 0.25]],
		"hp": 5.14, "speed": 1.120, "spawn": 1.60, "task": ["level", 11]},
	{"title": "Летучий голландец", "chapter": 6, "time": 180, "boss_at": 150, "modifier": "fog", "enemies": [["crab", 0, 0.8], ["ghost", 0, 0.6], ["angler", 20, 0.4], ["squid", 20, 0.3], ["shell", 35, 0.3], ["seahorse", 70, 0.25]],
		"hp": 5.45, "speed": 1.123, "spawn": 1.61, "task": ["boss_fast", 60]},
	{"title": "Чёрный песок", "chapter": 7, "time": 180, "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25]],
		"hp": 4.79, "speed": 1.126, "spawn": 1.63, "task": ["kills", 210]},
	{"title": "Кипящая бухта", "chapter": 7, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25], ["puffer", 20, 0.3]],
		"hp": 5.04, "speed": 1.129, "spawn": 1.65, "task": ["enemy", 30, "ember"]},
	{"title": "Пепельный дождь", "chapter": 7, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25], ["puffer", 20, 0.3], ["ghost", 90, 0.2]],
		"hp": 5.31, "speed": 1.132, "spawn": 1.66, "task": ["beam_kills", 60]},
	{"title": "Лавовый поток", "chapter": 7, "time": 180, "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25], ["puffer", 20, 0.3], ["ghost", 90, 0.2]],
		"hp": 5.58, "speed": 1.135, "spawn": 1.67, "task": ["shells", 8]},
	{"title": "Дым над водой", "chapter": 7, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25], ["puffer", 20, 0.3], ["ghost", 90, 0.2]],
		"hp": 5.85, "speed": 1.138, "spawn": 1.69, "task": ["level", 12]},
	{"title": "Огненная черепаха", "chapter": 7, "time": 180, "boss_at": 150, "enemies": [["crab", 0, 0.8], ["ember", 0, 0.45], ["shell", 0, 0.3], ["narwhal", 35, 0.25], ["puffer", 20, 0.3], ["ghost", 90, 0.2]],
		"hp": 6.14, "speed": 1.141, "spawn": 1.71, "task": ["boss_fast", 60]},
	{"title": "Зелёный ковёр", "chapter": 8, "time": 180, "modifier": "fog", "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4]],
		"hp": 5.37, "speed": 1.144, "spawn": 1.72, "task": ["kills", 320]},
	{"title": "Цепкие заросли", "chapter": 8, "time": 180, "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4], ["angler", 55, 0.3]],
		"hp": 5.65, "speed": 1.147, "spawn": 1.73, "task": ["enemy", 25, "weed"]},
	{"title": "Гнилая вода", "chapter": 8, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4], ["angler", 55, 0.3], ["ember", 90, 0.2]],
		"hp": 5.93, "speed": 1.150, "spawn": 1.75, "task": ["beam_kills", 100]},
	{"title": "Тихая трясина", "chapter": 8, "time": 180, "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4], ["angler", 55, 0.3], ["ember", 90, 0.2]],
		"hp": 6.22, "speed": 1.153, "spawn": 1.77, "task": ["shells", 9]},
	{"title": "Пиявочный рой", "chapter": 8, "time": 180, "modifier": "swarm", "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4], ["angler", 55, 0.3], ["ember", 90, 0.2]],
		"hp": 6.51, "speed": 1.156, "spawn": 1.78, "task": ["level", 12]},
	{"title": "Гидра", "chapter": 8, "time": 180, "boss_at": 150, "modifier": "fog", "enemies": [["crab", 0, 0.7], ["weed", 0, 0.45], ["eel", 0, 0.4], ["jellyfish", 20, 0.4], ["angler", 55, 0.3], ["ember", 90, 0.2]],
		"hp": 6.80, "speed": 1.159, "spawn": 1.79, "task": ["boss_fast", 70]},
	{"title": "Стена дождя", "chapter": 9, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25]],
		"hp": 5.94, "speed": 1.162, "spawn": 1.81, "task": ["kills", 250]},
	{"title": "Вихрь", "chapter": 9, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25], ["narwhal", 35, 0.25]],
		"hp": 6.23, "speed": 1.165, "spawn": 1.82, "task": ["enemy", 50, "wisp"]},
	{"title": "Громовой раскат", "chapter": 9, "time": 180, "modifier": "dark", "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25], ["narwhal", 35, 0.25], ["weed", 70, 0.25], ["seahorse", 0, 0.3]],
		"hp": 6.52, "speed": 1.168, "spawn": 1.84, "task": ["beam_kills", 70]},
	{"title": "Затишье", "chapter": 9, "time": 180, "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25], ["narwhal", 35, 0.25], ["weed", 70, 0.25], ["seahorse", 0, 0.3]],
		"hp": 6.82, "speed": 1.171, "spawn": 1.85, "task": ["shells", 10]},
	{"title": "Последняя волна", "chapter": 9, "time": 180, "modifier": "storm", "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25], ["narwhal", 35, 0.25], ["weed", 70, 0.25], ["seahorse", 0, 0.3]],
		"hp": 7.13, "speed": 1.174, "spawn": 1.87, "task": ["level", 12]},
	{"title": "Левиафан", "chapter": 9, "time": 180, "boss_at": 150, "modifier": "storm", "enemies": [["crab", 0, 0.6], ["wisp", 0, 0.55], ["ghost", 20, 0.3], ["ember", 35, 0.25], ["narwhal", 35, 0.25], ["weed", 70, 0.25], ["seahorse", 0, 0.3]],
		"hp": 7.43, "speed": 1.177, "spawn": 1.89, "task": ["boss_fast", 80]},
]

const MODIFIER_TEXT := {
	"fog": "Туман: видно недалеко",
	"storm": "Шторм: луч крутится вдвое быстрее",
	"swarm": "Рой: врагов гораздо больше, но они слабее",
	"dark": "Тёмные воды: луч вдвое уже",
}


static func chapter_of(i: int) -> Dictionary:
	if i == ENDLESS:
		return CHAPTERS[CHAPTERS.size() - 1]
	if i == TUTORIAL or i == SORTIE:
		return CHAPTERS[0]
	return CHAPTERS[clampi(i / NIGHTS_PER_CHAPTER, 0, CHAPTERS.size() - 1)]


## Все боевые треки — для бесконечной ночи, где музыка меняется с каждым событием.
const BATTLE_TRACKS := ["battle", "chapter1", "chapter2", "chapter3", "chapter4", "chapter5",
	"chapter6", "chapter7", "chapter8", "chapter9", "chapter10"]


## Музыка ночи: у главы три трека (свой и два из прошлых глав), ночи по очереди их меняют.
static func music_of(i: int) -> String:
	if i == ENDLESS:
		return BATTLE_TRACKS[randi() % BATTLE_TRACKS.size()]
	var tracks: Array = chapter_of(i).music
	if i == TUTORIAL:
		return tracks[0]
	return tracks[(i % NIGHTS_PER_CHAPTER) % tracks.size()]


## Глава, до которой дошёл игрок: по первой открытой и ещё не пройденной ночи.
static func progress_chapter() -> int:
	return progress_night() / NIGHTS_PER_CHAPTER


## Ночь, на которой игрок остановился: первая открытая и ещё не пройденная.
static func progress_night() -> int:
	var last := 0
	for i in LIST.size():
		if not (i == 0 or SaveData.stars_of(i - 1) > 0):
			break
		last = i
		if SaveData.stars_of(i) == 0:
			break
	return last


static func theme_of(i: int) -> Dictionary:
	return chapter_of(i).theme


static func count() -> int:
	return LIST.size()


static func get_night(i: int) -> Dictionary:
	if i == ENDLESS:
		return ENDLESS_NIGHT
	if i == TUTORIAL:
		return TUTORIAL_NIGHT
	if i == SORTIE:
		return SORTIE_NIGHT
	return LIST[clampi(i, 0, LIST.size() - 1)]


## Бесконечная ночь открывается после первой главы.
static func endless_unlocked() -> bool:
	return SaveData.stars_of(ENDLESS_AFTER) > 0


## Кого просят победить в задании «Победить 20 медуз» (родительный падеж, множественное число).
## Цели таких заданий кратны 5, чтобы число всегда сочеталось с этой формой.
const ENEMY_NAMES := {
	"crab": "крабов", "jellyfish": "медуз", "squid": "кальмаров", "shell": "раковин", "puffer": "рыб-ежей",
	"eel": "угрей", "narwhal": "нарвалов", "angler": "удильщиков", "seahorse": "морских коньков",
	"ghost": "призраков", "ember": "лавовых крабов", "weed": "саргассовых комьев", "wisp": "штормовых огоньков",
}


## Текст задания ночи. Виды: kills — победить N врагов, beam_kills — N врагов в свете маяка,
## shells — собрать N ракушек, level — достичь уровня N, enemy — победить N врагов одного вида
## ([вид, N, тип]), boss_fast — победить босса быстрее N секунд после его прихода.
static func task_text(task: Array) -> String:
	match task[0]:
		"kills": return Lang.t("Победить %d врагов") % task[1]
		"beam_kills": return Lang.t("Победить %d врагов в свете маяка") % task[1]
		"shells": return Lang.t("Собрать %d ракушек") % task[1]
		"level": return Lang.t("Достичь %d уровня") % task[1]
		"enemy": return Lang.t("Победить %d %s") % [task[1], Lang.t(ENEMY_NAMES.get(task[2], "врагов"))]
		"boss_fast": return Lang.t("Победить босса за %d с") % task[1]
	return ""


## Подсказка к заданию на заставке ночи: как его выполнить.
static func task_hint(task: Array) -> String:
	match task[0]:
		"beam_kills": return Lang.t("Заманивайте врагов в светлый конус луча — там они медленнее и получают двойной урон")
		"boss_fast": return Lang.t("Отсчёт пойдёт, когда босс появится")
		"level": return Lang.t("Собирайте синие кристаллы опыта")
	return ""


## Сколько нужно для выполнения задания (у боссового — просто «да»).
static func task_goal(task: Array) -> int:
	return 1 if task[0] == "boss_fast" else int(task[1])


## Награда ракушками за каждую новую звезду: чем дальше ночь, тем щедрее (3 в начале, 17 в конце).
static func star_reward(i: int) -> int:
	return 3 + i / 4


## Ночь открыта, если предыдущая пройдена хотя бы на одну звезду.
static func is_unlocked(i: int) -> bool:
	if SaveData.test_mode:
		return true
	if i == ENDLESS:
		return endless_unlocked()
	return i == 0 or SaveData.stars_of(i - 1) > 0
