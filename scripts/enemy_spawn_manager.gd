extends Node2D

const SPAWN_CLEARANCE := 64.0

@export var enemy_scene: PackedScene
@export var target: Node2D
@export_range(0, 100, 1, "or_greater") var target_population: int = 4


func _ready() -> void:
	# Keep the starting positions authored in the test scene.
	var count := 0
	for enemy in get_parent().get_children():
		if not enemy.is_in_group(&"living_zombies"):
			continue
		if count >= target_population:
			enemy.remove_from_group(&"living_zombies")
			enemy.queue_free()
			continue
		enemy.died.connect(_refill, CONNECT_DEFERRED)
		count += 1
	_refill.call_deferred()


func _refill() -> void:
	if not is_instance_valid(target) or not enemy_scene:
		return

	# Recount after physics so simultaneous deaths cannot overfill the scene.
	var count := 0
	for child in get_parent().get_children():
		if child.is_in_group(&"living_zombies"):
			count += 1
	for i in range(count, target_population):
		var enemy := enemy_scene.instantiate()
		enemy.target = target
		enemy.died.connect(_refill, CONNECT_DEFERRED)
		enemy.position = get_parent().to_local(_spawn_position())
		get_parent().add_child(enemy, true)


func _spawn_position() -> Vector2:
	var view := get_viewport_rect()
	var to_world := get_canvas_transform().affine_inverse()
	var center := to_world * view.get_center()
	var radius := center.distance_to(to_world * view.end) + SPAWN_CLEARANCE
	var direction := Vector2.from_angle(randf() * TAU)
	var point := center + direction * radius
	# Check siblings directly, including replacements added this same frame.
	while not _is_clear(point):
		point += direction * SPAWN_CLEARANCE
	return point


func _is_clear(point: Vector2) -> bool:
	for child in get_parent().get_children():
		if child is CharacterBody2D and point.distance_to(child.global_position) < SPAWN_CLEARANCE:
			return false
	return true
