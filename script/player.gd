# Player.gd — 玩家基类
# StateMachine + 经验系统 + 点击移动 + 技能槽
extends Character
class_name User

const BoneshatterRef = preload("res://skill/boneshatter/boneshatter.gd")

# ============ 经验等级 ============
var experience_component: ExperienceComponent

# ============ 点击移动(给 MoveState 和动画用) ============
var move_target: Vector2
var has_move_target: bool = false

# ============ 技能槽 ============
@export var skill_slots: Array[Callable] = []
@export var skill_cast_times: Array[float] = []
var _pending_cast_time: float = 0.0
var _pending_skill: Callable = Callable()
var _skill_instances: Dictionary = {}

# ============ 状态机 ============
var state_machine: StateMachine
var current_state_name: String:
	get: return state_machine.current_name if state_machine else ""

# ============ 眩晕 ============
var _pending_stun_duration: float = 0.0

func _ready() -> void:
	experience_component = ExperienceComponent.new()
	experience_component.name = "ExperienceComponent"
	add_child(experience_component)

	super._ready()

	move_target = global_position
	skill_slots.resize(9)
	skill_cast_times.resize(9)

	experience_component.leveled_up.connect(_on_leveled_up)

	# 初始化状态机
	state_machine = StateMachine.new()
	state_machine.name = "StateMachine"
	state_machine.player = self
	add_child(state_machine)
	state_machine.setup()
	state_machine.change_to("idle")

	# 初始化技能
	_init_skills()

	# 初始化 HUD
	_init_hud()

# ============ 输入 ============

func _unhandled_input(event: InputEvent) -> void:
	state_machine.handle_input(event)

func _process(delta: float) -> void:
	if current_state_name != "dead":
		super._process(delta)
	# 更新所有技能(创伤衰减等)
	for s in _skill_instances.values():
		if s is SkillBase:
			s.update(delta)

func _physics_process(delta: float) -> void:
	state_machine.physics_update(delta)
	_update_animation()
	move_and_slide()

# ============ 朝向 & 动画(子类重写) ============

func _update_facing(dir_x: float) -> void:
	pass

func _update_animation() -> void:
	pass

# ============ 等级/经验接口 ============

func get_level() -> int:
	if experience_component:
		return experience_component.current_level
	return 1

func gain_xp(amount: float) -> void:
	if experience_component:
		experience_component.gain_xp(amount)

func get_current_level() -> int:
	return get_level()

func get_xp_progress() -> float:
	if experience_component:
		return experience_component.get_level_progress()
	return 1.0

func get_xp_to_next_level() -> float:
	if experience_component:
		return experience_component.get_xp_to_next_level()
	return 0.0

func get_current_xp() -> float:
	if experience_component:
		return experience_component.current_xp
	return 0.0

# ============ 升级回调 ============

func _on_leveled_up(new_level: int, passive_points: int) -> void:
	print("[Player] Leveled up to %d! Passive points: %d" % [new_level, passive_points])
	if stats_component:
		stats_component.recalculate_all_stats()
		stats_component.current_life = stats_component.final_life
		stats_component.life_changed.emit(stats_component.current_life, stats_component.final_life)

# ============ 技能系统 ============

func equip_skill(slot: int, callable: Callable, cast_time: float = 0.0) -> void:
	if slot < 0 or slot >= 9:
		return
	skill_slots[slot] = callable
	skill_cast_times[slot] = cast_time

# 技能主动通知完成
func finish_skill() -> void:
	if current_state_name == "skill":
		var s = state_machine.states.get("skill") as SkillState
		if s:
			s.finish()

# ============ 技能初始化 ============

func _init_skills() -> void:
	# 七伤破 (slot 1)
	var bs = BoneshatterRef.new()
	bs.skill_name = "七伤破"
	bs.icon = load("res://asset/BoneshatterIcon.webp")
	bs.cast_time = 0.3
	bs.mana_cost = 5.0
	bs.base_damage = 15.0
	bs.swing_scene = preload("res://skill/boneshatter/boneshatter_swing.tscn")
	equip_skill(0, bs.execute.bind(self), bs.cast_time)
	_skill_instances[0] = bs


func get_skill_icon(slot: int) -> Texture2D:
	var s = _skill_instances.get(slot) as SkillBase
	return s.icon if s else null

func _init_hud() -> void:
	var hud_scene = load("res://script/ui/HUD.gd")
	var hud = hud_scene.new()
	hud.name = "HUD"
	get_tree().current_scene.add_child(hud)
	hud.init(self)

	# 同步技能图标到 HUD
	for i in range(9):
		var icon = get_skill_icon(i)
		if icon:
			hud.equip_skill_icon(i, icon)

# ============ 受控 ============

func stun(duration: float) -> void:
	if current_state_name == "dead":
		return
	_pending_stun_duration = duration
	state_machine.change_to("stun")

func _on_death() -> void:
	state_machine.change_to("dead")
	print("[Player] Died!")
