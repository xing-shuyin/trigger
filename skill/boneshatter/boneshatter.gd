extends SkillBase
class_name Boneshatter

func execute(caster: User) -> void:
	if not swing_scene or not is_instance_valid(caster):
		return

	var swing = swing_scene.instantiate()
	var hit_area = swing.get_node_or_null("Area2D") as BoneshatterSkill
	if not hit_area:
		swing.queue_free()
		return

	# 攻速倍率
	var speed = caster.get_attack_speed_multiplier()
	speed = maxf(speed, 0.1)

	# 清理计时器
	var timer_node = swing.get_node_or_null("Timer")
	if timer_node:
		timer_node.wait_time = timer_node.wait_time / speed

	# 确定朝向
	var sprite = caster.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var facing_right = true
	if sprite:
		facing_right = not sprite.flip_h

	if not facing_right:
		# 朝左：将精灵移到左侧，纹理翻转
		var sw_sprite = swing.get_node_or_null("Area2D/Sprite2D")
		if sw_sprite:
			sw_sprite.position.x = -absf(sw_sprite.position.x)
			sw_sprite.scale.x = -1
		var sw_col = swing.get_node_or_null("Area2D/CollisionShape2D")
		if sw_col:
			sw_col.position.x = -absf(sw_col.position.x)

	# 用 Tween 做挥动旋转动画
	# 向右：-15° → +15° → -15°（向下挥砍）
	# 向左：+15° → -15° → +15°（同样向下挥砍，旋转值取反）
	var swing_out = 0.06 / speed
	var swing_back = 0.24 / speed
	var arc = deg_to_rad(15)

	var tween = swing.create_tween()
	tween.set_parallel(false)

	if facing_right:
		swing.rotation = -arc
		tween.tween_property(swing, "rotation", arc, swing_out).set_ease(Tween.EASE_OUT)
		tween.tween_property(swing, "rotation", -arc, swing_back).set_ease(Tween.EASE_IN)
	else:
		swing.rotation = arc
		tween.tween_property(swing, "rotation", -arc, swing_out).set_ease(Tween.EASE_OUT)
		tween.tween_property(swing, "rotation", arc, swing_back).set_ease(Tween.EASE_IN)

	hit_area.setup(base_damage, caster)

	# 附加到场景
	caster.get_parent().add_child(swing)
	swing.global_position = caster.global_position
