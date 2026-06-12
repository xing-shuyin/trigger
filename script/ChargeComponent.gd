# ChargeComponent.gd
# 充能球管理组件，负责耐力球、狂怒球、暴击球的获取、消耗和效果计算
# 充能球效果会自动通过 Modifier 系统应用到角色属性上
class_name ChargeComponent
extends Node

# ============ 充能球类型枚举 ============
enum ChargeType {
	ENDURANCE,   # 耐力球：每颗 +4% 物理减免 +4% 全元素抗性
	FRENZY,      # 狂怒球：每颗 +4% 攻击速度 +4% 施法速度 +4% 更多伤害
	POWER        # 暴击球：每颗 +40% 暴击率
}

# ============ 充能球数据类 ============
class ChargeData:
	var charge_type: ChargeType
	var current_charges: int = 0
	var max_charges: int = 3          # 默认上限为3
	var duration: float = 0.0         # 剩余持续时间(0=永久)
	
	func _init(type: ChargeType, max_count: int = 3) -> void:
		charge_type = type
		max_charges = max_count

# ============ 充能球存储 ============
var charges: Dictionary = {}

# ============ 组件引用 ============
var stats_component: StatsComponent
var modifier_component: ModifierComponent

# 用于追踪动态添加的充能球修正器
var _charge_modifiers: Dictionary = {
	ChargeType.ENDURANCE: [],
	ChargeType.FRENZY: [],
	ChargeType.POWER: []
}

# ============ 信号 ============
signal charge_gained(charge_type: ChargeType, current: int, max_count: int)
signal charge_lost(charge_type: ChargeType, current: int)
signal charge_consumed(charge_type: ChargeType, amount: int)
signal all_charges_lost()

# ============ 初始化 ============
func _ready() -> void:
	# 初始化三种充能球数据
	charges = {
		ChargeType.ENDURANCE: ChargeData.new(ChargeType.ENDURANCE, 3),
		ChargeType.FRENZY: ChargeData.new(ChargeType.FRENZY, 3),
		ChargeType.POWER: ChargeData.new(ChargeType.POWER, 3)
	}

# ============ 充能球获取 ============

# 获取充能球
# charge_type: 充能球类型
# amount: 获取数量
# duration: 持续时间(秒)，0表示永久
func gain_charge(charge_type: ChargeType, amount: int = 1, duration: float = 0.0) -> void:
	var charge_data = charges.get(charge_type)
	if not charge_data:
		return
	
	var old_amount = charge_data.current_charges
	charge_data.current_charges = min(charge_data.current_charges + amount, charge_data.max_charges)
	
	# 更新持续时间(取最大值)
	if duration > 0:
		charge_data.duration = max(charge_data.duration, duration)
	
	var gained = charge_data.current_charges - old_amount
	if gained > 0:
		charge_gained.emit(charge_type, charge_data.current_charges, charge_data.max_charges)
		_update_charge_effects(charge_type)

# 获取最大数量的充能球
func gain_max_charges(charge_type: ChargeType) -> void:
	var charge_data = charges.get(charge_type)
	if not charge_data:
		return
	
	charge_data.current_charges = charge_data.max_charges
	charge_gained.emit(charge_type, charge_data.current_charges, charge_data.max_charges)
	_update_charge_effects(charge_type)

# ============ 充能球消耗 ============

# 移除充能球
func remove_charge(charge_type: ChargeType, amount: int = 1) -> void:
	var charge_data = charges.get(charge_type)
	if not charge_data:
		return
	
	if charge_data.current_charges > 0:
		charge_data.current_charges = max(charge_data.current_charges - amount, 0)
		charge_lost.emit(charge_type, charge_data.current_charges)
		_update_charge_effects(charge_type)

# 消耗充能球(用于技能消耗)
# 返回是否成功消耗
func consume_charge(charge_type: ChargeType, amount: int = 1) -> bool:
	var charge_data = charges.get(charge_type)
	if not charge_data:
		return false
	
	if charge_data.current_charges >= amount:
		charge_data.current_charges -= amount
		charge_consumed.emit(charge_type, amount)
		charge_lost.emit(charge_type, charge_data.current_charges)
		_update_charge_effects(charge_type)
		return true
	return false

# 移除所有充能球
func remove_all_charges() -> void:
	for charge_data in charges.values():
		if charge_data.current_charges > 0:
			charge_data.current_charges = 0
	all_charges_lost.emit()
	_update_all_charge_effects()

# ============ 充能球查询 ============

func get_charge_count(charge_type: ChargeType) -> int:
	var charge_data = charges.get(charge_type)
	return charge_data.current_charges if charge_data else 0

func get_max_charges(charge_type: ChargeType) -> int:
	var charge_data = charges.get(charge_type)
	return charge_data.max_charges if charge_data else 0

func set_max_charges(charge_type: ChargeType, max_amount: int) -> void:
	var charge_data = charges.get(charge_type)
	if charge_data:
		charge_data.max_charges = max_amount
		charge_data.current_charges = min(charge_data.current_charges, max_amount)
		_update_charge_effects(charge_type)

func has_charge(charge_type: ChargeType) -> bool:
	var charge_data = charges.get(charge_type)
	return charge_data != null and charge_data.current_charges > 0

func get_total_charges() -> int:
	var total = 0
	for charge_data in charges.values():
		total += charge_data.current_charges
	return total

# ============ 充能球效果更新 ============

# 更新特定类型充能球的效果
func _update_charge_effects(charge_type: ChargeType) -> void:
	var count = get_charge_count(charge_type)
	
	# 移除旧的充能球修正器
	_remove_charge_modifiers(charge_type)
	
	# 根据类型应用新效果
	match charge_type:
		ChargeType.ENDURANCE:
			_apply_endurance_effects(count)
		ChargeType.FRENZY:
			_apply_frenzy_effects(count)
		ChargeType.POWER:
			_apply_power_effects(count)
	
	# 更新StatsResource中的耐力球数量
	if charge_type == ChargeType.ENDURANCE and stats_component and stats_component.base_stats:
		stats_component.base_stats.endurance_charges = count
	
	# 触发属性重算
	if stats_component:
		stats_component.recalculate_all_stats()

# 更新所有充能球效果
func _update_all_charge_effects() -> void:
	for charge_type in charges.keys():
		_update_charge_effects(charge_type)

# ============ 耐力球效果 ============
# 每颗 +4% 物理减免(通过StatsResource.endurance_charges实现)
# 每颗 +4% 全元素抗性(在DefenseComponent中计算)

func _apply_endurance_effects(count: int) -> void:
	# 耐力球效果主要通过StatsResource.endurance_charges和DefenseComponent计算
	# 这里只需要更新StatsResource
	if stats_component and stats_component.base_stats:
		stats_component.base_stats.endurance_charges = count

# ============ 狂怒球效果 ============
# 每颗 +4% 攻击速度, +4% 施法速度, +4% 更多伤害

func _apply_frenzy_effects(count: int) -> void:
	if count <= 0 or not modifier_component:
		return
	
	# 攻击速度(INCREASE)
	var atk_speed_mod = Modifier.new()
	atk_speed_mod.modifier_name = "Frenzy Charge Attack Speed"
	atk_speed_mod.type = Modifier.ModifierType.INCREASE
	atk_speed_mod.stat_name = "attack_speed"
	atk_speed_mod.value = count * 0.04
	atk_speed_mod.tags = ["global"]
	modifier_component.add_modifier(atk_speed_mod)
	_charge_modifiers[ChargeType.FRENZY].append(atk_speed_mod)
	
	# 施法速度(INCREASE)
	var cast_speed_mod = Modifier.new()
	cast_speed_mod.modifier_name = "Frenzy Charge Cast Speed"
	cast_speed_mod.type = Modifier.ModifierType.INCREASE
	cast_speed_mod.stat_name = "cast_speed"
	cast_speed_mod.value = count * 0.04
	cast_speed_mod.tags = ["global"]
	modifier_component.add_modifier(cast_speed_mod)
	_charge_modifiers[ChargeType.FRENZY].append(cast_speed_mod)
	
	# 更多伤害(MORE，独立乘法层)
	var more_damage_mod = Modifier.new()
	more_damage_mod.modifier_name = "Frenzy Charge More Damage"
	more_damage_mod.type = Modifier.ModifierType.MORE
	more_damage_mod.stat_name = "damage"
	more_damage_mod.value = count * 0.04
	more_damage_mod.tags = ["all"]
	modifier_component.add_modifier(more_damage_mod)
	_charge_modifiers[ChargeType.FRENZY].append(more_damage_mod)

# ============ 暴击球效果 ============
# 每颗 +40% 暴击率

func _apply_power_effects(count: int) -> void:
	if count <= 0 or not modifier_component:
		return
	
	# 暴击率(INCREASE)
	var crit_mod = Modifier.new()
	crit_mod.modifier_name = "Power Charge Critical Strike Chance"
	crit_mod.type = Modifier.ModifierType.INCREASE
	crit_mod.stat_name = "critical_strike_chance"
	crit_mod.value = count * 0.40
	crit_mod.tags = ["global"]
	modifier_component.add_modifier(crit_mod)
	_charge_modifiers[ChargeType.POWER].append(crit_mod)

# ============ 移除充能球修正器 ============

func _remove_charge_modifiers(charge_type: ChargeType) -> void:
	if not modifier_component:
		return
	
	var mods_to_remove = _charge_modifiers.get(charge_type, [])
	for mod in mods_to_remove:
		modifier_component.remove_modifier(mod)
	_charge_modifiers[charge_type] = []

# ============ 持续更新 ============

# 更新充能球持续时间(在_process中调用)
func update_charges(delta: float) -> void:
	for charge_type in charges.keys():
		var charge_data = charges[charge_type]
		if charge_data.duration > 0:
			charge_data.duration -= delta
			if charge_data.duration <= 0:
				charge_data.duration = 0
				# 持续时间结束，移除所有该类型充能球
				var removed_count = charge_data.current_charges
				charge_data.current_charges = 0
				charge_lost.emit(charge_type, 0)
				_update_charge_effects(charge_type)

# ============ 触发条件方法(示例) ============

# 击败敌人时获取狂怒球
func on_kill() -> void:
	gain_charge(ChargeType.FRENZY, 1, 10.0)

# 被暴击时获取耐力球
func on_critical_hit_taken() -> void:
	gain_charge(ChargeType.ENDURANCE, 1, 8.0)

# 造成暴击时获取暴击球
func on_critical_strike_dealt() -> void:
	gain_charge(ChargeType.POWER, 1, 6.0)

# ============ 辅助方法 ============

# 获取充能球信息用于UI显示
func get_charges_dict() -> Dictionary:
	return {
		"endurance": {
			"current": get_charge_count(ChargeType.ENDURANCE),
			"max": get_max_charges(ChargeType.ENDURANCE)
		},
		"frenzy": {
			"current": get_charge_count(ChargeType.FRENZY),
			"max": get_max_charges(ChargeType.FRENZY)
		},
		"power": {
			"current": get_charge_count(ChargeType.POWER),
			"max": get_max_charges(ChargeType.POWER)
		}
	}

func get_charge_type_name(charge_type: ChargeType) -> String:
	match charge_type:
		ChargeType.ENDURANCE: return "Endurance"
		ChargeType.FRENZY: return "Frenzy"
		ChargeType.POWER: return "Power"
	return "Unknown"
