extends Node2D


func _on_andrew_died() -> void:
	print("[Andrew] Died. Restarting after the death animation.")
	await $Andrew.death_animation_finished
	get_tree().reload_current_scene.call_deferred()
