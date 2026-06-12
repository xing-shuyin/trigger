# fireball.gd — 火球投射物
extends Area2D
class_name Fireball

var speed: float = 120.0
var damage: float = 6.0
var caster: Node
var direction: Vector2

func setup(dmg: float, dir: Vector2, owner: Node) -> void:
	damage = dmg
	direction = dir.normalized()
	caster = owner
	rotation = dir.angle()

func _process(delta: float) -> void:
	position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if body == caster:
		return
	if body.has_method("take_damage"):
		body.take_damage(damage, "FIRE", true)
	_on_impact()

func _on_impact() -> void:
	# 简单消失特效
	queue_free()
