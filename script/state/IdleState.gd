# IdleState.gd — 待机
class_name IdleState
extends StateBase

func physics_update(_delta: float) -> void:
	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.SPEED)
	player.has_move_target = false

func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("move"):
		player.move_target = player.get_global_mouse_position()
		player.has_move_target = true
		fsm.change_to("move")
		return
	_try_cast_skill(event)

func _try_cast_skill(event: InputEvent) -> void:
	for i in range(9):
		if event.is_action_pressed("skill%d" % (i + 1)):
			_do_cast(i)
			return

func _do_cast(slot: int) -> void:
	var skill = player.skill_slots[slot]
	if not skill.is_valid():
		print("[Player] Skill slot %d is empty" % (slot + 1))
		return
	player._pending_cast_time = player.skill_cast_times[slot]
	player._pending_skill = skill
	fsm.change_to("skill")
