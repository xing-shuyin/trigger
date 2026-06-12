# DefenseComponent.gd
# 核心防御计算组件，实现完整的伤害计算管道
# 按照 POE 的伤害应用顺序：避免 → 转换 → 减免 → 分担 → 扣除
class_name DefenseComponent
extends Node

# ============ 组件引用 ============
@export var stats_component: StatsComponent
@export var modifier_component: ModifierComponent

# ============ 伤害类型枚举 ============
enum DamageType {
	PHYSICAL,
	FIRE,
	COLD,
	LIGHTNING,
	CHAOS
}

# ============ 伤害事件类 ============
class DamageEvent:
	var amount: float = 0.0
	var types: Dictionary = {}
	var is_spell: bool = false
	var is_attack: bool = true
	var attacker_accuracy: float = 100.0
	var attacker_level: int = 1
	var can_be_blocked: bool = true
	var can_be_dodged: bool = true
	var can_be_evaded: bool = true

# ============ 信号 ============
signal damage_blocked(amount: float)
signal damage_dodged()
signal damage_evaded()
signal damage_taken(final_damage: float, damage_type: String)

# ============ 主入口：伤害计算管道 ============

func calculate_final_damage(event: DamageEvent) -> float:
	var stats = stats_component.base_stats
	if not stats:
		return event.amount
	
	# ============ 步骤1: 避免阶段 ============
	# 顺序：闪避 → 躲避 → 格挡
	
	# 1a. 闪避判定(仅对攻击有效)
	if event.can_be_evaded and event.is_attack:
		if check_evasion(event.attacker_accuracy, stats_component.final_evasion):
			damage_evaded.emit()
			return 0.0
	
	# 1b. 躲避判定(攻击和法术分别判定)
	if event.can_be_dodged:
		var dodge_chance = stats.attack_dodge_chance if event.is_attack else stats.spell_dodge_chance
		dodge_chance = min(dodge_chance, 0.75)
		if randf() < dodge_chance:
			damage_dodged.emit()
			return 0.0
	
	# 1c. 格挡判定
	if event.can_be_blocked:
		var block_chance = stats.attack_block_chance if event.is_attack else stats.spell_block_chance
		block_chance = min(block_chance, 0.75)
		if randf() < block_chance:
			damage_blocked.emit(event.amount)
			return 0.0
	
	# ============ 步骤2: 伤害转换阶段 ============
	var damage_components = convert_damage(event, stats)
	
	# ============ 步骤3: 伤害减免阶段 ============
	var total_damage: float = 0.0
	var endurance_res_bonus = stats.endurance_charges * 0.04
	
	for comp in damage_components:
		var mitigated = comp["amount"]
		var dmg_type = comp["type"]
		
		match dmg_type:
			DamageType.PHYSICAL:
				mitigated = mitigate_physical(mitigated, stats)
			DamageType.FIRE:
				mitigated = mitigate_elemental(mitigated, stats.fire_resistance,
					stats.max_fire_res, stats.fire_penetration, endurance_res_bonus)
			DamageType.COLD:
				mitigated = mitigate_elemental(mitigated, stats.cold_resistance,
					stats.max_cold_res, stats.cold_penetration, endurance_res_bonus)
			DamageType.LIGHTNING:
				mitigated = mitigate_elemental(mitigated, stats.lightning_resistance,
					stats.max_lightning_res, stats.lightning_penetration, endurance_res_bonus)
			DamageType.CHAOS:
				mitigated *= (1.0 - min(stats.chaos_resistance, stats.max_chaos_res))
		
		# 法术压制
		if event.is_spell and stats.spell_suppression_chance >= 1.0:
			mitigated *= 0.5
		
		total_damage += mitigated
	
	# 护体减免(独立乘法层)
	if stats.fortify_stacks > 0:
		var fortify_effect = min(stats.fortify_stacks * 0.01, 0.2)
		total_damage *= (1.0 - fortify_effect)
	
	# ============ 步骤4: 护盾/魔力分担 ============
	total_damage = apply_mind_over_matter(total_damage, stats)
	total_damage = apply_energy_shield(total_damage, event, stats_component)
	
	# ============ 步骤5: 最终扣除生命 ============
	if total_damage > 0:
		stats_component.current_life -= total_damage
		damage_taken.emit(total_damage, _get_damage_type_name(event))
		stats_component.time_since_damage_taken = 0.0
		
		if stats_component.current_life <= 0:
			stats_component.current_life = 0
			stats_component.death.emit()
	
	return total_damage

# ============ 避免阶段方法 ============

# 闪避判定
# 公式: 闪避率 = 1 - 命中/(命中 + (闪避值/4)^0.8)
# 限制在 5%~95%
func check_evasion(attacker_accuracy: float, defender_evasion: float) -> bool:
	if defender_evasion <= 0:
		return false
	
	var evasion_factor = pow(defender_evasion / 4.0, 0.8)
	var hit_chance = attacker_accuracy / (attacker_accuracy + evasion_factor)
	hit_chance = clamp(hit_chance, 0.05, 0.95)
	var evade_chance = 1.0 - hit_chance
	
	return randf() < evade_chance

# ============ 伤害转换方法 ============

func convert_damage(event: DamageEvent, stats: StatsResource) -> Array:
	var components: Array = []
	
	for dmg_type in event.types.keys():
		var amount = event.types[dmg_type]
		
		if dmg_type != DamageType.PHYSICAL:
			components.append({"type": dmg_type, "amount": amount})
			continue
		
		var remaining_physical = amount
		
		# 转换顺序: 物理 → 闪电 → 冰霜 → 火焰 → 混沌
		var conversions = [
			[DamageType.LIGHTNING, stats.physical_taken_as_lightning],
			[DamageType.COLD, stats.physical_taken_as_cold],
			[DamageType.FIRE, stats.physical_taken_as_fire],
			[DamageType.CHAOS, stats.physical_taken_as_chaos],
		]
		
		for conv in conversions:
			var conv_type = conv[0]
			var conv_percent = conv[1]
			if conv_percent > 0:
				var converted = amount * conv_percent
				if converted > 0:
					components.append({"type": conv_type, "amount": converted})
					remaining_physical -= converted
		
		if remaining_physical > 0:
			components.append({"type": DamageType.PHYSICAL, "amount": remaining_physical})
	
	return components

# ============ 伤害减免方法 ============

# 物理伤害减免
# 公式: 护甲减免 = 护甲值 / (护甲值 + 伤害 × 5)
# 总减免 = min(护甲减免 + 耐力球减免 + 额外减免, 90%)
func mitigate_physical(damage: float, stats: StatsResource) -> float:
	var armour = stats_component.final_armour
	var armour_reduction = armour / (armour + damage * 5.0)
	var endurance_reduction = stats.endurance_charges * 0.04
	var extra_reduction = stats.extra_physical_damage_reduction
	var total_reduction = min(armour_reduction + endurance_reduction + extra_reduction, 0.9)
	return damage * (1.0 - total_reduction)

# 元素伤害减免
# 有效抗性 = min(绝对抗性 + 耐力球加成, 最大抗性) - 穿透
func mitigate_elemental(damage: float, resistance: float, max_res: float,
						 penetration: float, endurance_bonus: float = 0.0) -> float:
	var total_resistance = resistance + endurance_bonus
	var effective_res = min(total_resistance, max_res)
	effective_res -= penetration
	effective_res = clamp(effective_res, -1.0, 1.0)
	return damage * (1.0 - effective_res)

# ============ 护盾/魔力分担方法 ============

func apply_mind_over_matter(damage: float, stats: StatsResource) -> float:
	if stats.mind_over_matter_percent <= 0:
		return damage
	
	var mana_damage = damage * stats.mind_over_matter_percent
	var life_damage = damage - mana_damage
	
	if stats_component.current_mana < mana_damage:
		life_damage += (mana_damage - stats_component.current_mana)
		stats_component.current_mana = 0
	else:
		stats_component.current_mana -= mana_damage
	
	stats_component.mana_changed.emit(stats_component.current_mana, stats.base_mana)
	return life_damage

func apply_energy_shield(damage: float, event: DamageEvent, stats_comp: StatsComponent) -> float:
	# 混沌伤害穿透护盾
	var has_chaos = false
	for dmg_type in event.types.keys():
		if dmg_type == DamageType.CHAOS:
			has_chaos = true
			break
	
	if has_chaos:
		return damage
	
	if stats_comp.current_energy_shield <= 0:
		return damage
	
	if stats_comp.current_energy_shield >= damage:
		stats_comp.current_energy_shield -= damage
		stats_comp.energy_shield_changed.emit(stats_comp.current_energy_shield, stats_comp.final_energy_shield)
		return 0.0
	else:
		var remaining = damage - stats_comp.current_energy_shield
		stats_comp.current_energy_shield = 0.0
		stats_comp.energy_shield_changed.emit(0.0, stats_comp.final_energy_shield)
		return remaining

# ============ 恢复更新方法 ============

func update_energy_shield_recharge(delta: float) -> void:
	var stats = stats_component
	if not stats or not stats.base_stats:
		return
	
	stats.time_since_damage_taken += delta
	
	if stats.time_since_damage_taken >= 2.0:
		if stats.current_energy_shield < stats.final_energy_shield:
			var recharge_amount = stats.base_stats.energy_shield_recharge_rate * stats.final_energy_shield * delta
			stats.current_energy_shield = min(stats.current_energy_shield + recharge_amount, stats.final_energy_shield)
			stats.energy_shield_changed.emit(stats.current_energy_shield, stats.final_energy_shield)

func update_life_regeneration(delta: float) -> void:
	var stats = stats_component
	if not stats or not stats.base_stats:
		return
	
	var regen_rate = stats.base_stats.life_regeneration_rate
	if regen_rate > 0 and stats.current_life < stats.final_life:
		var regen_amount = regen_rate * stats.final_life * delta
		stats.current_life = min(stats.current_life + regen_amount, stats.final_life)
		stats.life_changed.emit(stats.current_life, stats.final_life)

func _get_damage_type_name(event: DamageEvent) -> String:
	for dmg_type in event.types.keys():
		match dmg_type:
			DamageType.PHYSICAL: return "Physical"
			DamageType.FIRE: return "Fire"
			DamageType.COLD: return "Cold"
			DamageType.LIGHTNING: return "Lightning"
			DamageType.CHAOS: return "Chaos"
	return "Unknown"
