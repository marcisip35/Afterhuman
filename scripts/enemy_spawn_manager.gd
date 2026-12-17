extends Node2D

const FOOT_RADIUS := 18.0
const ENEMY_CLEARANCE := 64.0
const SPRITE_MARGIN := 64.0

@export var enemy_scene: PackedScene
@export var heavy_enemy_scene: PackedScene
@export_range(0, 100, 1, "or_greater") var generic_weight: int = 75
@export_range(0, 100, 1, "or_greater") var heavy_weight: int = 25
@export var target: Node2D
@export var schedule: SpawnSchedule
@export var drops: DropManager
@export_range(0, 100, 1, "or_greater") var target_population := 4

@export_group("Distribution")
@export_range(0.01, 5, 0.01, "suffix:s") var replenish_interval := 0.08
@export_range(64, 2000, 1, "or_greater", "suffix:px") var minimum_distance := 320.0
@export_range(0, 1000, 1, "or_greater", "suffix:px") var spawn_depth := 420.0
@export_range(64, 4000, 1, "or_greater", "suffix:px") var recycle_distance := 1400.0

var spawn_bounds: Rect2
var _next_zombie_id := 1
var _spawn_wait := 0.0
var _recycle_wait := 0.0
var _angle := randf() * TAU
var _obstacle_query := PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	var footprint := CircleShape2D.new()
	footprint.radius = FOOT_RADIUS
	_obstacle_query.shape = footprint
	_obstacle_query.collision_mask = 4 # Environment
	for enemy in get_parent().get_children():
		if enemy.is_in_group(&"living_zombies"):
			_register(enemy)


func heavy_percentage() -> float:
	var total := generic_weight + heavy_weight
	return 100.0 * heavy_weight / total if total > 0 else 0.0


func set_heavy_percentage(percent: int) -> void:
	heavy_weight = clampi(percent, 0, 100)
	generic_weight = 100 - heavy_weight


func _pick_enemy_scene() -> PackedScene:
	return schedule.choose(enemy_scene, heavy_enemy_scene, generic_weight, heavy_weight)


func _register(enemy: Node2D) -> void:
	enemy.zombie_id = _next_zombie_id
	_next_zombie_id += 1
	enemy.died.connect(func(): drops.roll(enemy.global_position))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not enemy_scene or not spawn_bounds.has_area():
		return
	_spawn_wait -= delta
	_recycle_wait -= delta
	var desired := maxi(0, target_population)
	var count := get_tree().get_node_count_in_group(&"living_zombies")
	if count > desired:
		var living := get_tree().get_nodes_in_group(&"living_zombies")
		for i in range(desired, count):
			living[i].remove_from_group(&"living_zombies")
			living[i].queue_free()
		return

	var replenish := count < desired and _spawn_wait <= 0.0
	if not replenish and (_recycle_wait > 0.0 or count == 0):
		return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var hidden_edge := view.grow(SPRITE_MARGIN)
	if replenish:
		_spawn_wait = replenish_interval
		var point := _spawn_position(hidden_edge, false)
		if point.is_finite():
			var enemy := _pick_enemy_scene().instantiate()
			enemy.target = target
			_register(enemy)
			enemy.position = get_parent().to_local(point)
			get_parent().add_child(enemy, true)

	if _recycle_wait <= 0.0:
		_recycle_wait = 0.1
		for enemy in get_tree().get_nodes_in_group(&"living_zombies"):
			if hidden_edge.has_point(enemy.global_position):
				continue
			if target.global_position.distance_squared_to(enemy.global_position) <= recycle_distance ** 2:
				continue
			var point := _spawn_position(hidden_edge, true)
			if point.is_finite():
				enemy.global_position = point
				enemy.reset_physics_interpolation()
				_recycle_wait = 0.0
			break


func _spawn_position(edge: Rect2, recycling: bool) -> Vector2:
	var origin := target.global_position
	# Rotate successive attempts by the golden angle with jitter to avoid clumps.
	for attempt in 48:
		_angle = fposmod(_angle + 2.39996323, TAU)
		var direction := Vector2.from_angle(_angle + randf_range(-0.35, 0.35))
		var distance := minimum_distance
		if edge.has_point(origin):
			# Exit the padded camera rectangle along the ray from the player's feet.
			var exit := INF
			for axis in 2:
				if not is_zero_approx(direction[axis]):
					var side := edge.end[axis] if direction[axis] > 0 else edge.position[axis]
					exit = minf(exit, (side - origin[axis]) / direction[axis])
			distance = maxf(distance, exit + 1.0)
		var point := origin + direction * (distance + randf() * spawn_depth)
		if edge.has_point(point) or (recycling and origin.distance_to(point) >= recycle_distance):
			continue
		if _is_clear(point):
			return point

	# Crowded rings and small maps may require a wider search.
	var best := Vector2.INF
	var farthest := 0.0
	for attempt in 48:
		var point := spawn_bounds.position + Vector2(randf(), randf()) * spawn_bounds.size
		var distance := origin.distance_to(point)
		if (recycling and distance >= recycle_distance) or not _is_clear(point):
			continue
		if not edge.has_point(point):
			return point
		if not recycling and distance > farthest:
			best = point
			farthest = distance
	return best


func _is_clear(point: Vector2) -> bool:
	if not spawn_bounds.has_point(point) or point.distance_to(target.global_position) < minimum_distance:
		return false
	_obstacle_query.transform = Transform2D(0.0, point)
	if not get_world_2d().direct_space_state.intersect_shape(_obstacle_query, 1).is_empty():
		return false
	for enemy in get_tree().get_nodes_in_group(&"living_zombies"):
		if point.distance_squared_to(enemy.global_position) < ENEMY_CLEARANCE ** 2:
			return false
	return true
