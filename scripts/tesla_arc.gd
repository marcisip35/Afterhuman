extends AnimatedSprite2D

@export_range(1, 2000, 1, "or_greater", "suffix:px") var attack_range := 480.0
@export_range(0, 1000, 1, "or_greater", "suffix:HP") var damage := 40

var _source: Node2D
var _target: Node2D
var _endpoint: Vector2


func activate(player: Node2D) -> void:
	_target = player.nearest_enemy(attack_range)
	if not _target:
		queue_free()
		return

	_source = player
	_update_arc()
	play(&"attack")
	_target.take_damage(player.resolve_damage(self))


func _process(_delta: float) -> void:
	_update_arc()


func _update_arc() -> void:
	if not is_instance_valid(_source):
		queue_free()
		return
	var start := _source.global_position + Vector2.UP * 20.0
	if is_instance_valid(_target):
		_endpoint = _target.global_position + Vector2.UP * 20.0
	var span := _endpoint - start
	global_position = start + span * 0.5
	rotation = span.angle()
	scale.x = span.length() / 64.0
