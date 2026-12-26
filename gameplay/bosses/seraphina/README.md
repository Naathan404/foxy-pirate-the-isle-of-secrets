# Seraphina encounter (Legacy Prototype — Pending Redesign)

> **Status — Superseded:** The current scripts in this folder implement the earlier stationary-throne prototype (`Root Mantle`, `Fang Feint`, `Queen's Garden`) in `world/biomes/swamp/map/seraphina_boss_room.tscn`. They are kept temporarily as reference while migrating to the redesigned **Seraphina, the Venomous** (free slithering, Option A sprite upper body + procedural tail segments, `BaseLargeRoom` at `world/biomes/misty_swamp/map/room_05.tscn`) per [`docs/plans/seraphina_development_plan.md`](../../../docs/plans/seraphina_development_plan.md).

The room is `res://world/biomes/swamp/map/seraphina_boss_room.tscn`, reached
through the checkpoint's north exit. Entering the room locks its exit and
starts the encounter. Defeating Seraphina unlocks it and drops the Flora key.

The boss stays on her illustrated root and tail coil without a 3D throne.
Tail Sweep, Fang Feint, Venom
Stitch, and Serpent Hunt lock their target when the warning appears. Venom
pools avoid mud and have a cap of three. Root Mantle faces the direction of
repeated ranged hits; attacks from other directions still deal damage.
The two Fang Feint endings use separate main-head and snake-hair poses.
Venom globs travel from the mouth to marked landing spots; Serpent Hunt
shows glowing movement along the ground before the root bite.

The `seraphina.gd` exports tune windup and recovery in the Inspector. The
phase thresholds and skill intervals are in `data/bosses/seraphina_data.tres`.
The fight camera frames Foxy and the throne together through the shared
`BoundedFollowCamera3D` area-framing API and releases that framing on defeat.
Phase two and three currently change pacing only; their additional skills
belong to later steps of the development plan.

## Glimpses in the mist

`seraphina_mist_shade.tscn` shows her only as a dark shape with glowing eyes: `gather()` rolls
the mist in and reveals her, `leave()` sends her off with it and frees the node. It is visual
only and can be placed in any room. `seraphina_mist_warning.gd` uses it for the opening of Misty
room 29 (flag `seraphina_mist_warning_seen`), where the enemies under `enemies_root` stay
underground until Foxy can move again.
