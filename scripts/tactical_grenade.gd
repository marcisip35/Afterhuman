extends "res://scripts/explosive.gd"

@export_range(0.01, 10, 0.01, "or_greater", "suffix:s") var fuse_time: float = 2.0
@export_range(1, 8, 0.1, "or_greater") var final_blink_multiplier: float = 4.0

var _elapsed := 0.0


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= fuse_time or is_equal_approx(_elapsed, fuse_time):
		_explode()
	else:
		sprite.speed_scale = lerpf(1.0, final_blink_multiplier, _elapsed / fuse_time)
