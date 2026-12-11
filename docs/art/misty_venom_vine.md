# Venom Vine — visual Misty Swamp hiện hành

Thay bộ Coral bằng cây độc đầm lầy cho cả Venom Vine thường và elite:
lá ô-liu nhọn, mặt dưới tím bầm, thân/rễ gỗ nâu phủ rêu, gai gỗ và bùn ẩm.
Bản thường phun độc xanh; elite có thân/rễ lớn, cành gai chẻ đôi và độc tím.
Viền nâu đen mảnh, mảng vẽ tay tham chiếu Foxy, Mushroom, Firefly và gốc cây mục
Misty. Không còn cánh hoa san hô hồng cam, rong xanh ngọc hoặc cát hồng.

Tạo bằng **built-in ImageGen**; prompt của ba nguồn được chọn nằm tại
[`prompts.json`](../../output/imagegen/misty_venom_vine/prompts.json).
Nguồn lớn và bản trước chỉnh nằm ở `output/imagegen/misty_venom_vine/`, có
`.gdignore`; game chỉ dùng atlas đã đóng gói tại
`assets/sprites/enemies/venom_vine/`.

## Frame và pivot

- Giữ cell thân 256 × 256, điểm neo gốc `(128, 248)`, `Sprite3D.offset = (0, 120)`
  và `pixel_size = 0.0135`. Điểm neo tương ứng đúng gốc local của Sprite3D.
  Giữ transform, scale elite, collider, timing và các cơ chế hiện có.
- Active: **6 × 3**, hàng trước / phải / sau, cột idle / charge / shoot /
  recoil / hit / death. Hướng trái lật từ phải. Dormant: **6 × 1**;
  burrow: **3 × 2**, sáu frame thuận/ngược.
- Cắt ảnh nguồn tại khoảng trống giữa các hàng hình thực tế; không cắt cứng
  theo 1/5 chiều cao khi đầu cành gai lấn qua ranh giới lưới nguồn một pixel.
  Sau đó đóng lại thành lưới runtime đều tuyệt đối.
- Đo điểm neo từ phần rễ/bùn chạm đất của khối chính. Giọt độc và nét chuyển
  động tách rời không được làm dịch tâm cây. Toàn bộ 30 tư thế của mỗi bản dùng
  chung một hệ số thu phóng; không tự phóng từng tư thế cho đầy ô.
- Sai số điểm neo sau làm tròn raster tối đa **0,5 pixel**, ở cả 60 tư thế.
  Các atlas đều có biên ô trong suốt, không cắt đầu gai và không dính ô kế bên.
  Các track scale animation xoay quanh gốc local nên không kéo chân cây đi.

Số đo đầy đủ:
[`venom_vine_frame_alignment.json`](../../output/imagegen/misty_venom_vine/venom_vine_frame_alignment.json),
[`elite_venom_vine_frame_alignment.json`](../../output/imagegen/misty_venom_vine/elite_venom_vine_frame_alignment.json).

Giữ thay đổi thanh máu: elite không cho hiện thanh máu trong toàn bộ `is_burrowed`,
kể cả khi đã chuyển tới vị trí đích nhưng chưa trồi xong. Không thêm chữ UI.

## Vũng độc dùng hiệu ứng đom đóm (2026-12-11)

`VenomAcidPool` dùng chung `firefly/firefly_pollen_field.gdshader`:
mép loang sẫm, dòng độc xoáy, hai lớp bọt sủi và điểm sáng trên mặt vũng.
Quầng sáng nền, màu đèn, vận tốc và mật độ hạt được căn theo vũng của Firefly.
Bản thường dùng màu xanh vàng như đom đóm; bản elite giữ bảng màu tím.
Mỗi vũng có material riêng nên đổi màu/fade không tác động tới các vũng khác.

Bỏ lớp Sprite3D atlas vũng cũ để không che shader mới. Atlas
`venom_glob_and_pool.png` vẫn được đạn độc sử dụng, không chỉnh ảnh/import.
Plane có kích thước `radius × 2,48`, cùng cách phủ silhouette của Firefly;
giữ bán kính hitbox `radius × 0,92`, sát thương, nhịp tick, thời gian sống,
thời gian lan/tan và snare hiện có của Venom Vine.

Đã render so sánh Firefly / Venom thường / elite ở ba pha lan, hoạt động và tan
bằng Godot 4.7.2 Compatibility; exit 0, stderr trống, không lỗi shader/script.
Ảnh tại [bản so sánh hoạt động](../../output/venom_pool_firefly_review/active.png),
log và script review tại `output/venom_pool_firefly_review/` (có `.gdignore`).
Lint toàn bộ GDScript tracked ngoài addons đạt, formatter các file sửa đạt.
Suite thường in passed; cả hai suite còn lỗi debug-room truy cập `current_scene`
rỗng tại `tools/debug/debug_room_tools.gd:106`. Suite elite còn báo assertion
heavy hit khi dormant phải di chuyển và trồi lên (`moved=9.14m`). Vì vậy chưa coi
hai lượt kiểm thử này là sạch; không sửa AI/tái định vị trong thay đổi visual này.

## Asset và tối ưu

PNG RGBA, resize Lanczos, nén PNG lossless mức 9, bỏ metadata; không giảm bảng
màu. Giữ alpha khử răng cưa, chỉ loại alpha dưới 8/255. Xem lại cỡ native trên
nền đất sáng và rừng tối; kiểm tra thêm trong renderer Godot trên ground Misty.

Tất cả file dưới đây nằm trong `assets/sprites/enemies/venom_vine/`:

| File | Pixel | Byte trước (Coral) | Byte sau (Misty) |
| --- | --- | ---: | ---: |
| venom_vine_active_sheet.png | 1536 × 768 | 888.633 | 990.460 |
| venom_vine_dormant.png | 1536 × 256 | 290.662 | 345.181 |
| venom_vine_burrow.png | 768 × 512 | 173.540 | 216.335 |
| elite_venom_vine_active_sheet.png | 1536 × 768 | 1.047.178 | 1.210.584 |
| elite_venom_vine_dormant.png | 1536 × 256 | 360.335 | 446.095 |
| elite_venom_vine_burrow.png | 768 × 512 | 227.790 | 287.054 |
| venom_glob_and_pool.png | 1024 × 512 | 230.127 | 252.747 |
| venom_vine_elite_roots.png | 1024 × 512 | 296.044 | 319.139 |
| venom_vine_tunnel_trail.png | 1024 × 256 | 80.244 | 82.663 |
| venom_acid_particles.png | 512 × 128 | 26.053 | 28.306 |

Tổng runtime **4.178.564 byte**, so với **6.072.124 byte** của ba ảnh sinh nguồn
được chọn. Bộ mới tăng **557.958 byte (~15,4%)** so với bộ Coral trước đó do nét
gỗ/lá chi tiết hơn. Không giảm màu để ép dung lượng nhỏ hơn khi chưa xác minh
chất lượng. Không đưa ảnh nguồn lớn vào thư mục runtime.

Giữ nguyên import Lossless (`compress/mode=0`), alpha-border fix, không mipmap,
không tự đổi compression khi dùng 3D. Kích thước GPU không đổi so với bộ Coral:
RGBA8 không mipmap lý thuyết **20,25 MiB** cho 10 texture; chưa profile VRAM thực tế.
[`asset_manifest.json`](../../output/imagegen/misty_venom_vine/asset_manifest.json)
ghi kích thước, dung lượng, số hàng/cột và frame.

## Kiểm tra đã thực hiện

- Lint toàn bộ GDScript tracked ngoài `addons/` bằng `gdtoolkit==4.5.0`: đạt.
  Tool render mới cũng lint và formatter đạt; script đóng gói biên dịch Python được.
- Kiểm tra cả **84 ô**: bốn mép mỗi ô đều alpha 0. Tâm vòng gợn alpha 0.
  Đã xem bộ thân/rễ sau tối ưu trên nền sáng/tối ở cỡ sử dụng.
- Godot **4.7.2 Compatibility / AMD Radeon 780M** load hai scene thật, kiểm tra
  mọi key frame của **35 clip**, xác nhận gốc texture khớp gốc Sprite3D, và render
  thêm **6 frame burrow**. Tổng 41 ảnh, mỗi ảnh có cả hai bản. Mã thoát 0,
  stderr rỗng, không lỗi script/shader trong lượt render.
- Import đã cập nhật texture, nhưng lượt import editor chưa sạch: không ghi đè
  được bản DLL tạm `~libspine_godot.windows.editor.x86_64.dll` của Spine, rồi báo
  lỗi load extension; có warning UID World Map và ObjectDB lúc thoát. Không thay
  DLL, không đóng editor của người dùng. Lượt render runtime sau đó thành công.
- Chưa chơi một trận liên tục trên mọi phòng/điều kiện sương và mức zoom;
  chưa đánh giá hiệu năng GPU. Review dùng ground Misty thật trong scene kiểm
  tra, không phải ảnh chụp đầy đủ bố cục/ánh sáng của một phòng gameplay.

Xem [ảnh trong Godot](../../output/imagegen/misty_venom_vine/godot_idle_down.png),
[ảnh native sáng/tối](../../output/imagegen/misty_venom_vine/native_size_review.png),
[preview animation](../../output/imagegen/misty_venom_vine/animation_preview.webp).

## Tái dựng

```powershell
python tools/art/build_coral_vine_assets.py `
  output/imagegen/misty_venom_vine/source_regular.png `
  output/imagegen/misty_venom_vine/source_elite.png `
  output/imagegen/misty_venom_vine/source_effects.png `
  --theme misty --output-dir output/imagegen/misty_venom_vine
```

Import project, rồi dùng renderer thật:

```powershell
& D:/Godot7/Godot_v4.7.2-stable_win64_console.exe --path . `
  --script tools/art/render_venom_vine_review.gd
```

Tên script đóng gói cũ được giữ để không làm hỏng liên kết của bản Coral lịch sử.
