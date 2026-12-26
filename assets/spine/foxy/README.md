# Foxy Spine rig

The rig the game uses for Foxy. `source/` holds the artist's Spine 3.8.75 export; its `.gdignore`
keeps Godot from importing it. The binary is named `Foxy.skel38` because spine-godot (Spine 4.3)
cannot read 3.8 files. Everything beside `source/` except this file and `foxy_skeleton.tres` is
generated.

After a new export, put the files in `source/` and run from the project root:

```bash
python tools/spine/spine38_to_43.py assets/spine/foxy/source/Foxy.skel38 assets/spine/foxy/foxy.spine-json
python tools/spine/pack_atlas.py assets/spine/foxy/source/Foxy.atlas assets/spine/foxy/foxy_animated.atlas \
  --scale 0.5 --prefix-scale Slash/=0.44 Slash_2/=0.44 Slash_3/=0.44 \
  --strip-json assets/spine/foxy/foxy.spine-json --drop idle_test
```

Then let Godot import. The packer keeps only the art the clips use, on one 4096 x 3988 page
(8.2 MB PNG), and writes `pma: true`; without that line the soft edges turn into dark ghost lines.

## Clips

43 clips; `idle_test` is dropped. `G1_to_S_Run` is kept but not played yet.

| Clips | Used for |
| --- | --- |
| `G1_Idle`, `U_Idle`, `D/S/U_Run`, `D/G1/U_Dash`, `Attack_1`-`3` | Standing, moving, dagger combo |
| `Harpoon_Attack_1`-`3` | Thunderpike thrust, sweep and slam (`gameplay/player/harpoon_clips.gd`) |
| `G1_Hit`, `S_Hit`, `U_Hit`, `G1_Death` | Hurt by direction, defeat |
| `G1_Intro_*`, `G1_Pickup` | Waking up on the beach, receiving a reward |
| `G1_Spawn`, `G1_Tired`, `G1_Interact`, `G1_Victory*`, `G1_Rest_*`, `G1_Fish_*`, fidgets | `gameplay/player/performance/player_performance.gd` |
| Dances | Emote wheel, hold T (`gameplay/player/performance/emote_wheel.tscn`) |

Clip-specific fixes live in code so that a new export needs no hand edits:

- `gameplay/player/spine_idle_preview.gd`: letters that must not be mirrored (`GLYPH_BONES`),
  clips lifted off the ground (`GROUND_LIFTS`), hit clips that already tint themselves.
- `gameplay/player/foxy_effect_overlays.gd`: slots with soft glow, drawn blended instead of
  through the body's alpha cutoff.

Bow, blunderbuss, staff and Charm poses bend this rig in code; see
[weapon animation](../../../docs/gameplay/weapons/spine_weapon_animation.md).
