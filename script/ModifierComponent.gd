# ModifierComponent.gd
# 管理所有修正器的组件，负责收集、筛选和应用修正器到属性上
class_name ModifierComponent
extends Node

# ============ 存储所有激活的修正器 ============
var modifiers: Array[Modifier] = []

# ============ 修正器查询方法 ============

# 根据属性名和标签筛选修正器
func get_modifiers_by_stat(stat_name: String, tags: Array[String] = []) -> Array[Modifier]:
	var result: Array[Modifier] = []
	for mod in modifiers:
		if mod.stat_name == stat_name:
			if tags.is_empty() or _has_any_tag(mod, tags):
				result.append(mod)
	return result

# 检查修正器是否包含任意指定标签
func _has_any_tag(mod: Modifier, required_tags: Array[String]) -> bool:
	if required_tags.is_empty():
		return true
	for tag in required_tags:
		if tag in mod.tags:
			return true
	return false

# ============ 修正器管理方法 ============

# 添加修正器
func add_modifier(mod: Modifier) -> void:
	if mod not in modifiers:
		modifiers.append(mod)

# 移除修正器
func remove_modifier(mod: Modifier) -> void:
	modifiers.erase(mod)

# 清空所有修正器
func clear_all_modifiers() -> void:
	modifiers.clear()

# ============ 属性计算方法 ============

# 计算某个属性的最终值
# 公式: (base_value + FLAT_sum) × (1 + INCREASE_sum) × MORE_product
# 注意: 如果有 OVERRIDE，直接返回覆盖值
func calculate_stat(base_value: float, stat_name: String, tags: Array[String] = []) -> float:
	var flat_sum: float = 0.0           # 所有FLAT修正的累加和
	var increase_sum: float = 0.0       # 所有INCREASE修正的累加和
	var more_product: float = 1.0       # 所有MORE修正的乘积
	var has_override: bool = false
	var override_value: float = 0.0
	
	var relevant_mods = get_modifiers_by_stat(stat_name, tags)
	
	for mod in relevant_mods:
		match mod.type:
			Modifier.ModifierType.FLAT:
				flat_sum += mod.value
			Modifier.ModifierType.INCREASE:
				increase_sum += mod.value
			Modifier.ModifierType.MORE:
				more_product *= (1.0 + mod.value)
			Modifier.ModifierType.OVERRIDE:
				override_value = mod.value
				has_override = true
	
	if has_override:
		return override_value
	
	return (base_value + flat_sum) * (1.0 + increase_sum) * more_product
