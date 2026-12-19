extends CharacterBody2D

signal died

const DAMAGE_NUMBER := preload("res://scenes/floating_damage_number.tscn")

@export var target: Node2D
@export_range(1, 100, 1, "or_greater") var max_health: int = 10
@export_range(1, 100, 1, "or_greater") var contact_damage: int = 5
@export_range(0.01, 10.0, 0.01, "or_greater", "suffix:s") var attack_interval: float = 1.0
@export_range(0, 500, 1, "or_greater") var speed: float = 80.0
# Stop just inside the combined foot collider and player sensor radii.
@export_range(0, 500, 0.25, "or_greater") var stopping_distance: float = 28.25
@export_range(0, 128, 1, "or_greater", "suffix:px") var damage_number_offset: float = 0.0
@export_range(0, 80, 0.5, "or_greater", "suffix:px/s") var facing_deadzone: float = 12.0
@export_range(0, 80, 0.5, "or_greater", "suffix:px/s") var minimum_walk_speed: float = 10.0

var enemy_id: String
var zombie_id: int
var _hurt := false
var _slow_remaining := 0.0
var _speed_factor := 1.0
var _attack_remaining: float = 0.0

@onready var health: int = max_health
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _base_color := sprite.self_modulate


func apply_slow(percent: float, duration: float) -> void:
	if health <= 0:
		return
	_slow_remaining = duration
	_speed_factor = 1.0 - clampf(percent / 100.0, 0.0, 1.0)
	_refresh_tint()


func _refresh_tint() -> void:
	sprite.self_modulate = _base_color * Color(0.55, 0.85, 1.0) if _slow_remaining > 0 else _base_color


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

	# Attack modifiers are already resolved. Only health is capped by remaining HP.
	health = maxi(0, health - amount)

	# Capture the hit now, then add the effect outside the physics callback.
	var number := DAMAGE_NUMBER.instantiate()
	number.amount = amount
	number.impact_position = global_position
	number.start_height += damage_number_offset
	get_parent().add_child.call_deferred(number)

	if health > 0:
		_play_hurt()
		return

	_slow_remaining = 0.0
	_refresh_tint()
	set_physics_process(false)
	remove_from_group(&"living_zombies")
	$CollisionShape2D.set_deferred("disabled", true)
	_play_one_shot(&"die_left" if sprite.animation.ends_with("_left") else &"die_right")
	died.emit()


func _play_hurt() -> void:
	_hurt = true
	_play_one_shot(&"hurt_left" if sprite.animation.ends_with("_left") else &"hurt_right")


func _play_one_shot(animation: StringName) -> void:
	velocity = Vector2.ZERO
	sprite.stop()
	sprite.play(animation)


func _on_animation_finished() -> void:
	if health == 0:
		queue_free()
		return

	sprite.animation = &"walk_left" if sprite.animation == &"hurt_left" else &"walk_right"
	sprite.stop()
	_hurt = false


func _physics_process(delta: float) -> void:
	# Generic hurt interrupts pursuit, but the status clock keeps running.
	if not _hurt:
		_pursue(delta)
	if _slow_remaining > 0:
		_slow_remaining = maxf(0.0, _slow_remaining - delta)
		if is_zero_approx(_slow_remaining):
			_slow_remaining = 0.0
			_speed_factor = 1.0
			_refresh_tint()


func _pursue(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		_stop()
		return

	var offset := target.global_position - global_position
	var remaining := offset.length() - stopping_distance
	if remaining <= 0.001 or speed <= 0.0:
		_stop()
		return

	# Limit the final step so the zombie stops at the requested distance.
	velocity = offset.normalized() * minf(speed * _speed_factor, remaining / delta)
	var pursuit_x := velocity.x
	move_and_slide()

	_update_animation(get_real_velocity(), pursuit_x)


func _update_animation(movement: Vector2, pursuit_x: float = 0.0) -> void:
	# Heavy hurt frames play over uninterrupted pursuit.
	if sprite.animation.begins_with("hurt_"):
		return
	# Small collision corrections in a crowd shouldn't trigger steps or turns.
	if movement.length() <= minimum_walk_speed:
		if sprite.is_playing():
			sprite.stop()
		return

	var facing := sprite.animation
	# Crowd corrections can exceed the deadzone even when pursuit hasn't turned.
	if movement.x < -facing_deadzone and pursuit_x < -facing_deadzone:
		facing = &"walk_left"
	elif movement.x > facing_deadzone and pursuit_x > facing_deadzone:
		facing = &"walk_right"
	if not sprite.is_playing() or sprite.animation != facing:
		sprite.play(facing)


func _stop() -> void:
	velocity = Vector2.ZERO
	_update_animation(Vector2.ZERO)
