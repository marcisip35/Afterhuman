extends SceneTree

const GENERIC := preload("res://scenes/generic_zombie.tscn")
const HEAVY := preload("res://scenes/heavy_zombie.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var target := Node2D.new()
	root.add_child(target)
	var schedule := SpawnSchedule.new()
	for entry in schedule.unlocks:
		await _wall(entry, target)
		await _crowd(entry, target)
	schedule.free()
	print("Enemy facing failures: ", failures)
	quit(1 if failures else 0)


func _wall(entry: EnemyUnlock, target: Node2D) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 4
	var collider := CollisionShape2D.new()
	collider.shape = RectangleShape2D.new()
	collider.shape.size = Vector2(20, 200)
	wall.add_child(collider)
	root.add_child(wall)
	var enemy = entry.instantiate(GENERIC, HEAVY)
	enemy.position = Vector2(80, 0)
	enemy.target = target
	target.position = Vector2(-300, 0)
	root.add_child(enemy)
	for tick in 100:
		await physics_frame
		if tick > 50:
			_check(enemy.sprite.animation == &"walk_left" and not enemy.sprite.is_playing(), "Blocked facing")
	_check(enemy.position.x > 20 and enemy.position.x < 30, "Reached wall")
	wall.queue_free()
	for tick in 6:
		await physics_frame
	_check(enemy.position.x < 21 and enemy.sprite.is_playing(), "Walk resumes")
	target.position = Vector2(300, 0)
	await physics_frame
	await physics_frame
	_check(enemy.sprite.animation == &"walk_right", "Clear reversal")
	enemy.queue_free()
	await physics_frame


func _crowd(entry: EnemyUnlock, target: Node2D) -> void:
	target.position = Vector2.ZERO
	var crowd := []
	var previous := {}
	var last_turn := {}
	var rapid_turns := 0
	for i in 48:
		var enemy = entry.instantiate(GENERIC, HEAVY)
		enemy.position = Vector2(i % 8 - 3.5, floori(i / 8.0) + 2) * 36
		enemy.target = target
		root.add_child(enemy)
		crowd.append(enemy)
	# Allow five seconds for the crowd to settle before counting turns.
	for tick in 480:
		await physics_frame
		if tick < 300:
			continue
		for enemy in crowd:
			if previous.get(enemy, enemy.sprite.animation) != enemy.sprite.animation:
				if tick - last_turn.get(enemy, 0) < 30:
					rapid_turns += 1
				last_turn[enemy] = tick
			previous[enemy] = enemy.sprite.animation
	print(entry.id, " crowd reversals within half a second: ", rapid_turns)
	_check(rapid_turns == 0, "Stable facing in a crowd")
	for enemy in crowd:
		enemy.queue_free()
	await physics_frame
