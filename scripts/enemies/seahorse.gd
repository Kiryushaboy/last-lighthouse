class_name Seahorse
extends Enemy
## Морской конёк: плывёт рывками. Замирает, потом резко бросается вперёд.

const DASH := 0.45
const REST := 0.55

var _phase := randf() * (DASH + REST)


func _ready() -> void:
	self_rotates = true  # стоит вертикально, только наклоняется
	melee_attack = false
	super._ready()


## Рывок — удар; последние 0,25 с паузы — замах перед рывком.
func attack_progress() -> float:
	if _phase < DASH:
		return 0.35 + _phase / DASH * 0.65
	var wind := _phase - (DASH + REST - 0.25)
	return wind / 0.25 * 0.35 if wind > 0.0 else -1.0


func _move(delta: float, current_speed: float) -> void:
	_phase = fmod(_phase + delta, DASH + REST)
	var dir := global_position.direction_to(target.global_position)
	var k := 2.4 if _phase < DASH else 0.15
	global_position += dir * current_speed * k * delta
	_body.rotation = dir.x * 0.25
