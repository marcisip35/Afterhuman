# Afterhuman

- **Latest completed chapter** — Chapter 02 — The Horde
- **Next planned chapter** — Chapter 03 — Survival

## Chapter 02 — The Horde

**Completed.** The project owner accepted all 10 tasks after TASK-012 passed
manual integration testing. The tasks below retain their implementation order.

| Task | Status |
| --- | --- |
| TASK-024 — Character Ground Shadows | Completed |
| TASK-025 — Enemy Floating Damage Numbers | Completed |
| TASK-010 — Andrew Health and Zombie Contact Damage | Completed |
| TASK-028 — Enemy Pass-Through and Player Rendering Priority | Completed |
| TASK-023 — Andrew Health Bar | Completed |
| TASK-026 — Generate Andrew Hurt and Death Sprites | Completed |
| TASK-011 — Andrew Hurt, Death and Automatic Game Restart | Completed |
| TASK-009 — Configurable Zombie Population | Completed |
| TASK-027 — Interactive Developer Testing Panel | Completed |
| TASK-012 — Chapter 02 Integration Testing | Completed |

### TASK-012 — Chapter 02 Integration Testing

**Completed.** Manual acceptance covered the following integrated behavior.

- Ground shadows follow characters. Enemy damage numbers show actual HP lost
  and fade independently of the enemy, including on lethal hits.
- Andrew passes through zombies at full speed and draws above them. Zombies
  retain physical separation and Y-sorting. Contact damage remains active.
- Each living zombie attacks independently on contact and during sustained
  overlap. Damage logs identify attackers and report Andrew's remaining HP.
- Andrew's health bar updates on each hit. A brief red tint allows
  movement, firing and further hits. Death stops movement and attacks, hides
  the bar and triggers a fresh run after the final death frame.
- Blue Laser targeting, enemy hurt and death, offscreen replacements and
  sequential zombie IDs work with the configurable population, including zero.
- The developer panel adjusts population, invincibility and laser cooldown
  during play without disrupting WASD. Selections survive automatic restarts
  within the session. A new game process restores the defaults.

#### Verified gameplay defaults

A clean Godot 4.8 import, fresh launch and automatic restart confirmed these
settings with no developer overrides.

| Setting | Default |
| --- | --- |
| Andrew | 100/100 HP, 200 px/s, invincibility off |
| Living zombies | 4 at 20 HP each, 80 px/s |
| Contact damage | 10 HP per zombie immediately and every 1.0 s |
| Blue Laser | 10 damage, 3.0 s cooldown, 500 px/s, 3.0 s lifetime |

The checks below are retained for regression testing.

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

The grid draws at Z −2 and shadows at −1, below both character sprite layers.
Zombie shadows leave the scene with their parent when disintegration finishes.
Replacements inherit the component from the Generic Zombie scene.

#### Manual checks

1. Press F5. Check that Andrew and all four zombies have a subtle ellipse
   centered under their feet. Walk diagonally and stop to check for wobble.
2. Cross a zombie from both directions. Check that shadows stay below every
   character and Andrew draws in front of the zombie.
3. Watch a laser hit, disintegration and replacement. Check for a steady shadow
   during hurt, no leftover ellipse after death and a shadow on the new zombie.
4. In either character scene, select GroundShadow and preview changes to
   Width, Height, Opacity and Transform > Position. Restore the defaults.

### TASK-025 — Enemy Floating Damage Numbers

**Completed.** Each valid hit in
`scripts/generic_zombie.gd` creates one `scenes/floating_damage_number.tscn`
instance before hurt or death starts. Its value is the previous HP minus the
remaining HP after clamping to zero. A 10-damage hit on a zombie with 3 HP
displays 3. Nonpositive damage and hits on dead zombies produce no number.
Andrew has no damage number effect.

To reuse the component, set `amount` and `impact_position` (world coordinates)
before adding it to the world. The zombie defers insertion under its own parent
so the effect can safely start after a physics callback and outlive the zombie.
`scripts/floating_damage_number.gd` uses a parallel tween to lift and fade the
label, then frees the instance. Z index 2 draws above all character sprites.
The effect uses Godot's built-in font and has no physics or targeting groups.

#### Inspector settings

Open `scenes/floating_damage_number.tscn` to adjust these settings.

| Node | Setting | Default |
| --- | --- | --- |
| FloatingDamageNumber | Start Height | 52 px from the foot origin to the label's bottom edge |
| FloatingDamageNumber | Rise Distance | 30 px upward |
| FloatingDamageNumber | Duration | 0.8 s for movement and fade |
| Label → Label Settings | Font Size and Font Color | 18 px, white |
| Label → Label Settings | Outline Size and Outline Color | 2 px, black |

#### Manual acceptance

1. Press F5. Confirm each successful Blue Laser hit shows one white, black-outlined
   number centered above the struck zombie. Confirm Andrew never shows one.
2. Move with WASD. Check that numbers rise from the impact location, stay
   above overlapping sprites and fade smoothly without following the zombie.
3. For a predictable sequence, set **Living zombies** to 1 in the developer
   panel. With 20 HP and 10 damage, check that
   both hits show 10. The lethal number should outlast the disintegration,
   then disappear. Confirm the replacement pursues Andrew with its shadow.
4. Temporarily set BlueLaser's **Damage** to 7 and restart. Three successful
   hits on the same fresh zombie should display 7, 7 and 6. Restore Damage to
   10 and Living zombies to 4 after testing.

### TASK-010 — Andrew Health and Zombie Contact Damage

**Completed.** Andrew starts with full health.
Adjust these properties on the character scene roots in the Inspector.

| Scene | Setting | Default |
| --- | --- | --- |
| Andrew | Max Health | 100 HP |
| Andrew | Log Damage | On |
| Generic Zombie | Contact Damage | 10 HP |
| Generic Zombie | Attack Interval | 1.0 s |
| Generic Zombie | Stopping Distance | 28.25 px |

`scripts/andrew.gd` initializes `current_health` from `max_health`.
`take_damage(amount: int, zombie_id: int = 0)` ignores nonpositive amounts and
hits after death. It clamps HP to the range 0–Max Health. Andrew has no shared
cooldown. The developer panel's invincibility override is off by default.
Four simultaneous default hits take him
from 100 to 60 HP in the same physics tick.

- `health_changed(current_health: int, max_health: int)` fires once per accepted
  hit, including the last hit. Read `current_health` for the starting value.
- At zero HP, `is_dead` becomes true before the health notification and
  `died()` fires once afterward.

Andrew's nonblocking `ContactArea` has no collision layer and monitors layer 2.
Its 14.5 px radius extends 0.5 px beyond his foot collider. Both physical
colliders retain their 14 px radii. The 28.25 px stopping distance brings
zombies just inside the sensor. A stopping distance above 28.5 px can keep
a pursuing zombie out of contact until Andrew moves closer. TASK-028 removes
physical blocking between Andrew and zombies while preserving this sensor.

Andrew checks all living bodies in the sensor each physics tick. Each zombie
owns its countdown in `scripts/generic_zombie.gd`. It hits on first contact
and repeats at its own **Attack Interval** while touching Andrew. Leaving the
sensor resets that zombie's countdown, so re-entry hits immediately. Hurt
pauses pursuit while contact still counts. Dying zombies leave `living_zombies`
immediately and can no longer hit. Only enemies show floating numbers.

#### Logging and automatic restart

`scripts/enemy_spawn_manager.gd` assigns IDs from 1 in scene order. Replacements
receive the next unused ID for that run. **Log Damage** controls starting HP
and successful zombie hit messages. Each hit reports actual HP lost, including
when the last hit exceeds remaining HP. Simultaneous hits may log in any order.

```text
[Andrew] Health: 100/100
[Zombie 1] Hit Andrew for 10 HP. Health: 90/100
```

TASK-010 introduced automatic restart. TASK-011 replaced the fixed delay with
Andrew's death animation completion signal. The new scene restores full health,
initial enemies, IDs and gameplay timers. Old projectiles and damage numbers
disappear. The restart announcement remains visible when damage logging is off.

#### Manual acceptance

1. Press F5 and open **Output**. Check for 100/100 HP. Stand still and verify
   the first contact costs 10 HP. Andrew should have no floating number.
2. Check each zombie ID independently. Each touching zombie should hit once
   per second. For simultaneous hits, temporarily position the four zombies at
   (28.25, 0), (−28.25, 0), (0, 28.25) and (0, −28.25) around Andrew.
   Expect 60 HP after the first four hits and 20 HP one second later.
3. Restore the starting positions. Move away from a zombie and return. Its
   hits should stop on exit and resume immediately on contact. Confirm
   disintegrating zombies stop attacking and replacements get fresh IDs.
4. Reach zero HP. With default settings, check for one death message, then a
   fresh run after the fall with full HP, four zombies and a fresh laser timer.
   Repeat for several runs.
5. Turn off **Log Damage** and confirm the health and attack lines disappear
   without affecting damage or restart. Restore the setting afterward.
6. Verify WASD movement, pass-through, zombie Y-sorting, shadows, laser fire,
   enemy numbers, hurt and death animations and replacement spawning.

### TASK-028 — Enemy Pass-Through and Player Rendering Priority

**Completed.** Andrew and zombies exclude one
another from their physical collision masks. Both keep their foot colliders
and use `move_and_slide()`. Assign solid terrain to physics layer 3
(`Environment`). The test scene has no permanent obstacles.

| Object | Physics layer | Mask |
| --- | --- | --- |
| Andrew body | 1 (Player) | Environment |
| Andrew ContactArea | None | Zombies |
| Generic Zombie body | 2 (Zombies) | Zombies and Environment |
| Blue Laser | None | Zombies |

The independent `ContactArea` still detects every overlapping living zombie.
Each one hits for 10 HP on entry and once per second during contact. Leaving
resets only that zombie's interval. Death immediately removes it from the
targeting and contact damage group. See TASK-010 for logging and restart.

Keep the character roots at Z 0 under the Y-sorted world. Zombie sprites stay
at Z 0 and sort by their feet. Andrew's AnimatedSprite2D and HealthBar use Z 1,
so both draw above zombies from either direction without raising his shadow.
Floating numbers draw at Z 2. Shadows stay at Z −1 above the grid at Z −2.

#### Manual acceptance

1. Press F5. Walk through zombies horizontally, vertically and diagonally.
   Verify constant speed, no pushing and no deflection even in a crowd.
2. Cross a zombie from above and below. Andrew should stay in front. Check
   that lower zombies still draw in front of higher zombies, shadows stay
   underneath and damage numbers remain readable.
3. Stop inside a group. Check **Output** for separate hits by zombie ID on
   entry and each second. Exit and re-enter. Confirm contact damage stops
   on separation and restarts immediately on re-entry.
4. Check that zombies still block each other. Watch laser hits, hurt and
   death animations, replacement pursuit and the restart after Andrew's fall.

### Andrew Health and Death System — TASK-023, TASK-026 and TASK-011

**Completed.** These three tasks were accepted as one milestone.

#### TASK-023 — Andrew Health Bar

In `scenes/andrew.tscn`, select **Andrew** and edit **Health Bar Size** in
the Inspector. The default is 32 × 4 px. The ProgressBar is a child of Andrew's
body, centered horizontally at startup with its bottom 60 px above his feet.
The green fill and dark background use flat style overrides. It shows no
numbers and stays level when Andrew turns. The bar starts full using Max
Health, follows `health_changed` immediately and hides at zero HP.

#### TASK-026 — Andrew hurt and death sprite registry

These four supplied sheets are in `assets/sprites/player/andrew/`. Each
128 × 32 transparent PNG has four 32 × 32 frames at x offsets 0, 32, 64 and
96. Andrew uses nearest filtering and 2× scale. The death animations play
once. Both hurt sheets and their animation definitions remain available in
the scene, but Andrew no longer switches to them when hit.

| Source PNG | Animation | FPS |
| --- | --- | --- |
| `andrew_hurt_left.png` | hurt_left | 16 |
| `andrew_hurt_right.png` | hurt_right | 16 |
| `andrew_die_left.png` | die_left | 4 |
| `andrew_die_right.png` | die_right | 4 |

#### TASK-011 — Andrew Hurt, Death and Automatic Game Restart

Lethal damage clears the hit tint before the death animation. Andrew stops
moving and firing, plays the directional death animation once and emits
`died` at the start of the fall. `scripts/andrew_test.gd` waits for
`death_animation_finished` before reloading the scene. The default fall
lasts one second. Changing its playback speed also changes the restart timing.

#### BUG-002 — Andrew locked in hurt animation

**Fixed.** Repeated hits restarted the hurt animation while the hurt flag
blocked walking and idle updates. In `scripts/andrew.gd`, each successful
nonlethal hit now tints only `AnimatedSprite2D.self_modulate` red for 0.15 s.
The first hit saves the original color. Further hits refresh a single physics
countdown without stacking tints, timers or tweens. Expiry or death restores
the saved color. The tint never changes animation playback, damage eligibility,
movement, facing or firing. Zombie hurt animations are unchanged.

#### Combined manual acceptance

1. Press F5. Check the full green bar above Andrew. Turn, walk diagonally
   and cross a zombie. The bar should stay centered and visible above enemies.
2. Take damage while moving left and right. Check for a brief red tint on
   Andrew alone. Confirm walking frames progress, turning responds immediately
   and laser fire continues. Compare health bar changes with Output.
3. Let multiple zombies crowd Andrew. Check for independent damage, visible
   shadows and enemy numbers. Stop during the tint and check for idle frame
   0 immediately. Leave the crowd and confirm normal color returns 0.15 s
   after the last hit.
4. Hold a movement key through a lethal hit. Check that the bar disappears,
   movement and new shots stop, and the full fall plays once without a red
   tint before restart.
   Repeat facing the other direction.
5. With default settings, confirm the fresh scene starts with a full bar,
   four pursuing zombies numbered 1–4 and a fresh three-second firing timer.

### Developer Testing Panel — TASK-009 and TASK-027

**Completed.** Both tasks were accepted together in
`scenes/andrew_test.tscn`. The top-right panel is a separate CanvasLayer in
`scenes/developer_panel.tscn`, so camera movement and world Y-sorting do not
move the controls.

| Control | Default | Behavior |
| --- | --- | --- |
| Living zombies | 4 | Whole-number target. Zero clears living zombies and stops replacements. |
| Laser cooldown | 3.0 s | Adjust in 0.1 s steps, minimum 0.1 s. A change starts a fresh interval. |
| Invincible Andrew | Off | Prevents new damage and hurt reactions without restoring lost HP. |

Use the arrows or enter a number and press Enter. Leaving the field also
applies the value. WASD commits the edit and returns focus to gameplay.
`scripts/developer_panel.gd` keeps the chosen settings in memory across
automatic scene reloads. Stop and run the game again to restore scene defaults.

#### TASK-009 — Configurable Zombie Population

The panel updates **Target Population** on EnemySpawnManager. After physics,
`scripts/enemy_spawn_manager.gd` counts living zombies against the latest
target. It uses the existing spawn rules for vacancies. Excess zombies leave
`living_zombies` before removal, so they cannot attack or be targeted and
produce no death effects. Normal kills still trigger replacement up to the
chosen count. A dying sprite can remain briefly while its replacement approaches.

#### TASK-027 — Interactive Developer Testing Panel

The checkbox controls the damage guard in `scripts/andrew.gd`. Health, movement,
enemy attacks and automatic firing otherwise retain their normal behavior.
The cooldown field updates Andrew's existing FireTimer. Changes during the
death animation carry into the next run without reactivating the dead player.

#### Combined manual acceptance

1. Press F5. Confirm the defaults above. Walk diagonally while adjusting
   the controls and check that the panel stays fixed and WASD still works.
2. Set **Living zombies** to 0. Check that living zombies disappear without
   damage numbers or replacements and Andrew fires no new shots.
3. Enable **Invincible Andrew**, then set the target to 8. Let the zombies
   approach and check that HP stays constant. Lower the target to 2 and
   confirm that normal kills maintain two living zombies in the Remote tree.
4. Set **Laser cooldown** to 0.1 s, then 2.5 s. Check that the firing rate
   changes immediately. Enter a value below 0.1 s to verify the minimum.
5. Disable invincibility and let Andrew die. Confirm the scene reloads after
   his fall with full HP, the selected population and cooldown, and the
   checkbox still off. Toggle it during a later fall to verify that it
   carries over without cancelling that restart.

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
**Target Population**. On startup, after deaths and when the target changes,
it reconciles the living count after physics. Replacements use **Enemy Scene**,
pursue **Target** and share Andrew's Y-sorted parent. They start beyond the
camera's visible rectangle in a random direction, at least 64 px from every
character, including other replacements created in the same frame.

#### Manual checks for TASK-007

1. Press F5 and watch one zombie through two successful hits. Random targeting
   means the hits may come several shots apart. For an isolated test, set
   **Living zombies** to 1 in the developer panel.
2. Confirm the first hit briefly turns the zombie red, holds it still and
   restores the walk or idle pose. Move away to check that pursuit resumes.
3. Confirm the second hit goes straight to disintegration. Enable **Debug >
   Visible Collision Shapes** to check the dying zombie no longer blocks Andrew.
4. Use the Remote scene tree to check that one replacement appears offscreen,
   starts at 20 HP and approaches Andrew. A dying node may still be visible
   for 0.4 s after its replacement appears.
5. Restore **Living zombies** to 4. Check repeated kills, both facing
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

In Chapter 01, the Y-sorted AndrewTest root drew characters with greater
ground Y in front. TASK-028 supersedes the original player collision and
rendering rules. See its table for current masks. Each root is the center of
a 14 px radius foot collider. Andrew's sprite and camera sit 24 px above his
root and the zombie sprite sits 20 px above its root. The laser travels on
the same ground plane with the artwork 22 px above its collision point.

#### Manual checks

1. Press F5. Confirm all four zombies approach and Andrew fires one shot every
   three seconds. Move away for a longer view of each shot.
2. Check left, right and diagonal shots, rotation, straight travel and removal
   on contact. For easier observation temporarily lower **Speed** on BlueLaser.
3. Walk through a zombie, then approach at an angle. Check pass-through
   and zombie separation with **Debug > Visible Collision Shapes**.
4. Walk above and below a zombie. Andrew should draw in front during overlap.
   Check camera centering and both walk cycles.
5. Run Andrew's scene alone with F6 to check that no shots appear without
   zombies. Restore any temporary Inspector changes.

### Chapter 01 asset registry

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
(80 px/s) until the centers are **Stopping Distance** apart (48 px in Chapter 01,
28.25 px since TASK-010).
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
   and left. Since TASK-010, it stops at contact after about 3.4 seconds
   if uninterrupted.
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
  `Input.get_vector()`, which limits diagonal speed. Andrew remembers the last
  horizontal facing direction across movement, hurt and death animations.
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
