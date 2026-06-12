# XpBar.gd — 底部经验条
class_name XpBar
extends Control

@export var fill_color: Color = Color(0.3, 0.7, 1.0)
@export var bg_color: Color = Color(0.1, 0.1, 0.1)

var ratio: float = 0.0:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()

func _draw() -> void:
	var w = get_size().x
	var h = get_size().y

	# 背景
	draw_rect(Rect2(0, 0, w, h), bg_color)
	# 填充
	if ratio > 0.0:
		draw_rect(Rect2(0, 0, w * ratio, h), fill_color)
