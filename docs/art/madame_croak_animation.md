# Madame Croak animation

Generated with the built-in ImageGen tool using rendered Silas and Tortuga Spine
poses as style references, and Croak's former placeholder as identity guidance.
The runtime asset is `assets/sprites/npcs/madame_croak/madame_croak_animations.webp`.

- Atlas: 1024 × 512, four columns, two rows, 256 × 256 per frame, RGBA.
- Top row: idle/breath/blink, 2.4-second loop (keys 0, 1, 1.25, 1.4 seconds).
- Bottom row: talking/raising potion, 0.64-second loop at 6.25 fps.
- Feet align at pixel Y = 246; Sprite3D offset Y = 118, pixel size = 0.012.
  Visual Y = 0.25 aligns with the existing collider foot after gravity settles.
- World dialogue selects talk through the existing `set_talking()` API. The shop
  portrait shares the atlas and loops idle, including while gameplay is paused.
- Source generation: 1774 × 887 PNG, 1,839,587 bytes. Each cell was isolated,
  transparent specks outside the silhouette trimmed with edge padding, resized
  with Lanczos at a common scale and anchored to the same foot baseline.
- Final lossless WebP: 451,006 bytes (440.4 KiB), 75.5% smaller than generation.
  Pixel equality with the optimized RGBA PNG was checked. Alpha is retained.
  The former single-frame placeholder is 27,845 bytes; the new eight-frame atlas
  is larger in exchange for detailed art and actual animation.
- Godot import: high-quality BPTC VRAM compression, mipmaps, alpha-border fix.
  Imported texture file is 699,140 bytes; expected GPU storage including mipmaps
  is approximately 683 KiB (driver allocation can differ). World and UI share it.
- Full-resolution generations and review renders remain outside runtime assets.
  Preview sheets were inspected on light/dark backgrounds at 256 px per frame;
  the actual Sprite3D was also rendered through Godot after import.

## Validation

- gdtoolkit 4.5.0: lint passed for all tracked project scripts outside addons;
  formatter passed for the changed script. `git diff --check` passed.
- Godot 4.7.2: actual NPC scene loaded and rendered on light/dark backgrounds;
  all eight frame keys, idle/talk switching, return to idle and looping checked.
  Portrait region keys and animation while paused checked in EN and VI.
- Full project editor import exited 0 but reported environment errors involving
  the Spine DLL temporary copy, certificate store and editor settings/cache paths.
  The runtime review exited 0 with a certificate-store error and ObjectDB leak
  warning. These runs are not a clean full-project validation.
- Full gameplay conversations and final placement on both biome maps have not
  been manually played through. No player-facing text or translation was changed.

## Generation prompt

Use case: stylized-concept. Production game animation spritesheet for Madame Croak, a curious elderly female frog witch herbalist in a pirate adventure. Reference 1 Silas and reference 2 Tortuga are the AUTHORITATIVE ART STYLE references: match their rough hand-inked almost-black brown outlines with irregular edges, flat warm muted colors, chunky squat silhouettes, two-tone hand-painted shading, small scratch/hatch brush strokes, worn storybook pirate aesthetic. Reference 3 is ONLY Croak identity guidance, NOT its simplistic smooth vector style. Make Croak belong beside Silas and Tortuga: moss olive green frog skin, bulging amber eyes with heavy eyelids, pale cream-green chin and belly, broad expressive mouth, squat body, oversized crooked worn muted plum witch hat with ochre band, layered weathered plum robe, ochre stitched belt with herb pouch, little webbed green feet, holding a small round glass potion of muted teal with warm cream glints in her left hand (viewer right). Friendly eccentric inquisitive, not evil. Full body frontal with slight 3/4 asymmetry, readable bold silhouette, restrained detail equal to reference NPCs. No glossy vector gradients, no modern kawaii, no 3D. EXACT 4-column x 2-row grid of EIGHT separate complete consistent sprites. Landscape canvas 1536x768, each cell 384x384. Every sprite fits inside its cell with at least 20px clear margin. Character same scale and centered same position each cell, planted feet baseline y=354, hat top y=26. Row 1 frames 1-4 looping IDLE: relaxed breathing, slight chest inhale, eyes blink closed, eyes open relaxed. Row 2 frames 1-4 looping TALK: small open mouth, wider delighted open mouth gently raise bottle, mouth nearly shut smiling, rounded open mouth bottle returned. Small coherent movements, preserve feet baseline and identical costume and identity in every frame. True transparent background, no floor or shadows, no checkerboard, no props detached from character, no scenery, no borders, no labels, no text, no watermark. Do not copy crab, shell, horns, anvil or chest from style refs.
