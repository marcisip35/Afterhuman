extends Node2D

const SPAWN_CLEARANCE := 64.0

@export var enemy_scene: PackedScene
@export var target: Node2D
@export_range(0, 100, 1, "or_greater") var target_population: int = 4:
	set(value):
		target_population = maxi(0, value)
		if is_node_ready():
			_sync_population.call_deferred()

var _next_zombie_id: int = 1


func _ready() -> void:
	# Keep the starting positions authored in the test scene.
	for enemy in get_parent().get_children():
		if enemy.is_in_group(&"living_zombies"):
			_register(enemy)
	_sync_population.call_deferred()


func _register(enemy: Node2D) -> void:
	enemy.zombie_id = _next_zombie_id
	_next_zombie_id += 1
	enemy.died.connect(_sync_population, CONNECT_DEFERRED)


func _sync_population() -> void:
	if not is_instance_valid(target) or not enemy_scene:
		return

	# Recount after physics using the latest target, even if several enemies died.
	var count := 0
	for enemy in get_parent().get_children():
		if not enemy.is_in_group(&"living_zombies"):
			continue
		if count >= target_population:
			# Retire excess enemies without damage, death effects or replacements.
			enemy.remove_from_group(&"living_zombies")
			enemy.queue_free()
			continue
		count += 1

	for i in range(count, target_population):
		var enemy := enemy_scene.instantiate()
		enemy.target = target
		_register(enemy)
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
