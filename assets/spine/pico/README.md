# Pico Spine rig

The rig the game uses for Pico. `source/` holds the artist's Spine 3.8.75 export; its `.gdignore`
keeps Godot from importing it, because spine-godot (Spine 4.3) cannot read 3.8 files. Everything
beside `source/` except this file and `pico_skeleton.tres` is generated.

After a new export, put the files in `source/` and run from the project root:

```bash
python tools/spine/spine38_to_43.py assets/spine/pico/source/Pico.skel assets/spine/pico/pico.spine-json
python tools/spine/pack_atlas.py assets/spine/pico/source/Pico.atlas assets/spine/pico/pico_animated.atlas \
  --scale 0.35 --width 512
```

Then let Godot import. The artwork faces right and its origin is between the feet.

Clips: `idle`, `fly`, `land`, `talk`, `talk_bored`, `talk_sad`, `talk_surprised`. When each one
plays: [Pico](../../../docs/gameplay/npcs/pico.md). If the timing of `land` or `fly` changes, update
`TOUCHDOWN_SECONDS`, `LANDING_SETTLED_SECONDS` and `DOWNSTROKE_SECONDS` in
`gameplay/npcs/pico/pico_visual.gd`.
