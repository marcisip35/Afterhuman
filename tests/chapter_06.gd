extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()
	create_timer(20).timeout.connect(func(): quit(1))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _compare_ramps(timer: RunTimer, panel: Node, manager: Node2D) -> void:
	# A detached manager tracks natural targets without creating a second crowd.
	var reference := preload("res://scripts/enemy_spawn_manager.gd").new()
	var natural := RunTimer.new()
	var schedule := SpawnSchedule.new()
	schedule.manager = reference
	schedule.timer = natural
	root.add_child(natural)
	root.add_child(schedule)
	for expected in [40, 77, 131, 185, 240, 312]:
		panel.get_node("%NextStage").pressed.emit()
		while natural.elapsed < timer.elapsed:
			natural._process(10)
		_check(manager.target_population == expected and reference.target_population == expected,
			"Natural and skipped populations at %s" % timer.elapsed)
		timer._process(9.99)
		_check(manager.target_population == expected, "No duplicate increase")
		timer._process(0.01)
		natural._process(10)
		_check(manager.target_population == reference.target_population, "First tick after skip")
		_check(manager._pick_enemy().archetype == EnemyUnlock.Kind.HEAVY, "Heavy remains unlocked")
	timer.jump_to(1200)
	while natural.elapsed < 1200:
		natural._process(10)
	_check(reference.target_population == 360 and manager.target_population == 360, "Final target")
	schedule.free()
	natural.free()
	reference.free()


func _test_positions(manager: Node2D, player: CharacterBody2D) -> void:
	var obstacle := StaticBody2D.new()
	obstacle.collision_layer = 4
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60, 60)
	collider.shape = shape
	obstacle.add_child(collider)
	obstacle.position = Vector2(800, 0)
	current_scene.add_child(obstacle)
	await physics_frame
	await physics_frame
	_check(not manager._is_clear(Vector2(840, 0)), "Enemy footprint intersects obstacle")
	_check(manager._is_clear(Vector2(860, 0)), "Clear of obstacle")
	_check(not manager._is_clear(Vector2(100, 0)), "Minimum player distance")
	_check(not manager._is_clear(Vector2(2100, 0)), "Outside map")
	obstacle.queue_free()
	player.global_position = Vector2(-650, 400)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.reset_smoothing()
	camera.force_update_scroll()
	await physics_frame
	var edge := (manager.get_canvas_transform().affine_inverse() * root.get_visible_rect()).grow(64)
	var sectors := {}
	for i in 128:
		var point: Vector2 = manager._spawn_position(edge, false)
		var offset := point - player.global_position
		_check(not edge.has_point(point) and offset.length() >= manager.minimum_distance, "Offscreen around moved player")
		sectors[floori(wrapf(offset.angle(), 0, TAU) * 8 / TAU)] = true
	_check(sectors.size() == 8, "All eight angular sectors")
	_check(not manager._spawn_position(manager.spawn_bounds.grow(100), true).is_finite(), "No visible recycling")
	manager.minimum_distance = 10000
	_check(not manager._spawn_position(edge, false).is_finite(), "No unsafe fallback")


func _run() -> void:
	change_scene_to_file("res://scenes/andrew_test.tscn")
	await scene_changed
	var player = current_scene.get_node("Andrew")
	var progress: Progression = current_scene.get_node("Progression")
	var timer: RunTimer = current_scene.get_node("RunTimer")
	var manager = current_scene.get_node("EnemySpawnManager")
	var drops: DropManager = manager.drops
	var panel := current_scene.get_node("DeveloperPanel")
	var hud := current_scene.get_node("GameplayHUD")
	var slots: Array = manager.schedule.unlocks
	_check(slots.size() == 12 and slots[0].seconds == 0 and slots[11].seconds == 1080, "Enemy schedule")
	_check(manager.heavy_percentage() == 25 and manager.schedule.heavy_unlock == 60, "Heavy defaults")
	_check(drops.vial_chance == 0.15 and drops.orb_chance == 0.50 and drops.orb_xp == 10, "Drop defaults")
	_check(progress.required == 100 and progress.level_cap == 10, "XP defaults")
	manager.set_heavy_percentage(100)
	timer._process(9.99)
	_check(manager.target_population == 4, "Initial population")
	timer._process(0.01)
	_check(manager.target_population == 6 and panel.population.value == 6, "Ramp")
	timer._process(49.99)
	_check(manager._pick_enemy().id == "generic_zombie_a", "Heavy locked")
	timer._process(0.01)
	_check(manager._pick_enemy().id == "heavy_zombie_a", "Heavy unlocked")
	_compare_ramps(timer, panel, manager)
	for passive_timer in player.passive_timers():
		passive_timer.stop()
	player.orbital_blades_enabled = false
	for i in 12:
		await physics_frame
	var partial := get_node_count_in_group("living_zombies")
	_check(partial > 0 and partial <= 3, "Paced arrival after jump")
	manager.replenish_interval = 0.01
	for i in 400:
		if get_node_count_in_group("living_zombies") == 360:
			break
		await physics_frame
	var crowd := get_nodes_in_group("living_zombies")
	_check(crowd.size() == 360, "Catch-up population")
	for body in crowd:
		_check(manager.spawn_bounds.has_point(body.global_position), "Catch-up within bounds")
	panel.population.value = 0
	timer._process(10)
	await process_frame
	await process_frame
	_check(manager.target_population == 0 and get_nodes_in_group("pickups").is_empty(), "Retirement")
	panel.population.value = 1
	for i in 4:
		await physics_frame
	drops.vial_chance = 1
	drops.orb_chance = 1
	var enemy = get_first_node_in_group("living_zombies")
	enemy.global_position = player.global_position + Vector2(1800, 0)
	var original_id: int = enemy.zombie_id
	for i in 10:
		await physics_frame
	var view: Rect2 = manager.get_canvas_transform().affine_inverse() * root.get_visible_rect()
	_check(enemy.zombie_id == original_id and enemy.global_position.distance_to(player.global_position) < manager.recycle_distance, "Recycled in place")
	_check(not view.has_point(enemy.global_position) and get_nodes_in_group("pickups").is_empty(), "Hidden reward-free recycling")
	enemy.global_position = player.global_position
	enemy.take_damage(100)
	enemy.take_damage(100)
	await process_frame
	for i in 5:
		await physics_frame
	_check(get_node_count_in_group("living_zombies") == 1 and get_first_node_in_group("living_zombies").zombie_id != original_id, "Replacement")
	_check(progress.vials == 1 and progress.xp == 10, "Collect both drops once")
	_check(get_nodes_in_group("pickups").is_empty(), "Pickup cleanup")
	_check(hud.get_node("%Vials").text == "VIALS 1" and is_equal_approx(hud.get_node("%XPProgress").value, 0.1), "HUD")
	player.take_damage(10)
	progress.add_xp(295)
	_check(progress.level == 3 and progress.xp == 5 and progress.total_xp == 305 and progress.required == 400, "XP overflow")
	_check(hud.get_node("%XP").text == "5 / 400 XP" and is_equal_approx(hud.get_node("%XPProgress").value, 5.0 / 400), "Overflow bar")
	_check(player.max_health == 100 and player.current_health == 90 and player.speed == 200 and player.damage_bonus == 0, "Leveling leaves combat stats unchanged")
	panel.get_node("%TacticalGrenade").button_pressed = true
	panel.get_node("%MissileLauncher").button_pressed = true
	player._drop_grenade()
	player._fire()
	player._fire_missile()
	var shots := 0
	for child in current_scene.get_children():
		if "damage" in child:
			shots += 1
			_check(child.damage == 10, "No level damage bonus")
	_check(shots == 3, "All Passives")
	panel.get_node("%ForceLevel").pressed.emit()
	_check(progress.level == 4, "Developer level")
	for cost in [800, 1600, 3200, 6400, 12800]:
		_check(progress.required == cost, "Doubling XP requirement")
		progress.add_xp(cost)
	_check(progress.required == 25600, "Final level cost")
	progress.add_xp(25610)
	var total := progress.total_xp
	_check(total == 51100 and progress.required == 0 and hud.get_node("%XPProgress").value == 1, "Full bar at cap")
	progress.add_xp(10)
	_check(progress.level == 10 and progress.total_xp == total and hud.get_node("%XP").text == "MAX", "Cap")
	panel.get_node("%SpawnVial").pressed.emit()
	panel.get_node("%SpawnOrb").pressed.emit()
	_check(get_nodes_in_group("pickups").size() == 2, "Spawn tools")
	var items := get_nodes_in_group("pickups")
	var observed := {}
	for item in items:
		var sprite: AnimatedSprite2D = item.get_node("Sprite")
		var frames := sprite.sprite_frames
		var idle := sprite.animation
		_check(sprite.is_playing() and frames.get_animation_loop(idle), "Looping idle")
		_check(frames.get_frame_count(idle) == 4 and frames.get_animation_speed(idle) == 6, "Idle timing")
		_check(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and sprite.scale == Vector2.ONE, "Pixel scale")
		for i in 4:
			var frame: AtlasTexture = frames.get_frame_texture(idle, i)
			_check(frame.region == Rect2(i * 32, 0, 32, 32), "Pickup atlas region")
			_check(frame.atlas.resource_path.ends_with(String(idle).trim_suffix("_idle") + "_pickup.png"), "Sheet")
		observed[idle] = {}
	for tick in 50:
		await process_frame
		for item in items:
			var sprite: AnimatedSprite2D = item.get_node("Sprite")
			observed[sprite.animation][sprite.frame] = true
	for idle in [&"vial_idle", &"xp_orb_idle"]:
		_check(observed.get(idle, {}).size() == 4, "All frames played for " + String(idle))
	player.take_damage(999)
	await scene_changed
	progress = current_scene.get_node("Progression")
	player = current_scene.get_node("Andrew")
	_check(progress.level == 1 and progress.total_xp == 0 and progress.vials == 0 and progress.xp == 0, "Reset")
	_check(player.max_health == 100 and player.speed == 200 and player.damage_bonus == 0, "Stat reset")
	await physics_frame
	await physics_frame
	_check(get_nodes_in_group("pickups").is_empty() and get_first_node_in_group("living_zombies").scene_file_path.ends_with("/generic_zombie.tscn"), "World reset")
	manager = current_scene.get_node("EnemySpawnManager")
	timer = current_scene.get_node("RunTimer")
	_check(manager.target_population == 4, "Restored default baseline")
	timer._process(10)
	_check(manager.target_population == 6, "Fresh scaling after restart")
	current_scene.get_node("DeveloperPanel").population.value = 0
	timer.next_stage()
	_check(manager.target_population == 0, "Zero suspends scaling across skips")
	await _test_positions(manager, player)
	print("Chapter 06 failures: ", failures)
	quit(1 if failures else 0)
