# SkillState.gd — 施法(定身 + 倒计时)
class_name SkillState
extends StateBase

var _timer: float = 0.0
var _previous_name: String = ""

func enter(_previous: StateBase) -> void:
	var cast_time = player._pending_cast_time
	var speed = player.get_attack_speed_multiplier()
	_timer = maxf(cast_time / maxf(speed, 0.1), 0.05)
	_previous_name = _previous.name if _previous and _previous.name in ["idle", "move"] else "idle"
	player.velocity = Vector2.ZERO
	player._pending_skill.call()

func physics_update(delta: float) -> void:
	player.velocity = Vector2.ZERO
	_timer -= delta
	if _timer <= 0:
		fsm.change_to(_previous_name)

func finish() -> void:
	_timer = 0.0
