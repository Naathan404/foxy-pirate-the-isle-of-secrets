# Checkpoint Waystone — bộ hình mới

## Ý tưởng và nguồn tham chiếu

Bia đá dẫn đường cổ của thủy thủ: đá biển xanh xám, mặt la bàn đồng cũ, nét mực đậm,
khối lớn dễ đọc, bóng tím trầm và ánh sáng ngọc lam khi được phục hồi. Dựa vào hướng mỹ thuật
môi trường Coral Valley và prop đá của game; không lấy thiết kế Waystone cũ, lò rèn,
nhà Silas hoặc các công trình tạm làm mẫu.

- Đổ nát: bia gãy thấp, vòng la bàn vỡ, dây đứt, lõi tắt.
- Phục hồi: bia nguyên vẹn, ngôi sao la bàn rõ, lõi và rãnh dẫn sáng ngọc lam.
- Cả hai có nền alpha trong suốt; không chứa nền cảnh hoặc bóng đổ xuống đất.

## Tệp và nối vào game

`assets/sprites/buildings/waystone/`:

- `checkpoint_waystone_ruined.png`: ảnh gốc trạng thái đổ nát, 1254 × 1254 RGBA.
- `checkpoint_waystone_restored.png`: ảnh gốc trạng thái phục hồi, 1254 × 1254 RGBA.
- `checkpoint_waystone_v2.png`: atlas 2508 × 1254, hai frame ngang. Frame 0 đổ nát,
  frame 1 phục hồi. Ghép nguyên pixel và alpha của hai ảnh gốc, không đổi màu hay vẽ lại.

Được dùng trong `room_05.tscn`, `room_07.tscn` của Coral Valley và `castaway_cove.tscn`
của Hub. `BuildingSite._show_state()` chọn frame theo `BuildingDefinition.is_restored()`;
menu công trình xem trước frame phục hồi như các công trình khác. Giữ nguyên vị trí,
chiều cao 2,8 m, footprint, collision, giá sửa, save flag, mốc đến và đường dịch chuyển.
Ảnh `assets/sprites/buildings/waystone.png` cũ được giữ lại nhưng các Waystone trên không
còn tham chiếu nó.

## Cách tạo

Dùng **ImageGen tích hợp** (không dùng CLI). Ảnh phục hồi được tạo mới từ prompt;
ảnh đổ nát dùng chính ảnh phục hồi mới làm edit target để giữ cùng thiết kế và chân đế.
Prompt đầy đủ bên dưới là prompt đã dùng.

### Phục hồi

```text
Create a brand-new production game sprite: RESTORED checkpoint waystone for a hand-inked 2.5D pirate island action-adventure. Do NOT use or imitate any existing forge, merchant house, temporary building, or previous waystone. Original concept: a squat ancient sea-worn stone wayfinder, a single chunky asymmetrical dark blue-grey standing stone on a broad low oval two-tier stone plinth, bearing one LARGE circular tarnished brass compass medallion. The medallion contains a very clear four-point ivory-and-turquoise compass star, central calm sea-glass light, gently illuminated turquoise inlaid channels running down the stone into matching compass grooves on the plinth. Small carved wave marks, one modest rope lashing and an old brass mooring ring at a side, tiny muted salmon coral encrustation at one foot. It is a RESTORED and usable fast travel marker, sturdy and intact, no doorway to walk through. Avoid bright fire, lanterns, floating orbs, anchor grapple posts, crystal clusters, towers, buildings, skulls and text. Art direction: thick irregular almost-black ink contours, simple bold angular shapes, restrained 3-tone cel/painterly shading, matte dry-brush paper grain WITHIN the silhouette, slightly quirky storybook proportions, muted blue-grey stone with warm beige sunlit upper-left edges and deep dusty purple shadows. Minimal detail readable at 150 pixels high. Environment style is ink-drawn rounded beach rocks and soft hand-painted coral sand, not realistic and not glossy 3D rendering, not pixel art. Single complete isolated object, front view with a modest view of the upper surfaces as seen in a top-down oblique game camera, upright vertical silhouette; no isometric diamond tile. Square 1024x1024 transparent RGBA canvas, centered horizontally. Entire sprite within x=120..904, top about y=110, plinth lowest opaque contact edge at y=950. No background, no ground plane, no cast shadow, no haze outside the object, no frame, no labels. The transparent space is truly transparent. This will be paired with a ruined version at the same scale and base position.
```

### Đổ nát

```text
Create the RUINED, UNRESTORED state of this NEW waystone game sprite. The provided image is the edit target: the newly generated restored design, NOT any old project waystone. Preserve its exact square RGBA canvas dimensions, viewpoint, horizontal center, original scale, dark ink contour weight, matte grain, purple-blue stone, warm upper-left illumination, and the exact bottom contact line and oval two-tier plinth footprint. Transform the standing stone into a broken LOW ruin: upper half of the slab has snapped and fallen sideways in chunks resting ON and just behind the same plinth; remaining jagged stump reaches only about 55 percent of the original standing height. The large circular brass compass plate is snapped into two visibly displaced pieces, a half-circle leaning against the stump and another piece flat on the plinth; four-point star visibly broken. Empty dark center socket with chipped dull sea-glass remains, all turquoise inlaid channels are dark and unpowered, absolutely no glow or magical particles. Rope torn and loose, side brass mooring ring lies askew, weathered chips, a little muted coral at the foot. Keep the plinth recognizable and mostly together, only add a few substantial cracks, no thin scatter clutter. The original upper half of the canvas is EMPTY TRANSPARENT SPACE so the restored version can occupy it when repaired. No new objects, no people, no scenery, no ground surface, no cast shadow, no text. Preserve TRUE transparency and entire silhouette within the canvas, matching the original bottom baseline and base width exactly. Read as the same object BEFORE the player restores it, simple broad readable shapes.
```
