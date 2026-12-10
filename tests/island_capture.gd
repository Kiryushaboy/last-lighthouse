extends Node
## Ролик острова (0.47): камера x2, герой упирается в камни и берег, выходит на причал, мобы обходят препятствия.
## XDG_DATA_HOME=/tmp/x FRAMES=1 NIGHT=3 xvfb-run -a godot --path . --resolution 720x1560 --fixed-fps 30 res://tests/island_capture.tscn
## ffmpeg -framerate 30 -i "/tmp/x/godot/app_userdata/The Last Lighthouse/frames/%05d.jpg" -c:v libx264 -pix_fmt yuv420p island.mp4
var main: Node
var _target := Vector2.INF
var _push := Vector2.ZERO  ## упираться в стену в этом направлении


func _ready() -> void:
	get_window().size = Vector2i(720, 1560)  # кадр как у телефона 9:19.5
	_run.call_deferred()


var _frame := 0


func _process(_d: float) -> void:
	# Кадры в user://frames: --write-movie пишет в размере окна по умолчанию, а нужен телефонный кадр.
	if OS.has_environment("FRAMES"):
		_frame += 1
		get_viewport().get_texture().get_image().save_jpg("user://frames/%05d.jpg" % _frame, 0.92)
	if not main or not is_instance_valid(main.player):
		return
	main.player._invulnerable = 1.0  # герой не погибает, пока снимаем
	main.xp_to_next = 1000000  # и не прерывается выбором улучшений
	if _push != Vector2.ZERO:
		main.joystick.vector = _push
	elif _target != Vector2.INF:
		var to: Vector2 = _target - main.player.global_position
		main.joystick.vector = to.normalized() if to.length() > 12.0 else Vector2.ZERO
	else:
		main.joystick.vector = Vector2.ZERO


func _go(to: Vector2, max_time: float) -> void:
	_push = Vector2.ZERO
	_target = to
	var t := 0.0
	while t < max_time and main.player.global_position.distance_to(to) > 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()


func _press(dir: Vector2, time: float) -> void:
	_push = dir.normalized()
	await get_tree().create_timer(time).timeout
	_push = Vector2.ZERO


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://frames")
	TranslationServer.set_locale("ru")
	seed(11)
	SaveData.tutorial_done = true
	SaveData.levels = {"hp": 6, "power": 3}
	SaveData.current_night = int(OS.get_environment("NIGHT")) if OS.has_environment("NIGHT") else 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.elapsed = 80.0  # середина ночи: врагов уже много
	main._spawn_mult = 2.5
	main._hp_mult = 2.5  # живут дольше, чтобы было видно, как обходят камни
	await get_tree().create_timer(2.5).timeout
	# Камень: идём прямо в него — герой упирается и обходит.
	var rock: Vector2 = Arena.obstacles[4].p
	for o in Arena.obstacles.slice(4):
		if (o.p as Vector2).distance_to(Arena.START) < rock.distance_to(Arena.START):
			rock = o.p
	await _go(rock + (Arena.START - rock).normalized() * 30.0, 2.5)
	await _press(rock - main.player.global_position, 1.4)
	# К берегу и в воду — не пускает.
	var a := 2.2
	await _go(Vector2.RIGHT.rotated(a) * (Arena.coast(a) - 40.0), 4.0)
	await _press(Vector2.RIGHT.rotated(a), 1.5)
	# Вдоль берега к причалу и до его конца.
	for k in 6:
		var b := lerpf(a, Arena.PIER_ANGLE + TAU * (1 if a > Arena.PIER_ANGLE + PI else 0), (k + 1) / 6.0)
		await _go(Vector2.RIGHT.rotated(b) * (Arena.coast(b) - 50.0), 2.0)
	await _go(Arena.pier_dir() * (Arena.pier_start() + Arena.PIER_LEN - 25.0), 4.0)
	await _press(Arena.pier_dir().orthogonal(), 1.0)
	await get_tree().create_timer(1.5).timeout
	# Обратно в бой у маяка: мобы обходят камни и маяк.
	await _go(Arena.START + Vector2(-40, 60), 5.0)
	await _go(Vector2(-60, -200), 4.0)
	await _go(Vector2(200, -120), 4.0)
	# Бой: кружит вокруг маяка между камнями.
	for k in 10:
		var c := -PI / 2.0 + k * 0.7
		await _go(Vector2.RIGHT.rotated(c) * 200.0, 2.0)
	_target = Vector2.INF
	await get_tree().create_timer(2.0).timeout
	get_tree().quit()
