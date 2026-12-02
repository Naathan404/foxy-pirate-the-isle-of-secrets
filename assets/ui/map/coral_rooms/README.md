# Coral Valley room map icons

35 distinct transparent PNGs, generated with the imagegen skill and built-in image tool. Each room has its own illustration with one or two landmarks, based on docs/world/coral_valley_layout.md and docs/world/coral_valley_expansion.md.

Reference style: ../regions/coral_valley.png. The region illustration stays on the world layer; these simpler icons replace it only on the room layer. Exact prompts are recorded in [manifest.json](manifest.json).

| Room | Main features | Asset |
| --- | --- | --- |
| `room_00` | ENTRY CAMP | `room_00.png` |
| `room_01` | FIRST TIDE | `room_01.png` |
| `room_02` | TIDE AMBUSH | `room_02.png` |
| `room_03` | LEVER BRIDGE | `room_03.png` |
| `room_04` | ROTATING PLATFORM PUZZLE | `room_04.png` |
| `room_05` | THREE PEARL GATE CAMP | `room_05.png` |
| `room_06` | GRAPPLE STRAIT | `room_06.png` |
| `room_07` | LAST SHORE CAMP | `room_07.png` |
| `room_08` | BOSS ARENA | `room_08.png` |
| `room_09` | HIDDEN FERRY | `room_09.png` |
| `room_10` | COCONUT RAID | `room_10.png` |
| `room_11` | CRACKED CORAL WALL | `room_11.png` |
| `room_12` | HIDDEN TREASURE CAVE | `room_12.png` |
| `room_13` | VIOLET ABYSS TEMPLE | `room_13.png` |
| `room_14` | CORAL GARDEN | `room_14.png` |
| `room_15` | BLOCKED CAUSEWAY | `room_15.png` |
| `room_16` | ANCHORED SHIPWRECK | `room_16.png` |
| `room_17` | SUBMERGED SANDBAR | `room_17.png` |
| `room_18` | TWIN-ISLAND RAID | `room_18.png` |
| `room_19` | SILAS CORAL BLACK MARKET | `room_19.png` |
| `room_20` | HIDDEN REEF TREASURE | `room_20.png` |
| `room_21` | ANCHOR POST BEACH | `room_21.png` |
| `room_22` | TIDE RELEASE DAM | `room_22.png` |
| `room_23` | TIMED PEARL PLATFORM | `room_23.png` |
| `room_24` | SHATTERED ISLAND | `room_24.png` |
| `room_25` | CARGO LANDING FORT | `room_25.png` |
| `room_26` | DOUBLE FERRY | `room_26.png` |
| `room_27` | FIRST LIGHTNING BEACH | `room_27.png` |
| `room_28` | LIGHTNING ROD FORT | `room_28.png` |
| `room_29` | STORM RAFT CROSSING | `room_29.png` |
| `room_30` | CARGO COVER AMBUSH | `room_30.png` |
| `room_31` | EYE OF THE STORM | `room_31.png` |
| `room_32` | PRISON YARD | `room_32.png` |
| `room_33` | PRISON FORGE | `room_33.png` |
| `room_34` | SLAG YARD | `room_34.png` |

Assign each image through RoomMapData.map_texture in world/world_map/world_map.tres. Normal Sync preserves these overrides. Hidden/unvisited rooms still follow existing discovery rules. Icons are visual summaries, not exact floor plans; room connections, gameplay, loot and saves are unchanged. Keep alpha and mipmaps enabled.

