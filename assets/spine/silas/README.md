# Silas Spine export

`Silas.skel38` is the original Spine 3.8.75 binary, preserved unchanged.
The game uses Spine 4.3, so regenerate the runtime JSON with:

```powershell
python tools/spine/spine38_to_43.py assets/spine/silas/Silas.skel38 assets/spine/silas/silas.spine-json
```

Run Godot import after updating the export. Keep the source binary as `.skel38`
so the 4.3 importer does not try to load it directly. The atlas and all four PNG
pages remain unchanged. `silas_skeleton.tres` is shared by the world NPC and shop.

Silas loops `sleep_idle` while waiting, plays `wake_up` alongside the greeting,
then loops `talk_loop` during conversation and shopping. After the farewell,
`wake_to_sleep` returns him to `sleep_idle`. Transitions use native Spine queues
and pose mixing at authored speed. The shop portrait runs while gameplay is paused.

The world Visual sits at Y = 0.25, the bottom of Silas's body collider
(center Y = 1.25, height = 2). His root settles below the floor after gravity;
anchoring the artwork to the collider foot keeps SpineGroundDepth's foot plane
above the visible terrain during every animation.
