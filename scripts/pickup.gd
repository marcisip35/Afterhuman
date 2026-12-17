extends Area2D

signal collected

var player: CharacterBody2D


func configure(target: CharacterBody2D, vial: bool) -> void:
	player = target
	$Sprite.play(&"vial_idle" if vial else &"xp_orb_idle")
	body_entered.connect(_collect)


func _collect(body: Node2D) -> void:
	if body != player or player.is_dead or is_queued_for_deletion():
		return
	queue_free()
	collected.emit()
