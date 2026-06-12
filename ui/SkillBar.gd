# SkillBar.gd — 3×3 技能栏(右下角)
class_name SkillBar
extends Control

var slots: Array[SkillSlot] = []

func _ready() -> void:
	var cols = 3
	var rows = 3
	var slot_size = Vector2(18, 18)
	var gap = 2

	for i in range(9):
		var slot = SkillSlot.new()
		slot.name = "Slot%d" % (i + 1)
		var col = i % cols
		var row = i / cols
		slot.position = Vector2(col * (slot_size.x + gap), row * (slot_size.y + gap))
		slot.custom_minimum_size = slot_size
		slot.size = slot_size
		add_child(slot)
		slots.append(slot)

func equip_skill(slot_index: int, icon: Texture2D) -> void:
	if slot_index >= 0 and slot_index < slots.size():
		slots[slot_index].icon_texture = icon
