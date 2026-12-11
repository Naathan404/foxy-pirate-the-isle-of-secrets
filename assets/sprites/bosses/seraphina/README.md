# Seraphina concept art (Legacy Reference)

> **Status — Superseded:** The images currently in this folder depict the earlier pirate-queen / stationary-throne concept and are kept temporarily for scale/anatomy reference only. The active redesign (`Seraphina, the Venomous` — ragged coarse cloth, free S-curve slithering, Option A upper-body sprites + procedural tail segments) is defined in [`docs/plans/seraphina_development_plan.md`](../../../../docs/plans/seraphina_development_plan.md).

## In-game cartoon sprites

`seraphina_idle_cartoon.png` and the matching `tail`, `fang`, `fang_hair`,
`venom`, and `hunt` PNGs are transparent 1188×1324 key poses used by the boss visual
rig. They are intentionally flat-shaded and outlined to match the game's
illustrated arena. The attack poses share the same canvas and single-tail
anatomy so they can swap without changing the boss collision or origin.

`seraphina_idle_rooted_4frame.png` is the 2×2 idle animation sheet. Its four cells
cycle the outer tail, snake hair, blink, and venom wisp while the roots stay
grounded. Earlier `seraphina_idle_4frame.png` and `seraphina_idle_tail_4frame.png`
are kept for comparison.

`seraphina_venom_4frame.png` is the 2×2 Venom Stitch animation sheet (1200×1312,
root-aligned across all four cells): wind-up with bared fangs, reared-back initial
spit, sweeping venom spray, and recovery while keeping the coiled base anchored.

The pose images were generated using the idle cartoon sprite as an identity
reference. The concept sheets below remain anatomy references, not runtime
animation frames.

`seraphina_concept_sheet_v2.png` is the current exploratory reference for
[the legacy combat plan](../../../../docs/plans/seraphina_development_plan.md).
It follows the user's reference: a regal Medusa-like pirate queen seated on her
coiled tail, commanding the arena with limited movement. The earlier
`seraphina_concept_sheet.png` explores a more mobile snake body and is retained
only as an older anatomy study. Neither image is a game-ready directional
sprite sheet. Both were generated with the built-in `image_gen` tool.

## Current concept prompt

> Use case: stylized-concept. Asset type: revised character and attack-pose concept sheet for a 2.5D action RPG boss. Use the attached Queen Seraphina image as the visual reference for her face, Medusa-like snake hair, regal pirate captain costume, crown/tricorn, green scales, heavy coiled snake body, and commanding presence. Preserve the same character identity and illustrated hand-painted fantasy game style. Create one large, full-body three-quarter hero pose: Seraphina is an imperious cursed pirate queen, mostly stationary, her ONE thick snake tail coiled in layered loops around mangrove roots like a living throne, upper body upright and commanding. Her body looks physically anchored; no human legs or feet. Around her, show three small cleanly separated action studies of the SAME character and same anchored coiled base: (1) one arm raised and snake-hair/runes directing a line of thorn roots through the ground; (2) head and fangs reared back to project three precise venom droplets while the tail stays coiled; (3) one outer loop of the tail whipping sideways for a close-range sweep while the rest of her body remains seated/coiled. Her snake hair has distinct small serpent heads and conveys Medusa without petrification powers. Regal, intelligent, venomous and poised, old red and brass pirate captain clothing, emerald and olive scales with cream belly scutes, roots and jewelry, green curse veins with a small red phase-three glow swatch. Pale parchment neutral background, readable silhouettes, no labels, no text, no watermark. Avoid running, slithering across the arena, full-body lunges, long tail trajectories, multiple tails, extra limbs, sexualized anatomy. This is exploratory concept art, not a production sprite sheet.

## Earlier anatomy-study prompt

> Use case: stylized-concept. Asset type: character concept sheet for a 2.5D Godot action RPG boss, exploratory art rather than a sprite sheet. Create a clean, readable single-sheet concept illustration of Queen Seraphina, the Venomous, a cursed female pirate captain in Misty Swamp. One large full-body three-quarter front hero pose in the center, plus three smaller distinct action sketches around it: side view S-curve slither with tail contacting the ground, coiled tail sweep windup and wide horizontal strike, and low compressed forward fang lunge. Her anatomy is strictly human from waist upward and ONE long muscular snake body from waist downward; no human legs or feet, no extra tails. Dark emerald scales with pale belly scutes, serpent eyes, two venom fangs, dark green snake-hair with restrained mangrove roots woven through it, battered pirate tricorn and torn crimson captain coat with aged brass trim. One hand carries a slender pirate cutlass that can be planted in mud to command roots. Keep the silhouette and the full length of the single snake tail clear, showing ground contact and weight transfer in every pose. The upper torso turns independently from the long tail. Phase-2 poison veins glow green; a small color swatch may suggest phase-3 red glow, without changing anatomy. Match the project's illustrated hand-painted game character style: strong outlines, painterly texture, readable at reduced scale, moody emerald/maroon/brass palette. Neutral pale parchment concept-sheet background with spacious separation between poses. No text, no labels, no watermark, no sexualized anatomy, no Medusa stone gaze, no magic legs, no wings.
