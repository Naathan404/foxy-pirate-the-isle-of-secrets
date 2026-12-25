# Thunderpike prototype

Tên hiển thị của vũ khí là **Thunderpike** (VI: **Lôi Thương**), trước đây là Harpoon / Lao
móc. Chỉ đổi chữ hiển thị: `weapon_id = &"harpoon"`, `item_id = "blueprint_harpoon"`, tên file
và class (`harpoon_*`, `HarpoonThrust`...) giữ nguyên để save cũ vẫn đọc được.

Thunderpike is a melee weapon with a broad piercing rectangle and a gold lightning
theme. The prototype is granted in `Foxy/WeaponController.collection`, with
`blueprint_unlocked` and `owned` enabled like the other prototype weapons. It
does not change the default equipped weapon. Production crafting can use the
existing collection flags; no NPC, shop, or crafting implementation is added.

## Combo

LMB is a five-step chain (`AttackData.combo_steps` in `weapon_harpoon.tres`, the same
`MeleeComboStep` system as the Dagger). Each step plays the matching Spine clip and hits where
that clip strikes:

| Setting | 1, 3: thrust | 2, 4: upward sweep | 5: leap and slam |
| --- | --- | --- | --- |
| Clip | `Harpoon_Attack_1` | `Harpoon_Attack_2` | `Harpoon_Attack_3` |
| Startup / active / recovery | 0.08 / 0.09 / 0.12 s | 0.1 / 0.1 / 0.14 s | 0.3 / 0.14 / 0.3 s |
| Hit area | straight lane, reach 4.2 | 60 degrees to either side, reach x0.85 (about 3.6 m) | flat ring 2.0 m to either side and 1.3 m in depth, centre 0.48 of the range ahead |
| Damage, stagger, knockback | x1, x1, x1 | x1, x1, x1 | x1.5, x1.5, x2 |
| Step forward | none | none | 1.2 m leap |
| Effect | the clip's streaks | the clip's crescent | the clip's burst and ring, longer hitstop, shake |

A sweep passes from one side to the other during the active phase, so each enemy is hit when the
blade reaches it. The slam (`MeleeComboStep.ground_slam`) hits everything in the circle at landing.
No step hits enemies directly beside or behind Foxy.

`gameplay/player/harpoon_clips.gd` picks the clip and maps attack progress to clip time, so Forge
speed changes keep the pose and the hit together. It also enlarges the spear to its Thunder Star
size and scales the artist's streaks to the hit area, forged range included. The attack draws no
effects of its own besides the spark at the spearhead when it hits. Both hands hold the same place on
the shaft in every strike (`GRIPS`). A chained strike eases out of the pose the last one ended in
over its whole wind-up (`CHAINED_UNTIL`); only the final strike plays its clip to the end
(`SETTLED_AT`). `time_at` runs a smooth curve through the `TIMING` points, so keep both columns
rising. The clips do not key the arm bones: `pose` returns them to the shoulders on every frame
before turning them to the aim, otherwise the turns add up and the arms circle the chest. If a clip's strike moves in a new export,
update its `TIMING` and scale there; if a hit area changes, change both files.

The combo resets 0.5 s after a step ends (`combo_reset_seconds`) or when Thunder Star, a dash cancel
that interrupts it, or a weapon change resets it. Existing Forge, charm and critical rules apply to
every step. The aim cone below still applies.

## Aim cone

Thrust and Thunder Star aim is clamped by `PlayerAttackAim` to ±35° around the screen's left or
right axis (`HARPOON_AIM_HALF_ANGLE_DEGREES`), because the thrust animation has only a
horizontal pose. Charms do not use that cone: `CharmSocketManager` reads aim from
`Player.build_charm_aim_context()`, which calls `PlayerAttackAim.build(..., false)`, so Charm
direction and target follow the cursor whatever weapon is equipped.

## Controls and initial balance

Equip Thunderpike from inventory's equipment tab. LMB performs the next combo step in the mouse
direction; RMB requires full CP and starts Thunder Star.

| Setting | Thrust | Thunder Star |
| --- | --- | --- |
| Damage before forge/critical/charm | 1.0 | 7.0 burst + up to 5 cuts of 0.6 |
| Startup | 0.08 s | 0.25 s |
| Active | 0.09 s | 1.6 s |
| Recovery | 0.12 s | 0.22 s |
| Range | 4.2 | 10 (circle centre at half of it) |
| Hitbox before forge | 1.25 wide, 1.6 high | circle radius 5, cut width 1.35 |
| Stagger multiplier | 1 | 2 (burst only) |

Timing rows are authored values, divided by the base attack speed of 1.25 and
Forge speed. Normal thrusts hit every enemy in the lane once per attack. Foxy stays planted through thrusts and sweeps; only the slam
leaps forward. Thunder Star keeps its own skill-controlled dash. Base critical chance is 8%
with x1.8 damage. Base stagger is 10; CP gain is 50 per confirmed enemy hit before Forge.
Stats live in `data/weapon/weapon_harpoon.tres` and execution scene exports.
Existing damage, critical, timing, range, melee-hitbox, stagger, CP gain and
secondary skill Forge modifiers apply through `WeaponController` snapshots.

Walls block both attacks; breakable scenery does not. `HarpoonThrust.solid_hit` is the
shared world raycast: it passes through any collider that belongs to a `DestructibleProp`
(the training dummy included), whose own body sits on the world layer and would otherwise
shield it from the hit.

## Thunder Star lifecycle

1. **Charge (0.5 s).** Direction is locked. The circle and the corners of both stars are
   fixed: the centre lies `range_units × center_range_share` (5) ahead. Centre and corners
   are walked out along straight lines and stop `edge_clearance` short of a ledge or wall,
   so a star cast at an edge shrinks on that side. The circle fills on the ground while the
   weave sketches itself. Foxy is vulnerable; a hit cancels the cast. Full CP is spent when
   the attack is accepted.
2. **Flurry (`burst_at_share` = 0.74 of the active time, about 1.18 s).** Foxy flashes
   through `star_passes` (2) five-pointed stars, the second turned 36 degrees, so 11 edges
   weave into a full circle, then returns to the centre. The rhythm is snap and hang: each
   leg is covered in the first `snap_share` (0.66) of its time and Foxy waits on the corner
   for the rest. Leg times come from relative weights (`entry_leg_weight`,
   `first_edge_weight` 1.5 falling to `last_edge_weight` 0.85, `exit_leg_weight`), so the
   edges speed up from about 0.11 s to 0.065 s and still fill the forged active time. Each
   corner stamps a ground ring, a short strike, dust, a screen kick and a sound that climbs
   in pitch. Enemy body collision is ignored, world collision stays, Foxy is invulnerable
   and never steps off the ground (the planned cut still completes). Each edge cuts what it
   crosses once, at most `max_cuts_per_target` (5) times per cast, for `cut_damage_share`
   of the burst, without stagger or knockback. A cut pins an ordinary enemy (charm stun)
   until just before the burst; bosses are not pinned.

   Every cut that lands shows two crossed light blades and sparks thrown along the slash,
   kicks the enemy sprite, freezes that enemy for `cut_target_freeze_seconds`, raises the
   hit sound's pitch and updates the "N HITS" counter over the circle. The first cut of an
   edge also shakes the screen and, for at most `max_cut_freezes` (6) edges, freezes the
   whole game for `cut_freeze_seconds` (0.03 s). Those values are the **Impact** group of
   the scene.

   Speed read: a comet trail on the blade, afterimages every `afterimage_spacing` metres
   and speed lines at the screen edges (`harpoon_speed_lines.gdshader`, under the HUD).
   The camera glides to the circle's centre and holds there instead of whipping after
   Foxy, then eases back. It uses `BoundedFollowCamera3D.combat_focus_offset`, still
   clamped by the room's camera bounds. This is an owned world-space framing point
   on `BoundedFollowCamera3D`, independent of dash follow, movement bob and
   `combat_focus_offset`. Only the current cast can update/release it; an older
   fading star cannot overwrite or clear a newer cast's shot. On completion or
   interruption, the framing smoothly returns to Foxy before releasing ownership.
3. **Held breath (`pre_burst_hold_seconds` 0.22 s).** The world stops completely. The
   weave and its light walls blaze, spokes and a ring rush into the centre, a beam gathers
   there and a low riser plays.
4. **Burst.** Everything inside the circle takes the full hit once, including enemies between
   the star's arms, with doubled stagger and a push away from the centre
   (`burst_knockback` 2.0 × forge knockback; bosses are not pushed). Foxy stops colliding
   with each thrown body for a moment, so one standing at the centre also flies. A shock
   dome, a central pillar, ground forks and two ground rings go off with a hit-stop; the
   burnt-in weave glows and arcs crawl over it for about 1.6 s. Foxy ends at the centre and
   stays invulnerable through the rest of the active time.

### Time slow

Only the enemy side slows; Foxy, the camera, the UI and the effects keep full speed, so
`Engine.time_scale` is not used for it.

| Stage | Enemy-side speed |
| --- | --- |
| Charge | eases from 100% to `charge_world_speed` (60%) |
| Flurry | `dash_world_speed` (12%) |
| Held breath | stopped |
| Burst | back to 100% on the same frame |

`gameplay/combat/time_dilation.gd` (`TimeDilation`) gives nodes in the `enemy` and
`time_slowable` groups only some physics ticks. **Every new enemy projectile or hazard
script must call `add_to_group(TimeDilation.GROUP)`**, otherwise it keeps full speed.
Held collision objects stay hittable. The node is a child of the attack, so any way out
of the cast (cancel, unequip, death, scene change) restores process and collision modes.

`harpoon_time_veil.gd` / `.gdshader` drains the world to a cold grey, keeping colour around
Foxy and on bright gold, and muffles the `Music` bus with a low-pass filter that is removed
afterwards.

Walls between the circle's centre and a target block both cuts and burst. Only the burst
earns CP (`DamageContext.grants_chaos` is off on cuts), so one cast cannot refill itself;
critical rolls and charm modifiers apply to every hit. Forge damage, skill damage, timing,
melee hitbox (circle radius), range (centre distance), stagger, knockback and CP gain apply
through the `WeaponController` snapshot. Cancelling restores the collision mask, removes the
protection and fades the VFX.

The attack is `gameplay/weapons/attack scenes/harpoon_star.tscn` / `.gd` (shape, timing,
time slow, damage, impact and ground tuning are exports). `harpoon_star_vfx.gd` draws the
ground circle (`harpoon_star_ground.gdshader`), lightning (`harpoon_star_bolt.gdshader`),
the light walls standing on each cut edge (`harpoon_star_blade.gdshader`), the burst dome
(`harpoon_star_dome.gdshader`), corner stamps, hanging motes, the implosion and the
aftermath. The attack adds afterimages, hit effects, screen shake, flash, shockwave,
hitstop and layered sound. It draws its own warning, so `show_aim_telegraph` is off.

## Temporary artwork and replacement

- Character sheet: `assets/sprites/foxy/harpoon_placeholder/foxy_harpoon_sheet.png`.
- Weapon/skill icon: `assets/sprites/items/equipment/harpoon_placeholder/harpoon.png`.
- Animation library: `gameplay/player/harpoon_animations.tres`.
- Attack scenes: `gameplay/weapons/attack scenes/harpoon_thrust.tscn` and
  `harpoon_star.tscn`, with their matching scripts.
- VFX: the normal chain uses the streaks in the Spine clips. `harpoon_thrust_vfx.tscn`,
  `harpoon_thrust_trail.gd` and `harpoon_lane.gdshader` are no longer used.
- Foxy's poses: see [weapon animation](spine_weapon_animation.md).

Both raster assets were generated with the built-in imagegen tool using the
existing Foxy bow sheet as a character/style reference for the character sheet.
The delivered character sheet is 1254 x 1254 with transparent alpha. Generated
spacing is uneven, so AtlasTexture regions and margins align each pose inside a
448 x 448 virtual frame without editing the source PNG. The back/side/front thrust
poses and side dash poses supply six directional clips in the `harpoon` library.
Left uses the existing side flip. Idle/run continue using the existing Foxy art.

Replace the PNGs and AtlasTexture regions when final art arrives. Keep the clip
names `harpoon/thrust_down`, `_side`, `_up`, and `harpoon/pierce_down`, `_side`,
`_up`. Their normalized animation timeline reserves 0-0.5 for startup, 0.5-0.75
for active, and 0.75-1 for recovery. `AttackData.phase_driven_animation` makes
these poses follow actual forged durations instead of a fixed clip speed.

## Verification

Thunder Star was checked with disposable runtime scripts using the real Foxy and Thunderpike:
enemies at the centre and between two arms took the burst once and at most five cuts; one
outside the circle and one behind a wall took nothing; the push went outward; one enemy
refunded 50 CP; no damage or protection during the charge; cancelling left no damage or
VFX; at a ledge Foxy stayed on the floor and the collision mask was restored. During the
flurry enemy shots moved at about 13% speed, and the world, music and collision modes were
restored after cancel, unequip, death, the attack being freed and a lethal hit. Thrust and
Thunder Star both damage the training dummy, palm, stone, log and coral, and a real wall
still shields them. Sound and final feel still need gameplay review.

## Generation prompts

Built-in imagegen, transparent background enabled; the bow sheet is a style
reference, not an edit target. The original sprite assets are preserved.

### Character sheet

```text
Use case: illustration-story. Generate a production-use temporary pixel-art CHARACTER ANIMATION SPRITESHEET for a Godot pirate action game. Use the reference image ONLY as the visual identity/style reference: same small orange fox pirate, white muzzle, navy tricorne with yellow trim and simple white skull, red scarf/jacket, navy pants. Replace the bow entirely with a slender LONG GOLDEN HARPOON, a pointed lightning-shaped spear tip with a tiny backward barb, dark grip. Crisp dark pixel outlines, limited palette, readable shapes, no gradients on the character. This is a NEW asset, do not reproduce the reference's bow poses.
Layout is CRITICAL: square 1024 x 1024 transparent PNG, exactly FOUR equal columns and FOUR equal rows, each cell 256 x 256 pixels, 16 separate sprites total. No grid lines, captions, letters, labels, shadows on a floor, or decorative background. Keep every sprite wholly inside its cell with transparent padding. Same fox body scale in all cells, approximately 128 pixels tall, feet at local y=218, body centered near local x=120. Do not enlarge the fox in action frames. Each row is an animation ordered left to right: 1 anticipation/pull harpoon back, 2 sharp thrust extension, 3 extended thrust follow-through, 4 recover to ready stance.
ROW 1: front/down-facing fox, harpoon thrusts toward bottom of sheet, slightly top-down foreshortening.
ROW 2: RIGHT-facing fox, harpoon points right. Long narrow forward thrust, not swinging or throwing. Keep tip inside local x=246.
ROW 3: back/up-facing fox, harpoon thrusts toward top, back of hat visible.
ROW 4: RIGHT-facing stronger dash-thrust: crouched windup, explosive forward lunge, streamlined extended pose, braking recovery. Tiny gold lightning streak accents only in this row, not obscuring the fox. This row still has feet aligned to the same baseline; actual world movement will be handled by the game.
The weapon stays in both hands, not a bow, not a sword, not a gun. Preserve same outfit and proportions in every frame. Transparent background with genuine alpha. Nothing may straddle cell boundaries.
```

### Weapon icon

```text
Use case: illustration-story. Asset type: transparent pixel-art weapon inventory icon for a pirate action RPG. A SINGLE slender golden HARPOON, diagonal lower-left grip to upper-right point, matching a cheerful dark-outlined pixel-art pirate game. Long dark navy/brown grip and shaft, bright golden metal bindings, narrow spearhead shaped like a lightning bolt with one small backward-facing barb. Strong readable silhouette, crisp stepped pixel edges, limited palette of navy, ochre, golden yellow and pale cream highlight. Entire weapon fits inside the square canvas with at least 12 percent transparent padding on every side. No character, no hands, no background, no frame, no text, no watermark, no cast shadow. True transparent alpha. Placeholder game sprite, clean simple pixel art rather than painterly illustration.
```
