extends User

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

var _anim_locked := false

func _update_facing(dir_x: float) -> void:
	animated_sprite_2d.flip_h = dir_x < 0

func _update_animation() -> void:
	match current_state_name:
		"idle":
			_set_anim("idle")
			_anim_locked = false
		"move":
			_set_anim("move")
			_anim_locked = false
		"skill":
			_set_anim("idle")
		"stun":
			_set_anim("idle")
		"dead":
			_set_anim("die")

func _set_anim(name: String) -> void:
	if _anim_locked:
		return
	if animated_sprite_2d.animation == name and animated_sprite_2d.is_playing():
		return
	animated_sprite_2d.play(name)
	if name == "die":
		_anim_locked = true
