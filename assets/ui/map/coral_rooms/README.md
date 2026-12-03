# Coral Valley room map icons

Five shared transparent illustrations generated with the **imagegen skill**, using
the built-in image tool. Muted slate, wet grey sand, dusty violet coral and olive
seaweed replace the earlier cheerful peach/teal room art.

| Asset | Biome motif |
| --- | --- |
| `reef.png` | Weathered reef rock and violet coral |
| `palm.png` | Crooked olive palm and stone |
| `tide.png` | Dark tide pool and tube coral |
| `driftwood.png` | Broken log and seaweed |
| `coral.png` | Muted branching coral clusters |

These are interchangeable biome miniatures, not literal room layouts. All 35
Coral Valley rooms use `BiomeMapData.room_textures` in `world_map.tres`.
`get_room_texture()` uses the scene path hash modulo the pool size: the choice
looks random across rooms but remains stable across map opens, sessions and saves.
Changing pool order may change choices. Explicit room overrides still take priority.

Special rooms use existing map markers. The boss room uses the project's existing
`assets/ui/HUD_Fox/Journey/Boss_Icon.png`; no special boss island was generated.

Style references, inspected before generation:

- `assets/ui/player_hud/portrait.png` - Foxy's inked chibi art.
- `assets/sprites/biomes/coral_valley/props/beach_stone_1.png` - biome brushwork.
- `assets/ui/silas_shop/PNG/31_lantern_hanging.png` - shop illustration.

Exact prompts are recorded in [manifest.json](manifest.json). Original generated
alpha is preserved. Godot imports at up to 512px with mipmaps and linear filtering.
