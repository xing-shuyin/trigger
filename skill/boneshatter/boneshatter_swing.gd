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
		var dealt = body.take_damage(damage, "PHYSICAL", false)
		_consumed = true

		# === 打击感：顿帧 + 震屏 ===
		_hit_stop(0.05)
		_screen_shake(2.0, 0.12)

		if hit_callback.is_valid():
			hit_callback.call()

# 顿帧：暂停场景，用 PROCESS_MODE_ALWAYS 的计时器恢复
func _hit_stop(duration: float) -> void:
	get_tree().paused = true
	var t = Timer.new()
	t.wait_time = duration
	t.one_shot = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.timeout.connect(func():
		get_tree().paused = false
		t.queue_free()
	)
	add_child(t)
	t.start()

# 震屏：给 Camera2D 添加一个短暂的速度抖动
func _screen_shake(intensity: float, duration: float) -> void:
	var cam = get_viewport().get_camera_2d()
	if not cam or not cam is Camera2D:
		return
	# 利用 Camera2D 的 offset 做位移抖动
	var orig = cam.offset
	var tween = cam.create_tween()
	# 每 0.02s 随机抖动一次，持续 duration
	for i in range(int(duration / 0.02)):
		var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		tween.tween_property(cam, "offset", orig + offset, 0.02)
	tween.tween_property(cam, "offset", orig, 0.02)
	tween.set_parallel(false)

func _on_timer_timeout() -> void:
	get_parent().queue_free()
