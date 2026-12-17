class_name SpawnSchedule
extends Node

signal population_changed(value: int)

@export var timer: RunTimer
@export var manager: Node2D
@export_range(1, 60) var interval := 10
@export var increments: Array[int] = [2, 2, 3, 3, 3, 4, 4]
@export var heavy_unlock := 60.0
@export var unlocks: Array[EnemyUnlock] = _default_unlocks()


func _default_unlocks() -> Array[EnemyUnlock]:
	var slots: Array[EnemyUnlock] = []
	for stage in range(2, RunTimer.STAGE_COUNT + 1):
		for index in (1 if stage == 2 else 2):
			var entry := EnemyUnlock.new()
			entry.stage = stage
			entry.resource_name = "Stage %d / Enemy %d" % [stage, index + 1]
			slots.append(entry)
	return slots

var _base_population: int
var _base_tick := 0
var _tick := 0


func _ready() -> void:
	_base_population = manager.target_population
	timer.updated.connect(_update)


func set_population(value: int) -> void:
	# An explicit developer edit starts a new baseline at the current tick.
	_base_population = maxi(0, value)
	_base_tick = floori(timer.elapsed / interval)
	manager.target_population = _base_population


func _update() -> void:
	var due := floori(timer.elapsed / interval)
	if due <= _tick:
		return
	_tick = due
	if _base_population == 0:
		return
	# Natural ticks and jumps use the same absolute target, independent of live enemies.
	var count := _base_population
	for tick in range(_base_tick + 1, due + 1):
		var stage_index := mini(floori(tick * interval / RunTimer.STAGE_SECONDS), RunTimer.STAGE_COUNT - 1)
		if stage_index < increments.size():
			count += maxi(0, increments[stage_index])
	if count != manager.target_population:
		manager.target_population = count
		population_changed.emit(count)


func choose(generic: PackedScene, heavy: PackedScene, generic_weight: int, heavy_weight: int) -> PackedScene:
	# Reserve the Heavy probability before splitting the remaining pool.
	var combined := generic_weight + heavy_weight
	if heavy and timer.elapsed >= heavy_unlock and combined > 0:
		if randi_range(1, combined) <= heavy_weight:
			return heavy
	var total := generic_weight
	var chosen := generic
	for entry in unlocks:
		if entry and entry.scene and timer.current_stage >= entry.stage:
			total += entry.weight
			if randi_range(1, total) <= entry.weight:
				chosen = entry.scene
	return chosen
