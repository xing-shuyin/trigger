extends Control

@onready var bottom: ProgressBar = $bottom
@onready var top: ProgressBar = $top
@onready var tween1: Tween = create_tween()  # 创建 Tween 节点
@onready var tween2: Tween = create_tween()  # 创建 Tween 节点
@export var character:Character
@export var min_value: float = 0
@export var current_value: float = 100

# 延迟效果的参数
@export var duration: float = 0.3  # 动画持续时间

# 存储目标值
var target_value: float = 100

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	init_value(bottom)
	init_value(top)
	target_value = current_value

func init_value(bar: ProgressBar):
	bar.min_value = min_value
	bar.max_value = character.LIFE
	bar.value = current_value

# 外部调用此方法改变血量
func change(value: float):
	target_value = clamp(value, min_value, character.LIFE)
	
	# 杀死之前的动画，防止冲突
	tween1.kill()
	tween2.kill()
	
	# 重新创建 Tween
	tween1 = create_tween()
	tween2 = create_tween()
	
	# 设置缓动类型，让动画更自然
	#tween.set_ease(Tween.EASE_OUT)
	#tween.set_trans(Tween.TRANS_CUBIC)
	
	# 同时动画两个血条，但速度不同
	tween1.tween_property(bottom, "value", target_value, duration*1.5)
	tween2.tween_property(top, "value", target_value, duration)
	
	# 更新当前值
	current_value = target_value

func _on_button_pressed() -> void:
	change(current_value - 10)
