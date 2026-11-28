class_name Story
extends RefCounted
## Сюжет «Последнего маяка»: кат-сцены начала игры, каждой главы и финала.
## Кат-сцена = список кадров. Показывает их scripts/cutscene.gd. Кадры листаются касанием.
##
## История: вдоль побережья горели десять маяков, и твари бездны спали. Левиафан поднялся из
## вечной бури и проглотил огонь — маяки погасли, из тумана полезли твари. Уцелел только огонь
## на Старом причале. Старый смотритель передаёт вахту юнге (игроку). В каждой главе юнга
## отбивает у босса искру украденного огня и зажигает маяк этих мест. В финале Левиафан
## повержен, буря стихла, все десять маяков горят.
##
## Поля кадра (все необязательные, кроме text):
##   bg       — фон: "ch0".."ch9" (главы), "storm" (пролог), "dawn" (финал); art/story/bg_<bg>.jpg
##   camera   — движение камеры: "push" (наезд), "pull" (отъезд), "down" (панорама с неба вниз),
##              "drift" (медленно вбок); по умолчанию лёгкий наезд
##   tower    — маяк в центре: "lit", "dark" или "lightup" (зажигается посреди кадра)
##   row      — ряд из 10 маячков на горизонте: [сколько горит в начале, сколько в конце]
##   boss     — босс из Boss.KINDS: сначала чёрный силуэт, потом вспышка и он во всей красе
##   reveal   — false: босс сразу виден (без силуэта); sink — босс тонет (финал)
##   actors   — [[спрайт, x, y, размер, (прозрачность)]] — твари (x, y — доли экрана, размер — в пикселях
##              игры); прозрачность < 1 — тварь спит в глубине
##   eyes     — сколько пар красных глаз мерцает в темноте
##   fx       — погода поверх кадра: "rain", "snow", "embers", "ash", "motes", "spores", "fog", "sparks",
##              "burst" (взрыв золотых искр — огонь вырвался на волю)
##   flash    — молния: вспышка и гром в начале кадра
##   shake    — удар: тряска и вибрация
##   music    — сменить музыку с этого кадра (трек из Sound.MUSIC)
##   chapter  — номер главы для заставки «Глава N» (с 1); title / subtitle — крупные надписи
##   logo     — название игры
##   speaker  — "keeper" (старый смотритель, его портрет у текста) или "" (рассказчик)

const PROLOGUE := "prologue"
const EPILOGUE := "epilogue"
const CHAPTER_COUNT := 10

const SCENES := {
	"prologue": [
		{"bg": "storm", "camera": "down", "row": [10, 10], "music": "map",
			"text": "Сто лет назад вдоль побережья горели десять маяков."},
		{"bg": "ch4", "camera": "push", "fx": "motes",
			"actors": [["squid", 0.25, 0.72, 140, 0.4], ["crab", 0.7, 0.76, 110, 0.4], ["jellyfish", 0.5, 0.68, 120, 0.35], ["eel", 0.84, 0.66, 110, 0.35]],
			"text": "Пока светил их огонь, твари бездны спали на самом дне."},
		{"bg": "ch2", "camera": "drift", "fx": "rain", "flash": true, "shake": true, "music": "boss2",
			"text": "Но однажды пришла буря. Буря, у которой не было конца."},
		{"bg": "storm", "camera": "push", "boss": "leviathan", "fx": "rain", "shake": true,
			"text": "Из самого её сердца поднялся Левиафан."},
		{"bg": "storm", "camera": "pull", "row": [10, 1], "fx": "rain", "flash": true,
			"text": "Он проглотил огонь. Маяки гасли один за другим..."},
		{"bg": "storm", "camera": "push", "eyes": 30, "fx": "fog",
			"actors": [["crab", 0.18, 0.56, 120], ["jellyfish", 0.8, 0.5, 120], ["squid", 0.52, 0.62, 130], ["puffer", 0.32, 0.47, 90], ["eel", 0.7, 0.6, 110]],
			"text": "...и из тумана полезли они. Тысячи голодных тварей."},
		{"bg": "ch0", "camera": "push", "tower": "lightup", "music": "menu",
			"text": "Уцелел лишь один огонь. Последний маяк на Старом причале."},
		{"bg": "ch0", "camera": "drift", "tower": "lit", "speaker": "keeper",
			"text": "Сорок лет я берёг этот огонь, юнга. Но я стар, а твари с каждой ночью злее."},
		{"bg": "ch0", "camera": "pull", "tower": "lit", "speaker": "keeper",
			"text": "Теперь вахта твоя. Продержись до рассвета. И верни свет всему побережью."},
		{"bg": "ch0", "camera": "push", "tower": "lit", "logo": true, "fx": "sparks",
			"text": "Сможешь продержаться?"},
	],
	"epilogue": [
		{"bg": "ch9", "camera": "push", "boss": "leviathan", "reveal": false, "sink": true, "fx": "rain", "flash": true, "shake": true,
			"text": "Левиафан взревел в последний раз и рухнул в пучину."},
		{"bg": "ch9", "camera": "pull", "fx": "burst", "music": "menu",
			"text": "Из его пасти вырвался украденный огонь и искрами разлетелся над морем."},
		{"bg": "dawn", "camera": "down", "row": [0, 10],
			"text": "Один за другим вспыхнули маяки побережья. Все десять."},
		{"bg": "dawn", "camera": "drift", "tower": "lit",
			"text": "Буря стихла. Впервые за сто лет над морем встало солнце."},
		{"bg": "dawn", "camera": "push", "tower": "lit", "speaker": "keeper",
			"text": "Я ждал этого рассвета сорок лет. Теперь ты — хранитель маяков. А я наконец отдохну."},
		{"bg": "dawn", "camera": "pull", "tower": "lit", "title": "Победа!", "subtitle": "Огонь возвращён", "fx": "sparks",
			"text": "Спасибо за игру! А море не спит вечно: Бесконечная ночь ждёт смельчаков."},
	],
	"ch0": [
		{"bg": "ch0", "chapter": 1, "title": "Старый причал", "camera": "down", "tower": "lit",
			"text": "Первая настоящая вахта."},
		{"bg": "ch0", "camera": "drift", "actors": [["crab", 0.2, 0.6, 110], ["crab", 0.75, 0.62, 100], ["crab", 0.5, 0.66, 90]],
			"text": "Сваи причала облепили крабы. С каждой ночью их всё больше."},
		{"bg": "ch0", "camera": "push", "boss": "crab_king", "music": "boss",
			"text": "Их ведёт Краб-король. В его клешне — осколок украденного огня."},
		{"bg": "ch0", "camera": "pull", "tower": "lit", "speaker": "keeper",
			"text": "Отбей осколок, юнга, и наш маяк засияет в полную силу."},
	],
	"ch1": [
		{"bg": "ch1", "chapter": 2, "title": "Туманная бухта", "camera": "down", "row": [0, 1],
			"text": "Маяк Старого причала горит в полную силу!"},
		{"bg": "ch1", "camera": "drift", "tower": "dark", "fx": "fog",
			"text": "С рассветом вы плывёте в Туманную бухту. Её маяк погас много лет назад."},
		{"bg": "ch1", "camera": "push", "boss": "octopus", "fx": "fog", "music": "boss2",
			"text": "Из молочной мглы тянутся щупальца. Спрут из тумана не любит гостей."},
		{"bg": "ch1", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "fog",
			"text": "В тумане верь лучу, а не глазам. Свет режет мглу, как нож."},
	],
	"ch2": [
		{"bg": "ch2", "chapter": 3, "title": "Штормовое море", "camera": "down", "row": [1, 2], "fx": "rain", "flash": true,
			"text": "Огонь вернулся в бухту. Два маяка горят."},
		{"bg": "ch2", "camera": "drift", "fx": "rain", "flash": true, "shake": true,
			"text": "Дальше путь лежит через Штормовое море, где волны выше мачт."},
		{"bg": "ch2", "camera": "push", "boss": "serpent", "fx": "rain", "flash": true, "music": "boss",
			"text": "В волнах кружит Морской змей. Он приходит вместе с бурей."},
		{"bg": "ch2", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "rain",
			"text": "Шторм крутит луч, как флюгер. Держись крепче, юнга!"},
	],
	"ch3": [
		{"bg": "ch3", "chapter": 4, "title": "Ледяной север", "camera": "down", "row": [2, 3], "fx": "snow",
			"text": "Буря позади. Три маяка горят."},
		{"bg": "ch3", "camera": "drift", "tower": "dark", "fx": "snow",
			"text": "Теперь на север, где море замерзает, а солнце не садится."},
		{"bg": "ch3", "camera": "push", "boss": "whale", "fx": "snow", "music": "boss2",
			"text": "Подо льдом поёт Ледяной кит. От его песни гаснет любой огонь."},
		{"bg": "ch3", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "snow",
			"text": "Береги тепло, юнга. Холод страшнее зубов."},
	],
	"ch4": [
		{"bg": "ch4", "chapter": 5, "title": "Бездна", "camera": "down", "row": [3, 4], "fx": "motes",
			"text": "Четыре маяка горят. А впереди — тьма."},
		{"bg": "ch4", "camera": "drift", "eyes": 14, "fx": "motes",
			"text": "Там, где кончается свет, начинается Бездна. Кракен утащил её маяк на самое дно."},
		{"bg": "ch4", "camera": "push", "boss": "kraken", "fx": "motes", "music": "boss",
			"text": "Хозяин бездны смотрит на вас единственным глазом."},
		{"bg": "ch4", "camera": "pull", "speaker": "keeper", "fx": "motes",
			"text": "Здесь луч узок, а тьма густа. Не отходи от света."},
	],
	"ch5": [
		{"bg": "ch5", "chapter": 6, "title": "Коралловый риф", "camera": "down", "row": [4, 5], "fx": "sparks",
			"text": "Половина побережья снова в огнях!"},
		{"bg": "ch5", "camera": "drift", "tower": "dark", "actors": [["jellyfish", 0.2, 0.55, 90], ["jellyfish", 0.82, 0.5, 80], ["seahorse", 0.66, 0.62, 90]],
			"text": "Из темноты вы выходите к тёплым водам. Риф красив, но жжётся."},
		{"bg": "ch5", "camera": "push", "boss": "jelly_queen", "music": "boss2",
			"text": "Здесь правит Королева медуз. Риф светится от её свиты."},
		{"bg": "ch5", "camera": "pull", "tower": "dark", "speaker": "keeper",
			"text": "Чем ярче медуза, тем злее яд. Не любуйся — стреляй."},
	],
	"ch6": [
		{"bg": "ch6", "chapter": 7, "title": "Кладбище кораблей", "camera": "down", "row": [5, 6], "fx": "fog",
			"text": "Шесть маяков горят. Полночь."},
		{"bg": "ch6", "camera": "drift", "fx": "fog", "actors": [["ghost", 0.22, 0.52, 100], ["ghost", 0.78, 0.48, 90]],
			"text": "Из тумана встают мачты. Здесь лежат корабли, что плыли на свет погасших маяков."},
		{"bg": "ch6", "camera": "push", "boss": "ghost_ship", "fx": "fog", "music": "boss",
			"text": "Их ведёт Летучий голландец. Корабль, который не тонет."},
		{"bg": "ch6", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "fog",
			"text": "Верни им огонь, и мёртвые моряки наконец найдут дорогу домой."},
	],
	"ch7": [
		{"bg": "ch7", "chapter": 8, "title": "Огненные острова", "camera": "down", "row": [6, 7], "fx": "embers",
			"text": "Семь маяков горят."},
		{"bg": "ch7", "camera": "drift", "fx": "ash", "shake": true,
			"text": "Впереди Огненные острова. Море здесь кипит, а с неба сыплется пепел."},
		{"bg": "ch7", "camera": "push", "boss": "lava_turtle", "fx": "embers", "music": "boss2",
			"text": "На вулкане дремлет Огненная черепаха. Искра горит прямо в её панцире."},
		{"bg": "ch7", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "embers",
			"text": "Огонь огнём не испугать. Бей быстро и не стой на месте."},
	],
	"ch8": [
		{"bg": "ch8", "chapter": 9, "title": "Саргассово море", "camera": "down", "row": [7, 8], "fx": "spores",
			"text": "Восемь маяков горят."},
		{"bg": "ch8", "camera": "drift", "tower": "dark", "fx": "spores",
			"text": "Водоросли Саргассова моря держат корабли в плену годами."},
		{"bg": "ch8", "camera": "push", "boss": "hydra", "fx": "spores", "music": "boss",
			"text": "В зарослях шипит Гидра. Три головы и ни капли жалости."},
		{"bg": "ch8", "camera": "pull", "tower": "dark", "speaker": "keeper", "fx": "spores",
			"text": "Не дай им окружить тебя. Двигайся, юнга, всё время двигайся."},
	],
	"ch9": [
		{"bg": "ch9", "chapter": 10, "title": "Око бури", "camera": "down", "row": [8, 9], "fx": "rain", "flash": true,
			"text": "Девять маяков горят. Остался последний."},
		{"bg": "ch9", "camera": "drift", "fx": "rain", "flash": true, "shake": true,
			"text": "Путь лежит в самое сердце вечной бури. Туда, откуда всё началось."},
		{"bg": "ch9", "camera": "push", "boss": "leviathan", "fx": "rain", "flash": true, "music": "boss2",
			"text": "Там ждёт Левиафан. Тот, кто проглотил огонь."},
		{"bg": "ch9", "camera": "pull", "speaker": "keeper", "fx": "rain",
			"text": "Я горжусь тобой, юнга. Иди и верни свет. Я буду держать огонь здесь."},
	],
}

## Чьи слова: имя и портрет.
const SPEAKERS := {
	"keeper": {"name": "Старый смотритель", "face": "res://art/sprites/keeper_old.svg"},
}


static func chapter_id(chapter: int) -> String:
	return "ch%d" % chapter


static func shots(id: String) -> Array:
	return SCENES.get(id, [])


## Надо ли перед этой ночью показать кат-сцену главы: первая ночь главы, сцену ещё не видели.
static func chapter_pending(night: int) -> bool:
	if night < 0 or night >= Nights.count() or night % Nights.NIGHTS_PER_CHAPTER != 0:
		return false
	return not Settings.story_seen(chapter_id(night / Nights.NIGHTS_PER_CHAPTER))


## Финал: пройдена последняя ночь кампании и финал ещё не показывали.
static func epilogue_pending(night: int, tutorial: bool, endless: bool) -> bool:
	return not tutorial and not endless and night == Nights.count() - 1 and not Settings.outro_seen
