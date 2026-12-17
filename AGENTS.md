# Afterhuman

- **Current chapter** — Chapter 02 — The Horde
- **Next task** — TASK-024 — Character Ground Shadows

## Chapter 02 — The Horde

| Task | Status |
| --- | --- |
| TASK-024 — Character Ground Shadows | Next |

### TASK-024 — Character Ground Shadows

The following setup and checks belong to Chapter 02 and are outside the
Chapter 01 checkpoint.

Instance `scenes/ground_shadow.tscn` directly under a character root, alongside
its AnimatedSprite2D. The root carries the shadow through movement independently
of animation frames. Andrew and Generic Zombie both use **Transform > Position**
of (0, 8) to center the ellipse at their soles. Adjust this local position for
other characters.

On GroundShadow, **Width** and **Height** default to 32 and 10 px. **Opacity**
defaults to 0.30. The editor previews changes. `scripts/ground_shadow.gd` draws
a black ellipse using Godot's cached drawing commands. It needs no texture,
per-frame script, physics shape or targeting group.

The grid draws at Z −2, shadows at −1 and Y-sorted character sprites at 0.
Zombie shadows leave the scene with their parent when disintegration finishes.
Replacements inherit the component from the Generic Zombie scene.

#### Manual checks

1. Press F5. Check that Andrew and all four zombies have a subtle ellipse
   centered under their feet. Walk diagonally and stop to check for wobble.
2. Cross in front of and behind a zombie. Check that shadows stay below every
   character and that the lower character still draws in front.
3. Watch a laser hit, disintegration and replacement. Check for a steady shadow
   during hurt, no leftover ellipse after death and a shadow on the new zombie.
4. In either character scene, select GroundShadow and preview changes to
   Width, Height, Opacity and Transform > Position. Restore the defaults.

## Chapter 01 — First Blood

**Completed on December 16, 2026.** The project owner finished manual
integration testing and accepted all Chapter 01 functionality.

| Task | Status |
| --- | --- |
| TASK-001 — Playable Andrew | Completed |
| TASK-002 — Zombie Sprite Generation | Completed |
| TASK-003 — Zombie movement and animation | Completed |
| TASK-004 — Zombie pursuit of Andrew | Completed |
| TASK-005 | Completed |
| TASK-006 — Blue Laser firing and targeting | Completed |
| TASK-007 — Zombie damage, hurt, death and replacement | Completed |
| TASK-008 | Completed |

### Chapter 01 checkpoint

Open `project.godot` in Godot 4.8 and press F5 to run
`scenes/andrew_test.tscn`. The accepted build includes Andrew, four pursuing
Generic Zombies, character collision and Y-sorting, automatic Blue Laser fire,
damage, hurt and death animations, and offscreen replacements.

The checkpoint includes the project configuration and icon, the ten sprite
sheets in the asset registry, the Andrew, Generic Zombie, Blue Laser and test
scenes, and the Andrew, Generic Zombie, laser and spawn manager scripts with
their `.gd.uid` files. Godot regenerates `.godot/` and `*.import` on import.
The manual checks below are retained for regression testing.

### TASK-007 — Zombie damage, hurt, death and replacement

| Inspector setting | Default | Location |
| --- | --- | --- |
| Damage | 10 | BlueLaser root in `scenes/blue_laser.tscn` |
| Max Health | 20 | GenericZombie root in `scenes/generic_zombie.tscn` |
| Target Population | 4 | EnemySpawnManager in `scenes/andrew_test.tscn` |

Each zombie starts at full health. A laser queues itself for deletion before
applying damage, so additional overlap callbacks cannot damage a second zombie.
The first default hit leaves 10 HP. The zombie pauses pursuit while the red
hurt animation plays once (0.25 s), then resumes in its previous facing.

A lethal hit clamps health to zero and starts disintegration immediately,
even during hurt. The zombie leaves `living_zombies` before emitting `died`.
It ignores further damage and defers disabling the foot collider until safe.
The sprite stays visible for the four death frames (0.4 s), then the node exits.

`scripts/enemy_spawn_manager.gd` keeps the authored starting positions up to
**Target Population**. On startup and after each death it counts living siblings
after physics and fills only vacant places. Replacements use **Enemy Scene**,
pursue **Target** and share Andrew's Y-sorted parent. They start beyond the
camera's visible rectangle in a random direction, at least 64 px from every
character, including other replacements created in the same frame.

#### Manual checks for TASK-007

1. Press F5 and watch one zombie through two successful hits. Random targeting
   means the hits may come several shots apart. For an isolated test, set
   **Target Population** to 1 before running.
2. Confirm the first hit briefly turns the zombie red, holds it still and
   restores the walk or idle pose. Move away to check that pursuit resumes.
3. Confirm the second hit goes straight to disintegration. Enable **Debug >
   Visible Collision Shapes** to check the dying zombie no longer blocks Andrew.
4. Use the Remote scene tree to check that one replacement appears offscreen,
   starts at 20 HP and approaches Andrew. A dying node may still be visible
   for 0.4 s after its replacement appears.
5. Restore **Target Population** to 4. Check repeated kills, both facing
   directions, movement, crowd stability, camera tracking and draw order.

### TASK-006 — Blue Laser firing and targeting

The test scene places four Generic Zombies around Andrew. Each pursues him
independently. Andrew's FireTimer **Wait Time** defaults to 3 seconds. Each
timeout picks one random member of the `living_zombies` group, skipping nodes
queued for deletion. An empty group produces no shot. Dying zombies leave the
group immediately.

Andrew's **Projectile Scene** defaults to `scenes/blue_laser.tscn`. Its Area2D
uses `scripts/laser.gd`. Set **Speed** (500 px/s) and **Lifetime** (3 seconds)
on the projectile root. Each shot keeps its launch direction and disappears
on the first living zombie impact or expiry. See TASK-007 for damage settings.

#### Collision and drawing order

The Y-sorted AndrewTest root draws characters with greater ground Y in front.
Keep characters as siblings at the same Z index. Each root is the center of
a 14 px radius foot collider. Andrew's sprite and camera sit 24 px above his
root and the zombie sprite sits 20 px above its root. The laser travels on
the same ground plane with the artwork 22 px above its collision point.

| Object | Physics layer | Mask |
| --- | --- | --- |
| Andrew | 1 (Player) | Zombies |
| Generic Zombie | 2 (Zombies) | Player and Zombies |
| Blue Laser | None | Zombies |

#### Manual checks

1. Press F5. Confirm all four zombies approach and Andrew fires one shot every
   three seconds. Move away for a longer view of each shot.
2. Check left, right and diagonal shots, rotation, straight travel and removal
   on contact. For easier observation temporarily lower **Speed** on BlueLaser.
3. Walk directly into a zombie, then approach at an angle. Check blocking,
   sliding and zombie separation with **Debug > Visible Collision Shapes**.
4. Walk above and below a zombie. The character with lower feet on screen
   should draw in front. Check camera centering and both walk cycles.
5. Run Andrew's scene alone with F6 to check that no shots appear without
   zombies. Restore any temporary Inspector changes.

### Asset registry

Paths are relative to `assets/sprites/`. All sprites use nearest filtering.
Characters use four horizontal 32 × 32 frames at 2× scale. Each laser sheet
has two horizontal 16 × 16 frames at native scale.

| Source PNG | Source size | Animation | FPS |
| --- | --- | --- | --- |
| `player/andrew/andrew_walk_left.png` | 128 × 32 | Andrew walk_left | 10 |
| `player/andrew/andrew_walk_right.png` | 128 × 32 | Andrew walk_right | 10 |
| `enemies/generic_zombie/generic_zombie_walk_left.png` | 128 × 32 | Generic Zombie walk_left | 6 |
| `enemies/generic_zombie/generic_zombie_walk_right.png` | 128 × 32 | Generic Zombie walk_right | 6 |
| `enemies/generic_zombie/generic_zombie_hurt_left.png` | 128 × 32 | Generic Zombie hurt_left | 16 |
| `enemies/generic_zombie/generic_zombie_hurt_right.png` | 128 × 32 | Generic Zombie hurt_right | 16 |
| `enemies/generic_zombie/generic_zombie_die_left.png` | 128 × 32 | Generic Zombie die_left | 10 |
| `enemies/generic_zombie/generic_zombie_die_right.png` | 128 × 32 | Generic Zombie die_right | 10 |
| `projectiles/blue_laser_left.png` | 32 × 16 | Blue Laser left | 10 |
| `projectiles/blue_laser_right.png` | 32 × 16 | Blue Laser right | 10 |

All six transparent Generic Zombie sheets use their native dimensions. Frames
start at x offsets 0, 32, 64 and 96 and display at 64 × 64. Only walking loops.

### Generic Zombie

Instance `scenes/generic_zombie.tscn` and assign Andrew to **Target** in the
Inspector. The floating CharacterBody2D has a circular foot collider. Its script,
`scripts/generic_zombie.gd`, moves directly toward the target at **Speed**
(80 px/s) until the centers are **Stopping Distance** apart (48 px by default).
The zombie idles on frame 0 when stopped or when the target is unavailable.

Godot 4.8 headless checks passed for both animation loops, normalized pursuit,
vertical facing, stopping at 48 and 75 px, resuming and missing or freed targets.

#### BUG-001 — Zombie directional jitter

Resolved in Chapter 01. When zombies crowded together,
small collision corrections could alternate the sign of horizontal displacement.
The old animation logic treated almost any displacement as walking and every
sign change as a turn.

After `move_and_slide()`, the zombie uses `get_real_velocity()` for animation.
Two Inspector settings control the response without changing pursuit or collision.

- **Minimum Walk Speed** defaults to 10 px/s. At or below it, the zombie
  rests on frame 0 of the last facing direction.
- **Facing Deadzone** defaults to 12 px/s. While walking, horizontal speeds
  within ±12 px/s preserve facing. A clear turn takes effect immediately.
  Playback starts only when walking begins or the facing changes.

Keep both thresholds below the normal movement speed for slower enemy variants.
Godot 4.8 headless tests covered 36 crowd arrangements in three runs. The
settled observation windows showed no animation flips or walking frames.

For manual verification, press F5 and run in one direction to draw all four
zombies behind Andrew. Stop for 10–15 seconds. Watch the blocked zombies for
foot movement or rapid turns. Move mostly vertically, then cross the group
from either side. Check that walking resumes smoothly and clear turns respond
promptly. Confirm that collisions, depth ordering and laser firing still work.

### Manual checks for TASK-003 and TASK-004

1. Press F5. Leave Andrew still. `GenericZombie` starts at (288, 96), walks up
   and left, then stops about half a grid square from Andrew after 3.2 seconds.
2. Circle the zombie using WASD. Check both walk cycles, crisp frame boundaries,
   direction changes and pursuit when Andrew moves away again.
3. For a vertical check, temporarily place the zombie at (0, 192) before F5.
   It should walk straight up while keeping its initial right-facing animation.
4. Try a different **Speed** and **Stopping Distance**. Clear **Target** and
   confirm the zombie stays idle without errors. Restore the scene afterward.
5. Enable **Debug > Visible Collision Shapes** to check the foot collider.

### TASK-001 — Playable Andrew

**Completed.** Godot 4.8 headless checks passed for all
eight directions, speed, facing, animation playback, idle frames and camera
position.

- Instance `scenes/andrew.tscn` to reuse Andrew. The CharacterBody2D uses floating
  motion, a circular foot collider and a child Camera2D. Adjust **Speed** on the root
  in the Inspector. The default is 200 px/s.
- `scripts/andrew.gd` reads the four `move_*` actions from `project.godot` using
  `Input.get_vector()`, which limits diagonal speed. The selected animation
  stores the last horizontal facing direction.
- The AnimatedSprite2D uses `andrew_walk_left.png` and `andrew_walk_right.png`
  from `assets/sprites/player/andrew/`. Each 128 × 32 pixel-art sheet contains
  four horizontal 32 × 32 frames at x offsets 0, 32, 64 and 96. Both animations
  loop at 10 FPS. Nearest-neighbor filtering and 2× scale give a 64 × 64 frame.

### Manual checks

1. Open `project.godot` in Godot 4.8 and press F5 to run `scenes/andrew_test.tscn`.
   Andrew should start centered, facing right and still on frame 0.
2. Hold A, then switch to W or S. Andrew should keep walking facing left.
   Repeat with D and confirm he keeps facing right.
3. Try WA, WD, SA and SD. Check horizontal facing, smooth looping and equal
   travel speed in straight and diagonal movement against the 96 px grid.
4. Release the keys after walking each way. Confirm Andrew stops on frame 0
   facing the last horizontal direction.
5. Move several screens away from the start. Check camera centering and sprite
   clarity. Enable **Debug > Visible Collision Shapes** to inspect foot placement.
6. In `scenes/andrew.tscn`, select AnimatedSprite2D and preview both animations
   in the SpriteFrames panel. Check that each cycles through four whole frames
   at 10 FPS without clipping or showing pixels from adjacent frames.
