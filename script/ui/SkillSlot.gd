# SkillSlot.gd — 单个技能格
class_name SkillSlot
extends Control

var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		queue_redraw()

var cooldown_ratio: float = 0.0:
	set(v):
		cooldown_ratio = v
		queue_redraw()

func _draw() -> void:
	var size = get_size()
	var bg_rect = Rect2(0, 0, size.x, size.y)

	# 背景
	draw_rect(bg_rect, Color(0.15, 0.15, 0.15))
	draw_rect(bg_rect, Color(0.3, 0.3, 0.3), false, 1.0)

	# 技能图标
	if icon_texture:
		var tex_size = icon_texture.get_size()
		var scale = minf(size.x / tex_size.x, size.y / tex_size.y)
		var draw_size = tex_size * scale
		var offset = (size - draw_size) * 0.5
		draw_texture_rect(icon_texture, Rect2(offset, draw_size), false)

	# 冷却遮罩
	if cooldown_ratio > 0.0:
		draw_rect(Rect2(0, 0, size.x, size.y * cooldown_ratio),
			Color(0, 0, 0, 0.5))
