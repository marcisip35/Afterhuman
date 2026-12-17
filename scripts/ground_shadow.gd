@tool
extends Node2D

@export_range(1, 128, 1, "or_greater", "suffix:px") var width: float = 32.0:
	set(value):
		width = value
		queue_redraw()

@export_range(1, 128, 1, "or_greater", "suffix:px") var height: float = 10.0:
	set(value):
		height = value
		queue_redraw()

@export_range(0.0, 1.0, 0.01) var opacity: float = 0.3:
	set(value):
		opacity = value
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width * 0.5, Color(0, 0, 0, opacity))
