# Captain Blubberbeard

Open `res://world/tests/boss/blubberbeard_test.tscn` to play the standalone encounter.
The main Coral Valley route also leads from Stage 5 through a marked gate to
`res://world/coral_valley/scenes/stages/blubberbeard_room.tscn`. The fight begins when a
player enters `activation_range`. The `fight_started`, `phase_changed` and `fight_finished`
signals are available for other encounter progression.

In debug builds, start the encounter and click `Debug: Defeat` under the boss health
bar to defeat the boss. This uses the normal health and death signals, including the
defeat feedback, room progression and reward chest. Attack the chest to release its
items. Click `Debug: Phase 2` to test the second phase.

Edit `res://data/bosses/blubberbeard_data.tres` to tune HP, phase thresholds, skill order,
damage and timing. The `CaptainBlubberbeard` root node (`BlubberbeardBoss`) also exposes charge acceleration and recovery
deceleration. The reward chest scene exposes its `rewards` array in the Inspector;
as with the existing treasure chest, attack it to open it. Its default rewards are Ancient
Key of Tides, Coral and Gunpowder Bag. The boss room retains defeat, chest state and
uncollected item pickups across scene changes for the current session; this is not a
disk save. The key is a quest item, and the future Ancient Stone Tablet/map unlock flow
has not yet been implemented.

The boss is a Spine skeleton (`res://assets/spine/boss_blubberbeard/`, see its README for the export
steps). `BlubberbeardVisual` poses it by hand: wind-ups follow `windup_progress` and the other clips
follow the time spent in them, so the skill data stays the only source of timing and hitstop freezes
the pose. Attack code starts held clips with `begin_active()`. The impact sound is a synthesized
placeholder.

Every round attack announces itself with `BlubberbeardAttackWarning`: one quad and one shader whose
rim is the exact damage radius and whose fill reaches the rim as the blow lands.

`Feedback` exposes `intensity` for screen shake and flash. The charge, roar and explosion
audio clips are synthesized placeholders; the arena's existing AudioManager owns playback.
It also widens the player camera during the fight and restores its original field of view
on defeat or when leaving the scene. HP and attack damage remain editable through the
boss data resource.

The first `hits_before_counter` damaging hits outside super-armored attack windows show the
hurt reaction; the next vulnerable hit triggers `COUNTER_SHOCK` recoil followed immediately by
a close-range `SPIKY_INFLATION` burst and prolonged giant spiky hold (`spiky_hold_duration`,
no projectile needles). During active windups, parabolic leap, spiky hold, and
Anchor Whirlwind, `super_armor_during_attacks` keeps attacks uninterruptible while still taking
full damage and hit flash. `hits_before_counter`, `counter_cooldown`, `spiky_hold_duration`, and
`super_armor_during_attacks` are exposed on `CaptainBlubberbeard` (`BlubberbeardBoss`).

Powder barrels show their damage radius on the ground as soon as the throw is prepared;
the indicator intensifies until detonation. The barrels travel more slowly, and the
default barrage throws one to three barrels with a longer gap between throws. Its count
and timing remain configurable in the `Barrel Barrage` properties of each barrel skill
resource.

Barrel and death explosions play `powder_explosion_sheet.png` (1536x768, eight 384 px frames,
0.57 s) on one `AnimatedSprite3D`, in the captain's inked cel style, with `powder_ember.png` as
the flying sparks. Both are drawn flat, so no 3D particle meshes are used. The sprite, light and
particles are presentation only; damage radius and attack timing remain owned by the hazard and
skill resources.

See `res://gameplay/bosses/README.md` for the shared boss and behavior extension contract.

## Stage B Combat Kit & AI Rework

- **Position-Aware Dynamic AI & Circling Pacing (`blubberbeard_ai.gd`, `blubberbeard.gd`):** Chooses skills using structured distance + arena-boundary rules (`POSITION_RULES`), per-skill cooldowns, repeat penalties, and weighted randomness:
  - *Close (`<= 4.5m`):* heavily favors `SPIKY_INFLATION` (plus `ANCHOR_WHIRLWIND` / `ANCHOR_SLAM` in open space), never jumps away.
  - *Mid (`4.5–9.5m`):* open space mixes `SKY_DIVE`, `POWDER_BARREL`, and `ANCHOR_WHIRLWIND`; near cliff/wall edges strongly prefers `POWDER_BARREL`.
  - *Far (`> 9.5m`):* open space randomizes across `SKY_DIVE` (parabolic leap), `POWDER_BARREL`; when the player is near an arena boundary (`ai_boundary_margin = 3.6m`), strictly chooses `POWDER_BARREL` (and keeps barrel spread inside walkable ground) so ground craters do not spawn awkwardly off edges.
  - After each `RECOVERY`, the boss enters a `WAIT` circling stalk window (`1.85s` Phase 1 / `1.25s` Phase 2 with jitter). `max_hp` is `200.0` (`1.5–3.0` skill damage).
- **Parabolic Leap / Sky Dive (`blubberbeard_skydive.gd`):** Replaces `BELLY_CHARGE`. Blubberbeard squats and launches on a heavy parabolic arc straight onto the player's locked spot (`blubberbeard_props.png` frame `3`), casting a ground shadow below and emitting movement dust puffs along the flight arc (without an initial takeoff smoke burst) before slamming down with a shattered seabed crater AoE (frame `2`).
- **Proportional Scale, Colliders & Debug Phase 2 (`blubberbeard_size_rig.gd`, `blubberbeard.tscn`, `boss_health_ui.tscn`):** The Spine artwork, `Body` cylinder collider (`1.25m`), contact `ChargeHitBox` (`1.0m`), and AoE damage zones scale dynamically via `boss_size_scale`, Phase 2 enrage (`1.1x`), and `SPIKY_HOLD` (`1.32x`), while `HurtBox` (`1.85m+`) always extends beyond `Body` and `ChargeHitBox` so melee players can fight close safely. In debug builds (`OS.is_debug_build()`), click `Debug: Phase 2` in `BossHealthUI` to test Phase 2 directly without dealing attack damage.
- **Walk (`blubberbeard_visual.gd`):** the walk clip turns as fast as the ground is covered (1.2-2.3 cycles a second, backwards when backing away), steps are widened 1.35x at runtime, dust rises on footfalls and a soft contact shadow keeps the soles on the sand.
- **Spiky Hold & Counter (`blubberbeard.gd`):** Replaces the old balloon flee evade and spike projectiles. Blubberbeard inflates huge (`1.32x`) bristling spines around his body for `spiky_hold_duration` (`~1.2s–1.35s`), dealing an initial radial burst AoE and punishing melee contact while puffed before exhaling. After `hits_before_counter` (`6` in `blubberbeard_room.tscn`, `counter_cooldown = 7.5`), vulnerable hits trigger `COUNTER_SHOCK` followed by an immediate Spiky Hold counter; `super_armor_during_attacks = true` keeps active attacks uninterruptible.
- **Escalating Barrel Barrage (`POWDER_BARREL`):** Throws escalating waves (`1 -> 2 -> 3` in Phase 1, `1 -> 2 -> [3..5]` simultaneous salvo in Phase 2). Initial waves follow the player's current position directly while subsequent/final barrels scatter randomly nearby.
- **Anchor Chain Whirlwind (`anchor_whirlwind_rig.gd`, `whirlwind_anchor.png`, `whirlwind_chain.png`, `blubberbeard_props.png`):** Phase 2 attack telegraphing a cursed compass warning seal before swinging the anchor, a chain drawn from his hand and a cleave arc along the anchor's path for 2 rotations around Blubberbeard (`tag = &"boss_whirlwind"`). Foxy gets out of the circle during the warning or dashes through the arm; still under it when the dash ends, she is hit.
- **Anchor Chain Whirlwind & Spiral Knockback (`anchor_whirlwind_rig.gd`, `player_hit.gd`):** Phase 2 attack swinging an outward-facing horizontal anchor head on an iron chain (`tag = &"boss_whirlwind"`), sending `PlayerHit` into a brief tangential+radial spiral knockback (`~0.52s`) with an overhead dizzy star halo (`DizzyStarsHalo`).
- **Locked Room & Collapsing Bridge (`blubberbeard_room.gd`, `blubberbeard_arena.gd`):** Entering `blubberbeard_room.tscn` while Blubberbeard is alive immediately locks `Exits/LeftPath/SceneChangeTrigger`, raises a collapse barrier (`ExitBridge/ExitCollapseBarrier`), and drops the wooden exit bridge (`ExitBridge`) into the sea. Defeating Blubberbeard (`fight_finished`) unlocks the exit and restores the bridge; re-entering the room after defeat keeps the bridge intact. Phase 2 also shifts the room `WorldEnvironment` to a darker storm tone.

## Lore

Blubberbeard was a pirate captain who came to The Isle of Secrets after a legendary treasure.
The Mist Curse turned him into a giant pufferfish and made him the keeper of the Ancient Key of
Tides. He is huge and somewhat clumsy but as aggressive as ever, fighting with gunpowder, his
anchor and his own body. Keep dialogue in `dialog/bosses/blubberbeard/` consistent with this.

## Room 08 Encounter: Cutscenes, Three Phases and Weather

Phases share `max_hp = 200`: phase 1 covers 100–65%, phase 2 65–33%, phase 3 the last 33%.

- **Intro (`blubberbeard_intro_cutscene.gd`):** entering the island only seals the arena (bridge,
  exits, grapple posts). Within `trigger_radius_meters` of the captain Foxy walks up and talks
  (`dialog/bosses/blubberbeard/intro.dtl`), then the captain powers up while the health bar fills
  (`charge_seconds`). While held, neither side takes damage. The talk is skipped on retries once
  the `blubberbeard_intro_seen` story flag is set. The node turns
  `BossEncounter.starts_fight_on_entry` off itself; rooms without this node keep the old distance activation.
- **Phase 2 (`blubberbeard_storm_director.gd`):** the fight pauses for about five seconds: Foxy is
  held, the camera closes in, the whole transformation plays, the storm breaks as the second form
  bursts out and a title banner shows. Then: downpour, thicker cloud shadows, grey sea and a
  `StormDirector` hunting Foxy with `profiles/blubberbeard_lightning.tres`.
- **Phase 3:** the boss is held for a cutscene (`phase_three.dtl`), then the sea switches to
  `palettes/cursed_tempest.tres`, darkness closes in, `BlubberbeardStormCrown` raises lightning
  pillars (visual only), a title banner shows and the storm fires three strikes per volley, more often than in phase 2. Old
  skills use the `*3` sub-resources (about 15% more reach and duration); anchor slam and spike body
  scale by `final_reach_scale`.
- **Thunder Rings (`blubberbeard_thunder_rings.gd`):** phase 3 only. The boss stands still while
  three nested bands strike from the inside out, then back to the centre (`thunder_return_pass`);
  step into the band that has just struck, then out again before the centre lands. The
  room storm pauses during the channel. The boss cannot take damage during the lightning
  windup or channel, including the pause after the final band; damage resumes in recovery.
- **AI:** `BlubberbeardPlayerReading` tracks Foxy's velocity and habits (crowding, kiting, standing
  still, dash spam) to weight skills and, from phase 2, to aim leaps and barrels ahead.
  `BlubberbeardAI.pick_follow_up` chains one follow-up attack (`phase1_chain_chance`,
  `phase2_chain_chance`, `final_phase_chain_chance`); the final phase may add
  `final_phase_chain_links` attacks to one chain.

- **Signature patterns (`blubberbeard_patterns.gd`):** shapes set loose on the arena while the
  captain keeps attacking. `TIDAL_QUAKE` (phases 1-2): a leap, then 6/8/11 geysers spreading in
  three waves. `POWDER_SHOW` (phases 2-3): five barrels on the points of a star, blowing in the
  order a star is drawn, then one in the middle. `THUNDER_SPIRAL` (phase 3, opens it,
  `blubberbeard_lightning_wheel.gd`): an anchor is driven into the sand and three arms of
  lightning sweep round it for 7 s, stop and sweep back, while the anchor bursts every 2.3 s.
  A dash passes through an arm. Hacking the anchor (14 HP) ends it and staggers him for 3 s;
  until then he does not use the whirlwind, anchor slam or Thunder Rings. The three share a 7 s
  spacing in `BlubberbeardAI`. Geyser and barrel circles never cross: the quake and the
  show wait for circles already marked, and no barrels are thrown while theirs are.
- **Returned barrels (`boss_hazard.gd`):** for 0.45 s after landing a barrel glows gold; a hit
  sends it back for 8 HP and a 1.2 s stagger (6 s between staggers). The star's middle barrel
  cannot be returned.
- **Charged barrels:** in phase 3, a barrel caught by any lightning strike blows 0.35 s later
  with 35% more radius.
- **Last stand (`blubberbeard_last_stand.gd`):** once, at 10% HP: quake, powder show and spiral
  back to back while nothing hurts him, then 4 s exhausted.

Venom Spit is no longer in any phase. Its code (`blubberbeard_venom_hazard.gd`, the skill kind,
visual clips and cues) is unused.

In debug builds the first button under the health bar jumps to the next phase.

## Development Roadmap

For remaining combat/presentation gaps (Boss BGM, and replacing synthesized placeholder SFX) and the full roadmap, see `res://docs/plans/blubberbeard_development_plan.md`.
