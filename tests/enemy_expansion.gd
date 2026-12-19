extends SceneTree

const TIMES := [0, 60, 180, 240, 360, 420, 540, 600, 720, 780, 900, 1080]
const IDS := [
	"generic_zombie_a", "heavy_zombie_a", "generic_zombie_b", "heavy_zombie_b",
	"generic_zombie_c", "heavy_zombie_c", "generic_zombie_d", "heavy_zombie_d",
	"runner_a", "runner_b", "runner_c", "runner_d",
]

var failures := 0
var manager
var panel
var player


func _initialize() -> void:
	_run.call_deferred()
	create_timer(90).timeout.connect(func(): quit(1))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check_pool(schedule: SpawnSchedule, count: int) -> void:
	var ids := []
	for pool in schedule.eligible():
		for entry in pool:
			ids.append(entry.id)
	ids.sort()
	var expected := IDS.slice(0, count)
	expected.sort()
	_check(ids == expected, "Pool at %s seconds" % schedule.timer.elapsed)


func _distribution(schedule: SpawnSchedule, shares: Array) -> void:
	var counts := {}
	var totals := [0, 0, 0]
	const SAMPLES := 40000
	for i in SAMPLES:
		var entry := schedule.choose(25)
		counts[entry.id] = counts.get(entry.id, 0) + 1
		totals[entry.archetype] += 1
	var pools := schedule.eligible()
	for kind in 3:
		_check(absf(totals[kind] * 100.0 / SAMPLES - shares[kind]) < 1, "Archetype share")
		for entry in pools[kind]:
			var actual: float = counts.get(entry.id, 0) * 100.0 / SAMPLES
			_check(absf(actual - float(shares[kind]) / pools[kind].size()) < 1, "Share " + entry.id)
	print("At ", schedule.timer.elapsed, " seconds, Generic/Heavy/Runner out of ", SAMPLES, ": ", totals)


func _test_schedule() -> void:
	var schedule := SpawnSchedule.new()
	schedule.timer = RunTimer.new()
	seed(3807)
	for index in TIMES.size():
		if index > 0:
			schedule.timer._advance_to(TIMES[index] - 0.01)
			_check_pool(schedule, index)
		schedule.timer._advance_to(TIMES[index])
		_check_pool(schedule, index + 1)
		match TIMES[index]:
			0: _distribution(schedule, [100, 0, 0])
			60, 600: _distribution(schedule, [75, 25, 0])
			720, 1080: _distribution(schedule, [65, 25, 10])
	schedule.timer.free()
	schedule.free()


func _test_enemy(index: int, side: String) -> void:
	var id: String = IDS[index]
	var choice: OptionButton = panel.get_node("%EnemyChoice")
	choice.select(index + 1)
	choice.item_selected.emit(index + 1)
	panel.get_node("%Refill").pressed.emit()
	await _ticks(8)
	var enemy = get_first_node_in_group("living_zombies")
	_check(enemy.enemy_id == id and get_node_count_in_group("living_zombies") == 1, "Override " + id)
	var hp: int = [10, 20, 20, 40, 40, 80, 80, 160, 20, 40, 80, 160][index]
	var speed := 160 if id.begins_with("runner") else 80
	var damage := 5 if id.begins_with("generic") else 10
	var heavy := id.begins_with("heavy")
	_check(enemy.health == hp and enemy.max_health == hp, "Full HP " + id)
	_check(enemy.speed == speed and enemy.contact_damage == damage, "Stats " + id)
	var sprite: AnimatedSprite2D = enemy.sprite
	var scale := 2.4 if heavy else 2.0
	_check(sprite.scale.is_equal_approx(Vector2.ONE * scale) and sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Scale and filter " + id)
	var direction := 1 if side == "right" else -1
	enemy.global_position = player.global_position - Vector2(200 * direction, 0)
	await _ticks(3)
	_check(sprite.animation == "walk_" + side and sprite.is_playing(), "Walk " + id)
	_check(absf(enemy.get_real_velocity().x - speed * direction) < 0.05, "Pursuit " + id)
	var prefix := id.trim_suffix("_a")
	var move := "run" if id.begins_with("runner") else "walk"
	var atlas: AtlasTexture = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	_check(atlas.atlas.resource_path.ends_with("/%s_%s_%s.png" % [prefix, move, side]), "Sheet " + id)
	enemy.take_damage(1)
	if id == "heavy_zombie_a":
		_check(sprite.self_modulate.g < 1, "Original Heavy flash")
	else:
		_check(sprite.animation == "hurt_" + side, "Hurt " + id)
	await _ticks(5)
	if heavy:
		_check(enemy.velocity.length() > 0, "Heavy keeps moving " + id)
	else:
		_check(enemy.velocity == Vector2.ZERO, "Hurt interrupts pursuit " + id)
	await _ticks(14)
	_check(sprite.animation == "walk_" + side, "Recover " + id)
	var before: int = player.current_health
	enemy.global_position = player.global_position - Vector2(enemy.stopping_distance * direction, 0)
	await _ticks(5)
	_check(before - player.current_health == damage, "Contact " + id)
	if side == "right":
		print(id, " HP=", enemy.max_health, " speed=", enemy.speed, " contact=", before - player.current_health)
	player.current_health = player.max_health
	enemy.take_damage(hp)
	enemy.take_damage(hp)
	_check(sprite.animation == "die_" + side and not enemy.is_in_group("living_zombies"), "Death " + id)
	await _ticks(21)
	_check(is_instance_valid(enemy) and sprite.frame == 3, "Last death frame " + id)
	await _ticks(7)
	_check(not is_instance_valid(enemy), "Death cleanup " + id)


func _run() -> void:
	_test_schedule()
	change_scene_to_file("res://scenes/andrew_test.tscn")
	await scene_changed
	manager = current_scene.get_node("EnemySpawnManager")
	panel = current_scene.get_node("DeveloperPanel")
	player = current_scene.get_node("Andrew")
	player.log_damage = false
	panel.get_node("%Passives/Actions/DisableAll").pressed.emit()
	panel.population.value = 1
	var timer: RunTimer = current_scene.get_node("RunTimer")
	timer.set_process(false)
	manager.drops.orb_chance = 0
	manager.drops.vial_chance = 0
	_check(panel.get_node("%EnemyChoice").item_count == 13, "All test choices plus Scheduled")
	for index in IDS.size():
		await _test_enemy(index, "right")
		await _test_enemy(index, "left")
	_check(timer.elapsed < 60, "No unlock required")
	var choice: OptionButton = panel.get_node("%EnemyChoice")
	choice.select(0)
	choice.item_selected.emit(0)
	_check(manager.test_enemy == null and manager._pick_enemy().id == IDS[0], "Return to schedule")
	var existing = get_first_node_in_group("living_zombies")
	timer.set_process(true)
	for count in [3, 5, 7, 9, 11, 12]:
		panel.get_node("%NextStage").pressed.emit()
		_check_pool(manager.schedule, count)
	_check(existing.is_in_group("living_zombies"), "Unlock retains existing enemy")
	current_scene.get_node("Progression").force_level()
	panel.population.value = 1
	await _test_enemy(11, "right")
	player.take_damage(999)
	await scene_changed
	_check(current_scene.get_node("DeveloperPanel/%EnemyChoice").selected == 0, "Fresh schedule on reload")
	_check_pool(current_scene.get_node("SpawnSchedule"), 1)
	print("Enemy expansion failures: ", failures)
	quit(1 if failures else 0)
