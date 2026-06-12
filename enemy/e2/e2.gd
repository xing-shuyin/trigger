extends EnemyBase
class_name E2

@export var projectile_scene: PackedScene = preload("res://skill/fireball/fireball.tscn")
@export var preferred_range: float = 60.0   # 保持距离
@export var retreat_range: float = 30.0     # 太近就后退

func _ready() -> void:
	super._ready()
	aggro_range = 200
	attack_range = 80
	attack_damage = 6
	attack_cooldown = 1.8
	xp_reward = 18
	damage_type = "FIRE"
	if _anim:
		_anim.modulate = Color(1.0, 0.6, 0.8)

func _chase_player(_delta: float) -> void:
	if not player_ref or not is_instance_valid(player_ref):
		return
	var dir = (player_ref.global_position - global_position).normalized()
	var dist = global_position.distance_to(player_ref.global_position)

	if dist < retreat_range:
		# 太近了，后退
		velocity = -dir * SPEED * 0.7
	elif dist > preferred_range:
		# 太远了，靠近
		velocity = dir * SPEED * 0.8
	else:
		# 最佳距离，站定输出
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)

	_update_facing(dir.x)

func _do_attack() -> void:
	if not player_ref or not is_instance_valid(player_ref):
		return

	# 朝玩家的方向发射火球
	var dir = (player_ref.global_position - global_position).normalized()
	var fireball = projectile_scene.instantiate()
	fireball.setup(attack_damage, dir, self)
	fireball.global_position = global_position + dir * 12.0
	get_parent().add_child(fireball)

	_on_attack_visual()
	attack_timer = attack_cooldown
