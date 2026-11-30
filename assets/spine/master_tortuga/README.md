# Master Tortuga Spine export

`Tortuga_Last.skel38` is the original Spine 3.8.75 binary. The game uses the
Spine 4.3 runtime, so the runtime skeleton is converted without changing
the original atlas or either PNG page:

```powershell
python tools/spine/spine38_to_43.py assets/spine/master_tortuga/Tortuga_Last.skel38 assets/spine/master_tortuga/tortuga.spine-json
```

After a new export, retain the binary as `.skel38`, regenerate the JSON,
and run Godot import. Do not import the 3.8 binary directly as `.skel`.
`tortuga_skeleton.tres` is shared by the NPC and its animated shop portrait.

The full transition is `put_down_talk` (4.6 seconds), with `talk_idle` as its
resting talk pose. `put_down_hammer` and `put_down_tongs` are partial clips.
`talk_to_forge` (2.5 seconds) returns to the looping `forge` animation.

Dialogue starts immediately while the NPC puts down his tools at authored speed.
The shop queues talk-to-forge, one forge cycle, the tool-down return and talk idle,
with pose blending and no playback speed compression. Payment/results occur after
the forge cycle. The portrait keeps fixed body framing inside the avatar's oval mask.
