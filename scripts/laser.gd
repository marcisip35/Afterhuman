extends Area2D

@export_range(1, 2000, 1, "or_greater") var speed: float = 500.0
@export_range(0.01, 10, 0.01, "or_greater") var lifetime: float = 3.0
@export_range(1, 100, 1, "or_greater") var damage: int = 10

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction: Vector2
var damage_resolver: Callable


func launch(origin: Vector2, destination: Vector2) -> void:
	global_position = origin
	direction = origin.direction_to(destination)
	if direction.x < 0:
		sprite.play(&"left")
		sprite.rotation = Vector2.LEFT.angle_to(direction)
	else:
		sprite.play(&"right")
		sprite.rotation = direction.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	# Multiple overlaps can arrive before the queued projectile is freed.
	if is_queued_for_deletion() or not body.is_in_group(&"living_zombies"):
		return
	queue_free()
	body.take_damage(damage_resolver.call() if damage_resolver.is_valid() else damage)
