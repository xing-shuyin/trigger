# StatsComponent.gd
# 管理角色所有属性的组件，负责存储当前状态和触发属性重算
class_name StatsComponent
extends Node

# ============ 属性资源引用 ============
@export var base_stats: StatsResource

# ============ 最终计算后的属性 ============
var final_life: float = 0.0
var final_armour: float = 0.0
var final_evasion: float = 0.0
var final_energy_shield: float = 0.0

# ============ 组件引用 ============
var modifier_component: ModifierComponent

# ============ 当前状态值 ============
var current_life: float = 0.0
var current_energy_shield: float = 0.0
var current_mana: float = 0.0

# ============ 恢复追踪 ============
var time_since_damage_taken: float = 999.0

# ============ 信号 ============
signal stats_updated()
signal life_changed(current_life: float, max_life: float)
signal mana_changed(current_mana: float, max_mana: float)
signal energy_shield_changed(current_es: float, max_es: float)
signal death()

# ============ 初始化 ============
func _ready() -> void:
	if base_stats:
		recalculate_all_stats()
		current_life = final_life
		current_energy_shield = final_energy_shield
		current_mana = base_stats.base_mana

# ============ 属性重算 ============

# 重新计算所有最终属性
func recalculate_all_stats() -> void:
	if not modifier_component or not base_stats:
		return
	
	# ============ 生命值计算 ============
	# 基础生命池 = 角色初始(38) + 等级×12 + 力量×0.5 + 装备/天赋固定值生命
	# 最终生命 = 基础生命池 × (1 + 增加%生命总和) × 更多%生命乘积...
	var level_bonus = 38.0 + get_level() * 12.0 + get_strength() * 0.5
	var base_life_pool = base_stats.base_life + level_bonus + base_stats.flat_added_life
	final_life = modifier_component.calculate_stat(base_life_pool, "maximum_life")
	
	# ============ 护甲计算 ============
	final_armour = modifier_component.calculate_stat(base_stats.base_armour, "armour")
	
	# ============ 闪避计算 ============
	final_evasion = modifier_component.calculate_stat(base_stats.base_evasion, "evasion")
	
	# ============ 能量护盾计算 ============
	var base_es = base_stats.base_energy_shield
	final_energy_shield = modifier_component.calculate_stat(base_es, "energy_shield")
	
	# 确保当前值不超过最大值
	current_life = min(current_life, final_life)
	current_energy_shield = min(current_energy_shield, final_energy_shield)
	current_mana = min(current_mana, base_stats.base_mana)
	
	# 发送信号
	stats_updated.emit()
	life_changed.emit(current_life, final_life)
	energy_shield_changed.emit(current_energy_shield, final_energy_shield)
	mana_changed.emit(current_mana, base_stats.base_mana)

# ============ 辅助方法 ============
func get_level() -> int:
	var parent = get_parent()
	if parent and parent.has_method("get_level"):
		return parent.get_level()
	return 1

func get_strength() -> float:
	var parent = get_parent()
	if parent and parent.has_method("get_strength"):
		return parent.get_strength()
	return 0.0
