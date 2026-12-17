class_name RunTimer
extends Node

signal stage_changed(stage: int)
signal run_completed
signal updated

const STAGE_COUNT := 7
const STAGE_SECONDS := 180.0
const RUN_SECONDS := 1200.0

var elapsed := 0.0
var current_stage := 1
var stage_elapsed: float:
	get:
		return elapsed - (current_stage - 1) * STAGE_SECONDS
var stage_duration: float:
	get:
		return minf(STAGE_SECONDS, RUN_SECONDS - (current_stage - 1) * STAGE_SECONDS)
var stage_progress: float:
	get:
		return stage_elapsed / stage_duration


func _process(delta: float) -> void:
	_advance_to(elapsed + delta)


func next_stage() -> void:
	if is_processing() and can_process() and current_stage < STAGE_COUNT:
		jump_to(current_stage * STAGE_SECONDS)


func jump_to(seconds: float) -> void:
	if is_processing() and can_process() and seconds > elapsed:
		_advance_to(seconds)


func _advance_to(seconds: float) -> void:
	if elapsed >= RUN_SECONDS:
		return
	# Snap away floating-point drift from repeated fractional frame times.
	if absf(seconds - roundf(seconds)) < 0.00000001:
		seconds = roundf(seconds)
	while current_stage < STAGE_COUNT and seconds >= current_stage * STAGE_SECONDS:
		elapsed = current_stage * STAGE_SECONDS
		current_stage += 1
		stage_changed.emit(current_stage)
	elapsed = minf(seconds, RUN_SECONDS)
	updated.emit()
	if elapsed >= RUN_SECONDS:
		set_process(false)
		run_completed.emit()
