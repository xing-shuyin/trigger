# SkillBase.gd — 技能资源基类
class_name SkillBase
extends Resource

@export var skill_name: String = ""
@export var icon: Texture2D
@export var cast_time: float = 0.0
@export var mana_cost: float = 0.0
@export var base_damage:float = 0.0
@export var swing_scene: Resource

func execute(caster: User) -> void:
	pass

func update(_delta: float) -> void:
	pass
