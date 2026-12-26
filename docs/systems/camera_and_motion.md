# Camera, độ mượt chuyển động và game feel

## Physics interpolation

Dự án bật `physics/common/physics_interpolation`. Vật lý chạy 60 tick/giây, còn màn hình có thể
chạy 120 Hz hoặc hơn. Khi chưa bật, Foxy, quái và camera chỉ đổi vị trí ở mỗi tick, nên trên màn
hình 120 Hz cứ hai khung thì một khung đứng yên: chuyển động trông giật dù FPS cao. Đo trên
room_08 khi Foxy chạy: camera đứng yên 51/120 khung khi tắt, 1/120 khung khi bật.

Quy tắc khi viết code:

- Di chuyển body (CharacterBody3D, RigidBody3D) trong `_physics_process`. Engine tự vẽ chúng
  ở vị trí nội suy giữa hai tick.
- Node được đặt vị trí mỗi khung trong `_process` (vật bay theo đường cong, mảnh vỡ, hạt
  bụi bám chân) phải tắt nội suy riêng:
  `physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF`. Nếu không, nó bị vẽ
  trễ một tick. Ví dụ: `pickup_scatter.gd`, `player_attraction.gd`, `dash_effect.gd`,
  `bow_arrow.gd` (sprite), `destructible_fragments.gd`.
- Tween dời một body dùng `create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)`,
  như lực kéo Tide Grapple trong `player.gd` và `enemy_base.gd`.
- Dịch chuyển tức thời một node đã ở trong scene (đặt Foxy ở cửa, hồi sinh) phải gọi
  `reset_physics_interpolation()` sau khi đặt, nếu không sẽ thấy một vệt trượt. Node vừa thêm
  vào scene rồi đặt vị trí ngay thì không cần.
- Đọc vị trí đang hiển thị của một node trong `_process`: dùng
  `get_global_transform_interpolated()`.

## Camera theo Foxy

`BoundedFollowCamera3D` (`gameplay/player/bounded_follow_camera_3d.gd`) là con của Foxy nhưng
chạy `top_level` và tắt nội suy. Mỗi khung nó đặt mình theo vị trí nội suy của Foxy cộng
offset, rồi kẹp theo `CameraBounds`. Đừng đặt `position` cục bộ của camera; dùng
`global_position` hoặc các hàm có sẵn (`snap_to_follow`, `zoom_follow_distance`,
`play_focus_cinematic`).

Thunder Star giữ camera bằng một điểm nhìn trong world, qua
`begin_skill_framing` / `update_skill_framing` / `end_skill_framing`. Camera ưu tiên
điểm này trước follow, dash lag, bob và `combat_focus_offset`, vẫn kẹp theo giới hạn
phòng. Quyền điều khiển gắn với VFX hiện tại; VFX cũ đang tan không được ghi đè
hoặc thả camera của lượt dùng skill mới. Khi kết thúc, VFX đưa điểm nhìn về Foxy
mượt rồi trả lại follow; dialogue/cinematic override vẫn có ưu tiên cao hơn.

`begin_close_up(owner, point, distance_scale, screen_anchor, seconds)` đưa một điểm world lại
gần và đặt nó ở vị trí chọn trên màn hình (0..1), để menu chiếm phần còn lại; lửa trại dùng
hàm này. `lean_close_up` đổi khoảng cách giữa chừng, `end_area_framing` trả lại follow. Cảnh
cận không bị kẹp theo giới hạn phòng, giống area framing.

Nhún camera khi chạy (`movement_bob_enabled` trên node `Camera3D` của `foxy.tscn`) đang tắt.
Camera dao động khoảng 1,5 px liên tục khiến sprite pixel art lấp lánh và trông như rung giật.

Art Foxy được đặt song song với mặt phẳng màn hình qua
`PlayerVisual.get_camera_art_basis()`, thay vì chỉ xoay Y. Nhờ vậy phối cảnh không
làm đầu bè hoặc cả người nghiêng khi camera chạm giới hạn phòng. Hệ số chiếu chiều
cao được lấy một lần từ góc camera ban đầu để giữ chiều cao gần dáng cũ ở giữa.
Phối cảnh vẫn làm nhân vật xa camera nhỏ hơn; camera và va chạm không thay đổi.

Spine xoay quanh điểm neo chân cố định. Sprite vũ khí và Charm cast dùng cùng
mặt phẳng art; các kích thước tham chiếu của Spine vẫn lấy từ transform được
thiết kế ban đầu. Phép xoay được áp bên trong Visual nên vẫn giữ nghiêng, co giãn
và recoil khi bị đánh hoặc trúng trạng thái.

## Cảnh vật che nhân vật

`SceneryVisibility` trên Foxy tự nhận các Sprite3D billboard của cảnh vật trong
`world/`, gồm props đặt sẵn và props sinh sau khi vào phòng. Cơ chế dùng chung
cho mọi biome, không phụ thuộc collider hoặc khả năng phá hủy. Khi pixel đục của
vật phía trước che đầu/thân cáo, vật giảm opacity xuống 0,3 trong khoảng 0,18 s;
khôi phục sau khi hết che, với khoảng giữ 120 ms để tránh chớp ở mép cành lá.
Vùng ảnh trong suốt và vật phía sau nhân vật không kích hoạt fade.

Các tia nhìn và độ sâu của bốn điểm lấy mẫu được tính một lần mỗi frame rồi dùng
chung cho các vật thể. Chỉ gửi opacity xuống renderer khi giá trị thay đổi. Mask
alpha vẫn được cache giữa các phòng; với AtlasTexture, giải nén ảnh nguồn trước
khi cắt vùng ảnh để tránh lỗi `blit_rect` trên texture nén.

Tối ưu Cove: shader nền chỉ kiểm tra điểm có nằm trong lớp cỏ bên dưới hay không,
không tính khoảng cách có căn bậc hai cho phép kiểm tra này. Lớp sương tối bỏ các
hình chữ nhật nằm trọn trong hình khác (Cove: 31 còn 21), giữ nguyên đường biên.
Đã chạy cảnh Cove 120 frame bằng Compatibility trên Godot 4.7.2: exit 0, không
có lỗi script/shader; vẫn có cảnh báo ObjectDB khi thoát. Import editor còn lỗi UID tài nguyên
cũ `uid://v02r6563vw6l`, không được xem là lượt import sạch.

### Đo đối chứng Cove ngày 2026-12-08

**Chưa đạt mục tiêu tăng hiệu năng:** trong mẫu đo này bản sau chậm hơn bản trước,
đặc biệt tại vị trí (10, -10). Không suy ra FPS tăng từ việc giảm số phép tính.

Godot 4.7.2, Compatibility/OpenGL, Radeon 780M, 1280×720, VSync tắt, không giới
hạn FPS. Hai lượt mỗi bản, thứ tự sau/trước/sau/trước; mỗi vị trí làm nóng 4 giây
rồi đo 8 giây. Lượt thăm dò ba vị trí ban đầu không đưa vào bảng. Có 99 sprite
được theo dõi; vị trí sau cây có một sprite đang fade. FPS tính bằng tổng số frame
chia tổng thời gian lấy mẫu, CPU tính trung bình theo số frame.

| Vị trí X/Z | FPS trước | FPS sau | CPU nhìn xuyên trước → sau (ms/frame) |
| --- | ---: | ---: | ---: |
| 0 / 0 | 129,2 | 122,4 | 0,559 → 0,579 |
| 10 / -10 | 143,4 | 90,4 | 0,540 → 0,682 |
| 32 / 0 | 135,2 | 109,6 | 0,535 → 0,570 |
| -5,91 / 24,16, sau cây | 110,6 | 103,8 | 0,671 → 0,701 |

Đối chứng dùng script SceneryVisibility và shader nền từ `7141233c`, phục hồi
31 rect cho sương tối; bản sau là `3bcb546e`. Thay thế sau khi tải cùng cảnh để
chỉ đo steady-state, không đo tải map hay khởi tạo alpha mask. Foxy đứng yên, tắt
physics của player; camera, animation và cảnh vẫn chạy. Gọi SceneryVisibility
một lần mỗi frame và đo thời gian riêng bằng đồng hồ microsecond ở cả hai bản.

Ảnh tại vị trí sau cây cho thấy hiệu ứng còn hoạt động tương đương. Các lượt
thoát 0, không có lỗi script/shader, có cảnh báo ObjectDB lúc thoát; sandbox xác
nhận save thật không đổi. Có dao động giữa các lượt và editor vẫn mở: đây là
phép đo cục bộ, chưa tách được nguyên nhân CPU/GPU hoặc chứng minh quan hệ nhân
quả của từng thay đổi. Cần profile riêng shader nền, sương và CPU trước khi
coi bản tối ưu đã đạt. Chưa đo di chuyển, combat, Web hoặc thiết bị khác.

Số liệu từng lượt, p50/p95 và draw call: [cove_benchmark_results.json](cove_benchmark_results.json).

Material gió dùng biến thể blend alpha trong lúc fade, giữ sway, hit flash và
upright depth; sprite thường tạm bỏ alpha cut. Material và alpha cut ban đầu
được phục hồi khi hết che hoặc khi node rời scene. Collision, loot, bóng dưới
đất và animation không thay đổi. Nhân vật, NPC, quái và item/effect gameplay
được loại khỏi danh sách; thêm group `keep_opaque` vào prop để chủ động bỏ qua.
`pirate_flag` dùng biến thể fade của shader sóng cờ, giữ chuyển động vải và thông số
đã chỉnh. Mỗi cờ đang fade có material riêng để không làm mờ các cờ khác dùng chung
resource. Lò rèn dùng vùng cắt ảnh (`region_rect`) để kiểm tra đúng pixel che Foxy;
cột xích, đèn và các prop billboard thường được nhận tự động như trước.

Sprite dựng cố định, không billboard (như song sắt nguyên và gỉ), tham gia bằng group
`scenery_fade` trên sprite hoặc node cha. Phép kiểm tra dùng mặt phẳng thật của sprite;
chỉ fade khi vị trí đứng của Foxy nằm phía sau mặt phẳng đó so với camera. Độ sâu
được so tại điểm giao tia nhìn với mặt sprite, không lấy độ sâu tâm ảnh.
giữ mặt sprite theo trục Z như các song sắt hiện tại. Không thêm group này cho nền hoặc
bóng. Shader tùy chỉnh khác ngoài hai shader gió và shader cờ vẫn được bỏ qua.

## Spine của Foxy: chạy và dash

Quy tắc chung: không đổi tỉ lệ hay vị trí của Spine theo khung bao (AABB) của tư thế đang chuyển
động. Khung bao đổi theo từng nhịp tay chân, nên mọi thứ neo vào nó đều rung theo.

**Kích thước khi chạy lên/xuống.** `U_Run` và `D_Run` được vẽ nhỏ hơn idle (cao 9,4 và 9,0 so với
9,9), nên được phóng bù (`RUN_SIZE_MULTIPLIERS`). Mốc căn giữa và đặt chân được lấy trung bình
trong khoảng 60 khung đầu của clip, rồi giữ cố định cho cả phiên chơi.

**Nhịp nhún khi chạy lên/xuống.** Hai clip này key hông (`center_*`) và cổ (`Neck_*`) theo kiểu
"đứng yên rồi rơi gắt": cổ nhún 18 đơn vị Spine mỗi bước, hông 15. `S_Run` chỉ nhún cổ 5, hông
không nhún. Phát nhanh thì trông như đầu giật lên xuống; `run_animation_speed` hiện là 1.4
(2.0 làm mọi hướng chạy đều giật vì một vòng clip chỉ còn 0,35 s). Trong tín
hiệu `before_world_transforms_change`, hông được giữ ở độ cao trung bình. Cổ đi theo một sóng
sin đều, biên độ `RUN_BOB_AMPLITUDE`, hai bước mỗi vòng 0,7 giây, pha khoá theo `track_time` của
clip. Độ cao trung bình và pha được đo từ chính clip trong lượt phát đầu tiên của phiên
(`_run_bob_fits`). Chân là đích IK nên vẫn bám đất. Biên độ nhún của đầu: chạy lên 41, chạy
xuống 37, chạy ngang 68 (đơn vị Spine). Muốn nhún nhiều hơn thì tăng `RUN_BOB_AMPLITUDE`.

Vòng lặp của hai clip còn lệch nhẹ ở chân và lông (bước nhảy 31–37 ở chỗ nối so với 22 bên
trong), nhưng không còn đáng kể vì đầu đã đều. Đừng trộn chồng lượt phát để vá chỗ nối: mỗi
lượt bị cắt ngắn đi phần trộn, làm bước chân thứ hai hụt nhịp.

**Dash.** `D_Dash`, `U_Dash`, `G1_Dash` là cú lộn nhào được vẽ sẵn: `body_*` lật tỉ lệ Y từ 1
qua -1, đầu quay 360°, hông co còn 0,5. Khung bao vì vậy co từ 9,5 xuống 2,4 rồi giãn lại. Code
cũ coi đó là lỗi export và kéo dãn theo khung bao mỗi khung (tới gấp 4 lần), làm Foxy lúc dài
ngoằng lúc bé tí. Giờ dash phát đúng như clip, với tỉ lệ cố định.

Riêng dash lên/xuống, bone gốc `center_U`/`center_D` key tỉ lệ Y xuống 0,5 (X giãn ~1,1) nên
nhìn từ camera Foxy bị ép dẹt. Trong `before_world_transforms_change`, hai key này chỉ giữ lại
`vertical_dash_squash` (mặc định 0,4) của độ co giãn gốc, áp lên chính bone đó chứ không theo
khung bao. Điểm thấp nhất của dash xuống từ 0,57 lên 0,79 đơn vị, dash lên từ 0,73 lên 0,88
(idle 1,65). Chỉnh ở node `Visual/SpineIdlePreview` của `foxy.tscn`; 1 là đúng như clip.

Khi animator sửa lại clip (vòng lặp khép kín, nhún mượt), có thể bỏ `RUN_BOB_BONES`.

## Hitstop và rung màn hình

- `HitstopController.request` dừng **cả game** (`Engine.time_scale`); bị giới hạn bởi
  `global_maximum_duration` (0,08 giây). Dừng toàn cục lâu hơn trông như tụt khung.
  `request_local` chỉ dừng animation của hai bên trúng đòn, giới hạn bởi `maximum_duration`
  (0,12 giây). Đòn cận chiến thường dùng `request_local`.
- `ScreenShakeController.intensity_scale` (0,6) nhân biên độ hiển thị của mọi lần rung. Giá
  trị yêu cầu (ví dụ dao 9,5 px mỗi đòn) giữ nguyên để so sánh tương đối giữa các đòn; chỉnh
  độ rung chung của game ở hệ số này.
- Sau khi tính lực, nhân độ lệch hiển thị với `GameSettings.camera_shake_scale`.
  Cả hai hoạt cảnh nhận bùa và bản thiết kế tự chỉnh offset khi pause cũng dùng hệ số này.
  Mức 100% giữ biên độ gốc. Tắt rung vẫn giữ chuyển động theo nhân vật, zoom, hitstop
  và hiệu ứng riêng của HUD. Lưu phần trăm ở mục general, khóa camera_shake_percent.

## Chuyển scene

Thời gian fade và việc tải nền phòng kề: xem [Chuyển scene](../world/scene_transition.md).
Tài nguyên nạp bằng đường dẫn chuỗi lúc chạy (không phải phụ thuộc của scene) bị giải phóng
khi phòng cũ bị xoá. Tài nguyên lớn dùng ở mọi phòng (ví dụ dữ liệu Spine của Foxy, 12 trang
atlas) cần được giữ lại, như `_skeleton_data_cache` trong `spine_idle_preview.gd`. Nếu không,
mỗi lần vào phòng sẽ giật khoảng 0,4 giây.
