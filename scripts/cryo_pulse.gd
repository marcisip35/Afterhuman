extends AnimatedSprite2D

@export_range(1, 1000, 1, "or_greater", "suffix:px") var radius := 160.0
@export_range(0, 1000, 1, "or_greater", "suffix:HP") var damage := 0
@export_range(0, 100, 1, "suffix:%") var slow_percent := 40.0
@export_range(0.01, 10, 0.01, "or_greater", "suffix:s") var slow_duration := 1.0


var opacity_percent: float:
	get:
		return self_modulate.a * 100.0


func set_opacity_percent(value: float) -> void:
	self_modulate.a = clampf(value / 100.0, 0.0, 1.0)


func activate(player: Node2D) -> void:
	global_position = player.global_position
	scale = Vector2.ONE * (radius * 2.0 / 64.0)
	play(&"attack")
	for enemy in get_tree().get_nodes_in_group(&"living_zombies"):
		if enemy.is_queued_for_deletion():
			continue
		if global_position.distance_squared_to(enemy.global_position) <= radius * radius:
			if damage > 0:
				enemy.take_damage(damage)
			if slow_percent > 0 and enemy.is_in_group(&"living_zombies"):
				enemy.apply_slow(slow_percent, slow_duration)
