extends Node
## Ролик мобов и боссов в бою (листы кадров art/mobs):
## XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path . --resolution 540x1170 --fixed-fps 30 --write-movie /tmp/mobs.avi res://tests/mobs_capture.tscn
var main: Node

const MOBS := ["crab", "jellyfish", "squid", "leech", "eel", "seahorse", "angler", "ghost", "puffer", "narwhal", "shell", "weed", "wisp", "ember"]
const BOSSES := ["crab_king", "kraken", "jelly_queen", "leviathan"]


func _ready() -> void:
	_run.call_deferred()


func _process(_d: float) -> void:
	if main and is_instance_valid(main.player):
		main.player._invulnerable = 1.0  # герой не погибает, пока снимаем
		main.xp_to_next = 1000000  # и не прерывается выбором улучшений


func _clear() -> void:
	for e in main.enemies.get_children():
		e.queue_free()
	for p in main.enemy_projectiles.get_children():
		p.queue_free()


func _run() -> void:
	TranslationServer.set_locale("ru")
	seed(5)
	SaveData.tutorial_done = true
	SaveData.current_night = int(OS.get_environment("NIGHT")) if OS.has_environment("NIGHT") else 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(2.6).timeout
	_clear()
	var pp: Vector2 = main.player.global_position
	for i in MOBS.size():
		main._spawn_enemy(main.elapsed, MOBS[i], pp + Vector2.RIGHT.rotated(TAU * i / MOBS.size()) * (230.0 + 60.0 * (i % 3)))
	for e in main.enemies.get_children():
		e.hp = 60  # живут дольше, чтобы их было видно
	for i in 40:
		main.joystick.vector = Vector2.RIGHT.rotated(i * 0.35) * 0.3
		await get_tree().create_timer(0.25).timeout
	main.joystick.vector = Vector2.ZERO
	for kind in BOSSES:
		_clear()
		var boss := main.BOSS_SCENE.instantiate() as Boss
		boss.setup(kind)
		boss.target = main.player
		boss.beam = main.beam
		boss.projectile_container = main.enemy_projectiles
		boss.max_hp = 99999
		boss.summon_every = 0.0
		main.enemies.add_child(boss)
		boss.global_position = main.player.global_position + Vector2(0, -260)
		boss._barrage_timer = 1.2
		boss._slam_timer = 3.6
		await get_tree().create_timer(6.5).timeout
	get_tree().quit()
