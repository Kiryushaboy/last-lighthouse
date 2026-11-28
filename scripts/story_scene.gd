class_name StoryScene
extends Control
## Экран для кат-сцены между экранами игры: пролог при самом первом запуске (после него меню)
## и кат-сцена главы перед её первой ночью (после неё бой). Что показать и куда идти потом —
## задаёт StoryScene.go().

const SCENE := "res://scenes/story.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"

static var ids: Array = [Story.PROLOGUE]
static var next_scene := MENU_SCENE
static var music := "menu"


## Показать сцены ids, затем открыть next. track — музыка на время сцены.
static func go(tree: SceneTree, scene_ids: Array, next: String, track: String) -> void:
	ids = scene_ids
	next_scene = next
	music = track
	tree.paused = false
	tree.change_scene_to_file(SCENE)


## Перед ночью night показать кат-сцену главы, если её ещё не видели; иначе сразу в бой.
static func enter_night(tree: SceneTree, night: int, game_scene: String) -> void:
	if Story.chapter_pending(night):
		var chapter := night / Nights.NIGHTS_PER_CHAPTER
		go(tree, [Story.chapter_id(chapter)], game_scene, Cutscene.chapter_music(chapter))
	else:
		tree.paused = false
		tree.change_scene_to_file(game_scene)


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var cs := Cutscene.create(ids, music)
	cs.finished.connect(_go)
	add_child(cs)
	# Следующий экран грузим в фоне, пока идёт сцена.
	ResourceLoader.load_threaded_request(next_scene)
	# По умолчанию — снова пролог и меню (если сцену откроют напрямую).
	ids = [Story.PROLOGUE]
	music = "menu"


func _go() -> void:
	var next := next_scene
	next_scene = MENU_SCENE
	var packed := ResourceLoader.load_threaded_get(next) as PackedScene
	if packed:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(next)
