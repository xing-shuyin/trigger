# Orb.gd — 圆形血/蓝球(PoE风格径向填充)
class_name Orb
extends Control

@export var fill_color: Color = Color(0.8, 0.15, 0.15)
@export var bg_color: Color = Color(0.12, 0.12, 0.12)
@export var border_color: Color = Color(0.3, 0.3, 0.3)
@export var label: String = ""

var ratio: float = 1.0:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()

func _draw() -> void:
	var size = minf(get_size().x, get_size().y)
	var center = Vector2(size, size) * 0.5
	var r = size * 0.5

	# 背景圆
	draw_circle(center, r, bg_color)
	# 边框
	draw_arc(center, r - 0.5, 0, TAU, 16, border_color, 1.0)

	if ratio <= 0.0:
		return

	# 扇形填充(从12点钟方向顺时针)
	var inner_r = r - 1.5
	var points: PackedVector2Array = [center]
	var segs = 16
	var start_a = -PI / 2.0
	var end_a = start_a + ratio * TAU

	for i in range(segs + 1):
		var a = start_a + (end_a - start_a) * (float(i) / segs)
		points.append(center + Vector2(cos(a), sin(a)) * inner_r)

	draw_polygon(points, [fill_color])

func set_values(current: float, max_v: float) -> void:
	ratio = current / max_v if max_v > 0 else 0.0
