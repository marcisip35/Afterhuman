extends Node2D

@export var config: MapConfig

var bounds: Rect2
var playable_bounds: Rect2

@onready var ground: TileMapLayer = $Ground


func _ready() -> void:
	if not config or not config.is_valid():
		push_error("Check map dimensions, atlas texture and tile weights. At least one weight must be positive.")
		return

	var size := Vector2(config.map_size * config.tile_size * config.tile_scale)
	ground.position = (-size * 0.5).floor()
	ground.scale = Vector2.ONE * config.tile_scale
	bounds = Rect2(ground.global_position, size)
	_build_ground()

	# Foot colliders sit below the sprites. Leave room for heads and the health bar.
	playable_bounds = bounds.grow_individual(-12, -52, -12, -4)
	var start := playable_bounds.position - global_position
	var end := playable_bounds.end - global_position
	_add_wall(Vector2.RIGHT, start.x)
	_add_wall(Vector2.LEFT, -end.x)
	_add_wall(Vector2.DOWN, start.y)
	_add_wall(Vector2.UP, -end.y)


func _build_ground() -> void:
	var atlas := TileSetAtlasSource.new()
	atlas.texture = config.tileset_texture
	atlas.texture_region_size = config.tile_size
	atlas.use_texture_padding = true
	var coordinates: Array[Vector2i] = []
	var grid := atlas.get_atlas_grid_size()
	for y in grid.y:
		for x in grid.x:
			var cell := Vector2i(x, y)
			atlas.create_tile(cell)
			coordinates.append(cell)

	var tiles := TileSet.new()
	tiles.tile_size = config.tile_size
	var source := tiles.add_source(atlas)
	ground.tile_set = tiles

	var rng := RandomNumberGenerator.new()
	rng.seed = config.generation_seed
	for y in config.map_size.y:
		for x in config.map_size.x:
			var tile := rng.rand_weighted(config.tile_weights)
			ground.set_cell(Vector2i(x, y), source, coordinates[tile])


func _add_wall(normal: Vector2, distance: float) -> void:
	var wall := WorldBoundaryShape2D.new()
	wall.normal = normal
	wall.distance = distance
	var collider := CollisionShape2D.new()
	collider.shape = wall
	$Perimeter.add_child(collider)
