class_name MapConfig
extends Resource

@export var tileset_texture: Texture2D
@export var map_size := Vector2i(64, 64)
@export var tile_size := Vector2i(32, 32)
@export_range(1, 8, 1, "or_greater") var tile_scale: int = 2
@export var tile_weights := PackedFloat32Array([1.0])
@export var generation_seed: int = 1


func is_valid() -> bool:
	if not tileset_texture or tile_scale < 1:
		return false
	if map_size.x <= 0 or map_size.y <= 0 or tile_size.x <= 0 or tile_size.y <= 0:
		return false
	var pixels := Vector2i(tileset_texture.get_size())
	var atlas_size := pixels / tile_size
	if pixels % tile_size != Vector2i.ZERO or tile_weights.size() != atlas_size.x * atlas_size.y:
		return false
	var total := 0.0
	for weight in tile_weights:
		if weight < 0.0:
			return false
		total += weight
	return total > 0.0 and is_finite(total)
