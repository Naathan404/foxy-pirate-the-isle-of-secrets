# Boss framework

Boss-specific scenes and behavior belong in `gameplay/bosses/<boss_name>/`, tuning
resources in `data/bosses/`, and sprites in `assets/sprites/bosses/<boss_name>/`.
Ordinary enemies have corresponding directories under `enemies/`.

`BossBase` joins both the `boss` and `enemy` groups: `boss` identifies the encounter
type, while `enemy` lets shared hostile-target effects such as Dead Man's Salute find it.
Effects that apply only to ordinary enemies must explicitly exclude the `boss` group,
as Abyssal Whirlpool does. Bosses also use the enemy combat team and collision layers.

`BossBase` owns the shared health, team/hurtbox, activation, phase transitions,
fight signals and optional reward scene. Set `boss_data` to a `BossData` resource with
phases ordered from highest to lowest HP threshold. HP is shared between phases. A lethal
hit ends the fight directly instead of entering any skipped phases.

A room that stages its own introduction clears `activation_enabled`, shows the filling bar with
`play_health_intro(seconds)` and then calls `start_fight()`. `BossEncounter.player_entered` fires
when the arena is sealed; turn off `starts_fight_on_entry` to handle the start yourself.

`boss_health_ui.tscn` keeps only the boss name, a thin brush HP bar with a delayed damage
trail, and the smaller stagger bar. It uses the Inventory fonts and palette without panels,
icons, phase labels or HP numbers. Feedback stays on those bars: the HUD slides in when the
fight starts, a hit flashes the HP bar and shakes the HUD, a light sweeps across both bars, the
HP bar pulses softly below a quarter of its health, and the stagger bar flashes on a break and
throbs while the boss is stunned (`boss_ink_mask.gdshader`). Encounter debug controls appear at
the bottom by default in debug builds. F8 toggles them; `show_debug_controls` is also available
in the Inspector.

`BossCutsceneStage.show_banner()` uses `boss_phase_banner.tscn`: only its subtitle is shown, in
the UI title font (Shadows Into Light, emboldened like the menu wordmark). A torn ink band opens, `BossCurseLettering` slams the letters in one
by one, followed by a screen flash, shake, lightning, shockwave ring and drifting sparks, then
the letters dissolve upward. The title argument remains compatible with existing callers but is
not drawn. This effect does not own pause or change the stage's total announcement duration.

`BlubberbeardEffectPrewarm` is added by the storm director when the arena loads. It hands what
only the later phases show (the storm weather, a struck thunder ring, the lightning wheel,
bursts, the skill effects of `BlubberbeardFeedback.build_warmup_visuals()` and the lettering of
both phase banners) to the loading screen, which draws it once behind its cover, so shaders and
glyphs are not built mid-fight. `SeraphinaEffectPrewarm` does the same in her room, and the boss
health bar for itself. Add new effects there: to `get_warmup_visuals()` when they can be built
outside the tree, otherwise to `spawn_warmup_effects()`.

`BossEncounter` can be added to a room to keep the defeat, chest and outstanding item
pickups in `GameManager` while changing scenes during a session. Set a unique encounter ID
and assign its boss. It does not yet provide disk persistence. Bosses respect the room's
ground boundaries by default, and `grapple_stop_distance` keeps a player pulled by Tide
Grapple outside a large boss's body.

Add a child extending `BossBehavior` and assign it to the boss's `behavior` property.
Implement whichever callbacks the encounter needs:

- `setup(owner_boss)`: cache scene nodes, initialize the behavior and connect feedback.
- `fight_started()`: initialize encounter-specific state.
- `fight_tick(delta)`: choose skills, move the body and advance the encounter. This is
  called in the physics loop while a target exists and pauses during boss hitstop. The
  behavior owns gravity, movement and its own state machine or other decision system.
- `phase_entered(index)`: react to the new phase; it runs before `phase_changed` emits.
- `fight_ended()`: cancel attacks, stop emitters, clean up hazards and play the death
  sequence. It runs once after the boss is marked dead and before `fight_finished`.

`BossSkillData` contains common optional tuning; extend it with fields specific to a new
boss. `BossPhaseData.skills` accepts these derived resources and does not assume a fixed
skill enum. A behavior may use that list in any order, or implement different selection
and attack patterns entirely. Projectiles and telegraphs should be owned or tracked so
that they cannot keep dealing damage after `fight_ended`.

The Blubberbeard behavior is one example, not a required state machine for other bosses.
Run `res://test/boss_behavior_test.gd` to check that another behavior receives the shared
lifecycle independently; `res://test/blubberbeard_boss_test.gd` covers its encounter.
