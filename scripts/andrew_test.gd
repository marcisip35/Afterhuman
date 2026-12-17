extends Node2D

@onready var camera: Camera2D = $Andrew/Camera2D


func _ready() -> void:
	var bounds: Rect2 = $WorldMap.bounds
	if not bounds.has_area():
		return
	$Andrew.global_position = bounds.get_center()
	# Allow for the larger zombie's 16.8 px foot collider.
	$EnemySpawnManager.spawn_bounds = $WorldMap.playable_bounds.grow(-18.0)
	camera.limit_left = ceili(bounds.position.x)
	camera.limit_top = ceili(bounds.position.y)
	camera.limit_right = floori(bounds.end.x)
	camera.limit_bottom = floori(bounds.end.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	camera.reset_smoothing()
	camera.force_update_scroll()


func _fit_camera() -> void:
	# Zoom in only when the viewport would show space outside a small map.
	var ratio: Vector2 = get_viewport_rect().size / $WorldMap.bounds.size
	camera.zoom = Vector2.ONE * maxf(1.0, ceilf(maxf(ratio.x, ratio.y)))


func _on_andrew_died() -> void:
	$RunTimer.set_process(false)
	print("[Andrew] Died. Restarting after the death animation.")
	await $Andrew.death_animation_finished
	get_tree().reload_current_scene.call_deferred()
