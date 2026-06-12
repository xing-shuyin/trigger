# Modifier.gd
# 修正器资源，代表来自天赋、装备、技能、地图词缀等来源的属性修正
# 所有数值变化最终都通过 Modifier 应用到角色身上
class_name Modifier
extends Resource

# ============ 修正器类型枚举 ============
enum ModifierType {
	FLAT,       # 基础附加：直接加固定值，如 "+20 最大生命"
	INCREASE,   # 增加/减少：百分比增减，所有同类加法叠加，如 "增加 10% 伤害"
	MORE,       # 更多/更少：每个独立乘法，如 "额外减少 20% 伤害"
	OVERRIDE    # 覆盖：直接设置值，如 "最大抗性 +5%"
}

# ============ 作用范围枚举 ============
enum ApplyScope {
	GLOBAL,     # 全域修正：作用于角色整体属性
	LOCAL       # 局部修正：仅影响装备本身的基础数值
}

# ============ 属性 ============
@export var modifier_name: String = ""              # 修正器名称
@export var type: ModifierType                      # 修正器类型
@export var scope: ApplyScope = ApplyScope.GLOBAL   # 作用范围
@export var stat_name: String = ""                  # 影响的属性名
@export var value: float = 0.0                      # 修正数值
@export var tags: Array[String] = []                # 标签筛选
@export var condition: String = ""                  # 条件表达式
