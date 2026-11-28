class_name Outro
extends Node
## Финал кампании: кат-сцена «Огонь возвращён» поверх забега после победы над Левиафаном
## в последней ночи, один раз. По окончании — сигнал finished, дальше экран победы.

signal finished


static func should_play(night_index: int, tutorial: bool, endless: bool) -> bool:
	return Story.epilogue_pending(night_index, tutorial, endless)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # забег на паузе, а сцена идёт
	var cs := Cutscene.create([Story.EPILOGUE], "menu")
	cs.overlay = true
	cs.finished.connect(func():
		finished.emit()
		queue_free())
	add_child(cs)
