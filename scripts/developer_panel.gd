extends CanvasLayer

# Store overrides only for this game session, across gameplay scene reloads.
static var _settings := {}

@export var player: CharacterBody2D
@export var spawn_manager: Node2D
@export var run_timer: RunTimer
@export var progression: Progression

@onready var population: SpinBox = %Population
@onready var heavy_percent: HSlider = %HeavyPercent
@onready var cooldown: SpinBox = %Cooldown
@onready var invincible: CheckBox = %Invincible


func _ready() -> void:
	%AddXP.pressed.connect(progression.add_xp.bind(10))
	%ForceLevel.pressed.connect(progression.force_level)
	%SpawnOrb.pressed.connect(_spawn_item.bind(false))
	%SpawnVial.pressed.connect(_spawn_item.bind(true))
	%Unlock.pressed.connect(run_timer.jump_to.bind(spawn_manager.schedule.heavy_unlock))
	run_timer.updated.connect(_update_unlock)
	_update_unlock()
	spawn_manager.schedule.population_changed.connect(_show_population)
	%NextStage.pressed.connect(run_timer.next_stage)
	run_timer.stage_changed.connect(_update_next_stage)
	_update_next_stage(run_timer.current_stage)
	player.died.connect(func() -> void: %NextStage.disabled = true)

	population.value = spawn_manager.target_population
	heavy_percent.value = spawn_manager.heavy_percentage()
	%HeavyPercentValue.text = "%d%%" % heavy_percent.value
	cooldown.value = player.fire_timer.wait_time
	invincible.button_pressed = player.invincible

	population.get_line_edit().focus_exited.connect(func():
		_show_population.call_deferred(spawn_manager.target_population)
	)
	population.value_changed.connect(_set_population)
	heavy_percent.value_changed.connect(_set_heavy_percent)
	cooldown.value_changed.connect(_set_cooldown)
	invincible.toggled.connect(_set_invincible)

	population.value = _settings.get("population", population.value)
	heavy_percent.value = _settings.get("heavy_percent", heavy_percent.value)
	cooldown.value = _settings.get("cooldown", cooldown.value)
	invincible.button_pressed = _settings.get("invincible", invincible.button_pressed)

	_bind_cooldown(%GrenadeCooldown, %GrenadeCooldownValue, player.grenade_timer)
	_bind_cooldown(%MissileCooldown, %MissileCooldownValue, player.missile_timer)
	_bind_radius(%GrenadeRadius, %GrenadeRadiusValue, player.grenade_scene)
	_bind_radius(%MissileRadius, %MissileRadiusValue, player.missile_scene)


func _bind_cooldown(slider: HSlider, label: Label, timer: Timer) -> void:
	slider.value = _settings.get(slider.name, timer.wait_time)
	label.text = "%.1f s" % slider.value
	if _settings.has(slider.name):
		player.set_passive_cooldown(timer, slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		_settings[slider.name] = value
		label.text = "%.1f s" % value
		player.set_passive_cooldown(timer, value)
	)


func _bind_radius(slider: HSlider, label: Label, scene: PackedScene) -> void:
	if not scene:
		slider.editable = false
		label.text = "—"
		return

	# Read the authored radius without adding a projectile to the world.
	var example = scene.instantiate()
	slider.value = _settings.get(slider.name, example.explosion_radius)
	example.free()
	label.text = "%d px" % slider.value
	slider.value_changed.connect(func(value: float) -> void:
		_settings[slider.name] = value
		label.text = "%d px" % value
	)

	# Godot drops each signal connection when the projectile is freed.
	player.get_parent().child_entered_tree.connect(func(child: Node) -> void:
		if child.scene_file_path != scene.resource_path:
			return
		if _settings.has(slider.name):
			child.set_blast_radius(slider.value)
		slider.value_changed.connect(child.set_blast_radius)
	)


func _show_population(value: int) -> void:
	if not population.get_line_edit().has_focus():
		population.set_value_no_signal(value)


func _update_unlock() -> void:
	if not %Unlock.disabled and run_timer.elapsed >= spawn_manager.schedule.heavy_unlock:
		%Unlock.disabled = true
		%Unlock.text = "Heavy unlocked"


func _spawn_item(vial: bool) -> void:
	if not player.is_dead:
		var offset := Vector2(-64 if vial else 64, 0)
		var point := player.global_position + offset
		if not spawn_manager.spawn_bounds.has_point(point):
			point = player.global_position - offset
		spawn_manager.drops.spawn(point, vial)


func _update_next_stage(stage: int) -> void:
	%NextStage.disabled = stage >= RunTimer.STAGE_COUNT


func _set_population(value: float) -> void:
	_settings["population"] = int(value)
	spawn_manager.schedule.set_population(int(value))


func _set_heavy_percent(value: float) -> void:
	_settings["heavy_percent"] = int(value)
	%HeavyPercentValue.text = "%d%%" % value
	spawn_manager.set_heavy_percentage(int(value))


func _set_cooldown(value: float) -> void:
	_settings["cooldown"] = value
	player.set_laser_cooldown(value)


func _set_invincible(enabled: bool) -> void:
	_settings["invincible"] = enabled
	player.invincible = enabled


func _input(event: InputEvent) -> void:
	# Commit the edit before a movement key can become part of the number.
	if event is InputEventKey and event.pressed:
		var focus := get_viewport().gui_get_focus_owner()
		if focus == population.get_line_edit() or focus == cooldown.get_line_edit():
			for action in [&"move_left", &"move_right", &"move_up", &"move_down"]:
				if event.is_action(action):
					focus.release_focus()
					return
