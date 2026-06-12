# EnemyBase.gd — 可复用的敌人 AI 基类
# 继承 Character，内置索敌、追逐、攻击、掉落逻辑
# 新的敌人类型只需创建子类或直接配置导出属性
class_name EnemyBase
extends Character

# ============ 可配置参数（在场景里调） ============
@export var aggro_range: float = 120.0          # 索敌范围
@export var attack_range: float = 22.0           # 攻击距离
@export var attack_damage: float = 8.0           # 攻击伤害
@export var attack_cooldown: float = 1.2         # 攻击冷却(秒)
@export var xp_reward: float = 12.0              # 击杀经验
@export var damage_type: String = "PHYSICAL"     # 伤害类型
@export var knockback_force: float = 60.0        # 击退力度(0=无)

# ============ 内部状态 ============
var player_ref: Node2D = null
var aggro_area: Area2D
var attack_area: Area2D
var attack_timer: float = 0.0
var _is_dead: bool = false

# ============ AI 状态 ============
enum AIState { IDLE, CHASE, ATTACK, COOLDOWN }
var ai_state: int = AIState.IDLE

# ============ 引用缓存 ============
@onready var _anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

# ============ 生命周期 ============

func _ready() -> void:
	super._ready()
	SPEED = 50.0  # 敌人基础移速
	_setup_detection_areas()
	_update_facing(1.0)

func _process(delta: float) -> void:
	if _is_dead:
		return
	super._process(delta)
	_ai_tick(delta)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	move_and_slide()

# ============ 检测区域初始化 ============

func _setup_detection_areas() -> void:
	# 索敌圈 (圆)
	aggro_area = Area2D.new()
	aggro_area.name = "AggroArea"
	var aggro_shape = CollisionShape2D.new()
	var aggro_circle = CircleShape2D.new()
	aggro_circle.radius = aggro_range
	aggro_shape.shape = aggro_circle
	aggro_area.add_child(aggro_shape)
	aggro_area.body_entered.connect(_on_aggro_entered)
	aggro_area.body_exited.connect(_on_aggro_exited)
	add_child(aggro_area)

	# 攻击判定圈 (圆)
	attack_area = Area2D.new()
	attack_area.name = "AttackArea"
	var atk_shape = CollisionShape2D.new()
	var atk_circle = CircleShape2D.new()
	atk_circle.radius = attack_range
	atk_shape.shape = atk_circle
	attack_area.add_child(atk_shape)
	add_child(attack_area)

# ============ 索敌回调 ============

func _on_aggro_entered(body: Node) -> void:
	if body is User and not player_ref:
		player_ref = body

func _on_aggro_exited(body: Node) -> void:
	if body == player_ref:
		player_ref = null

# ============ AI 主循环 ============

func _ai_tick(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)

	match ai_state:
		AIState.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)
			_play_anim("default")
			if player_ref and _can_see_player():
				ai_state = AIState.CHASE

		AIState.CHASE:
			if not player_ref or not _can_see_player():
				ai_state = AIState.IDLE
				return
			var dist = global_position.distance_to(player_ref.global_position)
			if dist <= attack_range and attack_timer <= 0.0:
				ai_state = AIState.ATTACK
				return
			_chase_player(delta)
			_play_anim("move")

		AIState.ATTACK:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)
			_do_attack()
			ai_state = AIState.COOLDOWN

		AIState.COOLDOWN:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)
			_play_anim("default")
			if attack_timer <= 0.0:
				ai_state = AIState.CHASE if player_ref else AIState.IDLE

# ============ 动画控制 ============

func _play_anim(name: String) -> void:
	if not _anim:
		return
	if _anim.animation == name and _anim.is_playing():
		return
	_anim.play(name)

# ============ 行为方法（子类可重写） ============

func _can_see_player() -> bool:
	if not player_ref or not is_instance_valid(player_ref):
		return false
	var dist = global_position.distance_to(player_ref.global_position)
	return dist <= aggro_range * 1.2

func _chase_player(_delta: float) -> void:
	var dir = (player_ref.global_position - global_position).normalized()
	velocity = dir * SPEED
	_update_facing(dir.x)

func _update_facing(dir_x: float) -> void:
	if _anim:
		_anim.flip_h = dir_x < 0

func _do_attack() -> void:
	if not player_ref or not is_instance_valid(player_ref):
		return
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > attack_range * 1.5:
		return

	# 子类可在此加攻击动画/特效
	_on_attack_visual()

	# 伤害玩家
	if player_ref.has_method("take_damage"):
		player_ref.take_damage(attack_damage, damage_type, false)
		# 击退
		if knockback_force > 0:
			var dir = (player_ref.global_position - global_position).normalized()
			player_ref.velocity = dir * knockback_force

	attack_timer = attack_cooldown

# 攻击视觉表现（子类重写实现不同效果）
func _on_attack_visual() -> void:
	if _anim:
		var tween = create_tween()
		tween.tween_property(_anim, "modulate", Color(1, 0.6, 0.6), 0.05)
		tween.tween_property(_anim, "modulate", Color.WHITE, 0.1)

# ============ 受击反馈 ============

func _on_damage_taken(final_damage: float, _damage_type: String) -> void:
	super._on_damage_taken(final_damage, _damage_type)
	if _anim:
		var tween = create_tween()
		tween.tween_property(_anim, "modulate", Color(1, 0.3, 0.3), 0.03)
		tween.tween_property(_anim, "modulate", Color.WHITE, 0.08)

# ============ 死亡 ============

func _on_death() -> void:
	if _is_dead:
		return
	_is_dead = true

	# 掉落经验给玩家
	if player_ref and player_ref.has_method("gain_xp"):
		player_ref.gain_xp(xp_reward)

	_on_death_visual()

	# 延迟清除，让死亡动画播完
	await get_tree().create_timer(0.3).timeout
	queue_free()

func _on_death_visual() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(1, 0, 0, 0.3), 0.2)
	tween.tween_property(self, "modulate", Color(1, 0, 0, 0), 0.1)
