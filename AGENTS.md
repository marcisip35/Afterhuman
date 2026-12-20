# Afterhuman

- **Overall progress** — 36/49 tasks (73.47%)
- **Chapters completed** — 6/10
- **Latest completed chapter** — Chapter 06 — Progression (8/8 tasks)
- **Current chapter** — Chapter 07 — Evolution, in progress
- **Chapter 07 progress** — 3/4 tasks (75%). TASK-041 remains pending.
- **Current playable test character** — Andrew

`scenes/andrew_test.tscn` uses Andrew's dedicated idle and six-frame walk
animations. Earlier acceptance notes referring to Lucia describe the
previous visual test. Her assets are unchanged.

## Roadmap

| Chapter | Title |
| --- | --- |
| 07 | Evolution |
| 08 | Ground Zero |
| 09 | Survival |
| 010 | First Playable |

Chapter 07 covers 12 enemy designs across three archetypes, an initial
roster of 10 automatic Passives, developer testing controls and combat
balancing across a full run.

Character selection, hero unlocks, hero loadouts and manually activated
Skills are deferred until after Chapter 010.

## Asset naming

Use lowercase snake_case for asset folders and filenames. Keep the word
`variant` out of asset paths. Original sprite filenames have no letter
suffix. Subsequent versions append `_b`, `_c`, `_d` and so on.
Use the parent folder name as the prefix except for A enemy sheets below.
A single sheet can match the folder exactly. Append actions and directions
with underscores when applicable. Passive artwork belongs under
`assets/sprites/passives/<passive_name>/`.

All 12 enemy visual designs are available under `assets/sprites/enemies/`.
Generic Zombie, Heavy Zombie and Runner each have four designs (A–D).
Use `<archetype>/<archetype>_<letter>/` for enemy folders. For example,
`generic_zombie/generic_zombie_a/generic_zombie_walk_left.png` and
`heavy_zombie/heavy_zombie_b/heavy_zombie_b_hurt_right.png`.
The supplied Runner A folder has two underscores, as in
`runner/runner__a/runner_run_left.png`. Its gameplay ID is `runner_a`.
Runner B–D follow the standard pattern, e.g. `runner/runner_c/runner_c_run_left.png`.

## Chapter 07 — Evolution

**Intermediate checkpoint.** Chapter 07 remains in progress at 3/4 tasks.
The owner accepted the 12-enemy roster, three-tab developer panel and
spawn rate slider. TASK-039 added seven accepted automatic Passives to
the original three, bringing the roster to ten. TASK-041 remains pending.
Passive upgrades, reward selection and icons belong to Chapter 09.

### Andrew — PixelLab visual update

**Manually accepted.** Andrew is the active test character. The owner
accepted the PixelLab sheet, both six-frame walk loops at 8 FPS, dedicated
left and right idle poses and the rounded pixelated ground shadow.
The 22 × 12 px black shadow stays at (0, 2) with 35% opacity throughout
each animation. Andrew retains his original directional death sheets.
A separate running animation is deferred. This visual update does not
change the chapter task count.

### TASK-038 — Enemy Expansion

**Completed and manually accepted.** The unlock schedule uses
elapsed gameplay time. Contact damage is per hit, immediately on contact
and then every second. Stats below apply at every stage and player level.

| Enemy ID | Unlock | HP | Speed (px/s) | Contact (HP) |
| --- | --- | ---: | ---: | ---: |
| `generic_zombie_a` | 00:00 | 10 | 80 | 5 |
| `heavy_zombie_a` | 01:00 | 20 | 80 | 10 |
| `generic_zombie_b` | 03:00 | 20 | 80 | 5 |
| `heavy_zombie_b` | 04:00 | 40 | 80 | 10 |
| `generic_zombie_c` | 06:00 | 40 | 80 | 5 |
| `heavy_zombie_c` | 07:00 | 80 | 80 | 10 |
| `generic_zombie_d` | 09:00 | 80 | 80 | 5 |
| `heavy_zombie_d` | 10:00 | 160 | 80 | 10 |
| `runner_a` | 12:00 | 20 | 160 | 10 |
| `runner_b` | 13:00 | 40 | 160 | 10 |
| `runner_c` | 15:00 | 80 | 160 | 10 |
| `runner_d` | 18:00 | 160 | 160 | 10 |

In `scenes/andrew_test.tscn`, edit **SpawnSchedule → Unlocks** to change
an EnemyUnlock's archetype, tier or start time in seconds. Each entry
creates a fresh body from the Generic or Heavy scene. Runner uses Generic
movement, collision and hurt behavior with 20 base HP and twice Generic
speed and contact damage. Only maximum HP scales within each archetype,
by 1×, 2×, 4× or 8× before health initialization. The Remote inspector's
`enemy_id` identifies the design and `zombie_id` identifies the individual.

| Elapsed time | Generic | Heavy | Runner |
| --- | ---: | ---: | ---: |
| 00:00 to before 01:00 | 100% | 0% | 0% |
| 01:00 to before 12:00 | 75% | 25% | 0% |
| 12:00 onward | 65% | 25% | 10% |

Each vacancy rolls the archetype first, then uniformly selects one of
its unlocked designs. For example, from 10:00 each Heavy has a 6.25%
chance per new spawn. Heavy spawn reserves its configured percentage
once unlocked. SpawnSchedule → Runner Percentage takes up to 10 points
by default from the remaining allocation once Runners unlock. Next Stage
uses the same elapsed-time pools. Existing enemies keep their design and
HP through unlocks and recycling. The ten-second population ramp, staggered
placement and independent 15% Vial and 50% XP rolls remain unchanged.

Each sheet contains four horizontal 32 × 32 frames at nearest filtering.
Generic and Runner use 2× scale, Heavy 2.4×. EnemyUnlock caches SpriteFrames
per design. Walk and run loop at 6 FPS, hurt plays once at 16 FPS, death
once at 10 FPS. Heavy A has no hurt sheets and retains its red flash.
Heavy B–D also play hurt frames while moving. Death removes the enemy from
targeting immediately and frees the body after the last frame. All designs
inherit BUG-001. Only turn when pursuit and actual horizontal motion agree
outside the 12 px/s deadzone. Preserve facing when stopped or blocked.

#### Developer testing tabs

**Manually accepted**, including the automatic spawn rate slider.

The top-right `TabContainer` keeps all three pages alive during gameplay.
Switching tabs preserves controls, scroll positions, active effects and timers.
Each page scrolls vertically as needed. These run-scoped settings supersede
the older session persistence described in previous chapter checkpoints.

| Tab | Tools |
| --- | --- |
| Passives | All ten checkboxes, enabled count, Enable All, Disable All, attack Solo buttons and collapsible attack settings. |
| Player | Live HP, Invincible, Add XP +10, Force Level Up, Spawn XP Orb, Spawn Vial and Next Stage. |
| Enemies | Active and target population, scheduled unlock count, target editor, spawn rate, enemy choice, Refill, Heavy spawn and Jump to Heavy unlock. |

**Automatic spawning** adjusts the vacancy timer from 0× to 3× in 0.25×
steps. At 1× the default interval is 0.08 seconds. For positive rates the
interval is Replenish Interval divided by the multiplier. The manager carries
fractional time between physics ticks. It accrues no backlog at the cap.
The same placement and archetype rules apply to initial arrivals, replacements
and stage catch-up. Actual arrivals require vacancies and safe ground.

At 0× the manager pauses new arrivals and disables Refill. Living enemies
keep moving, attacking and recycling. The target ramp and scheduled unlocks
continue. The unlock count always reports the scheduled pool, including
while testing a single design. Setting **Target population** to zero instead
retires all living enemies without loot and suspends population growth.

New runs, including automatic restarts, clear **all** developer overrides.
Defaults are Blue Laser alone, authored passive tuning, invincibility off,
four target enemies, Scheduled enemies, Heavy spawn 25% and spawn rate 1×.

#### Testing TASK-038

1. In Enemies, set Target population to a small positive number. Choose
   any enemy from Scheduled enemies to override future spawns even at 00:00.
   Press **Refill** to retire living enemies without drops and repopulate at
   the selected rate. Selection alone leaves the current crowd intact.
2. Disable all Passives to check pursuit, wall and crowd facing and contact.
   Re-enable Blue Laser to inspect both hurt directions and death cleanup.
3. Set the rate to 0×. Choose **Scheduled enemies**, then use Player →
   Next Stage. Return to Enemies and check that the target and unlock count
   have advanced. Compare arrival rates at 0.5×, 1×, 2× and 3× with a large
   target and Refill. Verify the active count never exceeds the target.
4. Restart and check the defaults above. Only Generic A should be unlocked.
5. After import run `godot --headless --fixed-fps 60 --script res://tests/developer_tabs.gd`
   to check every slider step, tab state and reset. Repeat with
   `res://tests/enemy_expansion.gd` and `res://tests/enemy_facing.gd` for
   the 12 designs, unlock boundaries, distribution, contact and movement.

### TASK-039 — Seven additional automatic Passives

**Completed and manually accepted.** Tesla Arc, Cryo Pulse, Orbital Blades,
Red Laser, Bio Healing, Mechanical Enhancements and Speed Boots bring the
roster to ten. Acceptance includes Tesla Arc's 40 → 44 → 40 HP response
when Mechanical Enhancements is toggled on and off.

#### Checkbox-only Passives

- Bio Healing uses BioHealingTimer. Enabling starts a full five seconds of
  gameplay time. Each timeout restores 1 HP up to maximum and updates the
  health bar. Disabling or dying stops the timer. Healing cannot revive the player.
- Mechanical Enhancements is a single checkbox. The five `weapons`
  (Blue Laser, Red Laser, Tactical Grenade, Missile Launcher and Orbital
  Blades) go from 10 to 11 HP. Tesla Arc is a `mechanical` ability and
  goes from 40 to 44 HP. Cryo Pulse stays at zero.
  `Andrew.resolve_damage()` adds the flat bonus (default zero), then
  applies 1.10 once and rounds for either eligible group while enabled.
  Each hit or detonation checks the current toggle, including shots in
  flight and grenades during their fuse. Disabling restores normal damage.
  The legacy property forwards to the same flag. Base damage never changes.
- Speed Boots multiply normalized movement by base speed × 1.10 each
  physics tick (200 → 220 px/s). Toggling never changes the base speed.
- All three reuse the existing panel and require no artwork or effects.

### Character leveling until Chapter 09

XP, levels, the cap and the HUD continue to update. Neither XP pickups nor
Force Level Up grant damage, movement speed, maximum HP or healing.
Keep stat upgrades deferred until Chapter 09. The former Chapter 06
`apply_level_gain()` call added 1 damage on each level, even with every
Passive disabled. It was removed along with the HP and speed grants.

With no explicit bonuses, Blue Laser, Red Laser, Orbital Blades, Tactical
Grenade and Missile Launcher each deal 10 HP at every level. Tesla Arc
deals 40 HP. Cryo Pulse deals zero and creates no damage number.
The Chapter 07 suite checks actual HP loss and displayed labels at
levels 1, 2, 3 and 10.

### Orbital Blades and Red Laser

**Manually accepted.**

Every new run, including an automatic restart, starts with Blue Laser
alone (1/10). The player starts only equipped timers. The panel reads the
new player's flags, so previous checkbox choices never equip a Passive
on restart. Numeric developer overrides also reset. Reload
clears old instances, contact history and elapsed cooldowns.

| Weapon | Base damage | Timing | Other defaults |
| --- | --- | --- | --- |
| Orbital Blades | 10 per new contact | 1 revolution/s | 1 blade, 100 px orbit, 16.8 px hit radius |
| Red Laser | 10 per enemy | 3 s cooldown, 3 s maximum lifetime | 900 px/s, 600 px targeting range, 4.8 px tip radius |

- Edit Blade Count on Andrew in `scenes/andrew.tscn`. Each blade is a
  child of the player with its own angular offset and contact set.
  Each new contact deals one hit. Continuous overlap deals no further
  hits. The blade tracks which enemies still overlap at the end of each
  physics step, so separation permits an immediate hit on re-entry.
  There is no per-enemy cooldown. Hits never interrupt the orbit.
  Disabling removes all blades and re-enabling starts fresh orbits.
- RedLaserTimer uses the same nearest living target search as Tesla.
  If no target is in range, that interval produces no shot. The projectile
  keeps its launch direction, rotates the right-facing trail and pierces
  enemies beyond its targeting range. Each projectile records which enemy
  IDs it has hit. It expires at the first map edge or lifetime limit.
- `scripts/swept_weapon.gd` checks a capsule covering the contact point's
  entire physics step against zombie bodies. Both attacks use the shared
  damage handler for overkill numbers. Pausing freezes motion
  and cooldowns. Reloading clears all attack instances and hit histories.
- Tune damage and hit radius on the roots of `scenes/orbital_blades.tscn`
  and `scenes/red_laser.tscn`. Set Red Laser lifetime there and cooldown
  on RedLaserTimer. Both AnimatedSprite2D roots use a fixed 1.2× scale
  with nearest filtering. The original PNGs and atlas frames are unchanged.
  The sweep uses the base radii (14 px and 4 px) times the sprite scale
  once per instance. Restarting never compounds the scale.
- Sprite scale affects only visuals and collision. The blade samples flat
  bonuses at contact and Red Laser captures them at launch. Both check
  Mechanical Enhancements at contact.

| Source sheet | Dimensions | Frames | Playback |
| --- | --- | --- | --- |
| `assets/sprites/passives/orbital_blades/orbital_blade.png` | 128 × 32 | 4 × 32×32 | Loop at 12 FPS |
| `assets/sprites/passives/red_laser/red_laser.png` | 256 × 16 | 4 × 64×16 | Loop at 16 FPS |

#### Accepted regression checks

1. Solo Orbital Blades. Move and turn. Check one revolution per second,
   continuous spin and one hit per uninterrupted contact. Raise orbit speed
   to verify rapid repeat hits on separate passes. Try changing radius,
   then disable the blade and verify it disappears.
2. Solo Red Laser. Line up enemies, check nearest aim, a single 10 per
   target and a moving trail. Vary speed, cooldown and range. Check misses
   expire and shots disappear at map edges.
3. Enable all seven attacks. Verify the list scrolls independently and damage stays
   constant after leveling. Disable Blue Laser and die. Check that only Blue
   Laser starts on reload, with no leftover blades or shots. Enable the
   blade again and check the default 100 px radius before editing it.

### Tesla Arc and Cryo Pulse

**Manually accepted by the project owner.** No acquisition, upgrade choices, treasures or Skills
are active.

| Passive | Physics timer | Cooldown | Damage | Area |
| --- | --- | --- | --- | --- |
| Tesla Arc | TeslaTimer | 3 s | 40 HP base | Nearest living enemy within 480 px |
| Cryo Pulse | CryoTimer | 5 s | 0 HP | All living enemies within 160 px |

Set the default checkboxes and Timer wait times in `scenes/andrew.tscn`.
The roots of `scenes/tesla_arc.tscn` and `scenes/cryo_pulse.tscn` define
damage, range, radius and slow parameters. Tesla uses the shared attack
damage calculation. Cryo uses its configured flat
damage at every level. At zero it skips damage, hurt animations and hit
flashes entirely. Its damage field remains available for future upgrades.

- Tesla Arc skips intervals without an eligible target. It applies one
  hit and follows the two endpoints visually until the animation ends.
  There is no chaining or splash damage.
- Cryo Pulse samples ground positions once at activation, including the
  boundary. It plays even with no targets. Survivors slow by 40% for
  1 second (80 to 48 px/s by default). Another pulse refreshes the
  duration. Generic hurt still interrupts pursuit while the slow expires
  normally. The Heavy red flash takes priority, then the remaining slow
  shows light blue. Expiry restores the original color and movement rate.
- Pausing freezes timers, effects and slows. Death stops firing. Reload
  clears active effects and starts fresh intervals for enabled Passives.

All Passive combat sheets belong in `assets/sprites/passives/<passive>/`.
The original three use the same sheets listed in Chapter 03 below.
Both new scenes use nearest-filtered AnimatedSprite2D and six horizontal
frames. Change playback speed in each SpriteFrames attack animation.

| Relative sheet path | Sheet | Frame | Playback |
| --- | --- | --- | --- |
| `tesla_arc/tesla_arc.png` | 384 × 32 | 64 × 32 | Once at 18 FPS |
| `cryo_pulse/cryo_pulse.png` | 384 × 64 | 64 × 64 | Once at 12 FPS (0.5 s) |

#### Developer Passive controls

Inside the Passives tab, the rows scroll vertically in a dedicated
ScrollContainer. The list shows a scrollbar on overflow.
Each attack row has a checkbox, Solo and an arrow. Settings start collapsed.
The three `CHECKBOX_ONLY` rows have no additional controls. Enable All and
Disable All include all ten. Solo on an attack clears the other nine.
The enabled count, Enable All and Disable All stay above the scroll area.

| Passive | Settings |
| --- | --- |
| Blue Laser | Cooldown |
| Tactical Grenade | Cooldown, blast radius |
| Missile Launcher | Cooldown, blast radius |
| Tesla Arc | Cooldown, attack range |
| Cryo Pulse | Cooldown, pulse radius, slowdown percentage, duration and opacity |
| Orbital Blades | Orbit radius and speed in revolutions per second |
| Red Laser | Attack cooldown, projectile speed and targeting range |

Commit numeric edits with Enter or by leaving the field. Disabling stops
future attacks. Enabling starts a full cooldown. Cooldown edits restart
only the corresponding active timer. Radius edits affect grenades and
missiles until detonation. Orbit controls apply to active and future blades.
Red Laser, Tesla and Cryo sample combat settings on activation.
Cryo Pulse → Opacity adjusts the current and future frost animations from
0–100%. The default is 35% (`self_modulate.a = 0.35` on the AnimatedSprite2D).
Even at 0%, the pulse still slows enemies and shows their blue tint.
Numeric overrides last until the next run. Keep damage and animation
tuning in authored scenes.

For future timed Passives, add a direct child Timer to Andrew, give it
`passive_flag` metadata naming its enabled property, and connect its
timeout. The player uses `passive_timers()` for death cleanup. The panel
generates a row and cooldown automatically. Register only extra fields
in `SETTINGS` in `scripts/passive_controls.gd` and use `COOLDOWNS` for
custom timer limits. Register continuous effects like Orbital Blades
without a Timer. Keep settings within the row's dropdown.

#### Floating combat damage

Each damaging attack passes its resolved damage, including applicable
explicit bonuses, to the enemy's `take_damage()` once per hit. Only that
handler creates floating numbers. It displays the full positive amount
even on overkill, clamps HP to zero and ignores hits on dead enemies.
A 40 HP Tesla hit on a 20 HP Heavy displays 40 and triggers one death.
Default Cryo produces no number. Player contact logs still show HP lost.

#### Validation and manual checks

Run `godot --headless --fixed-fps 60 --script res://tests/chapter_07.gd`
after importing the project. Run the Chapter 05 and 06 suites for regression
coverage. The Chapter 06 crowd test suspends automated attacks while spawning.

The Chapter 07 suite also checks healing, pause and timer reset, normalized
speed, damage and labels with enhancement, mid-flight and fuse changes,
checkbox-only controls and Blue Laser alone after automatic restart.

1. Press F5. Check seven collapsed attacks and three plain checkboxes.
   Try each Solo button, a mixed
   selection, Disable All and Enable All. Check counts and cooldowns.
2. Open every dropdown. Resize the window and scroll the list. Verify
   fixed controls stay in place and no field clips horizontally.
3. Solo Tesla at level 1. Verify 40 on both enemy types, then level up
   and check 40 again. Solo Cryo and check blue tint, recovery and no numbers.
4. Try both blast radii before detonation. Die with one checkbox off and
   custom settings. Verify default values, fresh cooldowns and no old effects.
5. Take damage and enable Bio Healing. Check +1 every five seconds up to
   full HP. Toggle Speed Boots while moving diagonally. Toggle Mechanical
   Enhancements with Blue Laser and verify damage switches between 10 and 11.
6. Solo Tesla Arc. Toggle Mechanical Enhancements on and off repeatedly.
   Verify 40 → 44 → 40 on each cycle, including lethal hits.

## Chapter 06 — Progression

**Completed and manually accepted.** The project owner confirmed all
eight tasks from PLAN-06-01 through PLAN-06-08 passed manual acceptance.

The accepted systems cover animated Vial and XP orb pickups, collection
and run inventory, XP progression and HUD integration, character stat
progression, enemy population scaling, the enemy unlock scheduler and
dynamic enemy spawn distribution.

Chapter 06 replaces the static XP display and changes the previous fixed
population and immediate Heavy availability. Earlier checks describe their
original milestones.

### Run progression and drops

Open `scenes/andrew_test.tscn`. Progression, DropManager and SpawnSchedule
are per-run nodes. Reloading clears pickups, progression, bonuses and ramp
increases. Automatic restarts also reset developer settings.

- **DropManager** rolls independently on each registered enemy's death.
  A Vial has a 15% chance and an XP orb has a 50% chance. Both can drop.
  Reducing population never rolls loot. Walk over either Area2D to collect
  once. Drops stay until collected or the scene reloads. Vials only count
  toward the run total, available as `Progression.vials` for Chapter 09.
  Each orb awards 10 XP.
- **Progression** starts at level 1 with zero XP and Vials. The next cost
  is `round(initial_xp * growth ^ (level - 1))` with defaults 100 and 2.
  Each cost doubles from 100 XP for level 2 to 25,600 XP for level 10.
  Reaching the cap takes 51,100 XP in total.
  Overflow carries over. At level 10 the full bar reads MAX and further
  XP is discarded. `total_xp` counts credited XP only. The bottom HUD
  shows level, current XP / cost and Vials. Listen to `changed` and
  `leveled_up(level)` for future UI. Tune exports in `scripts/progression.gd`
  or on the Progression node. Chapter 07 defers Chapter 06's automatic
  stat increases until Chapter 09.

### Pickup artwork

| Sheet | Looping animation |
| --- | --- |
| `assets/sprites/pickups/vial_pickup.png` | `vial_idle` |
| `assets/sprites/pickups/xp_orb_pickup.png` | `xp_orb_idle` |

Each transparent 128 × 32 PNG contains four 32 × 32 frames at horizontal
offsets 0, 32, 64 and 96. In `scenes/pickup.tscn`, select Sprite
(AnimatedSprite2D) and edit each animation's FPS in SpriteFrames.
Both loops default to 6 FPS with nearest filtering at native scale.
The 8 px collection radius follows the visible artwork inside the padding.

### Spawn schedule

SpawnSchedule uses RunTimer gameplay time. Every ten seconds the target
rises by 2 in stages 1–2, 3 in stages 3–5 and 4 in stages 6–7. Tune
Interval and Increments in stage order. A boundary tick uses the new stage.
At 20:00 scaling stops and replacements continue. Target population edits
set a new baseline at the current tick. Zero suspends growth until raised.
Reloading starts at tick zero with the Inspector population.

Next Stage and Jump to Heavy unlock use the same calculation as natural
play. SpawnSchedule sums all ten-second ticks after the baseline through
the destination, including a tick exactly at the boundary. EnemySpawnManager
fills vacancies using its normal clearance, map bounds and retry rules.
With four initial enemies and no overrides the targets are as follows.

| Time | 01:00 | 03:00 | 06:00 | 09:00 | 12:00 | 15:00 | 18:00 | 20:00 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Living target | 16 | 40 | 77 | 131 | 185 | 240 | 312 | 360 |

Late-run crowd performance needs playtesting. The ramp has no hard cap.

Chapter 07 TASK-038 replaces the original schedule placeholders with
12 timed unlocks. The population ramp remains independent of the enemy mix.
See TASK-038 above for archetype percentages and developer overrides.

### Dynamic Enemy Spawn Distribution

To tune the accepted distribution settings in
`scenes/andrew_test.tscn`, select EnemySpawnManager → Distribution.

| Setting | Default | Effect |
| --- | ---: | --- |
| Replenish Interval | 0.08 s | Base time between automatic spawn attempts at 1×. |
| Minimum Distance | 320 px | Minimum distance from the player's current position. |
| Spawn Depth | 420 px | Extra random distance beyond the minimum or the padded view edge. |
| Recycle Distance | 1400 px | Relocate living enemies beyond this distance only while offscreen. |

Enemies shows live and target counts. Initial arrivals, replacements and Next Stage
catch-up fill vacancies gradually. Lowering the target retires excess
enemies on the next physics tick. No spawn locations are queued.
Each attempt uses the player's latest position and the current camera rectangle.
Directions rotate around the full circle with random variation. The manager
prefers points beyond a 64 px camera margin. It checks the map bounds,
64 px enemy spacing and an 18 px foot radius against Environment bodies
on physics layer 3. A wider search can place a new enemy at a distant
visible point if hidden candidates fail. If no safe location is found,
the manager retries on a later interval.

Recycling moves the same living enemy to a safe offscreen position inside
the recycle distance. It retains identity, type and HP, with no death,
replacement roll, Vial or XP. If no hidden point is available, the enemy
stays where it is. This replaces the original Chapter 04 placement rules.

### Validation and passed manual checks retained for regression testing

Godot 4.8 headless suites passed. Run each after importing the project
with `godot --headless --fixed-fps 60 --script res://tests/chapter_06.gd`
and the equivalent command for `chapter_05.gd`. Chapter 06 checks paced
arrivals, accelerated catch-up to 360, movement and angular coverage,
obstacles, bounds, recycling without rewards and death replacements.

For manual distribution testing, enable invincibility, skip a stage and
run in a straight line, then turn and approach a corner. Check arrivals
ahead and to either side, gradual replenishment and no visible recycling.
Use the Remote tree to compare living counts to the target after catch-up.
Set the target to zero and verify arrivals stop.

1. Press F5. Check level 1, 0 / 100 XP, 0 Vials and four staggered Generics.
   Enable invincibility. Watch population increase to six after 10 seconds.
   Set Heavy spawn to 100%. Use Jump to Heavy unlock to verify Heavy
   arrivals. Use Next Stage to check the targets above before editing
   population. Verify the next increase ten seconds after each jump,
   including +3 in Stage 3 and +4 in Stage 6.
2. Observe kills and drops. Set population to zero, use Spawn XP Orb and
   Spawn Vial, then walk over each. Check the HUD updates only once per
   pickup. Resize and move to inspect the HUD and developer panel.
3. Use Add XP +10 and Force Level Up to check costs, carryover, health,
   speed and damage in the Remote inspector. Check MAX at level 10.
4. Restore enemies, leave a pickup and disable invincibility. Verify the
   new run resets progression and developer settings and relocks Heavy.

## Chapter 05 — Gameplay HUD

**TASK-034 and TASK-035 completed and manually accepted.** The project
owner confirmed that all 13 manual acceptance checks passed.

### TASK-034 — Run timer and stage tracking

`scenes/andrew_test.tscn` owns one RunTimer per run. The controller in
`scripts/run_timer.gd` accumulates gameplay delta in seconds and inherits
the scene tree's pause behavior. Read `elapsed`, `current_stage` (1–7),
`stage_elapsed`, `stage_duration` and `stage_progress` (0–1) from this node.
Stages 1–6 last 180 seconds each. Stage 7 lasts 120 seconds.

- The controller emits `stage_changed(stage: int)` at 03:00, 06:00, 09:00,
  12:00, 15:00 and 18:00. Each transition starts at zero stage progress.
  A frame crossing a boundary carries its remaining time into the new stage.
- `updated` refreshes the HUD after time advances. At 20:00 the clock
  stops at 1200 seconds with Stage 7 full and emits `run_completed` once.
  Movement, combat and spawning continue.
- The developer panel calls `next_stage()` on the same controller. It jumps
  to the next boundary through the normal transition path. The button
  disables in Stage 7 and during death.
- `scripts/andrew_test.gd` stops the clock on `died`. The existing reload
  after `death_animation_finished` creates a fresh clock and fresh controls.

### TASK-035 — Current-stage progress bar and HUD integration

`scenes/gameplay_hud.tscn` is a separate CanvasLayer with anchored native
controls. `scripts/gameplay_hud.gd` reads RunTimer to display whole elapsed
seconds as MM:SS, the stage number and a thin cyan progress bar. The top
panel stays centered while the camera moves or zooms. The bottom panel
spans half the viewport width. Its Level, XP and XPProgress controls are
static placeholders showing LV. 1, 0 XP and an empty bar with purple fill
configured for future use. No XP, loot or rewards are awarded.

### Automated checks

After importing the project in Godot 4.8, run
`godot --headless --fixed-fps 60 --script res://tests/chapter_05.gd`.
Headless checks passed for all 72,000 simulated 60 Hz ticks, stage signals,
skips, pause, final clamping, HUD values, resize anchors, developer panel
clearance, death and two automatic reloads. Check rendering manually.

### Passed manual checks retained for regression testing

1. Press F5. Check 00:00, STAGE 01 / 07, an empty cyan track and the XP
   placeholder. Move Lucia, resize the window and inspect both panels for
   readability and clearance from the developer controls.
2. Enable invincibility. Watch 02:59 roll into 03:00 and verify the stage
   changes and progress resets. Try Next Stage partway through a stage.
   Check the new time, label, empty bar and resumed timing.
3. Reach Stage 7 at 18:00. Verify Next Stage disables, the bar is half full
   at 19:00 and stays full at 20:00. Keep moving and check that enemies,
   all three Passives and the original developer controls still work.
4. Disable invincibility and let Lucia die. Verify the clock freezes during
   the fall. Check the restart at 00:00 with Stage 1, an enabled button,
   full health, default developer settings and zero XP.

## Chapter 04 — The World

**Completed.** The project owner confirmed that TASK-032 and TASK-033
passed all manual acceptance tests as one milestone.

### TASK-032 and TASK-033 — Training Ground

| Task | Status |
| --- | --- |
| TASK-032 | Completed |
| TASK-033 | Completed |

Acceptance covered the seeded Training Ground, reusable map generation,
physical boundaries, camera tracking, enemy placement and missile detonation.

#### Reusable map generation

Open `scenes/andrew_test.tscn` and select **WorldMap → Config**. Duplicate
`scenes/training_ground.tres` for another map and assign the copy here.
The resource uses `scripts/map_config.gd`. Keep the WorldMap root unscaled
and unrotated. Leave room for character sprites and spawn clearance.

| MapConfig property | Accepted Training Ground default |
| --- | --- |
| Tileset Texture | `assets/sprites/maps/training_ground/training_ground_tileset.png` (160 × 32 px) |
| Map Size | 64 × 64 cells |
| Tile Size | 32 × 32 source pixels |
| Tile Scale | 2, giving 64 × 64 world pixels per cell |
| Tile Weights | 50, 20, 15, 10, 5 for tiles 0 through 4 |
| Generation Seed | 1 |

Use a tightly packed rectangular atlas with no margins or spacing. Its
dimensions must divide evenly by Tile Size. Supply one nonnegative weight
per tile, left to right and then top to bottom, with a positive total.
Weights describe probabilities. Individual maps can vary from those ratios.

`scripts/world_map.gd` builds a padded TileSetAtlasSource and fills one
nearest-filtered TileMapLayer at Z −2 once per scene load. A local random
generator keeps tile placement independent of enemy and combat rolls.
The same seed and configuration reproduce the ground after every restart.
Change the resource before loading the scene to generate a new layout.

#### Boundaries, camera and spawns

- Lucia starts at the center of the 4096 × 4096 px ground. The existing
  Camera2D follows smoothly within its edges. An integer zoom keeps small
  maps inside the viewport limits. The developer panel stays in screen space.
- Four Environment walls block both enemy types and the player. The walls
  sit 12 px inside each side, 52 px below the top and 4 px above the bottom
  to keep sprites and the health bar visible above the foot colliders.
- The spawn manager keeps enemy centers another 18 px inside the walls and
  at least 64 px from characters. Initial spawns and replacements try the
  perimeter 64 px outside the current view first. They then search the map,
  favoring offscreen positions or distant clear ground when necessary.
  If no spot is available the manager retries after one second. The default
  population is four, with a 75% Generic and 25% Heavy chance per spawn.
  Both developer controls remain available.

#### Missile Launcher

On launch, the missile keeps its direction and computes travel time to the
first ground edge. Enemy contact, that edge or **Max Flight Time** on
`scenes/missile_launcher.tscn` (3 s) triggers one explosion, whichever
happens first. All paths share the animation, 10 HP per enemy and live
blast radius (48 px by default). The cooldown remains 5 s by default.

#### Passed manual checks retained for regression testing

1. Press F5. Check Lucia starts centered. Move diagonally and inspect tile
   edges for seams, blur or gaps during camera movement. Restart and compare
   landmarks. Try a different seed and restore 1 afterward.
2. Enable invincibility and walk to all four edges and corners. Verify the
   camera stops at the ground edges, the walls hold and the panel stays fixed.
3. Cycle the population through zero near a corner. Check both enemy types,
   replacement placement, pursuit, contact damage and player pass-through.
4. Watch missiles hit enemies. Set population to zero immediately after a
   launch to force a miss. Test in open ground and toward the nearest edge.
   Check for one blast, radius changes, damage and cleanup.
5. Disable invincibility. Verify death, centered restart, default developer
   settings and Blue Laser alone.

## Chapter 03 — Arsenal

**Completed and checkpointed** at Git commit `85b3f60`. The project owner
accepted Chapter 03 after TASK-031 passed manual integration testing.

**Passives** activate automatically. Players activate **Skills** manually.

Chapter 03 used Lucia's artwork for a visual test. `scenes/andrew.tscn`
now uses Andrew's artwork again with the same player logic, tint, stats
and Passives.

### TASK-031 — Chapter 03 Combat Integration Testing

**Completed.** Manual acceptance testing passed. The Godot 4.8 headless
integration checks also passed on a clean import. Lucia was the playable
character for those checks.

| Accepted combat defaults | Health | Damage | Timing |
| --- | --- | --- | --- |
| Generic Zombie | 10 HP | 5 HP | On contact, then every 1 s |
| Heavy Zombie | 20 HP | 10 HP | On contact, then every 1 s |
| Blue Laser | — | 10 HP | Every 3 s |
| Tactical Grenade | — | 10 HP within 64 px | Every 3 s, 2 s fuse |
| Missile Launcher | — | 10 HP within 48 px | Every 5 s |

#### Automated results

- Verified independent Passive timers, target selection, projectile expiry,
  all four explosion frames, inclusive radius boundaries and one hit per
  enemy per blast. All three Passives kill a Generic in one hit and a
  Heavy in two.
- Verified both types pursue, attack independently, die and respawn.
  Checked mixed collisions, player pass-through, shadows, Y-sorting setup,
  floating numbers, eight-directional movement, health bar updates, tint,
  directional deaths and scene reloads.
- All eight developer settings persisted across automatic restarts.
  Three 30-second runs at 60 physics ticks per second used 32 living
  zombies and minimum cooldowns. After stopping spawns and letting effects
  expire, each run returned to the same 50-node baseline with zero orphan
  nodes. No runtime errors or accumulating projectiles were observed.
  Headless checks do not measure rendering performance.

#### Manual acceptance

1. Press F5. Move Lucia through a mixed crowd. Check depth, shadows,
   health bar, red tint and the 5 HP and 10 HP hits in Output.
2. Enable invincibility. Adjust all three cooldowns, both blast radii,
   population and Heavy spawn chance. Watch blast coverage, one damage
   number per affected enemy, replacements and frame pacing in a crowd.
3. Turn off invincibility and let Lucia die. Verify the death animation,
   full health, fresh Passive timers, no lingering effects and restored
   panel values. Stop and press F5 again to verify the defaults.

### TASK-030 — Heavy Zombie

**Completed.** The project owner accepted the rebalanced combat statistics
and Heavy Zombie behavior. `scenes/heavy_zombie.tscn` inherits
`scenes/generic_zombie.tscn`. Edit the inherited enemy settings on the
HeavyZombie root in the Inspector.

| Setting | Generic Zombie | Heavy Zombie |
| --- | --- | --- |
| Max Health | 10 HP | 20 HP |
| Contact Damage | 5 HP | 10 HP |
| Attack Interval | 1 s | 1 s |
| Speed | 80 px/s | 80 px/s |
| Sprite scale | 2× | 2.4× |
| Foot collider radius | 14 px | 16.8 px |
| Stopping Distance | 28.25 px | 31 px |
| Shadow size | 32 × 10 px | 38.4 × 12 px |
| Damage number start height | 52 px | 64 px |

Blue Laser, Tactical Grenade and Missile Launcher each deal 10 HP per
successful hit. One hit kills a full-health Generic Zombie. Any two hits
kill a full-health Heavy Zombie. Each explosion hits each enemy in range
once, even if several enemies trigger the missile at the same time.

Both types use the same pursuit, facing deadzone, contact attacks,
collision masks, Y-sorting and death handling. The larger collider stops
just inside the player's contact sensor. Zombies block each other and the
player can pass through either type. Both join `living_zombies`, so Blue
Laser and Missile Launcher can target either type. Both explosions test
the enemy's ground position once. Floating numbers show full resolved damage.

`scripts/heavy_zombie.gd` overrides the nonlethal hit reaction. Each hit
refreshes a 0.15 s red tint on the sprite while pursuit and walk frames
continue. Death clears the tint and plays disintegration once. Generic
Zombies retain their interrupting hurt animation.

#### Heavy Zombie assets

All sheets in `assets/sprites/enemies/heavy_zombie/heavy_zombie_a/` use four horizontal
32 × 32 frames in a 128 × 32 PNG with nearest filtering.

| Sheets | Playback |
| --- | --- |
| `heavy_zombie_walk_left.png`, `heavy_zombie_walk_right.png` | Loop at 6 FPS, idle on frame 0 |
| `heavy_zombie_die_left.png`, `heavy_zombie_die_right.png` | Once at 10 FPS |

#### Population and developer panel

In `scenes/andrew_test.tscn`, EnemySpawnManager uses **Generic Weight**
and **Heavy Weight** (75 and 25 by default). Each initial spawn, population
increase and replacement rolls independently. A population of four can have
any mix. If both weights are zero, the manager uses Generic Zombies.
Chapter 04 replaces the four fixed starting positions with the same bounded
placement rules used for replacements.

**Living zombies** counts both types together. **Heavy spawn** sets the
chance of a Heavy Zombie from 0% to 100% in one-point steps. The remainder
is the Generic chance. Changing it leaves existing zombies untouched.
Automatic restarts restore the Inspector weights before the first spawn.

#### Manual acceptance

1. Press F5. Confirm Lucia appears, **Living zombies** is 4 and **Heavy
   spawn** is 25%. Set the population to 0, choose 100%, then restore 4.
   Check for four larger zombies, matching shadows and readable numbers.
2. Enable invincibility to observe a crowd. Check pursuit, facing, enemy
   separation and player pass-through. Disable invincibility with one
   Heavy Zombie touching Lucia. Check Output for 10 HP on contact and
   every second afterward. Repeat with a Generic Zombie for 5 HP per hit.
3. Isolate each Passive using the player's checkboxes. Check that the first
   hit leaves a Heavy Zombie at 10 HP with a brief red tint and uninterrupted
   walking. The next hit should trigger disintegration and one replacement.
4. Change **Heavy spawn** to 0% with Heavy Zombies alive. They should stay
   until killed and be replaced by Generic Zombies. Check both types in
   the same blast. Each should show a single 10 HP damage number. A fresh
   Generic Zombie should die and a fresh Heavy Zombie should survive.
   Check the population target.
5. Let the player die with a nondefault percentage. Check the restored
   percentage and initial group after restart. Restore all defaults.

### TASK-029 — Two New Automatic Passives

**Completed.** The original Passive checks passed manual acceptance.
TASK-031 covered the four developer panel sliders during integration testing.

Chapter 03 originally enabled all three. Since Chapter 07 only Blue Laser starts equipped.
In `scenes/andrew.tscn`, select Andrew and use the **Passives** checkboxes
to isolate each one. Set each Timer's **Wait Time** independently.

| Passive | Timer | Cooldown | Damage | Radius | Other defaults |
| --- | --- | --- | --- | --- | --- |
| Blue Laser | FireTimer | 3 s | 10 HP | Single target | 500 px/s, 3 s lifetime |
| Tactical Grenade | GrenadeTimer | 3 s | 10 HP | 64 px | 2 s fuse, final blink multiplier 4× |
| Missile Launcher | MissileTimer | 5 s | 10 HP | 48 px | 350 px/s, 3 s maximum flight time |

Edit damage, explosion radius, fuse, blink multiplier, speed and lifetime
where applicable on the roots of `scenes/blue_laser.tscn`,
`scenes/tactical_grenade.tscn` and `scenes/missile_launcher.tscn`.
Each instance belongs to the gameplay world. Andrew's death stops all
three timers. Reloading clears old instances and starts fresh intervals
with the authored defaults.

- Blue Laser and Missile Launcher each pick a random living zombie on
  their own timeout. Both keep the initial direction and skip firing when
  no target exists. The missile rotates its looping flight sprite and
  monitors zombie bodies on layer 2. Since Chapter 04 a miss explodes
  at the map edge or flight timeout.
- Tactical Grenade drops at Andrew's ground position even with no targets.
  It stays there and blinks progressively faster until the fuse expires.
- Both new Passives use `scripts/explosive.gd`. At detonation, each living
  zombie whose ground origin is within or exactly on the radius receives
  one `take_damage()` call. Andrew is excluded. The existing damage numbers
  show full resolved damage. The explosion plays once at the blast diameter,
  then the instance frees itself.

#### Developer panel settings

Chapter 07 moves these settings into each Passive's dropdown. These
controls extend the Chapter 02 population, laser cooldown and invincibility
controls. Damage and the grenade's two-second fuse stay unchanged.

| Passive | Control | Range | Step | Default |
| --- | --- | --- | --- | --- |
| Tactical Grenade | Blast radius | 32–96 px | 8 px | 64 px |
| Tactical Grenade | Cooldown | 1.5–6 s | 0.5 s | 3.0 s |
| Missile Launcher | Blast radius | 24–72 px | 8 px | 48 px |
| Missile Launcher | Cooldown | 2–8 s | 0.5 s | 5.0 s |

Changing a cooldown starts a fresh interval for that Passive alone. Radius
changes apply to future shots, blinking grenades and missiles in flight.
Detonation fixes the damage radius and visual diameter for that explosion.
Automatic restarts restore Inspector defaults.

#### Manual acceptance for the new controls

1. Press F5. Check the defaults above. Set each field to both limits and
   check its increments, units and readout. Hold WASD while adjusting it.
2. Set **Living zombies** to zero and grenade cooldown to 1.5 s. Verify
   overlapping drops, each with a two-second fuse. Change the radius from
   32 to 96 px during a blink and check that the blast grows accordingly.
3. Restore zombies and enable invincibility. Compare missile cooldowns of
   2 and 8 s. Change radius from 24 to 72 px during flight. Check the blast
   size and which nearby zombies take damage. Verify each cooldown changes
   independently, including the original **Laser cooldown** field.
4. Choose nondefault settings, disable invincibility and let Andrew die.
   Confirm the automatic restart restores the default settings.

#### Passive asset registry

Paths are relative to `assets/sprites/passives/`. All sheets use a
single horizontal row and nearest filtering. Adjust FPS in SpriteFrames.

| Source PNG | Frames | Playback |
| --- | --- | --- |
| `blue_laser/blue_laser_left.png` and `blue_laser/blue_laser_right.png` | 2 × 16×16 each | Loop at 10 FPS |
| `tactical_grenade/tactical_grenade_blink.png` | 8 × 16×16 | Loop from 8 to 32 FPS |
| `tactical_grenade/tactical_grenade_explode.png` | 4 × 32×32 | Once at 12 FPS |
| `missile_launcher/missile_launcher_projectile_right.png` | 4 × 16×16 | Loop at 12 FPS |
| `missile_launcher/missile_launcher_explode.png` | 4 × 32×32 | Once at 12 FPS |

#### Original Passive checks (accepted)

1. Press F5. Enable **Invincible Andrew** for extended observation. With
   zero zombies, walk away from a drop. Check for a stationary grenade
   every 3 s, faster blinking, a blast 2 s later and no laser or missile.
2. Enable only Missile Launcher and restore four zombies. Watch a launch
   every 5 s. Change direction to lead the zombies away from its path.
   Check rotation, exhaust, straight travel and one explosion on contact
   or a miss. Use the Remote tree to check cleanup.
3. Test each explosion separately with clustered enemies. Check for a
   single 10 per enemy in range. Verify lethal numbers and replacements
   after one hit on a Generic Zombie or two hits on a Heavy Zombie.
4. Restore all three Passives. Change laser cooldown and confirm the other
   intervals stay unchanged. Disable invincibility with zero enemies and
   stand on a grenade to check HP. Restore four enemies and let Andrew
   die. Check for fresh timers and no old projectiles after restart.
   Restore all defaults after testing.

For earlier checks requiring Generic Zombies, set **Heavy spawn** to 0%
and cycle the living population through zero. For checks that depend on
Blue Laser alone or on prolonged contact damage, temporarily disable the
two new Passives.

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

- Ground shadows follow characters. Enemy damage numbers show full resolved damage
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
  during play without disrupting WASD. Chapter 07 resets these controls
  on every new run.

#### Gameplay defaults updated for TASK-030

These values apply with no developer overrides.

| Setting | Default |
| --- | --- |
| Andrew | 100/100 HP, 200 px/s, invincibility off |
| Living zombies | 4 total, 10 HP Generic or 20 HP Heavy, 80 px/s |
| Contact damage | 5 HP Generic or 10 HP Heavy immediately and every 1.0 s |
| Blue Laser | 10 damage, 3.0 s cooldown, 500 px/s, 3.0 s lifetime |

The checks below are retained for regression testing.

### TASK-024 — Character Ground Shadows

The following setup and checks belong to Chapter 02 and are outside the
Chapter 01 checkpoint.

Instance `scenes/ground_shadow.tscn` directly under a character root, alongside
its AnimatedSprite2D. The root carries the shadow through movement independently
of animation frames. Andrew alone enables **Pixelated** on the existing
GroundShadow, a 22 × 12 px black ellipse at (0, 2) with 35% opacity.
At 2× scale it spans local Y=−4 to Y=8, reaching behind the farther
boot and 2 px below the nearest sole at Y=6. Keep this offset fixed
across all idle and walk frames.
Generic Zombie retains its original (0, 8) position and smooth ellipse.

On GroundShadow, **Width** and **Height** default to 32 and 10 px. **Opacity**
defaults to 0.30. The editor previews changes. `scripts/ground_shadow.gd` draws
a black ellipse using Godot's cached drawing commands. It needs no texture,
per-frame script, physics shape or targeting group.

The ground draws at Z −2 and shadows at −1, below both character sprite layers.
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
instance before hurt or death starts. Since Chapter 07 a 10-damage hit
on a zombie with 3 HP displays 10 and leaves zero HP. Nonpositive damage
and hits on dead zombies produce no number.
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
3. Isolate Blue Laser and use one Generic Zombie. The single 10 should
   outlast the disintegration, then disappear. Confirm the replacement
   pursues the player with its shadow.
4. Temporarily set BlueLaser's **Damage** to 7 and restart. Two successful
   hits on a fresh Generic Zombie should display 7 and 7. Restore Damage to
   10 and Living zombies to 4 after testing.

### TASK-010 — Andrew Health and Zombie Contact Damage

**Completed.** Andrew starts with full health.
Adjust these properties on the character scene roots in the Inspector.

| Scene | Setting | Default |
| --- | --- | --- |
| Andrew | Max Health | 100 HP |
| Andrew | Log Damage | On |
| Generic Zombie | Contact Damage | 5 HP |
| Heavy Zombie | Contact Damage | 10 HP |
| Generic Zombie | Attack Interval | 1.0 s |
| Generic Zombie | Stopping Distance | 28.25 px |

`scripts/andrew.gd` initializes `current_health` from `max_health`.
`take_damage(amount: int, zombie_id: int = 0)` ignores nonpositive amounts and
hits after death. It clamps HP to the range 0–Max Health. Andrew has no shared
cooldown. The developer panel's invincibility override is off by default.
Four simultaneous Generic Zombie hits take him from 100 to 80 HP in the
same physics tick.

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
[Zombie 1] Hit Andrew for 5 HP. Health: 95/100
```

TASK-010 introduced automatic restart. TASK-011 replaced the fixed delay with
Andrew's death animation completion signal. The new scene restores full health,
initial enemies, IDs and gameplay timers. Old projectiles and damage numbers
disappear. The restart announcement remains visible when damage logging is off.

#### Manual acceptance

1. Press F5 and open **Output**. Check for 100/100 HP. Stand still and verify
   first contact costs 5 HP for Generic or 10 HP for Heavy. Andrew should
   have no floating number.
2. Check each zombie ID independently. Each touching zombie should hit once
   per second. For simultaneous hits, temporarily set **Heavy Weight** to
   zero and use the Remote tree to position the four Generic Zombies at
   (28.25, 0), (−28.25, 0), (0, 28.25) and (0, −28.25) around Andrew.
   Expect 80 HP after the first four hits and 60 HP one second later.
3. Restore the starting positions and weights. Move away from a zombie
   and return. Hits should stop on exit and resume immediately on contact. Confirm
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
(`Environment`). Chapter 04 uses this layer for the perimeter walls.

| Object | Physics layer | Mask |
| --- | --- | --- |
| Andrew body | 1 (Player) | Environment |
| Andrew ContactArea | None | Zombies |
| Generic Zombie body | 2 (Zombies) | Zombies and Environment |
| Blue Laser | None | Zombies |

The independent `ContactArea` still detects every overlapping living zombie.
Each zombie hits on entry and once per second during contact. Leaving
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

#### TASK-026 — Andrew sprite registry

Andrew's AnimatedSprite2D uses `assets/sprites/player/andrew/andrew_frames.tres`
with nearest filtering and 2× scale. The 192 × 128 sheet has 32 × 32 cells.
The top two rows supply dedicated idle poses. The lower two rows supply
six-frame walk loops. Keep the original `andrew_walk_left.png` and
`andrew_walk_right.png` for rollback. BUG-002 still uses the runtime red tint.

| Source PNG | Animation | FPS |
| --- | --- | --- |
| `andrew.png` | idle_right, idle_left | Static |
| `andrew.png` | walk_right, walk_left | 8 |
| `andrew_die_left.png` | die_left | 4 |
| `andrew_die_right.png` | die_right | 4 |

#### TASK-011 — Andrew Hurt, Death and Automatic Game Restart

Lethal damage clears the hit tint before the death animation. Andrew stops
moving and firing, plays the directional death animation once and emits
`died` at the start of the fall. `scripts/andrew_test.gd` waits for
`death_animation_finished` before reloading the scene. The default fall
lasts one second. Changing its playback speed also changes the restart timing.

#### BUG-002 — Andrew locked in hurt animation

**Fixed and manually accepted.** Repeated hits restarted the hurt animation
while the hurt flag blocked walking and idle updates.
In `scripts/andrew.gd`, each successful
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

TASK-029 adds four Passive settings to these original controls. See Chapter
03 for their ranges and manual checks.

| Control | Default | Behavior |
| --- | --- | --- |
| Living zombies | 4 | Whole-number target. Zero clears living zombies and stops replacements. |
| Laser cooldown | 3.0 s | Adjust in 0.1 s steps, minimum 0.1 s. A change starts a fresh interval. |
| Invincible Andrew | Off | Prevents new damage and hurt reactions without restoring lost HP. |

Use the arrows or enter a number and press Enter. Leaving the field also
applies the value. WASD commits the edit and returns focus to gameplay.
Settings belong to the current gameplay scene. Reloading restores defaults.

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
death animation never reactivate the dead player or carry into the next run.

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
   his fall with full HP, default population and cooldown, and invincibility off.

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
| Max Health | 10 | GenericZombie root in `scenes/generic_zombie.tscn` |
| Target Population | 4 | EnemySpawnManager in `scenes/andrew_test.tscn` |

Each zombie starts at full health. A laser queues itself for deletion before
applying damage, so additional overlap callbacks cannot damage a second zombie.
The first default hit kills a Generic Zombie. For a nonlethal hit, it
pauses pursuit while the red hurt animation plays once (0.25 s), then
resumes in its previous facing.

A lethal hit clamps health to zero and starts disintegration immediately,
even during hurt. The zombie leaves `living_zombies` before emitting `died`.
It ignores further damage and defers disabling the foot collider until safe.
The sprite stays visible for the four death frames (0.4 s), then the node exits.

`scripts/enemy_spawn_manager.gd` maintains **Target Population** on startup,
after deaths and when the target changes. Replacements pursue **Target** and
share the player's Y-sorted parent. See Chapter 04 for current placement rules.

#### Manual checks for TASK-007

1. Isolate Blue Laser and temporarily lower its **Damage** to 5. Press F5
   and use one Generic Zombie to check two successful hits.
2. Confirm the first hit briefly turns the zombie red, holds it still and
   restores the walk or idle pose. Move away to check that pursuit resumes.
3. Confirm the second hit goes straight to disintegration. Enable **Debug >
   Visible Collision Shapes** to check the dying zombie no longer blocks Andrew.
4. Use the Remote scene tree to check that one replacement appears offscreen,
   starts at 10 HP and approaches Andrew. A dying node may still be visible
   for 0.4 s after its replacement appears.
5. Restore **Damage** to 10 and **Living zombies** to 4. Check both facing
   directions, movement, crowd stability, camera tracking and draw order.

### TASK-006 — Blue Laser firing and targeting

The Chapter 01 scene placed four Generic Zombies around Andrew. Each pursues him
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
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_walk_left.png` | 128 × 32 | Generic Zombie walk_left | 6 |
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_walk_right.png` | 128 × 32 | Generic Zombie walk_right | 6 |
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_hurt_left.png` | 128 × 32 | Generic Zombie hurt_left | 16 |
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_hurt_right.png` | 128 × 32 | Generic Zombie hurt_right | 16 |
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_die_left.png` | 128 × 32 | Generic Zombie die_left | 10 |
| `enemies/generic_zombie/generic_zombie_a/generic_zombie_die_right.png` | 128 × 32 | Generic Zombie die_right | 10 |
| `passives/blue_laser/blue_laser_left.png` | 32 × 16 | Blue Laser left | 10 |
| `passives/blue_laser/blue_laser_right.png` | 32 × 16 | Blue Laser right | 10 |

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

**Standard for every enemy, including Heavy, Runner and all visual
variants.** Reuse the shared pursuit and animation logic in
`scripts/generic_zombie.gd`. Save horizontal pursuit velocity before
`move_and_slide()`. Turn only when both that velocity and actual horizontal
movement exceed the facing deadzone in the same direction. This keeps the
last stable facing through sideways collision corrections, even when a
crowd pushes harder than the deadzone. The rule affects animation only.
Run `godot --headless --fixed-fps 60 --script res://tests/enemy_facing.gd`
to check wall contact, crowding, turns and release.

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

1. Press F5. Leave the player still. Watch a Generic Zombie approach from
   offscreen and stop at contact if uninterrupted.
2. Circle the zombie using WASD. Check both walk cycles, crisp frame boundaries,
   direction changes and pursuit when Andrew moves away again.
3. For a vertical check, use the Remote tree to place a zombie at (0, 192)
   with the player at the origin. It should walk up and retain its facing.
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
  horizontal facing direction during vertical movement and idle, and uses
  it for the death animation. Hit feedback leaves facing unchanged.
- The AnimatedSprite2D uses the Andrew sprite registry above.
  Nearest-neighbor filtering and 2× scale give a 64 × 64 frame.

### Manual checks

1. Open `project.godot` in Godot 4.8 and press F5 to run `scenes/andrew_test.tscn`.
   Andrew should start centered, facing right and still on frame 0.
2. Hold A, then switch to W or S. Andrew should keep walking facing left.
   Repeat with D and confirm he keeps facing right.
3. Try WA, WD, SA and SD. Check horizontal facing, smooth looping and equal
   travel speed in straight and diagonal movement against the 64 px tiles.
4. Release the keys after walking each way. Confirm Andrew stops on frame 0
   facing the last horizontal direction.
5. Move several screens away from the start. Check camera centering and sprite
   clarity. Enable **Debug > Visible Collision Shapes** to inspect foot placement.
6. In `scenes/andrew.tscn`, select AnimatedSprite2D and preview both walk cycles
   in the SpriteFrames panel. Check that each cycles through six whole frames
   at 8 FPS without clipping or showing pixels from adjacent frames.
