# Venom Vine — bộ hình và animation theo Coral Valley

> Bản tham chiếu lịch sử. Visual runtime đã được chuyển sang Misty Swamp theo
> yêu cầu mới; xem [bộ Misty Swamp hiện hành](misty_venom_vine.md).

## Tạo hình

Thực hiện theo yêu cầu chủ dự án: dùng Foxy, cua, Hài cốt San Hô và thực vật
Coral Valley làm tham chiếu. Viền mực tối, hình khối gọn, màu vẽ tay; cánh san hô
hồng cam, thân rong xanh ngọc, gai ngà. Elite có tán gai san hô phân nhánh,
cánh sẫm hơn và lõi độc tím, nhận diện được bằng cả hình dáng lẫn màu.

Đây là thay đổi hình ảnh của hai scene Venom Vine hiện có. Không chuyển vị trí
spawn sang Coral Valley, không sửa canon về khu vực sinh sống, chỉ số hay cơ chế.
Không thêm chữ hiển thị cho người chơi.

Ảnh được tạo bằng **built-in ImageGen**. Bộ prompt và bản sửa nằm tại
[`prompts.json`](../../output/imagegen/coral_venom_vine/prompts.json).
Nguồn đã chọn lưu ở `output/imagegen/coral_venom_vine/source_*.png`, ngoài runtime;
thư mục này có `.gdignore`.

## Animation và tích hợp

Hai scene dùng cùng AnimationLibrary nhưng bộ texture riêng qua các export
`dormant_texture`, `active_texture`, `burrow_texture`.

Thanh máu hỏi `EnemyBase.can_show_health_bar()` trước khi chiếu lên màn hình.
Elite Venom Vine trả về false suốt khi `is_burrowed`: bắt đầu lặn, ẩn dưới đất,
đổi chỗ, báo hiệu vị trí trồi và đang trồi. Chỉ cho phép hiện lại khi kết thúc
burrow; thời gian giữ/mờ sau trúng đòn vẫn tính như trước. Vì vậy thanh máu
không thể chỉ ra vị trí đích khi cây vẫn đang ngầm. Bản thường giữ hành vi cũ.
Kiểm tra thay đổi này: lint toàn bộ script tracked và formatter đạt; suite elite
báo các assertion đạt, mã thoát 0, nhưng còn lỗi debug `current_scene` như mục
kiểm tra bên dưới. Chưa kiểm tra trực tiếp thanh máu trong một trận đánh.

| Chuyển động / chiêu | Hình và animation |
| --- | --- |
| Ngụy trang | 3 tư thế nụ cụp, `dormant_sway` có nhịp thở nhẹ |
| Tỉnh dậy / cụp lại | `wake`, `retract`, tư thế chuyển tiếp riêng |
| Rình, ngắm, cảnh giác | `idle_down/right/left/up`; nhìn ngang và sau riêng; trái lật từ phải |
| Gồng bắn | `charge_*`, nụ sáng lõi, nén/giãn thân nhẹ |
| Bắn đơn, quạt, phản công, hạt tách | `shoot_*`, hình há miệng và giật thân; đạn giữ cơ chế hiện có |
| Hồi sau bắn | `recover_*`, giữ hình phun trong 0,08 s đầu rồi hồi thế |
| Trúng đòn / chết | `hit_*`, `death_*`; hình gục riêng, không dùng chung hình trúng đòn |
| Chui đất / trồi lên | 6 frame, phát thuận/ngược theo tiến độ state; giữ điểm neo gốc |
| Elite đổi chỗ, mô nhử | Dấu hầm, hố, nứt cát và mô báo hiệu mới |
| Elite rễ gai | `thorn_charge_*`, `thorn_strike_*` có nhịp nén/thả riêng; 4 pha rễ mọc/thu |
| Độc | Đạn, hạt gai tím, splash, 4 frame vũng độc, bọt/hơi/giọt/vòng gợn mới |

Library có 36 clip kể cả `RESET`. Frame active: 6 cột × 3 hàng; hàng trước,
phải, sau; cột idle, charge, shoot, recoil, hit, death. Dormant: 6 × 1.
Burrow: 3 × 2. Cell thân 256 × 256, gốc tại `(128, 248)`;
Sprite3D offset Y = 120, pixel_size = 0,0135. Scale elite hiện có giữ nguyên.
Sheet rễ/hazard giữ số hàng/cột cũ; đã cập nhật kích thước cell, pixel_size,
vùng cắt AtlasTexture và điểm neo các mô/rễ theo bộ mới.

## Asset runtime và dung lượng

Tất cả nằm trong `assets/sprites/enemies/venom_vine/`. PNG RGBA, resize Lanczos,
nén PNG lossless mức 9, bỏ metadata. Chỉ bỏ alpha dưới 8/255 và mảnh cực nhỏ
lạc sang gutter giữa hai hàng; giữ viền khử răng cưa. Không giảm bảng màu.

| File | Pixel | Byte cũ | Byte mới |
| --- | --- | ---: | ---: |
| venom_vine_active_sheet.png | 1536 × 768 | 2.133.545 | 888.633 |
| venom_vine_dormant.png | 1536 × 256 | 680.688 | 290.662 |
| venom_vine_burrow.png | 768 × 512 | 1.109.283 | 173.540 |
| elite_venom_vine_active_sheet.png | 1536 × 768 | Mới | 1.047.178 |
| elite_venom_vine_dormant.png | 1536 × 256 | Mới | 360.335 |
| elite_venom_vine_burrow.png | 768 × 512 | Mới | 227.790 |
| venom_glob_and_pool.png | 1024 × 512 | 1.615.283 | 230.127 |
| venom_vine_elite_roots.png | 1024 × 512 | 980.845 | 296.044 |
| venom_vine_tunnel_trail.png | 1024 × 256 | 357.857 | 80.244 |
| venom_acid_particles.png | 512 × 128 | 213.241 | 26.053 |

Bộ cũ 7.090.742 byte; bộ mới 3.620.606 byte, đã gồm ba atlas elite riêng
và số tư thế nhiều hơn. Giảm khoảng 48,9% dung lượng nguồn.
[`asset_manifest.json`](../../output/imagegen/coral_venom_vine/asset_manifest.json)
lưu số liệu và layout đầy đủ.

Import của đúng 10 texture này dùng `compress/mode=0` (Lossless), giữ alpha-border
fix, không bật mipmap và tắt tự đổi compression khi dùng trong 3D.
Kích thước texture đã giảm thật: tổng RGBA8 không mipmap lý thuyết từ khoảng
32,31 MiB xuống 20,25 MiB, dù thêm texture elite. Đây không phải số đo VRAM thực tế;
chưa profile GPU. Cell thân/rễ 256 px đủ cho chiều cao khoảng 155–225 px trong
ảnh review Godot; hạt nhỏ dùng cell 128 px.

## Kiểm tra

- Lint toàn bộ script tracked ngoài `addons/` bằng `gdtoolkit==4.5.0`: đạt;
  lint riêng tool render mới: đạt. Formatter các script trong phạm vi: đạt.
- Đã xem sprite ở cỡ native trên nền cát sáng và đầm phá tối; không cắt gai,
  không còn mảnh từ hàng kế cận ở dormant elite. Tâm ripple alpha = 0.
- Godot 4.7.2 Compatibility / AMD Radeon 780M đã render hai scene thật:
  13 clip mẫu và 6 frame burrow. Render kết thúc mã 0, không có lỗi trong log.
- Hai suite sẵn có `test/venom_vine_test.gd`, `test/elite_venom_vine_test.gd`
  kết thúc mã 0 và các assertion báo đạt. **Chưa coi là test run sạch** vì có
  `SCRIPT ERROR` tại `tools/debug/debug_room_tools.gd:106`: fixture không có
  `current_scene`, công cụ debug đọc `scene_file_path` của null.
- Import texture hoàn tất, scene load/render được. **Import toàn project chưa
  sạch**: editor báo UID `uid://v02r6563vw6l` không nhận diện và save resource
  có đường dẫn rỗng; có warning UID World Map. Không sửa cấu hình editor hoặc
  công cụ debug ngoài phạm vi công việc này. Chi tiết trong `import_final.log`.
- Chưa xác minh một lượt giao chiến liên tục bằng thao tác người chơi trong
  phòng thật, toàn bộ hiệu ứng trên mọi nền phòng, hoặc giới hạn zoom lớn nhất.
  Preview atlas không mô phỏng toàn bộ AI/timing combat.

Xem [ảnh native sáng/tối](../../output/imagegen/coral_venom_vine/native_size_review.png),
[preview animation](../../output/imagegen/coral_venom_vine/animation_preview.webp),
[ảnh render trong Godot](../../output/imagegen/coral_venom_vine/godot_idle_down.png).

## Tái dựng

```powershell
python tools/art/build_coral_vine_assets.py `
  output/imagegen/coral_venom_vine/source_regular.png `
  output/imagegen/coral_venom_vine/source_elite.png `
  output/imagegen/coral_venom_vine/source_effects.png
& D:/Godot7/Godot_v4.7.2-stable_win64_console.exe --path . `
  --script tools/art/render_venom_vine_review.gd
```

Chạy import sau khi tái dựng. Tool đóng gói ghi lại texture runtime và Library;
không gọi API sinh ảnh. Tool render cần renderer thật, không chạy `--headless`.
