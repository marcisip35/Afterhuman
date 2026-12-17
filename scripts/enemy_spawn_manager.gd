extends Node2D

const SPAWN_CLEARANCE := 64.0

@export var enemy_scene: PackedScene
@export var heavy_enemy_scene: PackedScene
@export_range(0, 100, 1, "or_greater") var generic_weight: int = 75
@export_range(0, 100, 1, "or_greater") var heavy_weight: int = 25
@export var target: Node2D
@export_range(0, 100, 1, "or_greater") var target_population: int = 4:
	set(value):
		target_population = maxi(0, value)
		if is_node_ready():
			_sync_population.call_deferred()

var spawn_bounds: Rect2
var _next_zombie_id: int = 1
var _retry_pending := false


func _ready() -> void:
	for enemy in get_parent().get_children():
		if enemy.is_in_group(&"living_zombies"):
			_register(enemy)
	# Wait for sibling controls to restore the session before the first roll.
	if not get_parent().is_node_ready():
		await get_parent().ready
	_sync_population()


func heavy_percentage() -> float:
	var total := generic_weight + heavy_weight
	return 100.0 * heavy_weight / total if total > 0 else 0.0


func set_heavy_percentage(percent: int) -> void:
	heavy_weight = clampi(percent, 0, 100)
	generic_weight = 100 - heavy_weight


func _pick_enemy_scene() -> PackedScene:
	var total := generic_weight + heavy_weight
	if heavy_enemy_scene and total > 0 and randi_range(1, total) <= heavy_weight:
		return heavy_enemy_scene
	return enemy_scene


func _register(enemy: Node2D) -> void:
	enemy.zombie_id = _next_zombie_id
	_next_zombie_id += 1
	enemy.died.connect(_sync_population, CONNECT_DEFERRED)


func _sync_population() -> void:
	if not is_instance_valid(target) or not enemy_scene or not spawn_bounds.has_area():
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
		var point := _spawn_position()
		if not point.is_finite():
			# A small or crowded map may have no safe space until characters move.
			if not _retry_pending:
				_retry_pending = true
				get_tree().create_timer(1.0).timeout.connect(_retry_spawn)
			return
		var enemy := _pick_enemy_scene().instantiate()
		enemy.target = target
		_register(enemy)
		enemy.position = get_parent().to_local(point)
		get_parent().add_child(enemy, true)


func _retry_spawn() -> void:
	_retry_pending = false
	_sync_population()


func _spawn_position() -> Vector2:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var edge := view.grow(SPAWN_CLEARANCE)
	for attempt in 32:
		var point := edge.position + Vector2(randf(), randf()) * edge.size
		var axis := randi_range(0, 1)
		point[axis] = edge.position[axis] if randf() < 0.5 else edge.end[axis]
		if spawn_bounds.has_point(point) and _is_clear(point):
			return point

	# Prefer offscreen space. If the whole map is visible, use a clear point far from the player.
	var best := Vector2.INF
	var farthest := -1.0
	for attempt in 32:
		var point := spawn_bounds.position + Vector2(randf(), randf()) * spawn_bounds.size
		if not _is_clear(point):
			continue
		if not edge.has_point(point):
			return point
		var distance := point.distance_squared_to(target.global_position)
		if distance > farthest:
			best = point
			farthest = distance
	return best


func _is_clear(point: Vector2) -> bool:
	for child in get_parent().get_children():
		if child is CharacterBody2D and point.distance_to(child.global_position) < SPAWN_CLEARANCE:
			return false
	return true
