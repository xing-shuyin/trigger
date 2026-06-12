# DeadState.gd — 死亡
class_name DeadState
extends StateBase

func enter(_previous: StateBase) -> void:
	player.velocity = Vector2.ZERO
	player.has_move_target = false

func physics_update(_delta: float) -> void:
	player.velocity = Vector2.ZERO
