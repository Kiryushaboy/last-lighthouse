class_name Puffer
extends Enemy
## Рыба-ёж: медленная, а при гибели разлетается чернильными шипами во все стороны.

const INK_SCENE := preload("res://scenes/enemies/ink.tscn")
const SPIKES := 3

var projectile_container: Node


func _on_death_fx() -> void:
	super._on_death_fx()
	if not projectile_container:
		return
	var offset := randf() * TAU
	for i in SPIKES:
		var ink := INK_SCENE.instantiate() as Ink
		ink.direction = Vector2.RIGHT.rotated(offset + TAU * i / SPIKES)
		ink.speed = 170.0
		ink.lifetime = 0.6  # шипы опасны только неподалёку от рыбы-ежа
		ink.arm_time = 0.35  # и не сразу: вплотную к ней шипы пролетают мимо
		ink.set_meta("from", "puffer")
		projectile_container.add_child.call_deferred(ink)
		ink.set_deferred("global_position", global_position)
