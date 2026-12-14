class_name MobArt
## Листы кадров мобов и боссов (вид сверху, смотрят вправо). Печёт их tools/mob_art/make.js
## в art/mobs/<id>.png; размеры ниже читает и сам make.js, так что править только здесь.
##
## Моб: COLS столбцов, кадры 0..WALK-1 — цикл ходьбы (FPS кадров в секунду),
## дальше ATK кадров атаки: замах до 35 % хода атаки, удар, возврат.
## Босс: BOSS_COLS столбцов, BOSS_WALK кадров ходьбы, BOSS_BAR кадров залпа, BOSS_SLAM кадров удара.

const PX := 2.0  ## пикселей листа на игровую единицу у мобов
const COLS := 6
const WALK := 24
const ATK := 10
const FPS := 20.0

## Размер клетки листа в игровых единицах. Клетка с запасом: рисунок атаки (клешни, рывок) не должен
## выходить за неё, иначе он обрежется, а хвост попадёт в соседний кадр.
const MOBS := {
	"crab": 104, "squid": 70, "jellyfish": 80, "ember": 104, "leech": 54, "eel": 80, "seahorse": 76,
	"angler": 90, "ghost": 78, "puffer": 62, "narwhal": 130, "shell": 90, "weed": 82, "wisp": 74, "ink": 34,
}

const BOSS_PX := 1.5
const BOSS_COLS := 7
const BOSS_U := 240
const BOSS_WALK := 16
const BOSS_BAR := 10
const BOSS_SLAM := 12
const BOSSES := ["crab_king", "octopus", "serpent", "whale", "kraken", "jelly_queen", "ghost_ship", "lava_turtle", "hydra", "leviathan"]

static var _cache := {}


## Лист кадров по id (имя сцены моба или "boss_" + вид босса). Пусто — листа нет.
static func get_art(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var art := {}
	var path := "res://art/mobs/%s.png" % id
	if ResourceLoader.exists(path):
		var boss := id.begins_with("boss_")
		var u: float = BOSS_U if boss else MOBS.get(id, 0)
		if u > 0.0:
			art = {"tex": load(path), "u": u, "cell": u * (BOSS_PX if boss else PX), "cols": BOSS_COLS if boss else COLS}
	_cache[id] = art
	return art


## Нарисовать кадр frame листа art на холсте on с центром в (0,0).
static func draw_frame(on: CanvasItem, art: Dictionary, frame: int, mod := Color.WHITE) -> void:
	var cell: float = art.cell
	var cols: int = art.cols
	var u: float = art.u
	# Кадр берём на точку внутрь: иначе при сглаживании по краю подмешивается соседний кадр листа
	# и на телефоне вокруг моба проступает рамка.
	var src := Rect2((frame % cols) * cell, (frame / cols) * cell, cell, cell).grow(-1.0)
	var k := u / cell
	on.draw_texture_rect_region(art.tex, Rect2(-u / 2.0, -u / 2.0, u, u).grow(-k), src, mod)


static func walk_frame(clock: float) -> int:
	return int(clock * FPS) % WALK


## Кадр атаки по её ходу 0..1.
static func attack_frame(progress: float) -> int:
	return WALK + clampi(int(progress * ATK), 0, ATK - 1)
