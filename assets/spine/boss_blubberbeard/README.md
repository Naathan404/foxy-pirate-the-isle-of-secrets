# Captain Blubberbeard Spine export

`source/` keeps the artist's original Spine 3.8.75 export (`blubberbeard.skel38`, the atlas and its
12 pages) and the reference GIFs. `.gdignore` keeps that folder out of Godot and out of builds. The
game reads the converted files beside this README:

| File | Purpose |
| --- | --- |
| `blubberbeard.spine-json` | Skeleton converted to Spine 4.3 for spine-godot |
| `blubberbeard.atlas`, `blubberbeard.png` | All artwork on one 4096×1604 premultiplied page |
| `blubberbeard_skeleton.tres` | Resource used by `blubberbeard.tscn` |

After a new export, replace the files in `source/`, then run from the repository root:

```bash
python tools/spine/spine38_to_43.py assets/spine/boss_blubberbeard/source/blubberbeard.skel38 assets/spine/boss_blubberbeard/blubberbeard.spine-json
python tools/spine/pack_atlas.py assets/spine/boss_blubberbeard/source/blubberbeard.atlas assets/spine/boss_blubberbeard/blubberbeard.atlas --scale 0.5 --prefix-scale fx/=0.35 common/fx=0.35 common/whirl=0.35 p2_=0.4 p3_=0.4 --strip-json assets/spine/boss_blubberbeard/blubberbeard.spine-json --drop p2_front/intro p2_front/phase2_enter p1_front/phase2_enter
python tools/spine/group_glow_slots.py assets/spine/boss_blubberbeard/blubberbeard.spine-json
```

`group_glow_slots.py` moves the additive eye and spike glows next to the other additive effects, so
the final form draws 7 batches of additive/normal art instead of 25 (about 40 fewer draw calls).
It rewrites the draw-order clips to match and does nothing when run twice.

Then let Godot import. The page uses Lossy WebP at 0.9 with `fix_alpha_border` off, because its
pixels are premultiplied (`pma: true` in the atlas).

## Clips and skins

- `p1_*` is the first form, `p2_*` the second. The final phase wears the `p3_*` skins on the `p2_*`
  clips, with `phase3_fx_loop` on track 1.
- Each form has `front`, `side` and `back`. Skills drawn only from the front (barrel throw, sky
  dive, whirlwind, hit, stagger, death) fall back to it. Front and side art look left; back art
  looks right. `BlubberbeardVisual` mirrors them.
- The two forms are drawn at different sizes, so each has its own pixel size on the `Visual` node.
