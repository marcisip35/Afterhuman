extends Node2D

@export_range(1, 100, 1, "or_greater") var damage: int = 10
@export_range(1, 256, 1, "or_greater", "suffix:px") var explosion_radius: float = 64.0

var _exploded := false
var damage_resolver: Callable

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func set_blast_radius(radius: float) -> void:
	if not _exploded:
		explosion_radius = radius


func _explode() -> void:
	# Several bodies can enter a missile's area in the same physics tick.
	if _exploded or is_queued_for_deletion():
		return
	_exploded = true
	set_physics_process(false)

	sprite.position = Vector2.ZERO
	sprite.rotation = 0.0
	sprite.speed_scale = 1.0
	sprite.z_index = 1
	var frame_size := sprite.sprite_frames.get_frame_texture(&"explode", 0).get_size()
	sprite.scale = Vector2.ONE * (2.0 * explosion_radius) / frame_size
	sprite.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)
	sprite.play(&"explode")

	# Sample ground positions once, independently of colliders and visual frames.
	var resolved: int = damage_resolver.call() if damage_resolver.is_valid() else damage
	var radius_squared := explosion_radius * explosion_radius
	for enemy in get_tree().get_nodes_in_group(&"living_zombies"):
		if not enemy is Node2D or enemy.is_queued_for_deletion():
			continue
		if global_position.distance_squared_to(enemy.global_position) <= radius_squared:
			enemy.take_damage(resolved)
