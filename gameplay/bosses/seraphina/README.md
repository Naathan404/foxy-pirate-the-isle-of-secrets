# Queen Seraphina, phase-one encounter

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
