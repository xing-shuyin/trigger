# StatsResource.gd
# 基础属性数据容器，存储角色的所有基础战斗属性
# 这是一个 Resource，可以在编辑器中创建和配置
class_name StatsResource
extends Resource

# ============ 基础血池 (Life Pool) ============
# 生命值相关
@export var base_life: float = 0.0               # 基础生命值(不含等级和力量加成，由代码动态计算)
@export var flat_added_life: float = 0.0         # 装备/天赋提供的固定值生命(+X 最大生命)
@export var base_energy_shield: float = 0.0      # 基础能量护盾(混沌伤害会穿透)
@export var base_mana: float = 50.0              # 基础魔力(可用于 MoM 分担伤害)

# ============ 物理防御 (Physical Defenses) ============
@export var base_armour: float = 0.0                          # 基础护甲值
@export var endurance_charges: int = 0                        # 耐力球数量(每颗+4%物理减免+4%全抗)
@export var fortify_stacks: int = 0                           # 护体层数(每层1%更少伤害，默认上限20)
@export var extra_physical_damage_reduction: float = 0.0      # 额外物理伤害减免(与护甲、耐力球加法叠加，上限90%)

# ============ 避免被击中 (Avoidance) ============
@export var base_evasion: float = 0.0              # 基础闪避值(只对攻击有效)
@export var attack_dodge_chance: float = 0.0       # 攻击躲避率(0~1，上限0.75)
@export var spell_dodge_chance: float = 0.0        # 法术躲避率(0~1，上限0.75)
@export var attack_block_chance: float = 0.0       # 攻击格挡率(0~1，上限0.75)
@export var spell_block_chance: float = 0.0        # 法术格挡率(0~1，上限0.75)
@export var spell_suppression_chance: float = 0.0  # 法术压制率(0~1，≥1时法术伤害强制减半)

# ============ 元素与混沌抗性 (Elemental & Chaos Resistances) ============
@export var fire_resistance: float = 0.0           # 火焰抗性
@export var cold_resistance: float = 0.0           # 冰霜抗性
@export var lightning_resistance: float = 0.0      # 闪电抗性
@export var chaos_resistance: float = 0.0          # 混沌抗性

@export var max_fire_res: float = 0.75             # 最大火焰抗性
@export var max_cold_res: float = 0.75             # 最大冰霜抗性
@export var max_lightning_res: float = 0.75        # 最大闪电抗性
@export var max_chaos_res: float = 0.75            # 最大混沌抗性

# 抗性穿透(攻击者属性)
@export var fire_penetration: float = 0.0          # 火焰穿透
@export var cold_penetration: float = 0.0          # 冰霜穿透
@export var lightning_penetration: float = 0.0     # 闪电穿透

# ============ 伤害转换 (Damage Taken As) ============
@export var physical_taken_as_fire: float = 0.0       # 物理伤害转火焰
@export var physical_taken_as_cold: float = 0.0       # 物理伤害转冰霜
@export var physical_taken_as_lightning: float = 0.0  # 物理伤害转闪电
@export var physical_taken_as_chaos: float = 0.0      # 物理伤害转混沌

# ============ 特殊机制 ============
@export var mind_over_matter_percent: float = 0.0     # MoM比例(默认30%，遗产40%)

# ============ 恢复相关 ============
@export var life_leech_rate: float = 0.2                    # 最大生命偷取率(每秒最多恢复20%最大生命)
@export var life_regeneration_rate: float = 0.0             # 生命再生率(每秒恢复最大生命的百分比)
@export var energy_shield_recharge_rate: float = 0.2        # 护盾充能速率(默认每秒20%，2秒无伤后触发)
