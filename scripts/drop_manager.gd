class_name DropManager
extends Node

const PICKUP := preload("res://scenes/pickup.tscn")

@export var progression: Progression
@export_range(0, 1, 0.01) var vial_chance := 0.15
@export_range(0, 1, 0.01) var orb_chance := 0.50
@export var orb_xp := 10



func roll(point: Vector2) -> void:
	var vial := randf() < vial_chance
	var orb := randf() < orb_chance
	if vial:
		spawn.call_deferred(point, true)
	if orb:
		var offset := Vector2(20, 0) if point.x < progression.player.global_position.x else Vector2(-20, 0)
		spawn.call_deferred(point + offset if vial else point, false)


func spawn(point: Vector2, vial: bool) -> void:
	var item := PICKUP.instantiate()
	item.configure(progression.player, vial)
	if vial:
		item.collected.connect(progression.add_vial)
	else:
		item.collected.connect(progression.add_xp.bind(orb_xp))
	item.position = get_parent().to_local(point)
	get_parent().add_child(item)
