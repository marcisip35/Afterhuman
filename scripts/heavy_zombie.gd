extends "res://scripts/generic_zombie.gd"

func _play_hurt() -> void:
	# Heavy A has only the original flash. Later sheets also include hurt frames.
	var hurt := &"hurt_left" if sprite.animation.ends_with("_left") else &"hurt_right"
	if sprite.sprite_frames.has_animation(hurt):
		sprite.stop()
		sprite.play(hurt)
	$HurtTimer.start()
	_refresh_tint()


func _refresh_tint() -> void:
	if not $HurtTimer.is_stopped():
		sprite.self_modulate = _base_color * Color(1.0, 0.3, 0.3)
	else:
		super._refresh_tint()


func _clear_tint() -> void:
	$HurtTimer.stop()
	_refresh_tint()
