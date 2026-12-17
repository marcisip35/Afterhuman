extends Node2D

@export_range(0, 128, 1, "or_greater", "suffix:px") var start_height: float = 52.0
@export_range(0, 128, 1, "or_greater", "suffix:px") var rise_distance: float = 30.0
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:s") var duration: float = 0.8

var impact_position: Vector2
var amount: int


func _ready() -> void:
	$Label.text = str(amount)
	global_position = impact_position + Vector2.UP * start_height

	var tween := create_tween().set_parallel()
	tween.tween_property(self, "global_position:y", global_position.y - rise_distance, duration)
	tween.tween_property(self, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
