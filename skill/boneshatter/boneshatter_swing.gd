# boneshatter_swing.gd — 七伤破挥击判定
extends Area2D
class_name  BoneshatterSkill

var damage: float = 0.0
var caster: Node
var hit_callback: Callable
var _consumed: bool = false

func setup(dmg: float, owner: Node, on_hit: Callable = Callable()) -> void:
	damage = dmg
	caster = owner
	hit_callback = on_hit

func _on_body_entered(body: Node) -> void:
	if _consumed or body == caster:
		return
	if body.has_method("take_damage"):
		body.take_damage(damage, "PHYSICAL", false)
		_consumed = true
		if hit_callback.is_valid():
			hit_callback.call()

func _on_timer_timeout() -> void:
	get_parent().queue_free()
