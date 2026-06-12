# MoveState.gd — 点击移动
class_name MoveState
extends StateBase

func enter(_previous: StateBase) -> void:
	# 从技能回来时: 还按着鼠标 → 继续跟随; 松开了 → 停在原地
	if Input.is_action_pressed("move"):
		player.move_target = player.get_global_mouse_position()
		player.has_move_target = true
	else:
		player.has_move_target = false

func physics_update(_delta: float) -> void:
	if not player.has_move_target:
		fsm.change_to("idle")
		return

	if Input.is_action_pressed("move"):
		player.move_target = player.get_global_mouse_position()

	var direction = player.move_target - player.global_position
	var dist = direction.length()

	if dist > 4.0:
		direction = direction.normalized()
		player.velocity = direction * player.SPEED
		player._update_facing(direction.x)
	else:
		player.velocity = Vector2.ZERO
		if not Input.is_action_pressed("move"):
			player.has_move_target = false
			fsm.change_to("idle")

func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("move"):
		player.move_target = player.get_global_mouse_position()
		player.has_move_target = true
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
