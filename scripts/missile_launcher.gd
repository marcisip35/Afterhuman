extends "res://scripts/explosive.gd"

@export_range(1, 2000, 1, "or_greater", "suffix:px/s") var speed: float = 350.0
@export_range(0.01, 10, 0.01, "or_greater", "suffix:s") var max_flight_time: float = 3.0

var direction: Vector2
var _remaining: float


func launch(origin: Vector2, destination: Vector2) -> void:
	global_position = origin
	direction = origin.direction_to(destination)
	_remaining = max_flight_time
	# A straight path lets us cap travel at the first map edge without overshooting.
	var world_map := get_tree().get_first_node_in_group(&"world_map")
	if world_map:
		var bounds: Rect2 = world_map.bounds
		for axis in 2:
			var velocity := direction[axis] * speed
			if velocity == 0.0:
				continue
			var edge := bounds.end[axis] if velocity > 0.0 else bounds.position[axis]
			_remaining = minf(_remaining, maxf(0.0, (edge - origin[axis]) / velocity))
	sprite.rotation = direction.angle()
	sprite.play(&"flight")


func _physics_process(delta: float) -> void:
	global_position += direction * speed * minf(delta, _remaining)
	_remaining -= delta
	if _remaining <= 0.0 or is_zero_approx(_remaining):
		_explode()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"living_zombies") and not body.is_queued_for_deletion():
		_explode()


func _explode() -> void:
	set_deferred("monitoring", false)
	super._explode()
