# boneshatter_swing.gd — 七伤破挥击判定
extends Area2D
class_name  BoneshatterSkill

var damage: float = 0.0
var caster: Node
var hit_callback: Callable
var _consumed: bool = false

func setup(dmg: float, owner: Node, facing_right: bool, on_hit: Callable = Callable()) -> void:
	damage = dmg
	caster = owner
	hit_callback = on_hit
	position.x = absf(position.x) * (1 if facing_right else -1)
	scale.x = 1 if facing_right else -1

func _on_body_entered(body: Node) -> void:
	if _consumed or body == caster:
		return
	if body.has_method("take_damage"):
		body.take_damage(damage, "PHYSICAL", false)
		_consumed = true
		if hit_callback.is_valid():
			hit_callback.call()

func _on_timer_timeout() -> void:
	queue_free()
