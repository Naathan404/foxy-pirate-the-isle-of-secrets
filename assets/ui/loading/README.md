# Voyage loading artwork

Generated with the imagegen skill in **built-in tool mode**. Exact final prompts
are in [manifest.json](manifest.json). All three original PNGs retain their alpha.
Godot imports at up to 512px with mipmaps; no generated picture lives only in cache.

- `departure_island.png`: abandoned palm-and-reef shore.
- `landfall_island.png`: mossy ruined arch and muted coral.
- `voyage_ship.png`: miniature Foxy sloop sailing right, parchment sails/red pennant.

Style references: `assets/ui/player_hud/portrait.png`, the painted
`assets/ui/map/coral_rooms/reef.png`, and the assembled new main menu preview.
The palette stays muted and sea-worn, matching the hand-painted ink game art.

`ui/loading/voyage_chart.gd` draws these textures. It samples island alpha once to
find the first landfall crossing and the departure shoreline, so the boat no longer
travels across the destination island. The chart, compass and route remain code-drawn.
The loading background reuses the main menu's sky and three wave layers; it does
not instantiate its full rig or alter the loading/scene-transition state machine.
