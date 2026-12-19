extends "res://scripts/swept_weapon.gd"

@export_range(1, 1000, 1, "or_greater", "suffix:HP") var damage := 10
@export_range(1, 5000, 1, "or_greater", "suffix:px/s") var speed := 900.0
@export_range(1, 3000, 1, "or_greater", "suffix:px") var attack_range := 600.0
@export_range(0.01, 10, 0.01, "or_greater", "suffix:s") var lifetime := 3.0

var damage_resolver: Callable
var _direction: Vector2
var _remaining := INF
var _hit := {}


func activate(player: Node2D) -> void:
	global_position = player.global_position
	var target: Node2D = player.nearest_enemy(attack_range)
	if not target:
		queue_free()
		return
	damage_resolver = player.projectile_damage(self)
	_direction = global_position.direction_to(target.global_position)
	if _direction.is_zero_approx():
		_direction = Vector2.RIGHT
	rotation = _direction.angle()
	var world_map := get_tree().get_first_node_in_group(&"world_map")
	if world_map:
		var bounds: Rect2 = world_map.bounds
		for axis in 2:
			if not is_zero_approx(_direction[axis]):
				var edge := bounds.end[axis] if _direction[axis] > 0 else bounds.position[axis]
				_remaining = minf(_remaining, (edge - global_position[axis]) / _direction[axis])


func _physics_process(delta: float) -> void:
	var start := global_position
	var distance := minf(speed * minf(delta, lifetime), _remaining)
	global_position += _direction * distance
	for enemy in contacts(start, global_position):
		var id := enemy.get_instance_id()
		if not _hit.has(id):
			_hit[id] = true
			enemy.take_damage(damage_resolver.call())
	_remaining -= distance
	lifetime -= delta
	if _remaining <= 0.0 or lifetime <= 0.0 or is_zero_approx(lifetime):
		queue_free()
