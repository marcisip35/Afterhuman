extends CanvasLayer

# Store overrides only for this game session, across gameplay scene reloads.
static var _settings := {}

@export var player: CharacterBody2D
@export var spawn_manager: Node2D

@onready var population: SpinBox = %Population
@onready var cooldown: SpinBox = %Cooldown
@onready var invincible: CheckBox = %Invincible


func _ready() -> void:
	population.value = spawn_manager.target_population
	cooldown.value = player.fire_timer.wait_time
	invincible.button_pressed = player.invincible

	population.value_changed.connect(_set_population)
	cooldown.value_changed.connect(_set_cooldown)
	invincible.toggled.connect(_set_invincible)

	population.value = _settings.get("population", population.value)
	cooldown.value = _settings.get("cooldown", cooldown.value)
	invincible.button_pressed = _settings.get("invincible", invincible.button_pressed)


func _set_population(value: float) -> void:
	_settings["population"] = int(value)
	spawn_manager.target_population = int(value)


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
