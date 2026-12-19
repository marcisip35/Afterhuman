extends AnimatedSprite2D

@export_range(1, 64, 1, "suffix:px") var hit_radius := 4.0

var _capsule := CapsuleShape2D.new()
var _query := PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	# Queries use world coordinates, so apply the scene's uniform sprite scale once.
	_capsule.radius = hit_radius * scale.x
	_query.shape = _capsule
	_query.collision_mask = 2 # Zombie bodies


# A capsule covers the entire path of the circular contact point this tick.
func contacts(start: Vector2, finish: Vector2) -> Array[Node2D]:
	var enemies: Array[Node2D] = []
	var span := finish - start
	_capsule.height = span.length() + _capsule.radius * 2.0
	_query.transform = Transform2D(span.angle() + PI / 2, start + span * 0.5)
	var limit := get_tree().get_node_count_in_group(&"living_zombies")
	if limit > 0:
		for hit in get_world_2d().direct_space_state.intersect_shape(_query, limit + 32):
			var body: Node2D = hit.collider
			if body.is_in_group(&"living_zombies") and not body.is_queued_for_deletion():
				enemies.append(body)
	return enemies
