# Foxy Spine export

`Foxy_full_skin_Test_U_Run (1).skel38` is the original Spine 3.8.75 binary export from the artist, kept as the conversion source. Its extension stops Godot from importing it. The game runs on spine-godot (Spine 4.3 runtime, `bin/`), which cannot read 3.8 files, so the export is converted to `foxy.spine-json`:

```bash
python tools/spine/spine38_to_43.py "assets/spine/foxy_anim_spine/Foxy_full_skin_Test_U_Run (1).skel38" assets/spine/foxy_anim_spine/foxy.spine-json
```

Run the conversion again after each new export from the artist, then run a Godot import. The 12 PNG pages are used unchanged.

The atlas needs one edit after every export: the artist's pages are premultiplied alpha (RGB already multiplied by alpha, so every soft edge pixel has RGB <= alpha), but the exported `.atlas` has no `pma: true` line. Without it spine-godot blends them as straight alpha and every soft edge turns dark, which showed as a thin ghost line where an ear piece overlaps the head. Add `pma: true` under `repeat: none` on each of the 12 pages, then import. `spine_idle_preview.gd` also sets `alpha_cutoff` 0.5 on Foxy to hide the faint seam left on that ear edge, and keeps the slash shader reading its pixels as before so the slash look is unchanged.

`foxy_skeleton.tres` is the resource used by Foxy. Current gameplay mappings use G1 idle, D/S/U run, D/G1/U dash, and the three G1 dagger attacks. Bow, shotgun, harpoon and meteor staff attacks and skills use G1 with procedural full-body poses and the current weapon textures; see [weapon animation](../../../docs/gameplay/weapons/spine_weapon_animation.md). The sprite animations remain for other actions without a matching Spine clip.

The player fallback and HUD portraits use this same character; Charm casts pose this rig in code (`gameplay/player/charm_pose_library.gd`). The bake script `scripts/art/bake_foxy_gameplay.gd` was written for the removed SpineBridge addon and must be ported to `SpineSprite3D` before the next rebake. The gameplay atlas uses the frame indices in `foxy.tscn`. Its standing pose sets a height of 3 world units and a foot baseline of −0.5 in player visual space.
