# HUD.gd — 主 HUD (CanvasLayer)
class_name HUD
extends CanvasLayer

var player: User
var hp_orb: Orb
var mana_orb: Orb
var es_orb: Orb
var xp_bar: XpBar
var skill_bar: SkillBar
var level_label: Label
var charge_label: Label

func init(p: User) -> void:
	player = p
	_build()
	_connect_signals()

func _build() -> void:
	# HP orb (左上)
	hp_orb = Orb.new()
	hp_orb.name = "HPOrb"
	hp_orb.position = Vector2i(4, 4)
	hp_orb.custom_minimum_size = Vector2i(22, 22)
	hp_orb.size = Vector2i(22, 22)
	hp_orb.fill_color = Color(0.75, 0.15, 0.15)
	hp_orb.border_color = Color(0.35, 0.1, 0.1)
	add_child(hp_orb)

	# Mana orb (HP下面)
	mana_orb = Orb.new()
	mana_orb.name = "ManaOrb"
	mana_orb.position = Vector2i(4, 28)
	mana_orb.custom_minimum_size = Vector2i(22, 22)
	mana_orb.size = Vector2i(22, 22)
	mana_orb.fill_color = Color(0.2, 0.4, 0.8)
	mana_orb.border_color = Color(0.1, 0.2, 0.4)
	add_child(mana_orb)

	# 等级文字 (HP右方)
	level_label = Label.new()
	level_label.name = "LevelLabel"
	level_label.position = Vector2i(28, 6)
	level_label.add_theme_font_size_override("font_size", 8)
	level_label.text = "Lv.1"
	add_child(level_label)

	# XP bar (底部)
	xp_bar = XpBar.new()
	xp_bar.name = "XPBar"
	xp_bar.position = Vector2i(0, 176)
	xp_bar.custom_minimum_size = Vector2i(320, 4)
	xp_bar.size = Vector2i(320, 4)
	add_child(xp_bar)

	# 技能栏 (右下)
	skill_bar = SkillBar.new()
	skill_bar.name = "SkillBar"
	skill_bar.position = Vector2i(320 - 62, 180 - 62)
	add_child(skill_bar)

	# 充能球指示 (右上)
	charge_label = Label.new()
	charge_label.name = "ChargeLabel"
	charge_label.position = Vector2i(175, 4)
	charge_label.add_theme_font_size_override("font_size", 7)
	charge_label.text = ""
	add_child(charge_label)

func _connect_signals() -> void:
	if not player:
		return

	if player.stats_component:
		player.stats_component.life_changed.connect(_on_life_changed)
		player.stats_component.mana_changed.connect(_on_mana_changed)
		player.stats_component.energy_shield_changed.connect(_on_es_changed)
		_on_life_changed(player.stats_component.current_life, player.stats_component.final_life)
		_on_mana_changed(player.stats_component.current_mana, player.stats_component.base_stats.base_mana if player.stats_component.base_stats else 50.0)
		_on_es_changed(player.stats_component.current_energy_shield, player.stats_component.final_energy_shield)

	if player.experience_component:
		player.experience_component.xp_changed.connect(_on_xp_changed)
		player.experience_component.leveled_up.connect(_on_leveled_up)

	if player.charge_component:
		player.charge_component.charge_gained.connect(_update_charge_display)
		player.charge_component.charge_lost.connect(_update_charge_display)
		_update_charge_display()

func _on_life_changed(current: float, max_v: float) -> void:
	hp_orb.set_values(current, max_v)

func _on_mana_changed(current: float, max_v: float) -> void:
	mana_orb.set_values(current, max_v)

func _on_es_changed(current: float, max_v: float) -> void:
	if es_orb:
		es_orb.set_values(current, max_v)

func _on_xp_changed(current: float, needed: float) -> void:
	xp_bar.ratio = current / needed if needed > 0 else 1.0

func _on_leveled_up(new_level: int, _points: int) -> void:
	level_label.text = "Lv.%d" % new_level

func equip_skill_icon(slot: int, tex: Texture2D) -> void:
	skill_bar.equip_skill(slot, tex)

func _update_charge_display(_a = null, _b = 0, _c = 0) -> void:
	if not charge_label or not player.charge_component:
		return
	var texts: Array[String] = []
	var cc = player.charge_component
	var e = cc.get_charge_count(ChargeComponent.ChargeType.ENDURANCE)
	var f = cc.get_charge_count(ChargeComponent.ChargeType.FRENZY)
	var p = cc.get_charge_count(ChargeComponent.ChargeType.POWER)
	if e > 0: texts.append("E:%d" % e)
	if f > 0: texts.append("F:%d" % f)
	if p > 0: texts.append("P:%d" % p)
	charge_label.text = "   ".join(texts)
