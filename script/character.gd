# Character.gd
# 角色主类，整合所有组件
# 负责组件的创建、初始化和对外接口
class_name Character
extends CharacterBody2D

# ============ 导出属性 ============
@export var mini_hp_bar: MiniHpBar
@export var base_stats_resource: StatsResource

# ============ 基础属性 ============
var SPEED: float = 100.0
var STRENGTH: float = 0.0

# ============ 组件引用 ============
var stats_component: StatsComponent
var modifier_component: ModifierComponent
var defense_component: DefenseComponent
var charge_component: ChargeComponent

# ============ 初始化 ============

func _ready() -> void:
	_initialize_components()
	_connect_signals()
	_initialize_charge_component()
	init_hp_bar()

# 创建并添加所有组件
func _initialize_components() -> void:
	# 创建属性组件
	stats_component = StatsComponent.new()
	stats_component.name = "StatsComponent"
	stats_component.base_stats = base_stats_resource
	add_child(stats_component)
	
	# 创建修正器组件
	modifier_component = ModifierComponent.new()
	modifier_component.name = "ModifierComponent"
	add_child(modifier_component)
	
	# 关联修正器组件到属性组件
	stats_component.modifier_component = modifier_component
	
	# 创建防御计算组件
	defense_component = DefenseComponent.new()
	defense_component.name = "DefenseComponent"
	defense_component.stats_component = stats_component
	defense_component.modifier_component = modifier_component
	add_child(defense_component)
	
	# 创建充能球组件
	charge_component = ChargeComponent.new()
	charge_component.name = "ChargeComponent"
	charge_component.stats_component = stats_component
	charge_component.modifier_component = modifier_component
	add_child(charge_component)

# 初始化充能球组件(需要在子节点都添加后调用)
func _initialize_charge_component() -> void:
	if charge_component:
		# 充能球已在_ready中初始化
		pass

# 连接所有信号
func _connect_signals() -> void:
	# 属性组件信号
	if stats_component:
		stats_component.life_changed.connect(_on_life_changed)
		stats_component.death.connect(_on_death)
		stats_component.mana_changed.connect(_on_mana_changed)
		stats_component.energy_shield_changed.connect(_on_energy_shield_changed)
	
	# 防御组件信号
	if defense_component:
		defense_component.damage_taken.connect(_on_damage_taken)
		defense_component.damage_blocked.connect(_on_damage_blocked)
		defense_component.damage_dodged.connect(_on_damage_dodged)
		defense_component.damage_evaded.connect(_on_damage_evaded)
	
		# 充能球组件信号
	if charge_component:
		charge_component.charge_gained.connect(_on_charge_gained)
		charge_component.charge_lost.connect(_on_charge_lost)
		charge_component.charge_consumed.connect(_on_charge_consumed)
		charge_component.all_charges_lost.connect(_on_all_charges_lost)

# ============ 血量条初始化 ============

func init_hp_bar() -> void:
	if mini_hp_bar and stats_component:
		mini_hp_bar.max_value = stats_component.final_life
		mini_hp_bar.min_value = 0
		mini_hp_bar.value = stats_component.current_life

# ============ 对外接口 ============

# 受到伤害(简化的对外接口)
# damage: 伤害值
# damage_type: 伤害类型字符串("PHYSICAL", "FIRE", "COLD", "LIGHTNING", "CHAOS")
# is_spell: 是否为法术伤害
# 返回最终实际承受的伤害
func take_damage(damage: float, damage_type: String = "PHYSICAL", is_spell: bool = false) -> float:
	if not defense_component:
		# 没有防御组件，直接扣血
		_apply_direct_damage(damage)
		return damage
	
	# 创建伤害事件
	var event = DefenseComponent.DamageEvent.new()
	event.amount = damage
	event.types = {_string_to_damage_type(damage_type): damage}
	event.is_spell = is_spell
	event.is_attack = not is_spell
	event.attacker_accuracy = 100.0
	event.can_be_blocked = true
	event.can_be_dodged = true
	event.can_be_evaded = true
	
	# 通过防御管道计算最终伤害
	return defense_component.calculate_final_damage(event)

# 受到伤害(使用完整伤害事件)
func take_damage_event(event: DefenseComponent.DamageEvent) -> float:
	if not defense_component:
		_apply_direct_damage(event.amount)
		return event.amount
	
	return defense_component.calculate_final_damage(event)

# 直接扣除生命(绕过所有防御)
func _apply_direct_damage(damage: float) -> void:
	if stats_component:
		stats_component.current_life -= damage
		if stats_component.current_life <= 0:
			stats_component.current_life = 0
			stats_component.death.emit()
		if mini_hp_bar:
			mini_hp_bar.value = stats_component.current_life

# 治疗
func heal(amount: float) -> void:
	if stats_component:
		stats_component.current_life = min(stats_component.current_life + amount, stats_component.final_life)
		if mini_hp_bar:
			mini_hp_bar.value = stats_component.current_life
		stats_component.life_changed.emit(stats_component.current_life, stats_component.final_life)

# ============ 修正器管理 ============

# 添加修正器(装备、天赋、地图词缀等)
func add_modifier(mod: Modifier) -> void:
	if modifier_component:
		modifier_component.add_modifier(mod)
		stats_component.recalculate_all_stats()

# 移除修正器
func remove_modifier(mod: Modifier) -> void:
	if modifier_component:
		modifier_component.remove_modifier(mod)
		stats_component.recalculate_all_stats()

# 清空所有修正器
func clear_all_modifiers() -> void:
	if modifier_component:
		modifier_component.clear_all_modifiers()
		stats_component.recalculate_all_stats()

# ============ 充能球接口 ============

# 获取充能球
func gain_charge(charge_type, amount: int = 1, duration: float = 0.0) -> void:
	if charge_component:
		charge_component.gain_charge(charge_type, amount, duration)

# 消耗充能球
func consume_charge(charge_type, amount: int = 1) -> bool:
	if charge_component:
		return charge_component.consume_charge(charge_type, amount)
	return false

# 移除充能球
func remove_charge(charge_type, amount: int = 1) -> void:
	if charge_component:
		charge_component.remove_charge(charge_type, amount)

# 获取充能球数量
func get_charge_count(charge_type) -> int:
	if charge_component:
		return charge_component.get_charge_count(charge_type)
	return 0

# ============ 属性获取 ============

func get_level() -> int:
	return 1

func get_strength() -> float:
	return STRENGTH

func get_current_life() -> float:
	if stats_component:
		return stats_component.current_life
	return 0.0

func get_max_life() -> float:
	if stats_component:
		return stats_component.final_life
	return 100.0

func get_attack_speed_multiplier() -> float:
	if modifier_component:
		return modifier_component.calculate_stat(1.0, "attack_speed")
	return 1.0

func get_current_energy_shield() -> float:
	if stats_component:
		return stats_component.current_energy_shield
	return 0.0

func get_max_energy_shield() -> float:
	if stats_component:
		return stats_component.final_energy_shield
	return 0.0

# ============ 信号回调 ============

func _on_life_changed(current_life: float, max_life: float) -> void:
	if mini_hp_bar:
		mini_hp_bar.max_value = max_life
		mini_hp_bar.value = current_life

func _on_mana_changed(current_mana: float, max_mana: float) -> void:
	# 可添加魔力条UI更新
	pass

func _on_energy_shield_changed(current_es: float, max_es: float) -> void:
	# 可添加护盾条UI更新
	pass

func _on_death() -> void:
	print("[Character] %s died!" % name)
	queue_free()

func _on_damage_taken(final_damage: float, damage_type: String) -> void:
	if mini_hp_bar:
		mini_hp_bar.value = stats_component.current_life
	# 可添加受击动画、伤害数字等
	print("[Character] Took %.1f %s damage. HP: %.1f/%.1f" % [
		final_damage, 
		damage_type, 
		stats_component.current_life, 
		stats_component.final_life
	])

func _on_damage_blocked(amount: float) -> void:
	print("[Character] Blocked %.1f damage!" % amount)
	# 可添加格挡特效

func _on_damage_dodged() -> void:
	print("[Character] Dodged!")
	# 可添加躲避特效

func _on_damage_evaded() -> void:
	print("[Character] Evaded!")
	# 可添加闪避特效

func _on_charge_gained(charge_type, current: int, max_count: int) -> void:
	var type_name = charge_component.get_charge_type_name(charge_type)
	print("[Character] Gained %s charge: %d/%d" % [type_name, current, max_count])
	# 可添加充能球获取特效

func _on_charge_lost(charge_type, current: int) -> void:
	var type_name = charge_component.get_charge_type_name(charge_type)
	print("[Character] Lost %s charge, remaining: %d" % [type_name, current])

func _on_charge_consumed(charge_type, amount: int) -> void:
	var type_name = charge_component.get_charge_type_name(charge_type)
	print("[Character] Consumed %d %s charge(s)" % [amount, type_name])

func _on_all_charges_lost() -> void:
	print("[Character] All charges lost!")

# ============ 每帧更新 ============

func _process(delta: float) -> void:
	# 更新护盾充能
	if defense_component:
		defense_component.update_energy_shield_recharge(delta)
		defense_component.update_life_regeneration(delta)
	
	# 更新充能球持续时间
	if charge_component:
		charge_component.update_charges(delta)

# ============ 辅助方法 ============

# 将伤害类型字符串转换为枚举
func _string_to_damage_type(type_str: String) -> int:
	match type_str.to_upper():
		"PHYSICAL": return DefenseComponent.DamageType.PHYSICAL
		"FIRE": return DefenseComponent.DamageType.FIRE
		"COLD": return DefenseComponent.DamageType.COLD
		"LIGHTNING": return DefenseComponent.DamageType.LIGHTNING
		"CHAOS": return DefenseComponent.DamageType.CHAOS
		_: return DefenseComponent.DamageType.PHYSICAL
