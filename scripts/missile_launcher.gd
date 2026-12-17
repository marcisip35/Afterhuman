extends "res://scripts/explosive.gd"

@export_range(1, 2000, 1, "or_greater", "suffix:px/s") var speed: float = 350.0
@export_range(0.01, 10, 0.01, "or_greater", "suffix:s") var lifetime: float = 3.0

var direction: Vector2


func launch(origin: Vector2, destination: Vector2) -> void:
	global_position = origin
	direction = origin.direction_to(destination)
	sprite.rotation = direction.angle()
	sprite.play(&"flight")


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"living_zombies") and not body.is_queued_for_deletion():
		set_deferred("monitoring", false)
		_explode()
