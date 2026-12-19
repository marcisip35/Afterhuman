extends SceneTree

var failures := 0
var panel
var manager
var tabs: TabContainer
var rate: HSlider


func _initialize() -> void:
	_run.call_deferred()
	create_timer(45).timeout.connect(func(): quit(1))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _active() -> int:
	return get_node_count_in_group(&"living_zombies")


func _test_rates() -> void:
	# At 60 Hz, 96 ticks span 20 normal replenishment intervals.
	panel.population.value = 100
	for step in range(1, 13):
		rate.value = step * 0.25
		panel.get_node("%Refill").pressed.emit()
		await _ticks(96)
		var arrivals := _active()
		print(rate.value, "x arrivals in 1.6 s: ", arrivals)
		_check(absi(arrivals - step * 5) <= 1, "Actual frequency at %s" % rate.value)
		_check(panel.get_node("%SpawnRateValue").text == String.num(rate.value, 2) + "×", "Rate readout")
		for enemy in get_nodes_in_group(&"living_zombies"):
			_check(manager.spawn_bounds.has_point(enemy.global_position), "Spawn bounds")
	panel.population.value = 3
	await _ticks(30)
	_check(_active() == 3, "3x respects target")
	var enemies := get_nodes_in_group(&"living_zombies")
	rate.value = 0
	await _ticks(60)
	_check(get_nodes_in_group(&"living_zombies") == enemies, "Zero retains existing enemies")
	enemies[0].take_damage(999)
	await _ticks(60)
	_check(_active() == 2, "Zero stops replacements")
	_check(panel.get_node("%EnemyStats").text.contains("Active 2  /  Target 3"), "Live count after death")
	rate.value = 3
	await _ticks(12)
	_check(_active() == 3, "Resume respects target")


func _run() -> void:
	change_scene_to_file("res://scenes/andrew_test.tscn")
	await scene_changed
	panel = current_scene.get_node("DeveloperPanel")
	manager = current_scene.get_node("EnemySpawnManager")
	tabs = panel.get_node("%Tabs")
	rate = panel.get_node("%SpawnRate")
	var player = current_scene.get_node("Andrew")
	var timer: RunTimer = current_scene.get_node("RunTimer")
	_check(tabs.get_tab_count() == 3 and tabs.current_tab == 0, "Three tabs")
	_check(rate.min_value == 0 and rate.max_value == 3 and rate.step == 0.25 and rate.value == 1, "Slider defaults")
	var cooldown = panel.get_node("%Passives/List/Entries/BlueLaserSettings/cooldown")
	cooldown.value = 4
	var remaining: float = player.fire_timer.time_left
	tabs.current_tab = 1
	await _ticks(5)
	_check(tabs.get_current_tab_control() == panel.get_node("%Player"), "Player tab")
	player.take_damage(3)
	_check(panel.get_node("%Health").text == "97 / 100 HP", "Live health")
	panel.invincible.button_pressed = true
	panel.get_node("%AddXP").pressed.emit()
	_check(current_scene.get_node("Progression").xp == 10, "Progression tools")
	tabs.current_tab = 2
	await _ticks(5)
	_check(tabs.get_current_tab_control() == panel.get_node("%Enemies"), "Enemies tab")
	_check(panel.get_node("%EnemyStats").text.contains("Unlocked variants 1 / 12"), "Fresh pool")
	_check(player.fire_timer.time_left < remaining and player.fire_timer.time_left > 3, "Timer uninterrupted")
	_check(timer.elapsed > 0 and player.invincible and cooldown.value == 4, "Tab state retained")
	for tab in ["Player", "Enemies"]:
		var page = panel.get_node("%" + tab)
		_check(page.get_node("Content").size.x <= page.size.x, "No clipped content " + tab)
	panel.get_node("%Passives/Actions/DisableAll").pressed.emit()
	timer.set_process(false)
	await _test_rates()
	timer.set_process(true)
	rate.value = 0
	panel.heavy_percent.value = 80
	var choice: OptionButton = panel.get_node("%EnemyChoice")
	choice.select(12)
	choice.item_selected.emit(12)
	tabs.current_tab = 1
	panel.get_node("%NextStage").pressed.emit()
	tabs.current_tab = 2
	await _ticks(12)
	_check(rate.value == 0 and _active() == 3 and manager.target_population == 39, "Skip scales without spawning")
	_check(panel.get_node("%EnemyStats").text.contains("Unlocked variants 3 / 12"), "Actual scheduled pool during override")
	_check(manager.test_enemy.id == "runner_d" and manager.heavy_percentage() == 80, "Enemy overrides retained")
	reload_current_scene()
	await scene_changed
	panel = current_scene.get_node("DeveloperPanel")
	manager = current_scene.get_node("EnemySpawnManager")
	_check(manager.spawn_rate == 1 and manager.target_population == 4 and manager.heavy_percentage() == 25, "Default spawn settings")
	_check(manager.test_enemy == null and panel.get_node("%EnemyChoice").selected == 0, "Scheduled pool restored")
	_check(not panel.invincible.button_pressed and not current_scene.get_node("Andrew").invincible, "Player reset")
	_check(panel.get_node("%BlueLaser").button_pressed and current_scene.get_node("Andrew").fire_timer.wait_time == 3, "Passive reset")
	print("Developer tabs failures: ", failures)
	quit(1 if failures else 0)
