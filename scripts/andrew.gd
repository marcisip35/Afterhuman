extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal died
signal death_animation_finished

const HURT_TINT := Color(1.0, 0.3, 0.3)
const HURT_TINT_DURATION := 0.15
const SPEED_BOOTS_MULTIPLIER := 1.1

@export var speed: float = 200.0
@export_range(1, 1000, 1, "or_greater") var max_health: int = 100
@export var health_bar_size := Vector2i(32, 4)
@export var log_damage: bool = true

@export_group("Passives")
@export var bio_healing_enabled := false
@export var mechanical_enhancements_enabled := false
# Older scene overrides and scripts share the same flag.
var weapons_enhancements_enabled: bool:
	get:
		return mechanical_enhancements_enabled
	set(value):
		mechanical_enhancements_enabled = value
@export var speed_boots_enabled := false:
	set(enabled):
		if enabled == speed_boots_enabled:
			return
		speed_boots_enabled = enabled
		if OS.is_debug_build() and is_node_ready():
			var boosted := speed * SPEED_BOOTS_MULTIPLIER
			var percent := roundi((SPEED_BOOTS_MULTIPLIER - 1.0) * 100)
			print("[Speed Boots] %s | Base: %s px/s | Speed: %s -> %s px/s | %s" % [
				"ENABLED" if enabled else "DISABLED", speed,
				speed if enabled else boosted, boosted if enabled else speed,
				"Bonus: +%d%%" % percent if enabled else "Bonus removed: +%d%%" % percent
			])
@export var blue_laser_enabled := true
@export var projectile_scene: PackedScene
@export var tactical_grenade_enabled := false
@export var grenade_scene: PackedScene
@export var missile_launcher_enabled := false
@export var missile_scene: PackedScene
@export var tesla_arc_enabled := false
@export var tesla_scene: PackedScene
@export var cryo_pulse_enabled := false
@export var cryo_scene: PackedScene
@export var red_laser_enabled := false
@export var red_laser_scene: PackedScene
@export var orbital_blades_enabled := false:
	set(value):
		orbital_blades_enabled = value
		if is_node_ready():
			_sync_blades()
@export var orbital_scene: PackedScene
@export_range(1, 12) var blade_count := 1

var blades: Array[Node2D] = []

var damage_bonus := 0
var is_dead: bool = false
var invincible: bool = false
var _facing_left := false
var _tint_remaining := 0.0
var _original_sprite_color: Color

@onready var current_health: int = max_health
@onready var contact_area: Area2D = $ContactArea
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var fire_timer: Timer = $FireTimer
@onready var grenade_timer: Timer = $GrenadeTimer
@onready var missile_timer: Timer = $MissileTimer
@onready var tesla_timer: Timer = $TeslaTimer
@onready var cryo_timer: Timer = $CryoTimer


func _ready() -> void:
	for timer in passive_timers():
		if get(timer.get_meta(&"passive_flag")):
			timer.start()
	_sync_blades()
	health_bar.size = Vector2(health_bar_size)
	health_bar.position = Vector2(-health_bar.size.x * 0.5, -60.0 - health_bar.size.y)
	health_changed.connect(_update_health_bar)
	_update_health_bar(current_health, max_health)
	if log_damage:
		print("[Andrew] Health: %d/%d" % [current_health, max_health])


func resolve_damage(attack: Node, bonus: int = damage_bonus) -> int:
	var amount: int = attack.damage + bonus
	if mechanical_enhancements_enabled and (attack.is_in_group(&"weapons") or attack.is_in_group(&"mechanical")):
		return roundi(amount * 1.1)
	return amount


# Preserve flat launch bonuses but check the weapon multiplier at impact.
func projectile_damage(attack: Node) -> Callable:
	return resolve_damage.bind(attack, damage_bonus)


func _heal() -> void:
	if not bio_healing_enabled or is_dead or current_health >= max_health:
		return
	var previous_health := current_health
	current_health = mini(max_health, current_health + 1)
	if OS.is_debug_build():
		print("[Bio Healing] Restored %d HP | HP: %d -> %d | Max HP: %d" % [
			current_health - previous_health, previous_health, current_health, max_health
		])
	health_changed.emit(current_health, max_health)


func _update_health_bar(health: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = health
	health_bar.visible = health > 0


func set_laser_cooldown(seconds: float) -> void:
	set_passive_cooldown(fire_timer, seconds)


func set_passive_cooldown(timer: Timer, seconds: float) -> void:
	timer.wait_time = maxf(0.1, seconds)
	if not is_dead and not timer.is_stopped():
		timer.start()


func take_damage(amount: int, zombie_id: int = 0) -> void:
	if amount <= 0 or is_dead or invincible:
		return

	var previous_health := current_health
	current_health = clampi(current_health - amount, 0, max_health)
	is_dead = current_health == 0

	if log_damage and zombie_id > 0:
		print("[Zombie %d] Hit Andrew for %d HP. Health: %d/%d" % [
			zombie_id, previous_health - current_health, current_health, max_health
		])
	health_changed.emit(current_health, max_health)
	if is_dead:
		_clear_hurt_tint()
		velocity = Vector2.ZERO
		set_physics_process(false)
		_sync_blades()
		for timer in passive_timers():
			timer.stop()
		sprite.play(&"die_left" if _facing_left else &"die_right")
		died.emit()
		return

	# Refresh the duration without stacking the tint or changing the animation.
	if _tint_remaining == 0.0:
		_original_sprite_color = sprite.self_modulate
		sprite.self_modulate = _original_sprite_color * HURT_TINT
	_tint_remaining = HURT_TINT_DURATION


func _clear_hurt_tint() -> void:
	if _tint_remaining > 0.0:
		sprite.self_modulate = _original_sprite_color
		_tint_remaining = 0.0


func _on_animation_finished() -> void:
	if is_dead:
		death_animation_finished.emit()


func _physics_process(delta: float) -> void:
	if _tint_remaining > 0.0:
		if _tint_remaining <= delta or is_equal_approx(_tint_remaining, delta):
			_clear_hurt_tint()
		else:
			_tint_remaining -= delta

	_check_contact_damage(delta)
	if is_dead:
		return

	# get_vector limits diagonal input to unit length.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed * (SPEED_BOOTS_MULTIPLIER if speed_boots_enabled else 1.0)
	move_and_slide()

	if direction.x != 0:
		_facing_left = direction.x < 0

	if direction.is_zero_approx():
		sprite.animation = &"idle_left" if _facing_left else &"idle_right"
		sprite.stop()
	else:
		sprite.play(&"walk_left" if _facing_left else &"walk_right")


func _check_contact_damage(delta: float) -> void:
	# Resting bodies can stay in contact without another slide collision.
	for body in contact_area.get_overlapping_bodies():
		if body.is_in_group(&"living_zombies") and not body.is_queued_for_deletion():
			body.attack_on_contact(self, delta)
			if is_dead:
				return


func _on_contact_area_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"living_zombies"):
		body.end_contact()


func passive_timers() -> Array[Timer]:
	var timers: Array[Timer] = []
	for child in get_children():
		if child is Timer and child.has_meta(&"passive_flag"):
			timers.append(child)
	return timers


func _sync_blades() -> void:
	if is_dead or not orbital_blades_enabled or not orbital_scene:
		for blade in blades:
			blade.set_physics_process(false)
			blade.hide()
			blade.queue_free()
		blades.clear()
		return
	if not blades.is_empty():
		return
	for i in blade_count:
		var blade := orbital_scene.instantiate()
		blade.phase = TAU * i / blade_count
		blades.append(blade)
		add_child(blade)


func nearest_enemy(attack_range: float) -> Node2D:
	var result: Node2D
	var nearest := attack_range * attack_range
	for enemy in get_tree().get_nodes_in_group(&"living_zombies"):
		if enemy.is_queued_for_deletion():
			continue
		var distance := global_position.distance_squared_to(enemy.global_position)
		if distance <= nearest:
			nearest = distance
			result = enemy
	return result


func _red_laser() -> void:
	if red_laser_enabled:
		activate_attack(red_laser_scene)


func _tesla_arc() -> void:
	if tesla_arc_enabled:
		activate_attack(tesla_scene)


func _cryo_pulse() -> void:
	if cryo_pulse_enabled:
		activate_attack(cryo_scene)


func activate_attack(scene: PackedScene) -> void:
	if is_dead or not can_process() or not scene:
		return
	var attack := scene.instantiate()
	get_parent().add_child(attack)
	attack.activate(self)


func _fire() -> void:
	if blue_laser_enabled:
		_fire_at_random_enemy(projectile_scene)


func _fire_missile() -> void:
	if missile_launcher_enabled:
		_fire_at_random_enemy(missile_scene)


func _drop_grenade() -> void:
	if is_dead or not tactical_grenade_enabled or not grenade_scene:
		return

	var grenade := grenade_scene.instantiate()
	grenade.damage_resolver = projectile_damage(grenade)
	get_parent().add_child(grenade)
	grenade.global_position = global_position


func _fire_at_random_enemy(shot_scene: PackedScene) -> void:
	if is_dead or not shot_scene:
		return

	var candidates: Array[Node2D] = []
	for zombie in get_tree().get_nodes_in_group(&"living_zombies"):
		if zombie is Node2D and not zombie.is_queued_for_deletion():
			candidates.append(zombie)
	if candidates.is_empty():
		return

	var target: Node2D = candidates.pick_random()
	var shot = shot_scene.instantiate()
	shot.damage_resolver = projectile_damage(shot)
	get_parent().add_child(shot)
	shot.launch(global_position, target.global_position)
