# Foxy HUD portraits

Created with the imagegen skill using the built-in image generation tool.
The original `../portrait.png` supplied the character and art-style reference;
the healthy illustration supplied the reference for the four expression edits.
Exact prompts are stored in `manifest.json`.

| Image | HUD state |
| --- | --- |
| `healthy.png` | Normal health |
| `hit.png` | Brief damage reaction |
| `low_health.png` | Health at or below 30% |
| `poisoned.png` | Poison active, unless hit or defeated |
| `dead.png` | Defeated |

Original PNG alpha is preserved. Godot imports are limited to 512 px with mipmaps;
the portrait keeps its aspect ratio inside the existing HUD rect.
The world map still uses the separate 48 px `../portrait.png`.

Unused HUD images removed after checking resource paths and UIDs:

- `assets/ui/HUD_Fox/Chaos_Bar.png`
- `assets/ui/HUD_Fox/Health_Bar.png`
- `assets/ui/HUD_Fox/Stamina_Bar.png`
- `assets/ui/HUD_Fox/Potion_Slot.png`
- `assets/ui/hud/Charm_Slot.png`
- `assets/ui/player_hud/Button.png`
- `assets/ui/player_hud/hit_portrait.png`
- `assets/ui/player_hud/30%_status-Sheet.png`

Matching import sidecars were also removed. Source bars in `assets/ui/hud/`
remain inputs to `tools/art/center_hud_bars.py`; shared Inventory/shop graphics,
weapon skill icons and world-map portrait remain in use.
