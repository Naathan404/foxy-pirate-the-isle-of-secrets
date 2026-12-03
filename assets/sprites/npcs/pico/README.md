# Pico art

Generated with the built-in `image_gen` tool. `pico.png` is the transparent
full-body world sprite. Dialogue uses text and the existing dialogue paper/nameplate,
without a portrait. Keep the alpha channel for the world sprite.

Runtime now uses `pico_ground_sheet.png` (closed/open beak, folded wings) and
`pico_wing_sheet.png` (up/down wing stroke). Each sheet is 1774 × 887 pixels,
two 887 × 887 frames. Both use genuine alpha and mipmaps. The original single
poses remain as source identity references. The new sheets were generated with
the built-in `image_gen` tool; the wing sheet received a background-removal edit.
Animation is driven by `gameplay/npcs/pico/pico.gd`, including a fixed foot pivot.

Ground sheet prompt:

> Use case: game-sprite-sheet. Edit the reference Pico pirate parrot into a TWO-FRAME HORIZONTAL animation sprite sheet. Exactly 2 equal-width tiles left and right, one entire bird per tile, genuinely transparent background, no tile borders or text. Same identical pirate parrot identity, colors, tricorn hat, scarf, feather shapes, thick ink outline and flat painted storybook style as reference. Both birds stand firmly on their feet, wings folded neatly at sides (NOT spread, NOT flying). LEFT TILE: relaxed alert standing idle, beak fully CLOSED. RIGHT TILE: exact same standing body, feet, hat, head size and position, beak OPEN as if grumbling/speaking. Only the lower beak and throat expression should change; body, feet, hat and silhouette alignment remain identical between both frames. Both figures have identical pixel scale and occupy matching position inside their respective equal tiles with toes on the same baseline and hat top at the same height. Full visible body including talons and tail, 8 percent transparent padding each side. The reference image is the identity/style reference; create folded-wing grounded pose and matching mouth animation. No ground shadow, scenery, text, extra birds or extra frames.

Wing sheet prompt:

> Use case: game-sprite-sheet. Edit the reference airborne pirate parrot Pico into a TWO-FRAME HORIZONTAL WING-FLAP sprite sheet. Exactly 2 equal-width tiles, left and right, ONE full bird per tile, truly transparent RGBA background, no frame borders, text, shadows or scenery. Preserve EXACT same Pico identity, head and body proportions, left-facing three-quarter view, battered burgundy tricorn, red scarf, sage jade/teal feathers, amber eyes, chunky dark brown ink outlines and flat cel shaded painted storybook art. LEFT TILE: wings raised in the upstroke matching reference. RIGHT TILE: wings swept DOWN and outward in a powerful downstroke; feet tucked up and tail angled back. Body, eyes, hat, beak, tail and tucked feet must stay the same size and in the exact same tile-relative position in both frames. Only wings change between the frames. Beak closed. Keep both entire wing silhouettes inside equal tiles with generous transparent padding; identical tile dimensions and body alignment. Each tile one animation frame for an in-game wing flap; no extra images or props.

Wing alpha cleanup prompt:

> Remove the white/off-white background COMPLETELY from this two-frame Pico parrot sprite sheet and make it genuinely transparent RGBA. Outside the two parrot silhouettes every pixel must be alpha zero, including the entire space between the two frames and all outer margins. Keep the two parrot sprites themselves unchanged: exact same poses, artwork, colors, ink outlines, alignment, position and size. Preserve both whole birds and their wing/tail feather tips. No white or grey background, no shadow, no added checkerboard pattern. This is an alpha cutout cleanup only, not a redraw. Same horizontal two equal frame layout.

`pico_flight.png` is a matching raised-wing, tucked-feet flight pose, also
generated with the built-in tool using `pico.png` as the edit reference.

Flight edit prompt:

> Edit this pirate parrot sprite into ONE flight animation pose: wings raised upward and outward in an upstroke, feet tucked. Preserve the exact same Pico identity, tricorn hat, scarf, jade/teal feathers, amber eyes, thick dark brown outlines, flat cel shaded storybook art and three-quarter-left facing direction. Full entire character visible with clear padding on all sides, centered on genuinely transparent background. No text, no scenery, no shadows. Same body proportions and visual scale; only change wings and feet for flight. This is a matching frame for an in-game sprite.

Original generation prompt:

> Use case: stylized-concept. Asset type: transparent 2D game NPC sprite, full body pirate parrot called Pico. Single isolated character only, facing three-quarter left, feet visible, wings slightly out ready to flap. Grumpy but caring retired pirate captain trapped as a small parrot. Oversized head, expressive narrowed amber eyes, chunky hooked cream beak, muted jade and teal plumage, burgundy scarf, tiny battered dark burgundy tricorn with tan trim. Art: hand drawn pirate storybook action game, thick uneven dark brown ink outlines, flat warm cel shading, sparse parchment-like texture, chunky readable silhouette, matches cute orange fox and crab cartoon enemies. No realism, no 3D render, no text, no ground, no background, no cast shadow, no multiple views. Centered character with transparent padding around all sides. Genuine transparent background.
