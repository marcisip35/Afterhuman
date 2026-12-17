extends CharacterBody2D

signal died

const DAMAGE_NUMBER := preload("res://scenes/floating_damage_number.tscn")

@export var target: Node2D
@export_range(1, 100, 1, "or_greater") var max_health: int = 20
@export_range(1, 100, 1, "or_greater") var contact_damage: int = 10
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var attack_interval: float = 1.0
@export_range(0, 500, 1, "or_greater") var speed: float = 80.0
# Stop just inside Andrew's contact sensor (28.5 px combined radius).
@export_range(0, 500, 0.25, "or_greater") var stopping_distance: float = 28.25
@export_range(0, 80, 0.5, "or_greater", "suffix:px/s") var facing_deadzone: float = 12.0
@export_range(0, 80, 0.5, "or_greater", "suffix:px/s") var minimum_walk_speed: float = 10.0

var zombie_id: int
var _attack_remaining: float = 0.0

@onready var health: int = max_health
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func attack_on_contact(player: Node2D, delta: float) -> void:
	if health <= 0:
		return

	_attack_remaining = maxf(0.0, _attack_remaining - delta)
	if is_zero_approx(_attack_remaining):
		_attack_remaining = attack_interval
		player.take_damage(contact_damage, zombie_id)


func end_contact() -> void:
	_attack_remaining = 0.0


func take_damage(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return

	var previous_health := health
	health = maxi(0, health - amount)

	# Capture the hit now, then add the effect outside the physics callback.
	var number := DAMAGE_NUMBER.instantiate()
	number.amount = previous_health - health
	number.impact_position = global_position
	get_parent().add_child.call_deferred(number)

	velocity = Vector2.ZERO
	# Suspend pursuit until the one-shot animation finishes.
	set_physics_process(false)
	var left := sprite.animation.ends_with("_left")
	sprite.stop()
	if health > 0:
		sprite.play(&"hurt_left" if left else &"hurt_right")
		return

	remove_from_group(&"living_zombies")
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.play(&"die_left" if left else &"die_right")
	died.emit()


func _on_animation_finished() -> void:
	if health == 0:
		queue_free()
		return

	sprite.animation = &"walk_left" if sprite.animation == &"hurt_left" else &"walk_right"
	sprite.stop()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		_stop()
		return

	var offset := target.global_position - global_position
	var remaining := offset.length() - stopping_distance
	if remaining <= 0.001 or speed <= 0.0:
		_stop()
		return

	# Limit the final step so the zombie stops at the requested distance.
	velocity = offset.normalized() * minf(speed, remaining / delta)
	move_and_slide()

	_update_animation(get_real_velocity())


func _update_animation(movement: Vector2) -> void:
	# Small collision corrections in a crowd shouldn't trigger steps or turns.
	if movement.length() <= minimum_walk_speed:
		if sprite.is_playing():
			sprite.stop()
		return

	var facing := sprite.animation
	if movement.x < -facing_deadzone:
		facing = &"walk_left"
	elif movement.x > facing_deadzone:
		facing = &"walk_right"
	if not sprite.is_playing() or sprite.animation != facing:
		sprite.play(facing)


func _stop() -> void:
	velocity = Vector2.ZERO
	_update_animation(Vector2.ZERO)
