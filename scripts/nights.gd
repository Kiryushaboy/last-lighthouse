class_name Nights
extends RefCounted
## Что можно играть: вылазку на остров «Причал» и учебную «Первую вахту».
## Старой кампании (60 ночей, 10 глав, звёзды, бесконечная ночь) с 0.50 в игре нет.

## «Победить, потеряв не больше 2 сердец» в заданиях дня.
const MAX_HITS_FOR_STAR := 2
## Обучение при первом запуске: ночь на минуту, по ходу подсказки старого смотрителя.
const TUTORIAL := 98
const TUTORIAL_NIGHT := {"title": "Первая вахта", "time": 60, "tutorial": true,
	"enemies": [["crab", 0, 1.0], ["jellyfish", 20, 0.4]],
	"hp": 0.8, "speed": 0.9, "spawn": 1.0}
## Вылазка на остров «Причал» (пока одна часть: Берег).
## Ход вылазки (тьма, вожаки, привалы) ведёт scripts/sortie/sortie_run.gd.
const SORTIE := 97
const SORTIE_NIGHT := {"title": "Вылазка", "time": 0, "sortie": true,
	"enemies": [["crab", 0, 1.0], ["jellyfish", 25, 0.6]],
	"hp": 1.5, "speed": 1.0, "spawn": 1.0, "task": ["kills", 200]}

## Цвета моря и острова «Причал».
const THEME := {"deep": Color(0.0, 0.02, 0.06), "shallow": Color(0.02, 0.09, 0.17), "foam": Color(0.3, 0.9, 1.0), "island": Color(0.09, 0.11, 0.17), "island_top": Color(0.12, 0.14, 0.21), "rock": Color(0.17, 0.2, 0.29), "rim": Color(0.3, 0.9, 1.0), "bg": Color(0.06, 0.08, 0.12), "fog": Color(0.22, 0.27, 0.36)}
const BOSS_MUSIC := "boss"
const BOSS := "crab_king"


static func get_night(i: int) -> Dictionary:
	return TUTORIAL_NIGHT if i == TUTORIAL else SORTIE_NIGHT


## Музыка боя: у вылазки своя, у обучения — прежняя.
static func music_of(i: int) -> String:
	return "battle" if i == TUTORIAL else "chapter1"
