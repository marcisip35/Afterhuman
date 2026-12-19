class_name EnemyUnlock
extends Resource

enum Kind { GENERIC, HEAVY, RUNNER }
const FOLDERS := ["generic_zombie", "heavy_zombie", "runner"]
const ANIMATION_FPS := {"walk": 6, "hurt": 16, "die": 10}

@export var archetype: Kind
@export_enum("A", "B", "C", "D") var tier := 0
@export_range(0, 1200, 1, "suffix:s") var seconds := 0

var id: String:
	get:
		return FOLDERS[archetype] + "_" + "abcd"[tier]

var _frames: SpriteFrames


func _init(kind := Kind.GENERIC, index := 0, at := 0) -> void:
	archetype = kind
	tier = index
	seconds = at


# Configure a fresh instance before its onready health reads max_health.
func instantiate(generic: PackedScene, heavy: PackedScene) -> CharacterBody2D:
	var enemy := (heavy if archetype == Kind.HEAVY else generic).instantiate() as CharacterBody2D
	enemy.enemy_id = id
	if archetype == Kind.RUNNER:
		enemy.max_health = 20
		enemy.speed *= 2.0
		enemy.contact_damage *= 2
	enemy.max_health *= 1 << tier

	# The original scenes already contain their A animations.
	if tier > 0 or archetype == Kind.RUNNER:
		if not _frames:
			_frames = _build_frames()
		var sprite: AnimatedSprite2D = enemy.get_node("AnimatedSprite2D")
		sprite.sprite_frames = _frames
		sprite.animation = &"walk_right"
	return enemy


func _build_frames() -> SpriteFrames:
	var folder: String = FOLDERS[archetype]
	var prefix := folder if tier == 0 else id
	# Runner A's supplied directory has a double underscore.
	var directory := "runner__a" if id == "runner_a" else id
	var path := "res://assets/sprites/enemies/%s/%s/%s_" % [folder, directory, prefix]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for action in ANIMATION_FPS:
		var source: String = "run" if action == "walk" and archetype == Kind.RUNNER else action
		for side in ["left", "right"]:
			var sheet := load(path + source + "_" + side + ".png") as Texture2D
			var animation := StringName(action + "_" + side)
			frames.add_animation(animation)
			frames.set_animation_loop(animation, action == "walk")
			frames.set_animation_speed(animation, ANIMATION_FPS[action])
			for index in 4:
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(32 * index, 0, 32, 32)
				frames.add_frame(animation, frame)
	return frames
