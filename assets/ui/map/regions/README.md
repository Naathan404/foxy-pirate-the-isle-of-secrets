# World Map region icons

Generated with the imagegen skill using the built-in image generation tool.
Seven transparent PNG icons replace the discarded detailed landscape illustrations.
Style references: assets/ui/player_hud/portrait.png and assets/ui/HUD_Fox/Inventory/Material_Icon_Inven.png. The new hub icon additionally guides the other six assets for consistent line weight and overhead composition.

## Shared prompt

Use case: stylized-concept. Asset: ONE small TOP-DOWN REGION ICON for Foxy's pirate game world map. Reference image 1 is Foxy's face: match its cute squat chibi proportions, thick imperfect dark brown ink outlines and two-tone cel-painted shapes. Reference image 2 is an actual Inventory icon: match its economical flat shapes and readability. These are STYLE references, do NOT include the face or leaf symbol. Camera: straight overhead / birds-eye, map plan, NOT perspective, NOT an isometric diorama, NO visible vertical cliff sides or horizon. Small wide irregular oval terrain patch, visible footprint 1.6:1. Simplified cartoon with only 4 to 6 oversized chunky landmarks seen from above. Flat muted fills with one broad shadow per shape, very subtle paper grain only; no dense brushwork, no realism, no tiny scenery, no gradients, no glow, no haze. Entire icon fits centered with 8% transparent margin. Strong readable silhouette at 180px wide. Actual transparent background. No writing, letters, captions, UI, markers, characters, framing, ocean background or rectangular backing.

## Per-asset prompts

### hub.png

Primary request: Abandoned forest temple region. Dark olive forest canopy blobs clustered around a cracked grey round stone plaza and a simple broken ancient gateway footprint. Four stone paths form a cross from plaza to forest edges. One tiny warm campfire. Make trees cute rounded triangular canopy clusters viewed FROM ABOVE, not tall upright trees. Moss-green and grey, gloomy but legible. NO beach, sand, palms or water.

### coral_valley.png

Primary request: Coral Valley. A compact peach-sand oval with shallow teal tide pools, three chunky branching coral clusters in dusty pink and ochre, two little palm canopies viewed from ABOVE, a few blue rocks and a short plank crossing. Top-down illustrated map symbol, extremely simplified chibi forms.

### misty_swamp.png

Primary request: Misty Swamp. Olive marsh terrain patch with two dark green puddles, three gnarled round tree canopies seen from ABOVE, a short crooked wooden walkway, one squat mossy shrine footprint, two small pale green swamp lights. Top-down simplified chibi map symbol.

### smithy_mountain.png

Primary request: Smithy Mountain. Charcoal volcanic terrain patch viewed directly FROM ABOVE. Three chunky rounded crag contour shapes surrounding a red-orange lava fissure, a very small squat smithy roof and anvil symbol, short grey stone path. Cute simplified bold shapes, muted rust-orange details, no tall front-facing mountain.

### frostwind_graveyard.png

Primary request: Frostwind Graveyard. Icy slate-blue oval ground with broad ivory snow patches, five oversized squat gravestones arranged around a ruined crypt footprint, two twisted bare tree crowns viewed FROM ABOVE, little frozen blue pool. Cute chunky spooky chibi icon, sparse flat shapes.

### castaway_grove.png

Primary request: A small dark olive forest clearing, ring of four chibi pine canopy clusters seen FROM ABOVE around a grassy opening, three chunky grey rocks, short mossy stone path at bottom. No temple, beach, water or sand. Very simple top-down map icon.

### silas_tent.png

Primary request: Secret Black Market in the gloomy temple forest. Top-down squat patched burgundy canvas tent roof with ochre patch, two chunky wooden crates, a tiny potion bottle, one amber lantern dot, grey mossy paving patch and two pine canopy blobs. Cute chibi shapes, no people, letters, sand or water.

## Integration

BiomeMapData.map_texture supplies world and explored-room terrain. RoomMapData.map_texture overrides landmarks (Silas Tent and Castaway Grove). Icons represent environments, not exact room topology. Actual room sizes, exits, discovery and markers remain data driven. Keep alpha; use mipmaps and linear filtering when reducing these icons.

