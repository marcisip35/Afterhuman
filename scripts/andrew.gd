extends CharacterBody2D

@export var speed: float = 200.0
@export var projectile_scene: PackedScene

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(_delta: float) -> void:
	# get_vector limits diagonal input to unit length.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	if direction.x < 0:
		sprite.animation = &"walk_left"
	elif direction.x > 0:
		sprite.animation = &"walk_right"

	if direction.is_zero_approx():
		sprite.stop()
	else:
		sprite.play()


func _fire() -> void:
	var candidates: Array[Node2D] = []
	for zombie in get_tree().get_nodes_in_group(&"living_zombies"):
		if zombie is Node2D and not zombie.is_queued_for_deletion():
			candidates.append(zombie)
	if candidates.is_empty() or not projectile_scene:
		return

	var target: Node2D = candidates.pick_random()
	var shot = projectile_scene.instantiate()
	get_parent().add_child(shot)
	shot.launch(global_position, target.global_position)
