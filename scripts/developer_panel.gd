extends CanvasLayer

@export var player: CharacterBody2D
@export var spawn_manager: Node2D
@export var run_timer: RunTimer
@export var progression: Progression

var _last_second := -1
var _unlocked := 0

@onready var population: SpinBox = %Population
@onready var heavy_percent: HSlider = %HeavyPercent
@onready var invincible: CheckBox = %Invincible


func _fit_panel() -> void:
	$Panel.offset_bottom = minf(480.0, get_viewport().get_visible_rect().size.y * 0.70)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_panel)
	_fit_panel()
	%Tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	player.health_changed.connect(_show_health)
	_show_health(player.current_health, player.max_health)
	%AddXP.pressed.connect(progression.add_xp.bind(10))
	%ForceLevel.pressed.connect(progression.force_level)
	%SpawnOrb.pressed.connect(_spawn_item.bind(false))
	%SpawnVial.pressed.connect(_spawn_item.bind(true))
	%EnemyChoice.add_item("Scheduled enemies")
	for entry in spawn_manager.schedule.unlocks:
		if entry:
			%EnemyChoice.add_item(entry.id.capitalize())
			%EnemyChoice.set_item_metadata(%EnemyChoice.item_count - 1, entry)
	%EnemyChoice.item_selected.connect(func(index: int) -> void:
		spawn_manager.test_enemy = %EnemyChoice.get_item_metadata(index)
	)
	%SpawnRate.value_changed.connect(_set_spawn_rate)
	_set_spawn_rate(%SpawnRate.value)
	%Refill.pressed.connect(spawn_manager.retire_to.bind(0))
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
	invincible.button_pressed = player.invincible

	population.get_line_edit().focus_exited.connect(func():
		_show_population.call_deferred(spawn_manager.target_population)
	)
	population.value_changed.connect(func(value: float): spawn_manager.schedule.set_population(int(value)))
	heavy_percent.value_changed.connect(_set_heavy_percent)
	invincible.toggled.connect(func(enabled: bool): player.invincible = enabled)
	%Passives.setup(player)


func _show_health(current: int, maximum: int) -> void:
	%Health.text = "%d / %d HP" % [current, maximum]


func _process(_delta: float) -> void:
	if not %Enemies.is_visible_in_tree():
		return
	var active := get_tree().get_node_count_in_group(&"living_zombies")
	%EnemyStats.text = "Active %d  /  Target %d\nUnlocked variants %d / %d" % [
		active, spawn_manager.target_population, _unlocked, %EnemyChoice.item_count - 1
	]


func _set_spawn_rate(value: float) -> void:
	spawn_manager.spawn_rate = value
	%SpawnRateValue.text = String.num(value, 2) + "×"
	%Refill.disabled = value == 0.0


func _show_population(value: int) -> void:
	if not population.get_line_edit().has_focus():
		population.set_value_no_signal(value)


func _update_unlock() -> void:
	# Unlocks use whole gameplay seconds, including jumps across several stages.
	var second := floori(run_timer.elapsed)
	if second == _last_second:
		return
	_last_second = second
	_unlocked = 0
	for pool in spawn_manager.schedule.eligible():
		_unlocked += pool.size()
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


func _set_heavy_percent(value: float) -> void:
	%HeavyPercentValue.text = "%d%%" % value
	spawn_manager.set_heavy_percentage(int(value))


func _input(event: InputEvent) -> void:
	# Commit the edit before a movement key can become part of the number.
	if event is InputEventKey and event.pressed:
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit and is_ancestor_of(focus):
			for action in [&"move_left", &"move_right", &"move_up", &"move_down"]:
				if event.is_action(action):
					focus.release_focus()
					return
