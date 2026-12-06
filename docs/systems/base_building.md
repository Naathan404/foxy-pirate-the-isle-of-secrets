# Sửa công trình

Tương tác tại công trình để xem hình sau khi sửa, công dụng và số nguyên liệu đang có
so với số cần. Khi đủ chi phí, **Repair** trừ vàng và vật liệu một lần. Menu tạm ẩn để
người chơi nhìn thấy các nhịp gõ, mảnh vụn, thay hình và tia sáng ngay trên công trình.
Tiếng búa phát theo ba nhịp gõ. Âm báo hoàn tất phát khi công trình hiện hình mới
cùng tia sáng. Bảng nhiệm vụ dùng cùng hiệu ứng âm thanh khi sửa thành công.
Cửa sổ mở lại để dùng chức năng vừa khôi phục.

Trong bản debug, nhấn **Esc → Debug: Fix All Buildings** ở bất kỳ phòng nào.
Game tiếp tục ngay với toàn bộ công trình và điểm dịch chuyển đã sửa miễn phí.
Bảng nhiệm vụ giữ nguyên lựa chọn và tiến độ hiện có. Lưu ở lửa trại để giữ kết quả.

| Công trình | Sau khi sửa |
| --- | --- |
| Trụ lửa, cỏ, gió | Mở cổng Bắc đến Lava, Tây đến Swamp, Nam đến Ice ngay trong Hub. Mỗi vùng có một phòng checkpoint, lửa trại và lối về. |
| Trụ nước (Tide Pillar) | Đổ nát khi New Game; sửa bằng 5 Pebble, 10 Fiber, 5 Wood Log để mở Tide Gate trên tuyến Đông vào Coral Valley. Pico dạy sửa trụ này trong phần mở đầu; nguyên liệu lấy ở Castaway Grove. Save cũ (v3 trở về trước) được tính là đã sửa. Pearl Gate trong Coral giữ điều kiện tiến trình riêng. |
| Nhà rèn | Craft giảm 10%; Forge dùng giá cấp 2: 15 vàng + 2 nguyên liệu cùng loại do game roll ngẫu nhiên. |
| Lều Silas | Giá mua mỗi sản phẩm giảm 10%, gồm cả hàng rút lại trong cùng lần ghé. Giá bán cho Silas giữ theo catalog. |
| Tele Hub | Giá 200 vàng. Chọn một checkpoint đã sửa để đến cạnh điểm tele đó. |
| Tele checkpoint | Mỗi điểm sửa riêng. Dùng được chiều về Hub ngay cả khi chưa xây tele ở Hub. Coral có hai điểm tại Ngã Tư Lửa Trại (`room_05`) và Trại Cuối Bờ (`room_07`). |
| Bảng nhiệm vụ | Sửa bằng 100 vàng và 5 Cursed Stone để mở tám nhiệm vụ lặp. |
| Lửa trại | Có sẵn, dùng luồng Rest, hồi sinh và Save hiện hành. |

Giá sau giảm làm tròn về số nguyên gần nhất, khoản phí dương tối thiểu là một đơn vị.
Danh sách giá dùng cho cả bảng giá và thanh toán trong lần ghé. Catalog gốc giữ giá thiết kế.

## Công thức và lưu game

Mỗi file trong `data/buildings/` chứa một `BuildingDefinition`, ID bền, chi phí, vật liệu
và scene đến cho điểm tele. Công thức lấy từ tab Buildings; tám vật liệu môi trường cho
nhà rèn/lều gồm dừa, san hô, gỗ, cỏ đầm lầy, đất núi lửa đen/đỏ, băng và hoa tuyết.
Tele Coral dùng 5 Hermit Shell theo ánh xạ hiện có của game từ `starfish_core` sang
`hermit_shell`; vẫn cần 12 Eternal Ice và 12 Snowflake như sheet. Rương báu cho 1–2
Cursed Stone. Vật liệu ngoại vùng có trong pool hàng luân phiên của Silas.
[Cấu hình Buildings](https://docs.google.com/spreadsheets/d/1GFGub8L-NBznHdhdoDl4mzo-B9xavXrR2RNTXG-1DmU/edit?gid=293948573#gid=293948573).

Ngoài bảng nhiệm vụ, công trình dùng cờ `built.*` trong `GameManager.story_flags`;
`story_flag_set(flag)` mở cổng tương ứng ngay lần đầu đặt cờ. Bảng nhiệm vụ dùng
`world.quest_board` cho cả trạng thái sửa và nhiệm vụ. Save ở lửa trại giữ cả hai;
New Game đưa công trình về mặc định. Đổi scene, nghỉ và chết đều giữ công trình.

## Scene và hình ảnh

`BuildingSite` ghép menu công trình, tương tác NPC, collider và `RepairEffect`.
Art xoay đủ theo camera, neo chân tại gốc công trình; collider giữ nguyên trên mặt đất.
Shader `world/effects/camera_facing_art.gdshader` dùng mặt phẳng đứng qua gốc để
ghi depth, tránh hình nghiêng cắt ngang Pico hoặc nhân vật đi trước/sau công trình.
Material tạo riêng cho từng công trình; đổi frame đổ nát/đã sửa và nhịp co giãn khi
sửa vẫn dùng Sprite3D hiện có.
`pillar_gate.tscn` bật trigger đi bộ và bỏ va chạm của màn chắn khi trụ tương ứng đã sửa.
## Waystone

Chỉ đặt bệ ở phòng lưu có lửa trại và an toàn từ khi vào phòng. Mạng hiện có
Castaway Cove, Ngã Tư Lửa Trại và Trại Cuối Bờ. Bến Lửa Trại (`room_00`) và
các checkpoint mẫu của Swamp, Lava và Ice nối trực tiếp với Hub bằng cửa đi bộ.
Lửa trại thưởng ở `room_28` và `room_08` tiếp tục phục vụ nghỉ và lưu.
Cờ sửa của các bệ đã dời trong save cũ có thể vẫn còn trong dữ liệu.
Trại Cuối Bờ có ID và tiến độ sửa riêng.

Tương tác với bệ đã sửa, chọn đích và bấm **Travel**. Hub chỉ liệt kê các bệ
checkpoint đã sửa. Bệ checkpoint cho quay về Hub kể cả khi bệ ở Hub còn đổ nát.
Dịch chuyển mang theo người chơi và tiến độ như chuyển phòng, còn điểm hồi sinh
vẫn theo lửa trại đã nghỉ gần nhất.

`BuildingSite` dùng `SceneChangeTrigger` làm mốc đến cạnh công trình.
`GameManager.travel_by_waystone()` kiểm tra mốc duy nhất trong phòng đích an toàn,
zoom camera khi phù ấn sáng, phát cột sáng và hạt trước khi che cảnh cũ, rồi
hiện Foxy cạnh bệ đích và trả camera về khoảng cách thường. Gameplay giữ pause
suốt hai nhịp. Tải chậm vẫn hiện hải đồ. Đích lỗi đưa người chơi về menu của bệ gốc.

## Art công trình

Art ở `assets/sprites/buildings/`: mỗi PNG có hai frame cùng đường chân, đổ nát bên trái
và đã sửa bên phải; các điểm tele dùng chung art la bàn. UI dùng theme của inventory.

### Tạo lại art

Sprite được tạo bằng ImageGen tích hợp, nền trong suốt. Ghép prompt chung dưới đây với
`Subject: <mô tả>.` cho từng file.

> Game art: landscape two-frame sprite atlas, 2 equal side-by-side cells. Two depictions of the same freestanding structure, identical front-facing slightly top-down perspective, same scale and common baseline. LEFT fully ruined, collapsed into a low broken heap, no glow. RIGHT beautifully rebuilt, taller upright and intact. Each complete silhouette stays entirely within its own half, with a wide transparent gutter. Heavy warm-black ink outlines, painterly storybook pirate RPG, readable broad shapes, muted warm lighting. Transparent background, no captions, lettering, scenery, ground plane, or shadow.

| PNG | Mô tả |
| --- | --- |
| `fire_pillar.png` | a carved volcanic basalt pillar with an ember-vessel crown and a large flame sigil, garnet-red highlights |
| `wind_pillar.png` | an ancient wind pillar with a spiral central rune, pale glacier-blue crystal blades and silver stone |
| `grass_pillar.png` | an ancient forest pillar with leafy spiral sigil, emerald jade inset and moss-covered dark stone |
| `water_pillar.png` | an ancient tidal pillar with a wave sigil, turquoise shell-shaped crown and sea-blue stone |
| `forge.png` | a compact roofed pirate blacksmith forge, chimney, anvil, red canvas awning and glowing brick hearth |
| `merchant_tent.png` | a small pirate merchant's striped teal and burgundy canvas tent with brass finial, rolled rugs, counter and a crate |
| `waystone.png` | a low circular pirate fast-travel stone dais with three carved upright stones and a turquoise luminous compass rose |
| `quest_board.png` | a pirate wooden noticeboard with two rope-lashed posts and skull-and-crossed-swords crest. No lettering or notices in either frame |

Sprite đầu tiên ở nhánh nhiệm vụ nằm trong `assets/sprites/biomes/hub/quest_board.png`.
Prompt ImageGen của sprite đơn này:

> A freestanding pirate noticeboard, empty weathered planks on two short timber posts, rope lashings and iron nails. Front view with slight top-down perspective. Hand-painted game prop, bold dark ink outlines, warm desaturated driftwood, broad simple shapes legible at small scale. Center the complete board on transparent background. No notices, lettering, ground or cast shadow.
