# ExperienceComponent.gd
# 经验与等级系统，实现 Path of Exile 风格的 1-100 级经验曲线
class_name ExperienceComponent
extends Node

# ============ XP表 ============
# XP_TO_NEXT_LEVEL[N] = 从等级 N+1 升到 N+2 所需经验值
# 数据来源: https://poedb.tw/cn/Experience
const XP_TO_NEXT_LEVEL := [
	525, 1235, 2021, 3403, 5002,
	7138, 10053, 13804, 18512, 24297,
	31516, 39878, 50352, 62261, 76465,
	92806, 112027, 133876, 158538, 187025,
	218895, 255366, 295852, 341805, 392470,
	449555, 512121, 583857, 662181, 747411,
	844146, 949053, 1064952, 1192712, 1333241,
	1487491, 1656447, 1841143, 2046202, 2265837,
	2508528, 2776124, 3061734, 3379914, 3723676,
	4099570, 4504444, 4951099, 5430907, 5957868,
	6528910, 7153414, 7827968, 8555414, 9353933,
	10212541, 11142646, 12157041, 13252160, 14441758,
	15731508, 17127265, 18635053, 20271765, 22044909,
	23950783, 26019833, 28261412, 30672515, 33287878,
	36118904, 39163425, 42460810, 46024718, 49853964,
	54008554, 58473753, 63314495, 68516464, 74132190,
	80182477, 86725730, 93748717, 101352108, 109524907,
	118335069, 127813148, 138033822, 149032822, 160890604,
	173648795, 187372170, 202153736, 218041909, 235163399,
	253547862, 273358532, 294631836, 317515914, 0
]

# ============ 属性 ============
var current_level: int = 1
var current_xp: float = 0.0
var total_passive_points: int = 0  # 当前可用的天赋点

# ============ 信号 ============
signal leveled_up(new_level: int, passive_points: int)
signal xp_changed(current_xp: float, xp_to_next: float)

# ============ 公共接口 ============

# 升到下一级所需总经验
func get_xp_to_next_level() -> float:
	if current_level >= 100:
		return 0.0
	return XP_TO_NEXT_LEVEL[current_level - 1]

# 获取升级进度 0.0~1.0
func get_level_progress() -> float:
	var xp_needed = get_xp_to_next_level()
	if xp_needed <= 0:
		return 1.0
	return clampf(current_xp / xp_needed, 0.0, 1.0)

# 获取从1级开始累计的总经验
func get_total_xp() -> float:
	var total: float = 0.0
	for i in range(current_level - 1):
		total += XP_TO_NEXT_LEVEL[i]
	return total + current_xp

# 增加经验值
func gain_xp(amount: float) -> void:
	if current_level >= 100:
		return

	current_xp += amount
	var xp_needed = get_xp_to_next_level()

	while current_xp >= xp_needed and current_level < 100:
		current_xp -= xp_needed
		current_level += 1
		total_passive_points += 1
		leveled_up.emit(current_level, total_passive_points)

		xp_needed = get_xp_to_next_level()
		if xp_needed <= 0:
			current_xp = 0.0
			break

	xp_changed.emit(current_xp, get_xp_to_next_level())
