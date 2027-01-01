# Coral Skeleton Spine export

Used by `gameplay/enemies/coral_skeleton/coral_skeleton.tscn` and the elite (which scales its
`Visual` by 1.5). `source/` keeps the artist's Spine 3.8.75 export and is ignored by Godot.
`coral_skeleton_visual.gd` plays `front_*`, `side_*` (drawn facing right, mirrored for left) and
`up_*` clips: `idle`, `walk`, `sleep`, `shoot` (muzzle flash at 0.32 s), `death`, `revive`.
There is no hit clip; hits flash and squash the current pose.

After a new export, put the files in `source/` (rename `.skel` to `.skel38`), then:

1. `python tools/spine/spine38_to_43.py source/coral_skeleton.skel38 coral_skeleton.spine-json`
2. Remove the first atlas page (`coral_skeleton.png`, a full-size sheet no slot uses) from a copy
   of `source/coral_skeleton.atlas`, and pack that copy (with the page PNGs beside it):
   `python tools/spine/pack_atlas.py <copy>.atlas coral_skeleton.atlas --scale 0.35 --width 1024`
3. Run a Godot import.
4. Run `godot --headless --path . --script res://tools/art/make_misty_skeleton_art.gd` and import
   again: `misty/` holds the Misty Skeleton atlas, repainted from this one. It shares the
   skeleton file.

Keep `ground_depth_enabled` off: its material casts no shadow. The visual instead raises the
skeleton when a pose reaches below its feet.
