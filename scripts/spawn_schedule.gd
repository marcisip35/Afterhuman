class_name SpawnSchedule
extends Node

signal population_changed(value: int)

@export var timer: RunTimer
@export var manager: Node2D
@export_range(1, 60) var interval := 10
@export var increments: Array[int] = [2, 2, 3, 3, 3, 4, 4]
@export_range(0, 100, 1, "suffix:%") var runner_percentage := 10
@export var unlocks: Array[EnemyUnlock] = [
	EnemyUnlock.new(EnemyUnlock.Kind.GENERIC, 0, 0),
	EnemyUnlock.new(EnemyUnlock.Kind.HEAVY, 0, 60),
	EnemyUnlock.new(EnemyUnlock.Kind.GENERIC, 1, 180),
	EnemyUnlock.new(EnemyUnlock.Kind.HEAVY, 1, 240),
	EnemyUnlock.new(EnemyUnlock.Kind.GENERIC, 2, 360),
	EnemyUnlock.new(EnemyUnlock.Kind.HEAVY, 2, 420),
	EnemyUnlock.new(EnemyUnlock.Kind.GENERIC, 3, 540),
	EnemyUnlock.new(EnemyUnlock.Kind.HEAVY, 3, 600),
	EnemyUnlock.new(EnemyUnlock.Kind.RUNNER, 0, 720),
	EnemyUnlock.new(EnemyUnlock.Kind.RUNNER, 1, 780),
	EnemyUnlock.new(EnemyUnlock.Kind.RUNNER, 2, 900),
	EnemyUnlock.new(EnemyUnlock.Kind.RUNNER, 3, 1080),
]

var heavy_unlock: float:
	get:
		var first := INF
		for entry in unlocks:
			if entry and entry.archetype == EnemyUnlock.Kind.HEAVY:
				first = minf(first, entry.seconds)
		return first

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


func eligible() -> Array:
	# Read absolute gameplay time so jumps and normal ticks share every unlock.
	var pools := [[], [], []]
	for entry in unlocks:
		if entry and timer.elapsed >= entry.seconds:
			pools[entry.archetype].append(entry)
	return pools


func choose(heavy_percent: float) -> EnemyUnlock:
	var pools := eligible()
	var heavy: Array = pools[EnemyUnlock.Kind.HEAVY]
	var runners: Array = pools[EnemyUnlock.Kind.RUNNER]
	var generic: Array = pools[EnemyUnlock.Kind.GENERIC]
	# Reserve Heavy first, then take Runner's share from the remaining percentage.
	var roll := randf() * 100.0
	var heavy_share := 0.0 if heavy.is_empty() else heavy_percent
	if not heavy.is_empty() and (roll < heavy_share or heavy_share >= 100.0):
		return heavy.pick_random()
	if not runners.is_empty() and roll < heavy_share + runner_percentage:
		return runners.pick_random()
	return generic.pick_random() if not generic.is_empty() else null
