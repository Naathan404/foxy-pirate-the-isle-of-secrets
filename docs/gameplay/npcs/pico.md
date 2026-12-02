# Pico — mở đầu New Game

New Game từ menu đi tới `res://world/biomes/tutorial/wake_shore.tscn`
(Wreckwake Shore), không đi thẳng tới Castaway Cove. Continue vẫn dùng save
hiện tại. Scene này dùng nền, cầu tàu, cây, đá, thuyền và gỗ cùng bộ Coral Valley,
với ánh sáng bình minh lạnh và biển tối; không có quái hay sát thương rơi vực.

## Luồng bài học

1. Sau Voyage Loading Screen: màn đen, hai lần hé mắt/chớp mắt, hình mờ rồi rõ.
   Foxy đứng yên, còn 1 HP, không có vàng/vật phẩm/vũ khí/Charm; hiệu ứng low-health
   là hiệu ứng HUD đang có của Player.
2. Pico bay tới, hạ cánh xuống nền, tự giới thiệu và kể việc tìm thấy Foxy trong xác tàu dạt bờ.
   Bấm icon chuột trái hoặc Enter để tiếp tục từng câu; bấm khi chữ đang chạy
   sẽ hiện hết câu trước.
3. WASD: cần thực sự đi được tổng cộng 6 m trên đất.
4. Shift: cần hoàn thành hai Dash (khung mục tiêu cập nhật `0 / 2` → `1 / 2`
   → `2 / 2` ngay khi Dash kết thúc, trước lời thoại tiếp theo) để nhớ cả nhịp
   stamina. Dash vốn có sẵn, **không có Swift Tail**, không trao Charm hoặc mở
   khóa Dash vĩnh viễn.
5. Pico ném một Healing Potion (bình lớn của game, hồi 8 HP), thêm vào túi sau
   khi hoạt cảnh kết thúc. Giữ R, chọn bình, thả R để gắn vào main slot.
6. F: chỉ tiến tiếp khi dùng đúng bình và thực sự hồi HP.
7. Pico ném Dagger, trao vũ khí chưa Forge, chưa tự trang bị. Người chơi mở
   Inventory bằng Tab, vào Weapons, chọn Dagger/Equip rồi đóng Inventory.
8. **Strike true** — Pico bay tới cạnh bù nhìn `PracticeScarecrow`, hạ cánh rồi
   quay mặt về bù nhìn trong hai bài hướng dẫn chiến đấu. Người chơi
   đi lại gần, đặt con trỏ lên bù nhìn và bấm chuột trái; cần **3 nhát trúng
   thật** (đếm `Hits landed`). Nhát chém hụt được nhận xét ngay: đứng xa hơn
   `DAGGER_REACH_METERS` thì Pico nhắc lại gần, đứng gần thì nhắc đặt con trỏ
   lên mục tiêu. Mỗi nhát trúng có lời cổ vũ ngắn.
9. **Find the rhythm** — chuỗi Dagger 3 nhát + 1 finisher. Khung mục tiêu đếm
   `Chain x / 4`, Pico hô "One! / Two! / Three! Now the FINISHER!". Nếu click
   trễ khiến chuỗi quay về nhát đầu, Pico nói "Too slow, the chain started
   over" và bộ đếm về 0. Finisher trúng bù nhìn sẽ làm nó vỡ tung (mảnh vỡ
   DestructibleProp), dừng ~1 giây rồi Pico chốt lại nhịp click.
10. Pico bay tới từng chặng và chờ người chơi đến gần. Hai khúc gỗ trên cầu phía
   bắc có collision, mỗi khúc 3 HP, dùng nguyên hệ thống DestructibleProp và
   mảnh vỡ hiện tại. Script riêng `world/biomes/tutorial/passage_log.gd` chỉ nhận
   sát thương từ người chơi, bỏ qua lệnh `break_from_impact()`; không tự phá gỗ
   khi hoàn thành bài bù nhìn hoặc hội thoại. Chỉ sau khi người chơi phá cả hai
   và nghe lời chào, cửa mới mở.
   Lời chào nhắc lại toàn bộ phím; khung góc phải chuyển thành thẻ tóm tắt
   điều khiển (WASD, Shift, chuột trái, giữ R, F, Tab) suốt đoạn ra cầu.
11. Nghe Pico nói xong vẫn ở bãi tutorial. Người chơi tự đi tiếp về phía bắc;
    vùng chuyển scene nằm ở cuối cầu (khoảng Z=-38), tách khỏi vị trí hai khúc gỗ.
    Chạm vùng này mới tới spawn mặc định của Hub, gần lửa trại. Giữ nguyên HP, bình đã
    uống, Dagger và story flag `pico_intro_completed`. Pico nhắc nghỉ ở lửa
    trại để lưu; tutorial không ghi đè save cũ khi bấm New Game.

Bù nhìn (`world/biomes/tutorial/practice_scarecrow.tscn`) kế thừa art của
Training Dummy ở Hub: nhận đòn, nháy sáng, tung bụi và hiện số sát thương nhưng
không mất máu, nên người chơi đánh bao nhiêu cũng được. Chỉ tutorial gọi
`break_from_impact()` khi finisher trúng.

Mỗi bài học hiện mục tiêu thường trực và lời nhắc sau 20 giây chơi thực.
Pico nhắc trong khung mục tiêu, không ép mở lại hội thoại. Pause, Inventory và
Quick Potions không tính thời gian càu nhàu. Lời thoại giải thích thêm stamina,
số bình còn lại và cách lưu ở lửa trại.

## Cấu trúc và giới hạn

- `gameplay/npcs/pico/pico_tutorial.gd`: tiến trình, tặng đồ, điều kiện hoàn tất,
  nhắc lại và dẫn đường. Chỉnh khoảng cách/thời gian ở các hằng đầu file.
- `gameplay/npcs/pico/pico_tutorial_ui.gd`: dùng theme Inventory, paper và
  nameplate của hội thoại hiện tại, cùng icon chuột trái của HUD.
- `gameplay/npcs/pico/pico.tscn`: sprite Pico dùng lại được, có bay và idle.
  Đây là art 2D, không phải Spine.
- `Player.is_action_allowed()`: cổng điều khiển tạm thời của scene tutorial;
  mặc định cho phép mọi hành động ở các scene khác. Inventory, Quick Potions,
  World Map và yêu cầu tấn công/dash tôn trọng cổng này. Pause vẫn hoạt động.
- Chỉ bài học hiện tại và các bài đã học được dùng. Hết tutorial hoặc rời scene
  thì gỡ toàn bộ cổng. Không thay Input Map hay định dạng save.
- Không có checkpoint giữa tutorial. Thoát về menu trước khi nghỉ ở Hub thì
  lần New Game tiếp theo bắt đầu lại; Continue vẫn mở save đã có trước đó.
- Gợi ý theo Ancient Key/Charm và chức năng Pico checkpoint ở các biome là
  phần mở rộng sau; bản này tập trung luồng đầu game được yêu cầu.

## Kiểm tra thủ công

Chọn **New Game**, không chọn Continue. Thử bấm Tab/R/chuột trái ngay khi tỉnh:
chưa mở chức năng chưa được dạy. Thử đứng yên: không được tự qua bài, có lời
nhắc. Thử Esc/pause trong lúc mở mắt và hội thoại. Hoàn tất WASD, hai Dash, giữ R
chọn bình, F, Tab/trang bị. Ở bù nhìn: chém hụt từ xa và từ gần để nghe hai
lời nhắc khác nhau, chém 3 nhát trúng, click trễ một lần để thấy chuỗi bị
reset, rồi đánh trọn combo cho finisher phá bù nhìn; Pico tổng kết toàn bộ phím ngay sau
đó (trước khi bay lên hướng dẫn), rồi mới tới phần phá hai khúc gỗ. Chỉ phá một khúc thì
cửa vẫn khóa. Sang Hub phải chỉ sở hữu Dagger, giữ HP sau hồi và điều khiển bình
thường. Nghỉ/lưu tại lửa trại rồi Continue không chạy lại đoạn mở mắt.

Mở riêng `wake_shore.tscn` bằng F6 cũng chạy tutorial để chỉnh art/layout;
kiểm tra từ New Game là cần thiết để xác nhận thời điểm sau loading.

## Xác minh khi triển khai

- Harness tạm trong `.godot/` đã chạy toàn luồng qua New Game/loading, kiểm tra
  1 HP và 0 vàng, khóa thao tác, Pause, khoảng cách đi bộ, Dash thực, giữ R mở
  Quick Potions, gán bình qua API, hồi HP, mở Inventory/trang bị, đòn Dagger
  thực sự phá gỗ bằng hitbox, mở cửa và giữ dữ liệu sang Hub: 0 thất bại.
- Bản bù nhìn/combo: harness tạm `.godot/pico_scarecrow_check.gd` (Godot 4.7.2,
  cửa sổ 1280×720) chạy đòn Dagger thật nhắm bằng con trỏ vào bù nhìn: hai Dash,
  nhận xét chém hụt xa, 3 nhát trúng, reset chuỗi khi click trễ, chuỗi 0→3 phá
  bù nhìn, khúc gỗ và mở cửa: 22/22 PASS qua nhiều lượt, save thật không đổi.
  Ảnh không khí đã xem trực tiếp. Chưa thử bằng tay với chuột thật.
- Đã render và xem bố cục hội thoại trong Godot ở 1280×720. Chưa kiểm tra việc
  trỏ chuột chọn bình bằng thao tác tay; harness cửa sổ ẩn dùng API để gán bình.
- `test/save_load_flow_test.gd` đã cập nhật điểm vào New Game là bãi tutorial;
  phần kiểm tra campfire chủ động chuyển tới Hub và dựng phần thưởng Dagger.
  Save/Load/Continue và ba lượt lưu lại: 0 thất bại, mã thoát 0.
- Lint, formatter và `git diff --check` đạt. Các lượt đóng game có cảnh báo
  ObjectDB còn giữ tài nguyên (75–76 instance); chưa xác định nguyên nhân.

## Camera và không khí bờ biển

`wake_shore.tscn` dùng CameraBounds X ±65, Z ±75; cả hai marker nằm trên
mặt đất Y=0. Camera tiếp tục theo Foxy đến khu vực khúc gỗ và đường ra Hub,
tránh việc bị kẹp sớm bởi bounds kế thừa từ base_small_room. FOV 27 giúp
nhân vật rõ hơn. Các thay đổi này chỉ áp dụng cho bãi tutorial.

Ánh sáng dùng tông xanh xám sau bão, giảm cường độ đèn và độ bão hòa.
Mặt đất được hạ màu riêng vì art nền không nhận ánh sáng giống các prop.
`wake_sea.gdshader` dùng các lớp noise biến dạng chậm, tạo mảng nước loang
nhẹ thay cho các dải sóng song song. Điểm phản quang nhỏ neo trong world
sáng rồi mờ dần, được chỉnh bằng `glint_strength`.

Không khí là **sau cơn bão, u ám**: nền và đất tối, lạnh, giảm bão hòa (0.68),
có depth fog xanh xám nhẹ; đèn hướng yếu và lạnh. `storm_gloom.gdshader`
(CanvasLayer -1, dưới HUD) dùng premultiplied alpha để vừa tối vừa thêm sáng:
vignette nặng, bầu trời đè phía trên màn hình và thỉnh thoảng chớp xa loé hai
nhịp ở phía trên. Mưa nằm riêng trong `shore_rain.tscn`: hạt 3D rơi trong một
vùng cố định phủ bãi biển và cầu phía bắc, `local_coords = false`, có depth test.
Camera di chuyển qua mưa thay vì kéo cả lớp mưa theo màn hình. Chỉnh mật độ,
tốc độ, vùng phát tại scene hạt và màu/độ trong ở `shore_rain.gdshader`.
`dawn_rays.gdshader` chỉ giữ một khe sáng rất mờ dưới lớp đó.
Ba instance AmbientFogCloud (tây, đông, mép sóng phía nam) tối và dày hơn,
không bật sương che màn hình.
`DawnAtmosphere/ShoreDarkness` dùng lại shader `arena_darkness.gdshader` của
room_08: bóng đen theo tọa độ thế giới bao quanh bãi, không bám theo camera.
Vùng trong có bán kính X/Z 15/18 m, chuyển tối trong 9 m, tối đa 1,0.
Hành lang phía bắc giữ sáng vừa đủ đến Z=-24 rồi tan dần vào sương đen trong 7 m;
đầu tận cùng cầu được che, còn hai khúc gỗ và bài tập chiến đấu vẫn rõ.
Chỉnh các uniform tại `ShoreDarknessMaterial` trong `wake_shore.tscn`.
`shore_sparks.tscn` tạo các hạt sáng xanh bạc thưa, trôi chậm và tan mềm trên
bãi biển; thay cho hạt bụi vàng mặc định của Foxy trong scene này. Tất cả
hiệu ứng thuộc scene và tự dọn khi sang Hub.

## Icon phím trong hướng dẫn

Hội thoại, bảng mục tiêu và lời nhắc Pico hỗ trợ token `[key=shift]`,
`[key=tab]`, `[key=r]`, `[key=f]`, `[key=w]`, `[key=a]`, `[key=s]`, `[key=d]`,
`[key=enter]` và `[key=mouse_left]`. UI chuyển token thành ảnh inline trong
RichTextLabel; không cần viết đường dẫn ảnh trực tiếp trong lời thoại.
Các icon SVG nằm trong `assets/ui/HUD_Fox/Keys/`, dùng màu giấy ngà, nét mực
tối và ký hiệu đỏ; chữ trong SVG được vẽ bằng path để Godot hiển thị ổn định.
Khi thêm lời thoại có token, giữ cách viết hoa/thường như các ví dụ trên.

## Tư thế, nói chuyện và bay của Pico

`pico_ground_sheet.png` gồm hai ô bằng nhau: đậu gấp cánh/mỏ đóng và đậu/mỏ mở.
`pico_wing_sheet.png` gồm cánh lên/cánh xuống với chân co. UI phát
`speech_changed(active)` theo lúc chữ đang chạy và trong lời nhắc; Pico ngậm mỏ
khi hết câu hoặc người chơi bỏ qua hiệu ứng chữ. Gật đầu nhẹ theo nhịp nói;
chân luôn neo cố định, idle chỉ co giãn thở nhẹ. Pause dừng cả thoại lẫn hoạt ảnh.

Pico dò nền bằng ray trên `CombatLayers.WORLD` khi hạ cánh, loại chính body của
nó khỏi ray. Marker điểm đến chỉ định X/Z, cao độ được lấy từ mặt nền thật.
Chân đặt cao hơn mặt va chạm 0.04 m, có bóng tiếp xúc mềm và collider nhỏ khi
đậu. Collider tắt khi bay. Sprite dùng depth test bình thường để Foxy đi trước
Pico được vẽ đúng thứ tự. `start_airborne` bật ở bãi tutorial: trong lúc chờ
bay vào, Pico vẫn đập cánh/nhấp nhô; không treo tư thế đứng trên không.

Các sheet được hiệu chỉnh một lần qua `GROUND_ART_BOUNDS`/`WING_ART_BOUNDS`
trong `pico.gd`, bỏ qua pixel alpha rất nhạt ở viền xuất ảnh. Không fit lại
kích thước theo từng tư thế. Nếu thay sheet, cập nhật bounds và ô atlas preview
trong `pico.tscn`. Texture dùng mipmap/linear filtering để ổn định khi thu nhỏ.
Trước một đoạn thoại, tutorial chờ Pico hoàn tất chặng bay đang diễn ra.
