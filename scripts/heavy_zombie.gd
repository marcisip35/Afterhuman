extends "res://scripts/generic_zombie.gd"

@onready var _base_color: Color = sprite.self_modulate


func _play_hurt() -> void:
	sprite.self_modulate = _base_color * Color(1.0, 0.3, 0.3)
	$HurtTimer.start()


func _clear_tint() -> void:
	$HurtTimer.stop()
	sprite.self_modulate = _base_color
