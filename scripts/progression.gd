class_name Progression
extends Node

signal changed
signal leveled_up(level: int)

@export var player: CharacterBody2D
@export_range(1, 100) var level_cap := 10
@export_range(1, 1000) var initial_xp := 100
@export_range(1.0, 2.0, 0.01) var growth := 2.0
@export var health_gain := 5
@export var speed_gain := 3.0
@export var damage_gain := 1

var level := 1
var xp := 0
var total_xp := 0
var vials := 0
var required: int:
	get:
		return 0 if level >= level_cap else roundi(initial_xp * pow(growth, level - 1))


func add_vial() -> void:
	if not player.is_dead:
		vials += 1
		changed.emit()


func add_xp(amount: int) -> void:
	if player.is_dead or amount <= 0 or level >= level_cap:
		return
	while amount > 0 and level < level_cap:
		var threshold := required
		var gain := mini(amount, threshold - xp)
		amount -= gain
		xp += gain
		total_xp += gain
		if xp == threshold:
			xp = 0
			level += 1
			player.apply_level_gain(health_gain, speed_gain, damage_gain)
			leveled_up.emit(level)
	changed.emit()


func force_level() -> void:
	add_xp(required - xp)
