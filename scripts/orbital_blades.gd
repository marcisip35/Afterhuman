extends "res://scripts/swept_weapon.gd"

@export_range(1, 1000, 1, "or_greater", "suffix:HP") var damage := 10
@export_range(10, 300, 1, "suffix:px") var orbit_radius := 100.0
@export_range(0.1, 5, 0.1, "suffix:rev/s") var orbit_speed := 1.0

var phase := 0.0
var _touching := {}
var _previous: Vector2


func _ready() -> void:
	super()
	position = Vector2.from_angle(phase) * orbit_radius
	_previous = global_position


func _physics_process(delta: float) -> void:
	phase = fposmod(phase + TAU * orbit_speed * delta, TAU)
	position = Vector2.from_angle(phase) * orbit_radius
	for enemy in contacts(_previous, global_position):
		var id := enemy.get_instance_id()
		if not _touching.has(id):
			_touching[id] = true
			enemy.take_damage(get_parent().resolve_damage(self))

	# A swept hit may already be over by the end of this step. Only hold
	# contacts still touching the blade, so a return next tick can hit again.
	if not _touching.is_empty():
		_touching.clear()
		for enemy in contacts(global_position, global_position):
			_touching[enemy.get_instance_id()] = true
	_previous = global_position
