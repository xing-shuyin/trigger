# StunState.gd — 眩晕(不能动不能打)
class_name StunState
extends StateBase

var _timer: float = 0.0

func enter(_previous: StateBase) -> void:
	_timer = player._pending_stun_duration
	player.velocity = Vector2.ZERO

func physics_update(delta: float) -> void:
	player.velocity = Vector2.ZERO
	_timer -= delta
	if _timer <= 0:
		fsm.change_to("idle")
