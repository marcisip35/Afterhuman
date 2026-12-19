extends VBoxContainer

const CHECKBOX_ONLY := [&"bio_healing_enabled", &"mechanical_enhancements_enabled", &"speed_boots_enabled"]

# Timed attacks get a cooldown automatically.
const COOLDOWNS := {
	&"tactical_grenade_enabled": [1.5, 6.0, 0.5],
	&"missile_launcher_enabled": [2.0, 8.0, 0.5],
}
const SETTINGS := {
	&"orbital_blades_enabled": ["orbital_scene", [
		["orbit_radius", "Orbit radius", 10, 300, 1, "px"],
		["orbit_speed", "Orbit speed", 0.1, 5, 0.1, "rev/s"],
	]],
	&"red_laser_enabled": ["red_laser_scene", [
		["speed", "Projectile speed", 1, 5000, 1, "px/s"],
		["attack_range", "Target range", 1, 3000, 1, "px"],
	]],
	&"tactical_grenade_enabled": ["grenade_scene", [
		["explosion_radius", "Blast radius", 32, 96, 8, "px"],
	]],
	&"missile_launcher_enabled": ["missile_scene", [
		["explosion_radius", "Blast radius", 24, 72, 8, "px"],
	]],
	&"tesla_arc_enabled": ["tesla_scene", [
		["attack_range", "Attack range", 1, 2000, 1, "px"],
	]],
	&"cryo_pulse_enabled": ["cryo_scene", [
		["radius", "Pulse radius", 1, 1000, 1, "px"],
		["slow_percent", "Slowdown", 0, 100, 1, "%"],
		["slow_duration", "Duration", 0.01, 10, 0.01, "s"],
		["opacity_percent", "Opacity", 0, 100, 1, "%"],
	]],
}

var _player: CharacterBody2D
var _toggles: Array[CheckBox] = []


func setup(player: CharacterBody2D) -> void:
	_player = player
	_button($Actions, "Enable All", _select.bind(true))
	_button($Actions, "Disable All", _select.bind(false))
	for timer in player.passive_timers():
		_add_toggle($List/Entries, timer.get_meta(&"passive_flag"), timer)
	_add_toggle($List/Entries, &"orbital_blades_enabled")
	_add_toggle($List/Entries, &"mechanical_enhancements_enabled")
	_add_toggle($List/Entries, &"speed_boots_enabled")
	_update_count()


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = caption.replace(" ", "")
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_toggle(rows: VBoxContainer, flag: StringName, timer: Timer = null) -> void:
	var row := HBoxContainer.new()
	rows.add_child(row)
	var toggle := CheckBox.new()
	toggle.text = String(flag).trim_suffix("_enabled").capitalize()
	toggle.name = toggle.text.replace(" ", "")
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(toggle)
	toggle.owner = owner
	toggle.unique_name_in_owner = true
	_toggles.append(toggle)
	# The player and controls share one run's lifetime.
	toggle.button_pressed = _player.get(flag)
	toggle.toggled.connect(func(enabled: bool) -> void:
		_player.set(flag, enabled)
		if timer:
			if enabled and not _player.is_dead:
				timer.start()
			else:
				timer.stop()
		_update_count()
	)
	if flag in CHECKBOX_ONLY:
		return
	_button(row, "Solo", _select.bind(false, toggle)).size_flags_horizontal = Control.SIZE_SHRINK_END
	var grid := GridContainer.new()
	grid.name = toggle.name + "Settings"
	grid.columns = 2
	grid.hide()
	rows.add_child(grid)
	var expand := Button.new()
	expand.name = "Expand"
	expand.focus_mode = Control.FOCUS_NONE
	expand.toggle_mode = true
	expand.tooltip_text = toggle.text + " settings"
	expand.icon = get_theme_icon(&"arrow_collapsed", &"Tree")
	expand.custom_minimum_size.x = 28
	row.add_child(expand)
	expand.toggled.connect(func(open: bool) -> void:
		grid.visible = open
		expand.icon = get_theme_icon(&"arrow" if open else &"arrow_collapsed", &"Tree")
	)
	_add_settings(grid, flag, timer)


func _select(all_enabled: bool, solo: CheckBox = null) -> void:
	for toggle in _toggles:
		toggle.button_pressed = all_enabled or toggle == solo


func _update_count() -> void:
	var count := 0
	for toggle in _toggles:
		if toggle.button_pressed:
			count += 1
	$Count.text = "Passives   %d / %d enabled" % [count, _toggles.size()]


func _add_settings(grid: GridContainer, flag: StringName, timer: Timer) -> void:
	if timer:
		var limits: Array = COOLDOWNS.get(flag, [0.1, 600.0, 0.1])
		var time := _field(grid, ["cooldown", "Cooldown", limits[0], limits[1], limits[2], "s"], timer.wait_time)
		if time.value != timer.wait_time:
			_player.set_passive_cooldown(timer, time.value)
		time.value_changed.connect(func(value: float): _player.set_passive_cooldown(timer, value))

	if not SETTINGS.has(flag):
		return
	var config: Array = SETTINGS[flag]
	var scene: PackedScene = _player.get(config[0])
	if not scene:
		return
	var example := scene.instantiate()
	var fields := {}
	for spec in config[1]:
		fields[spec[0]] = _field(grid, spec, example.get(spec[0]))
	example.free()

	if flag == &"orbital_blades_enabled":
		for key in fields:
			for blade in _player.blades:
				blade.set(key, fields[key].value)
			fields[key].value_changed.connect(_update_blades.bind(key))
		_player.child_entered_tree.connect(func(blade: Node) -> void:
			if blade.scene_file_path == scene.resource_path:
				for key in fields:
					blade.set(key, fields[key].value)
		)
		return

	# Sample on activation. Existing explosives also track edits until detonation.
	_player.get_parent().child_entered_tree.connect(func(effect: Node) -> void:
		if effect.scene_file_path != scene.resource_path:
			return
		for key in fields:
			if key == "explosion_radius":
				effect.set_blast_radius(fields[key].value)
				fields[key].value_changed.connect(effect.set_blast_radius)
			elif key == "opacity_percent":
				effect.set_opacity_percent(fields[key].value)
				fields[key].value_changed.connect(effect.set_opacity_percent)
			else:
				effect.set(key, fields[key].value)
	)


func _update_blades(value: float, key: String) -> void:
	for blade in _player.blades:
		blade.set(key, value)


func _field(grid: GridContainer, spec: Array, initial: float) -> SpinBox:
	var label := Label.new()
	label.text = spec[1]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(label)
	var field := SpinBox.new()
	field.name = spec[0]
	field.min_value = spec[2]
	field.max_value = spec[3]
	field.step = spec[4]
	field.suffix = spec[5]
	field.custom_minimum_size.x = 106
	grid.add_child(field)
	field.value = initial
	return field
