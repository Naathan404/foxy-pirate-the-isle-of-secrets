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

Edit `res://data/bosses/blubberbeard_data.tres` to tune HP, phase thresholds, available skills,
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

Damaging hits charge `hits_before_counter`, but cannot interrupt recovery or insert an
extra attack. When the AI next selects `SPIKY_INFLATION`, a charged counter starts with
`COUNTER_SHOCK` recoil, then uses the same inflation windup as a normal puff. Active
windups, leaps, inflation holds and whirlwinds retain super armor while taking HP damage.

Powder barrels show their damage radius as soon as the throw is prepared. Each barrage
has three waves: `1 -> 2 -> 3`, `1 -> 2 -> 4`, then `1 -> 2 -> 5` across the phases.
Wave gaps are fixed at 0.4s in phase 1 and 0.35s afterward. Each wave is a symmetric fan
centered on the player's position at preparation, with a 0.8m gap between blast circles.
`blubberbeard_barrel_layout.gd` moves or turns the whole formation to avoid old barrels and
the shore; tight spaces reduce its count instead of scattering individual landing spots.
Warnings lock before the hand release and never chase the player in flight. The old
`barrel_spread_min_radius` / `barrel_spread_max_radius` settings are removed.

Barrel and death explosions play `powder_explosion_sheet.png` (1536x768, eight 384 px frames,
0.57 s) on one `AnimatedSprite3D`, in the captain's inked cel style, with `powder_ember.png` as
the flying sparks. Both are drawn flat, so no 3D particle meshes are used. The sprite, light and
particles are presentation only; damage radius and attack timing remain owned by the hazard and
skill resources.

See `res://gameplay/bosses/README.md` for the shared boss and behavior extension contract.

## Stage B Combat Kit & AI Rework

- **Distance-aware attack selection (`blubberbeard_ai.gd`, `blubberbeard_data.tres`):**
  - The phase skills are a pool, not a fixed sequence. Close targets favor inflation and
    whirlwind; distant targets favor leaps and barrels. Telegraphs stay unchanged.
    Phase 1 includes the quake again, with a 7s opening cooldown.
  - The last attack is excluded when another suitable move is ready; the attack before
    it receives reduced weight. Cooldowns are always respected, and unsafe shore jumps
    are skipped. The cutscene can still force its opening spiral.
  - Major arena patterns have a 6s shared gap and require a regular attack between them.
    They cannot stack with an existing pattern or live barrels. The planted anchor
    blocks moves requiring the anchor, but permits ordinary barrels, leaps and inflation.
  - Recovery uses only the skill's recovery time. Independent hazard lifetime never
    stretches the recovery animation or adds a second wait. Normal action intervals
    are 0.65s / 0.45s / 0.3s; inflation holds are 0.65s / 0.7s / 0.75s.
  - Hits charge the inflation counter without cutting short the recovery opening.
    The one-off last stand retains its staged patterns and resumes combat afterward.
  - `smart_skill_selection = false` retains sequential selection for debugging.
- **Parabolic Leap / Sky Dive (`blubberbeard_skydive.gd`):** One / two / three jumps
  across the phases, configured by `skydive_jump_count`. Each landing deals one burst;
  the next jump reacquires a safe marked destination after a 0.4s landing beat
  (`skydive_rebound_seconds`). If a landing damages Foxy, the next jump also waits for
  her to land and leave hit stun, plus 0.2s to regain control. Its full flight warning
  follows that opening; dodged or invulnerability-blocked hits keep the normal cadence.
  After the final landing the captain is briefly stunned
  for 0.65 / 0.85 / 1.05s (`skydive_exhaustion_seconds`). Interruptions clear the remaining
  jumps. The separate quake remains one leap followed by its geysers.
- **Proportional Scale, Colliders & Debug Phase 2 (`blubberbeard_size_rig.gd`, `blubberbeard.tscn`, `boss_health_ui.tscn`):** The Spine artwork, `Body` cylinder collider (`1.25m`), contact `ChargeHitBox` (`1.0m`), and AoE damage zones scale dynamically via `boss_size_scale`, Phase 2 enrage (`1.1x`), and `SPIKY_HOLD` (`1.32x`), while `HurtBox` (`1.85m+`) always extends beyond `Body` and `ChargeHitBox` so melee players can fight close safely. In debug builds (`OS.is_debug_build()`), click `Debug: Phase 2` in `BossHealthUI` to test Phase 2 directly without dealing attack damage.
- **Walk (`blubberbeard_visual.gd`):** the walk clip turns as fast as the ground is covered (1.2-2.3 cycles a second, backwards when backing away), steps are widened 1.35x at runtime, dust rises on footfalls and a soft contact shadow keeps the soles on the sand.
- **Spiky Hold & Counter (`blubberbeard.gd`):** Inflation grows the boss to `1.32x`.
  Only the initial burst deals damage; the warning ends at that burst and the hold
  has no contact damage. Colliders shrink after the recovery pose is set, including
  interruptions. The counter is a telegraphed version of the selected puff, never an
  extra move inserted when Foxy lands a hit. Its normal windup duration is preserved.
- **Escalating Barrel Barrage (`POWDER_BARREL`):** Three fixed waves per phase as above.
  Each wave locks a symmetric formation around Foxy before release.
- **Anchor Chain Whirlwind (`anchor_whirlwind_rig.gd`, `blubberbeard_whirlwind_visual.gd`):**
  A solid low-poly anchor, instanced metal chain links and a fading mesh ribbon replace
  the painted seal, chain quad and cleave sprites. The warning circle matches the sweep.
  The boss plants his feet for both rotations: 7.2 rad/s in phase 2, 8.4 rad/s in phase 3.
  A dash passes through the arm; staying under it after the dash can still take damage.
  Locomotion explicitly releases finished recovery poses; phase-shift poses hold still.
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
- **AI:** `BlubberbeardPlayerReading` tracks velocity only, so phase 2+ can aim marked
  landings ahead of Foxy. It does not infer habits.
  `select_skill_index(phase, phase_index, player_distance, damage_size_scale,
  player_near_boundary)` returns `-1` only if no suitable skill is ready; the boss
  patrols and retries after 0.25s. Legacy chain
  chance, chain length, wait jitter, distance-weight and opportunistic slam exports
  are removed. Skill recovery is configured directly through `recovery`.

- **Signature patterns (`blubberbeard_patterns.gd`):** independent hazards with exclusions
  enforced by the AI. `TIDAL_QUAKE` (phases 1-2 and the finale): a leap, then 6/8/11 geysers in
  three waves. `POWDER_SHOW` (phases 2-3): five barrels on the points of a star, blowing in the
  order a star is drawn, then one in the middle. `THUNDER_SPIRAL` (phase 3, opens it,
  `blubberbeard_lightning_wheel.gd`): an anchor is driven into the sand and three arms of
  lightning sweep round it for 7 s, stop and sweep back, while the anchor bursts every 2.3 s.
  A dash passes through an arm. Hacking the anchor (14 HP) ends it and staggers him for 3 s;
  until then he does not use the whirlwind, anchor slam or Thunder Rings. The boss keeps
  fighting while the wheel is active. Geyser and barrel circles never cross: the quake and the
  show wait for circles already marked, and no barrels are thrown while theirs are.
- **Returned barrels (`boss_hazard.gd`):** for 0.45 s after landing a barrel glows gold; a hit
  sends it back for 8 HP and a 1.2 s stagger (6 s between staggers). The star's middle barrel
  cannot be returned.
- **Charged barrels:** in phase 3, a barrel caught by any lightning strike blows 0.35 s later
  with 35% more radius.
- **Last stand (`blubberbeard_last_stand.gd`):** once, at 10% HP: quake, powder show and spiral
  back to back while nothing hurts him, then resumes normal combat without an automatic
  stun. Natural wheel expiry never staggers him; breaking the anchor still earns its stun.

Venom Spit is no longer in any phase. Its code (`blubberbeard_venom_hazard.gd`, the skill kind,
visual clips and cues) is unused.

In debug builds the first button under the health bar jumps to the next phase.

## Development Roadmap

For remaining combat/presentation gaps (Boss BGM, and replacing synthesized placeholder SFX) and the full roadmap, see `res://docs/plans/blubberbeard_development_plan.md`.
