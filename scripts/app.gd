extends Node
## Кнопка «Назад» на Android и полный выход из игры. Автозагрузка «App».
##
## Сам телефон по «Назад» игру больше не закрывает (quit_on_go_back выключен): «Назад» приходит в игру
## как действие ui_cancel, и каждый экран решает сам — закрыть окно, поставить паузу или спросить о выходе.
## quit_game() закрывает игру целиком: она не остаётся висеть в списке недавних приложений.

const _ECHO_MS := 300  ## «Назад» может прийти и клавишей, и уведомлением: второе за это время пропускаем

var _last_cancel := -10000
var _injecting := false
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if Time.get_ticks_msec() - _last_cancel < _ECHO_MS:
			return
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		_injecting = true
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		_injecting = false
		_last_cancel = Time.get_ticks_msec()


func _input(event: InputEvent) -> void:
	if _injecting or not event.is_action_pressed("ui_cancel"):
		return
	if Time.get_ticks_msec() - _last_cancel < _ECHO_MS:
		get_viewport().set_input_as_handled()
		return
	_last_cancel = Time.get_ticks_msec()


## Закрыть игру полностью. На Android убираем её и из списка недавних, иначе она «висит в фоне».
func quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	Analytics.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime"):
		var runtime := Engine.get_singleton("AndroidRuntime")
		var activity = runtime.getActivity()
		if activity:
			activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func() -> void:
				activity.finishAndRemoveTask()))
			# Если телефон не закрыл игру сам, закрываем обычным способом.
			await get_tree().create_timer(0.4, true, false, true).timeout
	get_tree().quit()
