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

@export var pixelated := false:
	set(value):
		pixelated = value
		queue_redraw()


func _draw() -> void:
	if pixelated:
		# Sample the ellipse at row centers and keep every edge on the pixel grid.
		for row in int(height):
			var y := (row + 0.5) * 2.0 / height - 1.0
			var half_span := roundf(width * 0.5 * sqrt(1.0 - y * y))
			var strip := Rect2(-half_span, row - floorf(height * 0.5), half_span * 2.0, 1)
			draw_rect(strip, Color(0, 0, 0, opacity))
		return

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width * 0.5, Color(0, 0, 0, opacity))
