extends SceneTree

var failures := 0
var player
var panel


func _initialize() -> void:
	_run.call_deferred()
	create_timer(160.0).timeout.connect(func(): quit(1))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _enemy(point: Vector2, heavy := true):
	var scene := "heavy_zombie" if heavy else "generic_zombie"
	var enemy = load("res://scenes/%s.tscn" % scene).instantiate()
	enemy.position = point
	enemy.max_health = 200
	current_scene.add_child(enemy)
	return enemy


func _test_panel() -> void:
	var controls := panel.get_node("%Passives") as VBoxContainer
	var scroll: ScrollContainer = controls.get_node("List")
	var entries := scroll.get_node("Entries")
	var count: Label = controls.get_node("Count")
	await _ticks(4)
	var fixed_top := count.global_position
	var fixed_actions: Vector2 = controls.get_node("Actions").global_position
	var height := scroll.size.y
	_check(count.text.contains("10 / 10"), "Enabled count")
	for key in ["BioHealing", "MechanicalEnhancements", "SpeedBoots"]:
		var box: CheckBox = panel.get_node("%" + key)
		_check(box.button_pressed and box.get_parent().get_child_count() == 1
			and not entries.has_node(key + "Settings"), "Checkbox only " + key)
	for child in player.passive_timers():
		if child.name == &"BioHealingTimer":
			continue
		var flag: StringName = child.get_meta("passive_flag")
		var toggle: CheckBox = panel.get_node("%" + String(flag).trim_suffix("_enabled").to_pascal_case())
		var grid: GridContainer = entries.get_node(String(toggle.name) + "Settings")
		_check(not grid.visible and grid.has_node("cooldown") and not grid.has_node("damage"), "Collapsed " + toggle.text)
		toggle.get_parent().get_node("Expand").button_pressed = true
		_check(grid.visible, "Expand " + toggle.text)
		toggle.get_parent().get_node("Solo").pressed.emit()
		_check(count.text.contains("1 / 10") and toggle.button_pressed, "Solo " + toggle.text)
		for timer in player.passive_timers():
			_check(timer.is_stopped() == (timer != child), "Solo timer")
	await _ticks(4)
	_check(scroll.get_v_scroll_bar().visible and scroll.size.y == height, "Constrained list")
	_check(entries.size.x <= scroll.size.x - scroll.get_v_scroll_bar().size.x + 1, "No horizontal overflow")
	_check(not scroll.get_h_scroll_bar().visible, "No horizontal scrollbar")
	scroll.scroll_vertical = 200
	await _ticks(3)
	_check(scroll.scroll_vertical > 0 and count.global_position == fixed_top
		and controls.get_node("Actions").global_position == fixed_actions, "Only passive entries scroll")
	root.size = Vector2i(1280, 720)
	await _ticks(5)
	_check(scroll.size.y < height and scroll.get_v_scroll_bar().visible, "Responsive list height")
	_check(panel.get_node("Panel").get_global_rect().end.y <= root.get_visible_rect().end.y, "Panel stays visible")
	controls.get_node("Actions/DisableAll").pressed.emit()
	_check(count.text.contains("0 / 10"), "Disable all")
	var arc := entries.get_node("TeslaArcSettings")
	arc.get_node("cooldown").value = 0.5
	_check(player.tesla_timer.wait_time == 0.5 and player.tesla_timer.is_stopped(), "Disabled cooldown")
	arc.get_node("cooldown").value = 3
	controls.get_node("Actions/EnableAll").pressed.emit()
	_check(count.text.contains("10 / 10"), "Enable all")
	for timer in player.passive_timers():
		_check(not timer.is_stopped(), "Enabled timer")
	var grenade := entries.get_node("TacticalGrenadeSettings/explosion_radius")
	player._drop_grenade()
	grenade.value = 96
	var drop = current_scene.get_node("TacticalGrenade")
	_check(drop.explosion_radius == 96, "Live blast radius")
	grenade.value = 64
	drop.queue_free()


func _test_numbers() -> void:
	var victim = _enemy(Vector2(100, 0))
	victim.health = 20
	var deaths := []
	victim.died.connect(func(): deaths.append(true))
	player._cryo_pulse()
	victim.take_damage(0)
	await _ticks(2)
	_check(_numbers().is_empty() and victim.health == 20, "No zero damage number")
	player._tesla_arc()
	victim.take_damage(40)
	await _ticks(2)
	_check(_numbers() == ["40"] and victim.health == 0 and deaths.size() == 1, "Single overkill and death")
	await _ticks(52)
	var generic = _enemy(Vector2(44, 0), false)
	generic.health = 3
	player.damage_bonus = 2
	player._fire()
	player.damage_bonus = 0
	await _ticks(12)
	_check(_numbers() == ["12"] and generic.health == 0, "Modified laser overkill")
	await _ticks(52)
	for scene in [player.grenade_scene, player.missile_scene]:
		var first = _enemy(Vector2(32, 0))
		var second = _enemy(Vector2(-32, 0), false)
		first.health = 1
		second.health = 3
		var blast = scene.instantiate()
		current_scene.add_child(blast)
		blast._explode()
		blast._explode()
		await _ticks(2)
		_check(_numbers() == ["10", "10"] and first.health == 0 and second.health == 0, "One number per blast victim")
		await _ticks(52)


func _numbers() -> Array:
	var values := []
	for child in current_scene.get_children():
		if child.scene_file_path == "res://scenes/floating_damage_number.tscn":
			values.append(child.get_node("Label").text)
	return values


func _check_weapon(sprite: AnimatedSprite2D, fps: float, size: Vector2) -> void:
	var frames := sprite.sprite_frames
	_check(sprite.is_in_group("weapons") and sprite.is_playing(), "Active weapon")
	_check(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Pixel filtering")
	_check(frames.get_animation_loop("attack") and frames.get_animation_speed("attack") == fps, "Playback")
	_check(frames.get_frame_count("attack") == 4, "Four frames")
	for i in 4:
		var frame: AtlasTexture = frames.get_frame_texture("attack", i)
		_check(frame.region == Rect2(Vector2(i * size.x, 0), size), "Aligned frame")


func _test_weapons() -> void:
	var entries = panel.get_node("%Passives/List/Entries")
	var orbit = entries.get_node("OrbitalBladesSettings")
	var red = entries.get_node("RedLaserSettings")
	var toggle = panel.get_node("%OrbitalBlades")
	_check(not orbit.visible and not orbit.has_node("cooldown") and not orbit.has_node("damage"), "Continuous settings")
	toggle.get_parent().get_node("Solo").pressed.emit()
	await physics_frame
	_check(player.blades.size() == 1, "One blade")
	var blade = player.blades[0]
	_check(not orbit.has_node("hit_cooldown"), "No blade cooldown control")
	_check(blade.scale.is_equal_approx(Vector2.ONE * 1.2) and is_equal_approx(blade._capsule.radius, 16.8), "Scaled blade")
	_check_weapon(blade, 12, Vector2(32, 32))
	var start: Vector2 = blade.position
	_check(is_equal_approx(start.length(), 100), "Orbit radius")
	await _ticks(15)
	_check(blade.position.distance_to(start.rotated(PI / 2)) < 0.01, "Quarter revolution")
	player.position += Vector2(25, 10)
	await _ticks(45)
	_check(blade.position.distance_to(start) < 0.01 and is_equal_approx(blade.global_position.distance_to(player.position), 100), "Orbit follows player")
	orbit.get_node("orbit_speed").value = 0.1
	orbit.get_node("orbit_radius").value = 70
	await _ticks(2)
	_check(is_equal_approx(blade.position.length(), 70), "Live radius")
	var first = _enemy(blade.global_position)
	await _ticks(1)
	_check(first.health == 190, "Blade hit")
	paused = true
	var frozen: Vector2 = blade.position
	await _ticks(10)
	_check(blade.position == frozen, "Paused orbit")
	paused = false
	await _ticks(36)
	_check(first.health == 190, "One hit through sustained contact beyond half a second")
	# The outward sweep still touches the enemy but ends clear of it.
	orbit.get_node("orbit_radius").value = 150
	await _ticks(1)
	_check(first.health == 190, "No extra hit on exit")
	orbit.get_node("orbit_radius").value = 70
	await _ticks(1)
	_check(first.health == 180, "Hit immediately on re-entry")
	orbit.get_node("orbit_speed").value = 5
	await _ticks(12)
	_check(first.health == 170, "New hit on a 0.2-second return orbit")
	first.queue_free()
	orbit.get_node("orbit_radius").value = 100
	orbit.get_node("orbit_speed").value = 1
	panel.get_node("%RedLaser").get_parent().get_node("Solo").pressed.emit()
	player.position = Vector2.ZERO
	await _ticks(2)
	_check(not is_instance_valid(blade) and player.blades.is_empty(), "Solo removes blade")
	_check(red.get_node("speed").value == 900 and red.get_node("cooldown").value == 3, "Red defaults")
	var near = _enemy(Vector2(40, 0))
	var farther = _enemy(Vector2(110, 0))
	var side = _enemy(Vector2(0, 75))
	red.get_node("attack_range").value = 39
	player._red_laser()
	await _ticks(2)
	_check(not current_scene.has_node("RedLaser"), "Skip when out of range")
	red.get_node("attack_range").value = 40
	red.get_node("speed").value = 5000
	player._red_laser()
	var shot = current_scene.get_node("RedLaser")
	_check(shot.scale.is_equal_approx(Vector2.ONE * 1.2) and is_equal_approx(shot._capsule.radius, 4.8), "Scaled laser")
	_check_weapon(shot, 16, Vector2(64, 16))
	_check(shot.rotation == 0, "Aim toward nearest")
	await _ticks(1)
	_check(near.health == 190 and shot.position.x > 80, "Swept high-speed hit")
	paused = true
	var stopped: Vector2 = shot.position
	await _ticks(5)
	_check(shot.position == stopped, "Paused projectile")
	paused = false
	await _ticks(3)
	_check(near.health == 190 and farther.health == 190 and side.health == 200, "Piercing line")
	await _ticks(22)
	_check(not is_instance_valid(shot), "Map boundary cleanup")
	near.queue_free()
	farther.queue_free()
	await _ticks(2)
	red.get_node("speed").value = 100
	red.get_node("attack_range").value = 600
	red.get_node("cooldown").value = 0.2
	await _ticks(14)
	shot = current_scene.get_node("RedLaser")
	_check(is_equal_approx(shot.rotation, PI / 2), "Automatic shot rotates")
	red.get_node("cooldown").value = 3
	shot.lifetime = 1.1
	await _ticks(60)
	_check(side.health == 190, "Only one hit across overlapping ticks")
	await _ticks(8)
	_check(not is_instance_valid(shot), "Lifetime cleanup")
	red.get_node("speed").value = 900
	side.queue_free()
	await _ticks(50)
	var doomed = _enemy(Vector2(70, 0), false)
	doomed.health = 3
	player._red_laser()
	await _ticks(8)
	_check(_numbers() == ["10"] and doomed.health == 0, "Red Laser overkill")
	await _ticks(50)
	toggle.button_pressed = true
	var fragile = _enemy(player.blades[0].global_position, false)
	fragile.health = 2
	await _ticks(3)
	_check(_numbers() == ["10"] and fragile.health == 0, "Orbital overkill")
	panel.get_node("%Passives/Actions/EnableAll").pressed.emit()
	await _ticks(10)


func _check_starting_loadout() -> void:
	var controls = current_scene.get_node("DeveloperPanel")
	_check(controls.get_node("%Passives/Count").text.contains("1 / 10"), "Only one enabled")
	for timer in player.passive_timers():
		var flag: StringName = timer.get_meta("passive_flag")
		var toggle = controls.get_node("%" + String(flag).trim_suffix("_enabled").to_pascal_case())
		var enabled := flag == &"blue_laser_enabled"
		_check(toggle.button_pressed == enabled and player.get(flag) == enabled, "Matching toggle " + toggle.text)
		_check(timer.is_stopped() != enabled, "Starting timer " + toggle.text)
	_check(not player.speed_boots_enabled and not player.mechanical_enhancements_enabled
		and not controls.get_node("%SpeedBoots").button_pressed
		and not controls.get_node("%MechanicalEnhancements").button_pressed, "No starting modifiers")
	_check(player.fire_timer.time_left > 2.9 and player.damage_bonus == 0, "Fresh Blue Laser and stats")
	_check(not controls.get_node("%OrbitalBlades").button_pressed and not player.orbital_blades_enabled
		and player.blades.is_empty(), "No starting blade")
	_check(controls.get_node("%Passives/List/Entries/OrbitalBladesSettings/orbit_radius").value == 100, "Default panel radius")


func _test_weapon_damage() -> void:
	current_scene.get_node("EnemySpawnManager").set_physics_process(false)
	var progression = current_scene.get_node("Progression")
	var controls = current_scene.get_node("DeveloperPanel")
	controls.get_node("%Passives/Actions/DisableAll").pressed.emit()
	await _ticks(2)
	var attacks := [
		["BlueLaser", player._fire, 10],
		["OrbitalBlades", null, 10],
		["TeslaArc", player._tesla_arc, 40],
		["CryoPulse", player._cryo_pulse, 0],
		["TacticalGrenade", player._drop_grenade, 10],
		["MissileLauncher", player._fire_missile, 10],
		["RedLaser", player._red_laser, 10],
	]
	for scenario in [[1, false], [2, false], [3, false], [10, false], [10, true], [10, false]]:
		var level: int = scenario[0]
		var enhancement: CheckBox = controls.get_node("%MechanicalEnhancements")
		if scenario[1]:
			for i in 3:
				enhancement.button_pressed = true
				enhancement.button_pressed = false
		enhancement.button_pressed = scenario[1]
		_check(player.weapons_enhancements_enabled == scenario[1], "Legacy flag mirrors checkbox")
		while progression.level < level:
			progression.force_level()
		_check(player.damage_bonus == 0 and player.max_health == 100 and player.speed == 200, "No level modifiers")
		_check(current_scene.get_node("GameplayHUD/%Level").text == "LV. %d" % level, "Level HUD")
		for attack in attacks:
			var weapon: String = attack[0]
			var toggle: CheckBox = controls.get_node("%" + weapon)
			toggle.button_pressed = true
			var point := Vector2(48, 0)
			if weapon == "OrbitalBlades":
				point = player.blades[0].global_position
			var victim = _enemy(point)
			var before: int = victim.health
			if attack[1] != null:
				attack[1].call()
			await _ticks(126 if weapon == "TacticalGrenade" else 8)
			var numbers := _numbers()
			var expected: int = attack[2]
			if scenario[1] and weapon != "CryoPulse":
				expected = 44 if weapon == "TeslaArc" else 11
			var labels := [] if expected == 0 else [str(expected)]
			_check(before - victim.health == expected and numbers == labels, "%s HP and label at level %d" % [weapon, level])
			toggle.button_pressed = false
			victim.queue_free()
			await _ticks(145 if weapon == "RedLaser" else 50)


func _test_support() -> void:
	var controls = current_scene.get_node("DeveloperPanel")
	controls.get_node("%Passives/Actions/DisableAll").pressed.emit()
	var enhancement: CheckBox = controls.get_node("%MechanicalEnhancements")
	var boots: CheckBox = controls.get_node("%SpeedBoots")
	var healing: CheckBox = controls.get_node("%BioHealing")
	var timer: Timer = player.get_node("BioHealingTimer")
	for i in 3:
		boots.button_pressed = false
		enhancement.button_pressed = false
		boots.button_pressed = true
		enhancement.button_pressed = true
	controls.get_node("%TacticalGrenade").button_pressed = true
	var victim = _enemy(Vector2(48, 0))
	player._drop_grenade()
	enhancement.button_pressed = false
	await _ticks(126)
	_check(victim.health == 190 and _numbers() == ["10"], "Bonus removed during fuse")
	victim.queue_free()
	controls.get_node("%TacticalGrenade").button_pressed = false
	Input.action_press("move_right")
	Input.action_press("move_down")
	await _ticks(3)
	_check(is_equal_approx(player.velocity.length(), 220) and player.speed == 200, "Normalized boots")
	boots.button_pressed = false
	await _ticks(2)
	_check(is_equal_approx(player.velocity.length(), 200), "Base movement restored")
	Input.action_release("move_right")
	Input.action_release("move_down")
	player.invincible = false
	player.take_damage(2)
	healing.button_pressed = true
	await _ticks(180)
	var remaining := timer.time_left
	paused = true
	await _ticks(20)
	paused = false
	_check(timer.time_left == remaining and player.current_health == 98, "Healing pauses")
	healing.button_pressed = false
	_check(timer.is_stopped(), "Healing stopped")
	healing.button_pressed = true
	await _ticks(299)
	_check(player.current_health == 98, "Healing restarts from zero")
	await _ticks(3)
	_check(player.current_health == 99 and player.health_bar.value == 99, "Five second heal")
	await _ticks(300)
	_check(player.current_health == 100, "Repeating heal")
	await _ticks(300)
	_check(player.current_health == 100, "No overheal")


func _run() -> void:
	change_scene_to_file("res://scenes/andrew_test.tscn")
	await scene_changed
	current_scene.get_node("EnemySpawnManager").set_physics_process(false)
	player = current_scene.get_node("Andrew")
	panel = current_scene.get_node("DeveloperPanel")
	_check_starting_loadout()
	panel.get_node("%Passives/Actions/EnableAll").pressed.emit()
	player.invincible = true
	for timer in player.passive_timers():
		timer.stop()
	player.orbital_blades_enabled = false
	panel.get_node("%MechanicalEnhancements").button_pressed = false
	await _test_numbers()
	panel.get_node("%MechanicalEnhancements").button_pressed = true
	player.orbital_blades_enabled = true
	for timer in player.passive_timers():
		timer.start()
	await _test_panel()
	await _test_weapons()
	for key in ["BioHealing", "MechanicalEnhancements", "SpeedBoots"]:
		panel.get_node("%" + key).button_pressed = false
	panel.get_node("%OrbitalBlades").button_pressed = false
	panel.get_node("%RedLaser").button_pressed = false
	var tesla: CheckBox = panel.get_node("%TeslaArc")
	var cryo: CheckBox = panel.get_node("%CryoPulse")
	_check(tesla.button_pressed and cryo.button_pressed, "Both enabled")
	_check(player.tesla_timer.wait_time == 3 and player.cryo_timer.wait_time == 5, "Cooldowns")
	tesla.button_pressed = false
	_check(player.tesla_timer.is_stopped() and not player.cryo_timer.is_stopped(), "Independent controls")
	cryo.button_pressed = false

	# Exercise the migrated textures through real collisions and the timed fuse.
	var dummy = _enemy(Vector2(48, 0))
	player._fire()
	await _ticks(15)
	_check(dummy.health == 190, "Blue Laser")
	player._fire_missile()
	await _ticks(25)
	_check(dummy.health == 180, "Missile Launcher")
	player._drop_grenade()
	await _ticks(125)
	_check(dummy.health == 170, "Tactical Grenade")
	player.fire_timer.stop()
	player.missile_timer.stop()
	player.grenade_timer.stop()
	dummy.position = Vector2(481, 0)
	tesla.button_pressed = true
	player._tesla_arc()
	await _ticks(2)
	_check(dummy.health == 170 and not current_scene.has_node("TeslaArc"), "Out of range")
	dummy.position = Vector2(480, 0)
	player._tesla_arc()
	_check(dummy.health == 130, "Inclusive Tesla range")
	await _ticks(25)

	var close = _enemy(Vector2(100, 0))
	var edge = _enemy(Vector2(0, 160), false)
	dummy.position = Vector2(-161, 0)
	cryo.button_pressed = true
	player._tesla_arc()
	player._cryo_pulse()
	var arc = current_scene.get_node("TeslaArc")
	var pulse = current_scene.get_node("CryoPulse")
	var opacity: SpinBox = panel.get_node("%Passives/List/Entries/CryoPulseSettings/opacity_percent")
	_check(opacity.value == 35 and is_equal_approx(pulse.self_modulate.a, 0.35), "Default opacity")
	_check(pulse.sprite_frames.get_animation_speed(&"attack") == 12, "Cryo playback speed")
	opacity.value = 100
	_check(pulse.self_modulate.a == 1, "Live full opacity")
	opacity.value = 0
	_check(pulse.self_modulate.a == 0 and pulse.radius == 160 and edge.sprite.self_modulate.a == 1, "Visual only")
	var arc_frames := {0: true}
	var pulse_frames := {0: true}
	arc.frame_changed.connect(func(): arc_frames[arc.frame] = true)
	pulse.frame_changed.connect(func(): pulse_frames[pulse.frame] = true)
	for effect in [arc, pulse]:
		_check(effect.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Nearest filtering")
		_check(not effect.sprite_frames.get_animation_loop(&"attack"), "One-shot animation")
	_check(close.health == 160 and edge.health == 200 and dummy.health == 130 and dummy._slow_remaining == 0, "Nearest and pulse boundary")
	_check(close.sprite.self_modulate.g < 0.5 and edge.sprite.self_modulate.r < 0.7, "Flash priority")
	close.position = Vector2(0, -120)
	await _ticks(2)
	_check(is_equal_approx(arc.rotation, -PI / 2) and is_equal_approx(arc.scale.x * 64, 120), "Arc follows")
	paused = true
	var remaining: float = close._slow_remaining
	var cooldown: float = player.cryo_timer.time_left
	await _ticks(12)
	_check(close._slow_remaining == remaining and player.cryo_timer.time_left == cooldown, "Pause")
	paused = false
	await _ticks(12)
	_check(close.sprite.self_modulate.r < 0.7 and close.sprite.self_modulate.b == 1, "Blue after flash")
	await _ticks(20)
	_check(not is_instance_valid(arc) and not is_instance_valid(pulse), "One-shot cleanup")
	_check(arc_frames.size() == 6 and pulse_frames.size() == 6, "All six frames played")
	_check(close.health == 160 and edge.health == 200, "One hit per activation")
	current_scene.get_node("Progression").force_level()
	player._cryo_pulse()
	_check(current_scene.get_node("CryoPulse").self_modulate.a == 0, "Next pulse uses override")
	opacity.value = 35
	_check(close.health == 160 and is_equal_approx(close._speed_factor, 0.6), "Refresh without damage after leveling")
	close.target = player
	await _ticks(59)
	_check(is_equal_approx(close.velocity.length(), 48) and close._slow_remaining > 0, "40 percent slow for 59 ticks")
	await _ticks(1)
	_check(close._slow_remaining == 0 and close.sprite.self_modulate == Color.WHITE, "Expiry at 60 ticks")
	await _ticks(1)
	_check(is_equal_approx(close.velocity.length(), 80) and edge.sprite.self_modulate == Color.WHITE, "Speed and tint restored")
	player._tesla_arc()
	_check(close.health == 120, "Tesla stays at 40 after leveling")
	tesla.button_pressed = false
	tesla.button_pressed = true
	cryo.button_pressed = false
	cryo.button_pressed = true
	await _ticks(185)
	_check(close.health == 80, "Automatic Tesla")
	await _ticks(120)
	_check(close.health == 80 and edge.health == 200 and edge._slow_remaining > 0, "Automatic Cryo")
	tesla.button_pressed = false
	var controls = panel.get_node("%Passives")
	var settings = controls.get_node("List/Entries/TeslaArcSettings")
	settings.find_child("attack_range", true, false).value = 370
	settings.find_child("cooldown", true, false).value = 1.5
	panel.get_node("%OrbitalBlades").button_pressed = true
	panel.get_node("%RedLaser").button_pressed = true
	player._red_laser()
	var old_shot = current_scene.get_node("RedLaser")
	var old_blade = player.blades[0]
	_check(old_shot.damage == 10 and old_shot.damage_resolver.call() == 10, "Red Laser stays at 10 after leveling")
	panel.get_node("%BlueLaser").button_pressed = false
	player.invincible = false
	for key in ["BioHealing", "MechanicalEnhancements", "SpeedBoots"]:
		panel.get_node("%" + key).button_pressed = true
	_check(old_shot.damage_resolver.call() == 11 and old_shot.damage == 10, "In-flight enhancement")
	player.take_damage(999)
	player._heal()
	_check(player.current_health == 0 and player.get_node("BioHealingTimer").is_stopped(), "No revival")
	_check(player.cryo_timer.is_stopped(), "Timers stop on death")
	await scene_changed
	player = current_scene.get_node("Andrew")
	_check(not is_instance_valid(old_shot) and not is_instance_valid(old_blade), "Old weapons cleared")
	_check_starting_loadout()
	current_scene.get_node("DeveloperPanel/%OrbitalBlades").button_pressed = true
	_check(is_equal_approx(player.blades[0]._capsule.radius, 16.8), "Blade scale resets")
	var new_shot = player.red_laser_scene.instantiate()
	current_scene.add_child(new_shot)
	_check(is_equal_approx(new_shot._capsule.radius, 4.8) and new_shot.damage == 10, "Laser scale and damage reset")
	new_shot.queue_free()
	_check(not current_scene.has_node("CryoPulse") and not is_instance_valid(close), "Clean reload")
	settings = current_scene.get_node("DeveloperPanel/%Passives/List/Entries/TeslaArcSettings")
	_check(settings.find_child("attack_range", true, false).value == 480 and player.tesla_timer.wait_time == 3, "Passive tuning reset")
	var fresh = player.tesla_scene.instantiate()
	_check(fresh.damage == 40 and fresh.sprite_frames.get_animation_speed(&"attack") == 18, "Authored defaults unchanged")
	fresh.free()
	await _test_weapon_damage()
	await _test_support()
	print("Chapter 07 failures: ", failures)
	quit(1 if failures else 0)
