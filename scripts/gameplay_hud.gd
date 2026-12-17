extends CanvasLayer

@export var run_timer: RunTimer

@onready var clock: Label = %Clock
@onready var stage_label: Label = %Stage
@onready var progress: ProgressBar = %StageProgress

var _displayed_second := -1


func _ready() -> void:
	run_timer.updated.connect(_refresh)
	run_timer.stage_changed.connect(_show_stage)
	_show_stage(run_timer.current_stage)
	_refresh()


func _show_stage(stage: int) -> void:
	stage_label.text = "STAGE %02d / %02d" % [stage, RunTimer.STAGE_COUNT]


func _refresh() -> void:
	progress.value = run_timer.stage_progress
	var seconds := floori(run_timer.elapsed)
	if seconds != _displayed_second:
		_displayed_second = seconds
		clock.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
