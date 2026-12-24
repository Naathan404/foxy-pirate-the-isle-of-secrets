# Bow, shotgun, harpoon và gậy thiên thạch trên rig Spine

Foxy dùng rig G1 hiện hành cho đòn thường và kỹ năng của cả bốn vũ khí. Không thay nhân
vật bằng sprite sheet và không đổi scale của rig. Sát thương, hitbox và thời gian gameplay
vẫn do attack scene và WeaponController quản lý.

| File trong `gameplay/player/` | Việc |
| --- | --- |
| `weapon_pose_library.gd` | Thế chính của từng đòn: hông, độ nghiêng, hai bàn chân, điểm cầm, góc vũ khí |
| `weapon_spine_animator.gd` | Đặt thế lên xương, hòa vào/ra clip idle, ngắm, rung khi gồng, tai đung đưa |
| `harpoon_clips.gd` | Chạy ba clip đánh thường của Thunderpike theo tiến độ đòn và xoay theo hướng ngắm |
| `held_bow_string.gd` | Dây cung và mũi tên đang lắp (geometry, không có atlas riêng) |
| `held_weapon_trail.gd` | Vệt vung của gậy |
| `held_weapon_depth.gdshader` | Độ sâu từng điểm ảnh của vũ khí, dây cung |

Các clip bow trong `foxy.tscn` và thư viện `harpoon_animations.tres` chỉ giữ vai trò đồng hồ
cho state machine.

## Các đòn

- Bow: nâng cung, kéo dây, nhả rồi dây rung. Stormstring giữ mức kéo từ lúc tích lực sang
  windup, kể cả khi thả sớm; dây và tên đổi màu xanh bão.
- Hellfire Blunderbuss: tì súng, giật nòng, hạ về. Broadside gồng lâu hơn và giật mạnh hơn.
- Thunderpike: đòn thường dùng clip của họa sĩ (đâm, vung lên, nhảy bổ xuống), chọn theo bước
  combo. Vũ khí nằm sẵn trong clip nên không vẽ thêm ảnh cầm tay.
  Thunder Star giữ thế lao; thân và mũi lao quay theo từng nhát lướt, bóng mờ có cả cây lao.
- Gậy thiên thạch: hạ gậy, vung qua đầu rồi bổ xuống. Lửa tích tụ đi theo đầu gậy.

Tiến độ đòn: 0–0.5 windup, 0.5–0.75 active, 0.75–1 recovery. Mọi clip bắt đầu và kết thúc ở
cùng một thế sẵn sàng; khi nối đòn, phần chênh với thế trước tan trong `CARRY_SECONDS`. Sau
đòn, vũ khí ở lại tay một lúc rồi mới cất. Lướt, chạy hoặc clip khác chen vào thì cất ngay.

## Ngắm

`aim_limit` trong `WEAPONS` giới hạn góc xoay của hình. Hellfire Blunderbuss có thêm `aim_up_limit` để nòng
không khuất sau đầu. Hướng bắn thật không bị giới hạn bởi hai số này. Riêng harpoon,
PlayerAttackAim giới hạn cả hướng đâm trong ±35° so với phương ngang màn hình
(`HARPOON_AIM_HALF_ANGLE_DEGREES`); hitbox và Thunder Star dùng cùng hướng đó.

## Hiệu ứng bắt đầu từ vũ khí

`WeaponAttack.get_held_weapon_tip()` trả về đầu vũ khí đang cầm. Lửa nòng, lửa tích tụ, đạn và
mũi tên được vẽ từ điểm này; đạn và tên nhập dần vào quỹ đạo thật trong 2.5 m đầu. Va chạm và
sát thương vẫn tính từ vị trí gốc, nên không dùng điểm này cho gameplay. Node tự đặt vị trí
mỗi khung hình phải tắt physics interpolation, kể cả ở node cha.

Đòn thường của harpoon dùng vệt sáng có sẵn trong clip Spine, không vẽ thêm. Vệt gậy dùng
`gameplay/weapons/weapon_smear.gdshader` (mảng màu cel, không cộng sáng để không cháy trắng
trên cát). Hai shader mới được biên dịch trước trong `vfx_warmup.gd`.

## Độ sâu và lớp vẽ

`held_weapon_depth.gdshader` giữ nguyên hình chiếu, chỉ nâng độ sâu của phần thấp hơn mặt đất
để đầu cung và mũi lao không chìm xuống cát. Vật thể phía trước vẫn che vũ khí.

Khi cầm vũ khí, mesh tay trước chuyển sang slot `EarR_back` (trống trong skin G1) để bàn tay
nằm đè lên cán. Nếu bản export mới dùng slot này, đổi `FRONT_ARM_HELD_SLOT`. Nghiêng đầu bằng
xương `Neck`, không phải `head`: `Neck` có scale không đều nên xoay `head` làm méo má.

Ảnh vũ khí dùng chung với inventory. Thay ảnh thì cân lại `grip`, `tip`, `size` và `rotation`
trong `WEAPONS`. Build không có Spine giữ cơ chế sprite fallback của PlayerVisual.

## Asset runtime

| Đường dẫn trong `assets/sprites/items/equipment/` | Trước | Sau | PNG cuối |
| --- | --- | --- | --- |
| `bow.png` | 807 × 1014; 182406 byte | 204 × 256 | 22699 byte |
| `Shotgun.png` | 1254 × 1254; 670586 byte | 256 × 256 | 41758 byte |
| `Harpoon.png` | 951 × 1083; 176257 byte | 225 × 256 | 21144 byte |

Thu nhỏ bằng Lanczos, giữ alpha, không giảm bảng màu, bỏ metadata, nén PNG
không mất dữ liệu. Import Godot dùng Lossless, không mipmap; giảm kích thước
texture thực tế thay vì chỉ giảm byte PNG. Tổng pixel của ba texture giảm từ
3420747 còn 175360, tương đương khoảng 0.67 MiB RGBA8 trước overhead của renderer.
Đã kiểm tra ảnh 128 px trên nền sáng và tối; bản nguồn lớn giữ ngoài asset runtime
trong `.cache_local/weapon_source_reference/` trên máy làm việc.

Đã bỏ sáu PNG và file import hết tham chiếu trong
`assets/sprites/foxy/weapon_casts/`: `bow`, `bow_stormstring`, `shotgun`,
`shotgun_skill`, `harpoon`, `harpoon_lightning_pierce` (giảm 1357303 byte PNG).
Sau khi gậy chuyển sang rig Spine, hai sheet `meteor_staff` và `meteor_staff_skill` cũng đã bỏ
(giảm thêm 619126 byte PNG); thư mục này không còn.
