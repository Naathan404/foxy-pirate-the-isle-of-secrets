# Sửa công trình

Tại Castaway Cove, bốn trụ, nhà rèn, trụ dịch chuyển và bảng nhiệm vụ chưa sửa có
biểu tượng búa một màu kem hồng ngay trên đỉnh hình. Khi Foxy vào vùng tương tác, búa ẩn
để không chồng lên gợi ý phím và một vòng vàng hiện quanh chân công trình; ra xa thì vòng ẩn,
búa hiện lại. Dấu hiện cả khi chưa đủ chi phí; mở menu hoặc sửa xong sẽ tắt dấu.
`show_repair_marker` trên `BuildingSite` và bảng nhiệm vụ bật dấu cho từng instance;
hiện chỉ bật tại Castaway Cove. `repair_marker.gd` dùng chung icon
`assets/ui/repair/repair_hammer.png` (128 × 128, nền trong suốt), không thêm đèn động
và dừng cập nhật khi dấu bị tắt.

Vị trí dấu lấy từ chính sprite art truyền vào `configure(art, interaction)`, không nhập tay.
Art xoay theo camera và neo ở gốc công trình, nên búa đặt dọc trục "lên" của camera, cách đỉnh
phần hình có nét (alpha ≥ 0,25) của frame đang hiện 0,9 m: đống đổ nát thấp thì búa thấp theo.
Vòng nằm trên đất tại gốc công trình, đường kính bằng 1,1 lần bề ngang phần hình có nét,
giới hạn 1,2–10 m. Phần hình có nét được đo một lần trên bản thu nhỏ 1/8 và cache theo texture
và frame. Art phải là `Sprite3D` có `centered = true`.

Cả icon và vòng tắt trước khi chạy animation sửa chữa và không hiện lại sau khi đã sửa xong.
Các dấu ở công trình lân cận cũng ẩn khi menu/animation pause phòng và tự hiện lại
khi gameplay tiếp tục nếu công trình đó chưa được sửa.

Trong suốt chuỗi sửa, màn hình chỉ còn công trình: `RepairEffect` dùng `CinematicUiHider`
(`gameplay/ui/cinematic_ui_hider.gd`) ẩn mọi `CanvasLayer` đang hiện (HUD, gợi ý phím, thẻ bảng
chỉ đường, nhiệm vụ) và các chỉ dẫn 3D trong nhóm `world_ui` (mũi tên lửa trại). Chúng hiện lại
khi camera trở về, lúc banner hoàn tất vẫn đang chạy; banner tạo sau nên không bị ẩn. Chỉ dẫn 3D
mới cần ẩn theo thì thêm vào nhóm `CinematicUiHider.WORLD_UI_GROUP`.

Tương tác tại công trình để xem hình sau khi sửa, công dụng và số nguyên liệu đang có
so với số cần. Khi đủ chi phí, **Repair** trừ vàng và vật liệu một lần. Menu tạm ẩn để
camera tiến lại và zoom vào công trình. Hình đổ nát tách thành các mảnh lệch cạnh, lần lượt
bay lên và lơ lửng với viền sáng vàng; hình trên từng mảnh đổi dần sang bản phục hồi.
Các mảnh ráp lại từ chân lên đỉnh, phát tiếng búa và bụi theo từng hàng.
Nhịp ráp cách nhau 0,16 s, nghỉ thêm 0,12 s giữa các hàng và giữ 0,3 s trước mảnh cuối.
Mỗi mảnh bay vào trong 0,25 s để thấy rõ từng lần khớp. Khi mảnh cuối khớp,
công trình hiện nguyên vẹn với vòng sáng lan trên đất, ánh đèn và hạt vàng.
Banner **RESTORATION COMPLETE** cùng tên công trình dùng đúng `RoomBanner` của các phòng
đặc biệt, có âm và hạt ăn mừng. Camera trả về góc nhìn cũ; ngay khi camera về chỗ (banner vẫn đang hiện) menu đóng hẳn và
người chơi di chuyển được, muốn dùng chức năng vừa khôi phục thì tương tác lại. Trong lúc xây Foxy giữ hoạt ảnh Idle
dù game đang pause. Bảng nhiệm vụ dùng chung chuỗi này.
Nút tương tác ẩn ngay khi mở menu, giữ ẩn suốt hoạt ảnh và chỉ được bật lại khi đóng menu.

Trong bản debug, nhấn **Esc → Debug: Fix All Buildings** ở bất kỳ phòng nào.
Game tiếp tục ngay với toàn bộ công trình và điểm dịch chuyển đã sửa miễn phí.
Bảng nhiệm vụ giữ nguyên lựa chọn và tiến độ hiện có. Lưu ở lửa trại để giữ kết quả.

| Công trình | Sau khi sửa |
| --- | --- |
| Trụ lửa, cỏ, gió | Mở cổng Bắc đến Lava, Tây đến Swamp, Nam đến Ice ngay trong Hub. Mỗi vùng có một phòng checkpoint, lửa trại và lối về. |
| Trụ nước (Tide Pillar) | Đổ nát khi New Game; sửa bằng 3 Pebble, 5 Fiber, 3 Wood Log để mở Tide Gate trên tuyến Đông vào Coral Valley. Pico dạy sửa trụ này trong phần mở đầu; nguyên liệu lấy ở Castaway Grove. Save cũ (v3 trở về trước) được tính là đã sửa. Pearl Gate trong Coral giữ điều kiện tiến trình riêng. |
| Nhà rèn | Craft giảm 10%; Forge dùng giá cấp 2: 15 vàng + 2 nguyên liệu cùng loại do game roll ngẫu nhiên. |
| Lều Silas | Giá mua mỗi sản phẩm giảm 10%, gồm cả hàng rút lại trong cùng lần ghé. Giá bán cho Silas giữ theo catalog. |
| Tele Hub | Giá 200 vàng. Chọn một checkpoint đã sửa để đến cạnh điểm tele đó. |
| Tele checkpoint | Mỗi điểm sửa riêng; đi đến các trụ đã sửa và khám phá. Coral có hai điểm tại Ngã Tư Lửa Trại (`room_05`) và Trại Cuối Bờ (`room_07`). |
| Bảng nhiệm vụ | Sửa bằng 100 vàng và 5 Cursed Stone để mở các nhiệm vụ lặp. |
| Trụ lửa, cỏ, gió | Mở cổng Bắc đến Lava, Tây đến Swamp, Nam đến Ice ngay trong Hub. Giá tăng dần theo số vùng đã mở (`map_chain`): mỗi lần 5 Cursed Stone cố định, cộng nguyên liệu của Coral và của mọi vùng đã mở (`map_materials`). Vàng: vùng thứ nhất 50, thứ hai 75, thứ ba 100. Misty Swamp (`opens_first`) luôn là vùng mở đầu tiên: trụ cỏ luôn giá lần 1, hai trụ kia luôn tính như Swamp đã mở. Nguyên liệu còn thiếu trong game đang thay tạm: Quặng sắt = Hard Stone, Rêu mộ = Snow Ghost Cloak, Nhựa cây = Venom Vine, Cỏ dại = Misty Swamp Weed. Mỗi vùng có một phòng checkpoint, lửa trại và lối về. |
| Trụ nước (Tide Pillar) | Đổ nát khi New Game; sửa bằng 3 Pebble, 5 Fiber, 3 Wood Log để mở Tide Gate trên tuyến Đông vào Coral Valley. Pico dạy sửa trụ này trong phần mở đầu; nguyên liệu lấy ở Castaway Grove. Save cũ (v3 trở về trước) được tính là đã sửa. Pearl Gate trong Coral giữ điều kiện tiến trình riêng. |
| Nhà rèn | Sửa bằng 50 vàng, 5 Coconut, 3 Pebble, 5 Coral, 5 Wood Log, 5 Fiber, 5 Cursed Stone (tầng 1 theo bảng GDD). Hiệu ứng vẫn là bản cũ: craft giảm 10%, Forge dùng giá cấp 2 (15 vàng + 2 nguyên liệu); chưa tách hai tầng. |
| Lều Silas | Sửa bằng 150 vàng, không tốn nguyên liệu. Giá mua mỗi sản phẩm giảm 10%, gồm cả hàng rút lại trong cùng lần ghé. Giá bán cho Silas giữ theo catalog. Điều kiện "chỉ mở sau map 2" của GDD chưa làm. |
| Tele Hub | Giá 20 vàng; Pico ném đủ số vàng này và bắt sửa ngay sau lần nghỉ đầu tiên. Chọn một checkpoint đã sửa để đến cạnh điểm tele đó. |
| Tele checkpoint | Mỗi điểm sửa riêng; đi đến các trụ đã sửa và khám phá. Coral có hai điểm tại Ngã Tư Lửa Trại (`room_05`) và Trại Cuối Bờ (`room_07`), mỗi điểm sửa bằng 10 Wood Log, 20 Fiber, 5 Cursed Stone. |
| Bảng nhiệm vụ | Sửa bằng 75 vàng và 5 Cursed Stone để mở các nhiệm vụ lặp. |
| Lửa trại | Có sẵn, dùng luồng Rest, hồi sinh và Save hiện hành. |

Giá sau giảm làm tròn về số nguyên gần nhất, khoản phí dương tối thiểu là một đơn vị.
Danh sách giá dùng cho cả bảng giá và thanh toán trong lần ghé. Catalog gốc giữ giá thiết kế.

## Công thức và lưu game

Mỗi file trong `data/buildings/` chứa một `BuildingDefinition`, ID bền, chi phí, vật liệu
và scene đến cho điểm tele. Công thức lấy từ tab Buildings; tám vật liệu môi trường cho
nhà rèn/lều gồm dừa, san hô, gỗ, cỏ đầm lầy, đất núi lửa đen/đỏ, băng và hoa tuyết.
Rương báu cho 1–2
Cursed Stone. Vật liệu ngoại vùng có trong pool hàng luân phiên của Silas.
[Cấu hình Buildings](https://docs.google.com/spreadsheets/d/1GFGub8L-NBznHdhdoDl4mzo-B9xavXrR2RNTXG-1DmU/edit?gid=293948573#gid=293948573).

Ngoài bảng nhiệm vụ, công trình dùng cờ `built.*` trong `GameManager.story_flags`;
`story_flag_set(flag)` mở cổng tương ứng ngay lần đầu đặt cờ. Bảng nhiệm vụ dùng
`world.quest_board` cho cả trạng thái sửa và nhiệm vụ. Save ở lửa trại giữ cả hai;
New Game đưa công trình về mặc định. Đổi scene, nghỉ và chết đều giữ công trình.

## Nhiệm vụ lặp tại Castaway Cove

- Quest Board dùng hiệu ứng mực loang khi mở và đóng như Inventory. Hạt sáng bay liên tục từ
  mép dưới khi bảng đang mở. Gameplay tiếp tục sau khi hiệu ứng đóng kết thúc.
- Sau khi sửa bảng, chọn một trong hai tin và nhấn **Accept quest**. Mỗi thời điểm chỉ có
  thể nhận một nhiệm vụ. **Abandon** (**Bỏ nhiệm vụ**) cần nhấn hai lần: tiến độ mất, đồ đã
  giao không trả lại, bảng hiện lại đúng hai tin lúc nhận. Bỏ nhiệm vụ không đổi được tin;
  chỉ nhận thưởng mới rút tin mới.
- Một tin có một hoặc nhiều bước (`BoardQuestStep`), làm lần lượt:

  | Loại bước | Hoàn thành khi |
  | --- | --- |
  | `HUNT` | Hạ đủ số quái trong `enemies` (để trống là quái bất kỳ). |
  | `GATHER` | Nhặt đủ vật phẩm mới kể từ khi bước bắt đầu. |
  | `DELIVER` | Nhấn **Hand over** (**Giao đồ**) tại bảng khi túi đủ đồ; đồ bị lấy đi. |
  | `VISIT` | Mở lửa trại an toàn của `room`. |
  | `BOUNTY` | Hạ con quái được đánh dấu trong `room`. |

- `bounty_mark.gd` được `BaseRoom` gắn khi vào phòng: con quái đầu tiên khớp `enemies` có
  biểu tượng đỏ trên đầu và máu gấp ba. Nếu phòng đã bị dọn, nghỉ lửa trại cho quái hồi lại.
- Bảng chỉ rút tin làm được: đủ `required_flags`, đã ghé mọi phòng trong `required_rooms`
  và mọi `room` của các bước.
- Phần thưởng Đá nguyền rủa chỉ dành cho ba tin dài: `storm_hunter`, `wanted_list`,
  `camp_relief`. Silas không bán đá, nên đây và rương là hai nguồn của nó.
- Mở **Inventory → Voyage Log → Quests** để xem bước hiện tại, bộ đếm và phần thưởng.
  **Show on map** và bản đồ thế giới ghim phòng của bước nếu bước có `room`.
- Khi hiện **Reward ready to collect** (**Có thể nhận thưởng**), trở về bảng và nhấn
  **Claim reward** (**Nhận thưởng**). Khi nhận xong, bảng rút hai tin mới.
- Nội dung tin và chi phí sửa nằm trong `data/quests/castaway_board.tres`. ID của tin và thứ
  tự bước là một phần của save, nên giữ ID khi sửa tiêu đề, mục tiêu hoặc phần thưởng.

## Scene và hình ảnh

`BuildingSite` ghép menu công trình, tương tác NPC, collider và `RepairEffect`.
Art xoay đủ theo camera, neo chân tại gốc công trình; collider giữ nguyên trên mặt đất.
Shader `world/effects/camera_facing_art.gdshader` bật `sort_at_foot` cho BuildingSite và
bảng nhiệm vụ: ghi depth theo mặt phẳng song song màn hình qua chân công trình để hình Foxy
nghiêng theo camera không bị cắt ngang khi đứng trước. Foxy đứng sau vẫn bị che bình thường.
Mặc định shader giữ cách ghi depth mặt phẳng đứng cho các nơi dùng khác như Pico.
Bóng công trình dùng `destructible_ground_shadow.gdshader` chiếu silhouette của frame hiện tại
xuống mặt đất, thay cho shadow map của billboard. `shadow_offset_per_meter` và `shadow_color`
chỉnh hướng/độ dài và màu bóng trong Inspector. Bóng ẩn cùng sprite trong giai đoạn bay mảnh,
rồi hiện lại với frame phục hồi khi ráp xong.
Các scene độc lập (bảng nhiệm vụ, lò rèn nhà tù, lều tại black market/last camp và hai
trụ cổng) gắn `building_ground_shadow.tscn` làm con của Sprite3D. Component tắt shadow map,
chiếu bóng xuống mặt đất với đúng frame, `region_rect`, AtlasTexture và `flip_h`/`flip_v`.
Bảng bật `anchor_at_parent_origin` để neo bóng vào gốc dù hình xoay theo camera; các sprite
khác lấy vị trí x/z của chính sprite. Component chỉ cập nhật material/bounds khi transform
hoặc frame đổi, giữ nguyên bóng khi công trình đứng yên. Giấy dán trên bảng không đổ bóng riêng.
Material tạo riêng cho từng công trình. `RepairFragments` cắt atlas theo frame hiện tại và
frame phục hồi (1), dùng UV khớp nhau trên lưới 4 × 5 có cạnh lệch; không cần ảnh mảnh riêng.
Các mảnh dùng `repair_fragment.gdshader` để đổi hình và làm sáng đường ghép. `RepairEffect`
giữ quyền điều khiển camera trong lúc menu đã pause game, hỗ trợ perspective và orthographic;
snapshot transform, zoom và process mode được phục hồi cả khi node bị gỡ giữa chừng.
Sprite gốc chỉ ẩn trong giai đoạn ghép; callback đổi frame được gọi một lần sau khi ghép xong
(hoặc khi dọn hiệu ứng bị ngắt). Thanh toán và save flag vẫn được chốt một lần trước VFX.

Thông số zoom/thời gian nằm trong Inspector của `repair_effect.tscn`; node `Fragments` chỉnh
số hàng/cột, độ cao bay, thời gian và độ trễ giữa mảnh. `RoomBanner.announce()` trả về banner
để caller chờ `tree_exited`; banner chạy khi pause để các thông báo xếp hàng không mắc kẹt
phía trước chuỗi xây dựng.

### Hiệu năng mảnh ghép

Toàn bộ mảnh dùng chung **một ArrayMesh, một material và một draw call**, thay vì một
MeshInstance3D/material riêng cho mỗi mảnh. `CUSTOM0` lưu tâm xoay, thứ tự và thời điểm ráp
của từng mảnh; vertex shader tính bay, lắc, xoay, co giãn và chuyển hình theo một uniform
`clock_seconds`. CPU chỉ cập nhật thời gian và phát sự kiện hàng đã ghép theo mốc tính sẵn.
Mảnh chưa đổi hình hoặc đã đổi xong chỉ lấy mẫu một frame texture. Culling bounds bao gồm
cả quãng bay để các mảnh không bị cắt mất khi shader dịch chuyển đỉnh.

Đo preview cục bộ 1280×720, Godot 4.7.2 Compatibility, Radeon 780M: 20 mảnh giảm từ
20 node/draw call xuống 1; thời gian `sample()` trung bình trong vòng đo 5.000 lần giảm
từ khoảng 102 µs xuống 0,9 µs. Tạo mesh trung bình 10 lần giảm từ khoảng 2,5 ms xuống
1,4 ms. Đây là chi phí cục bộ của hiệu ứng, không phải mức tăng FPS toàn game.
Nhịp ghép, tiếng búa, camera và thời lượng mảnh ghép 5,835 s giữ nguyên.

### Hiệu ứng hoàn tất

Khi mảnh cuối khớp, `RepairEffect` phát vòng rune lan trên đất, cột sáng đứng quay theo
camera, hạt vàng bay lên và bụi nhẹ ở mỗi nhịp búa. Vòng và cột là hai quad dùng chung
`completion_glow.gdshader` (cộng sáng, không đổ bóng); chuyển động chỉ phụ thuộc uniform
`progress` theo từng instance, nên CPU mỗi khung chỉ ghi hai số thực. Hạt là `CPUParticles3D`
(tổng 74 hạt, `one_shot`) dùng một texture chấm mềm sinh lúc nạp, không có file ảnh mới.
Hai quad được hiện ở trạng thái mờ hẳn trong lúc camera tiến lại để shader biên dịch trước
lúc bùng nổ. Màu, kích thước và số hạt chỉnh trong `repair_effect.tscn`.

Màn loading vẽ trước mảnh ghép, vòng, cột sáng, hạt và chữ của thẻ hoàn tất qua
`get_warmup_key()` / `get_warmup_visuals()`, nên lần xây đầu tiên không còn khựng; xem
[Vẽ trước trong lúc loading](../world/scene_transition.md#vẽ-trước-trong-lúc-loading).

Đo trên preview cục bộ 1280×720 (Forward+, Radeon 780M, cửa sổ thật): ba lượt chạy liên tiếp
không có khung nào trên 16,2 ms sau lượt đầu, kể cả lúc bùng nổ hoàn tất. Lượt đầu có một
khung 100 ms ở đầu chuỗi (cũng có khi tắt phần hiện trước shader mới), không nằm ở lúc hoàn tất.
Chưa đo trên web và Intel Arc.
`pillar_gate.tscn` che lối chưa mở bằng một đám sương (`pillar_gate_mist.gdshader`):
một `MultiMesh` 20 cụm mỗi cổng, một draw call, một lần đọc texture nhiễu. Cổng đã mở
không dựng sương. Đám sương là `MistBank` (`world/effects/mist_bank.tscn`), dùng chung với
[Đèn Sao Dẫn Lối](misty_star_lantern.md) của Misty.

- Trục +Z của mỗi cổng phải hướng vào trong Vịnh. `mist_front_meters` là vạch Foxy bị chặn,
  nằm trước sương; đặt vạch này phía sau trụ tương ứng để vẫn sửa được trụ.
- Đi tới sát vạch: camera zoom, Foxy nói đường bị che kín và định sửa trụ (VI/EN), rồi lùi
  ra. Đi tới lần nữa thì phát lại.
- Sửa trụ xong: camera quay sang lối đi, sương rút ra xa và tan trong 3,2 giây, sau đó mới
  bỏ va chạm và bật trigger. Nếu cảnh khác đang giữ Foxy (Pico dẫn tham quan sau Trụ Thủy
  Triều, đúng lúc nói sương đang tan), sương tan tại chỗ và không giành camera.
- Save đã sửa trụ mở đường ngay khi tải phòng.

`CameraBounds` của Vịnh được nới ở phía Bắc, Đông và Tây để nhìn thấy sương khi đứng sát.
Stage của cổng đặt `constrain_camera_to_room = false`; các cutscene khác giữ mặc định.
Chưa đo hiệu năng trên web và Intel Arc.

## Waystone

Bệ phải sửa chỉ đặt ở phòng lưu có lửa trại và an toàn từ khi vào phòng: Castaway Cove,
Ngã Tư Lửa Trại và Trại Cuối Bờ. Ngoài ra Pháo Đài Cột Sét (`room_28`) có một bệ dựng sẵn,
hiện cùng lửa trại sau khi thắng đợt tập kích (xem `RaidCampfire.waystone`). Bãi Đổ Bộ (`room_00`, không có lửa trại) và
các checkpoint mẫu của Swamp, Lava và Ice nối trực tiếp với Hub bằng cửa đi bộ.
`room_08` có một bệ dựng sẵn (`data/buildings/coral_blubberbeard_waystone.tres`), hiện cùng lửa
trại sau khi hạ Blubberbeard (`TideSealReveal.waystone`) và ẩn đi trong lúc đấu lại.
Cờ sửa của các bệ đã dời trong save cũ có thể vẫn còn trong dữ liệu.
Trại Cuối Bờ có ID và tiến độ sửa riêng.

Đứng cạnh bệ, nhãn nhắc, menu sửa và chữ khi sửa xong đều ghi "Trụ đá dịch chuyển" /
"Waystone" (`BuildingDefinition.display_name()`); `title` chỉ là tên địa điểm trên bản đồ
dịch chuyển.

Nhấn Space tại bệ đã sửa để mở thẳng bản đồ; nhấn Space lần nữa để đóng. Chọn đảo
và điểm đến bằng các điều khiển trên bản đồ. Mỗi bệ có thể đi đến mọi
bệ khác đã sửa, trong phòng đã khám phá và có điểm đáp hợp lệ, kể cả trên cùng đảo.
Bệ Hub cũng phải được sửa trước khi chọn làm đích.
Dịch chuyển mang theo người chơi và tiến độ như chuyển phòng, còn điểm hồi sinh
vẫn theo lửa trại đã nghỉ gần nhất.

Danh sách bệ dùng chung nằm trong `WAYSTONES` của `building_site.gd`; khi thêm bệ,
thêm `BuildingDefinition` vào danh sách này và đặt đúng scene đến, cờ sửa và bệ đáp.
Không cần khai báo tuyến cho từng scene. Bệ trong cùng phòng hiện tại không được chọn.

`BuildingSite` dùng `SceneChangeTrigger` làm mốc đến cạnh công trình.
`GameManager.travel_by_waystone()` kiểm tra mốc duy nhất trong phòng đích an toàn,
zoom camera khi phù ấn sáng, phát cột sáng và hạt trước khi che cảnh cũ, rồi
hiện Foxy cạnh bệ đích và trả camera về khoảng cách thường. Gameplay giữ pause
suốt hai nhịp. Tải chậm vẫn hiện hải đồ. Đích lỗi đưa người chơi về menu của bệ gốc.

## Art công trình

Art ở `assets/sprites/buildings/`: mỗi PNG có hai frame cùng đường chân, đổ nát bên trái
và đã sửa bên phải; các điểm tele dùng chung art la bàn. UI dùng theme của inventory.

Waystone ở Hub, Ngã Tư Lửa Trại (`room_05`) và Trại Cuối Bờ (`room_07`) dùng bộ mới
`assets/sprites/buildings/waystone/checkpoint_waystone_v2.png`: bia đá biển với mặt la bàn đồng,
đổ nát không sáng và phục hồi có lõi ngọc lam. Bộ này được thiết kế độc lập với các công trình
tạm. Ảnh hai trạng thái và prompt xem [art Waystone](../art/checkpoint_waystone.md).

### Tạo lại art

#### Bảng nhiệm vụ (2026-12-07)

Thay trực tiếp `assets/sprites/buildings/quest_board.png`, giữ UID và đường dẫn; không giữ
atlas cũ hay bản lớn trong assets. Bộ mới đồng bộ với công trình Castaway Cove/Coral Valley:
gỗ dạt viền mực đậm, dây thừng, chân đá biển xám xanh, huy hiệu mỏ neo đồng và vải xanh trầm.
Mặt bảng trống khi chưa nhận nhiệm vụ. Khi `QuestBoardProgress.active` có nhiệm vụ, một
sprite `ActiveNotice` dùng `Monster_Notes.png` hiện giữa mặt bảng; giữ đến lúc nhận thưởng.
`board_changed` cập nhật ngay khi nhận/trả nhiệm vụ hoặc restore save, không có state phụ.
Đổ nát và đã sửa nhưng chưa nhận nhiệm vụ đều không dán giấy. Bỏ sprite giấy thứ hai.
Đã xác minh runtime qua API thật: sửa bảng vẫn trống → nhận nhiệm vụ hiện giấy → restore
trạng thái vẫn hiện → hoàn thành vẫn hiện → nhận thưởng thì gỡ giấy. Preview Forward+ kiểm
tra vị trí giấy giữa bảng; lint và formatter của `quest_board.gd` đạt. Không ghi file save khi đo.

Tạo bằng ImageGen tích hợp với tham chiếu `props/cargo_1.png` của Coral Valley và mẫu
`buildings/water_pillar.png` mới. Output 1774 × 887 thu nhỏ một lần bằng Lanczos, PNG mức 9:
atlas RGBA 1024 × 512, trái đổ nát và phải hoàn chỉnh, mỗi frame 512 × 512 cùng đường chân.
Scene dùng `pixel_size=0.0054`, tâm art cao 1,3 m; giấy đặt giữa bảng, pixel size 0,001
để khớp vùng dán mới. Collider, cơ chế nhận/trả nhiệm vụ, billboard và depth theo chân giữ nguyên.
Không thêm node/draw call cho ảnh mới; bóng mặt đất và mảnh xây dựng dùng lại texture này.

Import Basis Universal, UASTC level 2, RDO 1.0, mipmap bật, không giới hạn size ở importer.
PNG nguồn giảm 1.391.923 → 524.500 byte; texture import đang dùng giảm
2.102.532 → 294.634 byte (giảm khoảng 86%). Số đo `.ctex` không phải dung lượng toàn bản export.
Không xóa giấy nhiệm vụ hoặc icon liên quan vì vẫn đang được dùng.
Đã render bản đổ nát, bản có giấy và Foxy trước/sau bảng trên Compatibility/Forward+.
Chuỗi xây bảng trên Forward+ hoàn tất ở frame 1, dọn hết mảnh, trả đúng camera/zoom và giữ
pause cho caller. Texture runtime có mipmap, image payload nén 699.088 byte. Preview không
báo lỗi runtime; import vẫn có lỗi UID audio bus/empty path và hai ObjectDB leak có sẵn.

Prompt:

```text
Create a NEW production sprite atlas of a pirate QUEST NOTICEBOARD for the hand-painted Castaway Cove / Coral Valley adventure game. References: first image is wood/natural ink-paint MATERIAL/STYLE reference; second image is the approved architectural family for blue-gray stone, aged brass, warm beige highlights and dusty purple shadows. Do NOT copy the pillar object. Bold irregular warm-dark ink outlines, broad readable matte gouache shapes, sparse grain, muted nautical colors. Not photorealistic, not 3D rendered, no tiny intricate detail. Design: a freestanding wide rectangular noticeboard made from broad warm driftwood planks between two chunky rope-lashed timber posts, small rounded blue-gray sea-stone shoes under both posts, brass nails, and a shallow curved top rail with a small brass ANCHOR badge at center and a tiny muted dark turquoise cloth trim. No skull, no crossed weapons, no elaborate roof. The board's central wooden posting surface must be FLAT, EMPTY, BROAD, UNOBSTRUCTED: papers are added by the game as separate sprites. Leave a clean rectangular posting area in each restored cell roughly x=75..437, y=145..330. Make this an approachable readable civic quest board that matches the new coastal merchant and stone pillars. Canvas exactly 1024x512 transparent RGBA, TWO equal SQUARE cells 512x512. LEFT fully RUINED/unusable, RIGHT completely RESTORED. Same scale, camera, horizontal center and baseline y=486 in both cells. Restored full silhouette around x=35..477, top y=32, bottom y=486; two sturdy feet on same line. Front view with only a modest view of top planes as in the game, no isometric diamond. LEFT: posts snapped, empty posting planks collapsed into a low pile, rope loose, curved top rail and anchor badge tipped sideways, stone shoes still in their original left/right positions, broken planks lying between them. Highest ruin about y=290. Restored variant unbroken, no paper sheets, no posters, no scrolls, no books, NO letters/text/scribbles, NO labels, no characters. Entire objects isolated with transparent gaps; no terrain, no background, no floor platform, NO cast shadows, no glow, no particles. Match both states exactly as a coherent reconstruction pair.
```

#### Bộ bốn trụ đồng bộ (2026-12-07)

`fire_pillar.png`, `water_pillar.png`, `grass_pillar.png`, `wind_pillar.png` được thay trực tiếp
trong `assets/sprites/buildings/`; không giữ ảnh cũ hoặc bản độ phân giải cao trong asset game.
Mỗi atlas RGBA 1024 × 512 có hai frame vuông 512 × 512: trái đổ nát, phải hoàn chỉnh.
Cùng khối đá biển xám xanh, đế oval hai tầng, đai và huy hiệu đồng; chỉ khác biểu tượng/màu:
lửa cam, nước ngọc lam, cỏ xanh lá và gió xanh nhạt/ngà. Hai trạng thái có cùng đường chân.

Tạo bằng ImageGen tích hợp: trụ nước là mẫu kiến trúc, ba nguyên tố còn lại chỉnh từ chính
atlas mẫu; tham chiếu nét vẽ/chất liệu là `props/beach_stone_2.png` của Coral Valley.
Output 1774 × 887 được thu nhỏ một lần bằng Lanczos thành 1024 × 512 và nén PNG mức 9.
Không cần sprite/icon/particle mới ở runtime; cùng texture được dùng lại cho BuildingSite,
menu, mảnh xây dựng và các trụ cổng. Giữ nguyên UID, đường dẫn, billboard, collider và cờ save.
Import dùng Basis Universal (`compress/mode=4`), UASTC level 2, RDO 1.0, mipmap bật;
`detect_3d/compress_to=0` tránh tự đổi cơ chế nén. Không hạ size ở importer vì UV atlas
và kích thước thiết kế đã được chuẩn hóa trong ảnh nguồn.

Số đo cục bộ Godot 4.7.2, tổng cả bốn loại:

| Hạng mục | Trước | Sau |
| --- | ---: | ---: |
| PNG nguồn | 3.650.744 byte | 1.554.812 byte (giảm 57,4%) |
| Texture import `.ctex` được dùng | 2.572.472 byte | 902.167 byte (giảm 64,9%) |

Runtime Compatibility trả về image nén có mipmap, 699.088 byte mỗi loại, tổng 2.796.352 byte
payload texture (không bao gồm overhead/alignment của driver). Không suy diễn mức tăng FPS.
Không thêm node, material hay draw call cho bộ ảnh mới; mỗi loại dùng chung resource qua UID.
Đã render tám trạng thái trên Compatibility/Forward+, nạp cả bốn cổng và chạy xây trụ lửa:
frame phục hồi đúng, mảnh được dọn hết, camera/zoom/process mode và pause phục hồi đúng.
Import vẫn có lỗi UID audio bus/empty resource path và hai ObjectDB leak đã ghi nhận trước;
preview không có lỗi runtime mới. Chưa kiểm tra bản Web.

Prompt mẫu nước:

```text
Create a production-ready TWO-FRAME sprite atlas for a hand-painted pirate adventure game, matching Castaway Cove and Coral Valley. The reference image is ONLY a STYLE AND STONE MATERIAL reference. Bold organic warm dark ink outlines, broad blue-gray natural stone planes, warm ochre/beige upper-left edge highlights, deep dusty purple shadows, sparse muted moss, subtle matte gouache grain. Simple chunky shapes readable at 100 pixels tall. No photorealism, no 3D rendering, no fine noisy filigree. Design the MASTER WATER PILLAR for a unified family of four elemental pillars. A squat sturdy tall tapered stone monolith made from three chunky sea-worn boulder segments, rounded carved shoulders and flat beveled cap, two-tier oval stone plinth, small aged brass collar and a large round inset brass medallion with a simple CURLING WAVE icon. Restrained turquoise inset channels and glass accents, only gentle contained glow in repaired state. No floating magic, no external particles. Front-facing with modest view of top planes, not isometric. Canvas exactly 1024x512, transparent RGBA, two equal SQUARE 512x512 cells. LEFT completely RUINED unbuilt pillar, RIGHT fully RESTORED intact pillar of the SAME design. Both plinths identical size and shape, centered at x=256 and x=768, baseline y=484. Restored silhouette top at y=30, width about 300 pixels. Ruined upper monolith is snapped into low broad chunks lying on the SAME plinth, broken wave medallion, unlit inlays, highest ruin about y=260; transparent empty space above. Keep all content safely inside its own cell with at least 32px horizontal padding. No background, no terrain, no ground patch, NO cast shadow, no text, no labels, no characters. Preserve actual transparency including between stone chunks. This is the master architecture and will be reused unchanged for fire, wind and grass variants.
```

Prompt chung cho ba biến thể (input là atlas mẫu nước vừa tạo):

```text
Edit this NEW master pillar sprite atlas into another element of the SAME architectural family. Preserve EXACTLY canvas dimensions, true transparent alpha background, LEFT ruined and RIGHT restored arrangement, camera, object scale, centers, common baseline, oval two-tier plinths, silhouette, three boulder segments, cap shape, brass collar, round brass medallion shape/rivets, stone cracks, rubble placement, moss placement, outline thickness, stone blue-gray color, purple shadows and warm beige lighting. Change ONLY the carved icon within BOTH medallions and the colored inset channels/accents specified below. The left medallion stays broken in the exact same pieces; its accents must be dark/dull UNLIT, never luminous. Restored accents may have a restrained contained glow, NO outer glow, NO particles or extra floating objects. No text, no ground, NO cast shadow. Keep this visually identical to the master apart from element identification.
```

Biến thể `fire`:

```text
FIRE element: replace the curling wave symbol with a bold simple upright FLAME icon carved into red-orange ember glass; change turquoise channels to warm burnt orange/amber. Keep gray stone and muted moss unchanged, no flame floating above the cap.
```

Biến thể `grass`:

```text
GRASS / FLORA element: replace wave symbol with one bold sprouting LEAF icon, curved stem with two simple leaf lobes; inset colors muted jade/emerald green. Keep gray stone unchanged and exactly the same existing moss, no extra vines, flowers or foliage.
```

Biến thể `wind`:

```text
WIND / GALE element: replace wave symbol with a bold simple swirling WIND SPIRAL icon with two short sweeping tails; channels pale desaturated sky blue / cool ivory, distinct from the water turquoise. Keep gray stone and moss unchanged. No snowflake, no extra wings, no floating clouds.
```

#### Lều Silas và lò rèn Tortuga (2026-12-07)

Hai atlas được thay trực tiếp bằng ImageGen tích hợp, có alpha thật, kích thước 2172 × 724;
frame trái đổ nát, frame phải hoàn chỉnh (mỗi frame 1086 × 724). PNG được nén lại ở mức 9,
loại RGB ẩn tại pixel alpha bằng 0; giữ nguyên mọi pixel nhìn thấy và toàn bộ kênh alpha.
Dung lượng lò rèn giảm 1.849.399 → 1.770.739 byte; lều giảm 1.736.402 → 1.670.737 byte.
Kích thước atlas và vùng cắt không đổi. Đây là giảm dung lượng file nguồn.

Hai file `.png.import` chuyển từ VRAM Compressed sang **Basis Universal** (`compress/mode=4`),
UASTC level 2, RDO quality loss 1.0; giữ mipmap, alpha border fix và không giới hạn kích thước.
Không đổi cấu hình nén toàn project hay các texture khác. Theo
[Godot 4.7](https://docs.godotengine.org/en/4.7/classes/class_resourceimportertexture.html),
Basis hỗ trợ nén GPU với file nhỏ hơn, đổi lại mất chi tiết và có thêm chi phí encode/transcode;
RDO giảm tiếp dung lượng trên đĩa. Không xem đây là mức giảm VRAM tương ứng.

Đo cache import Godot 4.7.2 của hai atlas (không tính cache cũ không còn được tham chiếu):

| Atlas | VRAM Compressed cũ | Basis Universal mới |
| --- | ---: | ---: |
| `forge.png` | 2.102.532 byte | 1.046.784 byte |
| `merchant_tent.png` | 2.102.532 byte | 931.036 byte |
| Tổng | 4.205.064 byte | 1.977.820 byte (giảm 53%) |

Đây là dung lượng `.ctex` đang được remap sử dụng, không phải số đo toàn bộ bản export.
Preview bốn trạng thái kiểm tra trực tiếp trên Compatibility và Forward+ ở 1280 × 720.
Import vẫn báo lỗi UID `uid://v02r6563vw6l`/empty resource path có sẵn và hai ObjectDB leak
khi tắt editor; không có lỗi mới của hai texture trong preview. Chưa xác minh trên trình duyệt.
Nguồn tham chiếu phong cách là `beach_stone_2.png` và `cargo_1.png` trong
`assets/sprites/biomes/coral_valley/props/`, không dùng các công trình tạm làm mẫu.
Các nơi dùng chung tại Hub, black market và last camp nhận ảnh mới qua đường dẫn cũ.
`prison_forge.tscn` lấy trọn frame phải thay cho vùng cắt hẹp của ảnh cũ.

Prompt chung cho hai atlas:

```text
Production sprite atlas for a hand-painted pirate adventure game, Castaway Cove / Coral Valley. Reference images are STYLE AND MATERIAL references only, not objects to reproduce. Match their bold irregular warm dark ink outlines, broad readable shapes, subtle watercolor/gouache grain, muted blue-gray stone, warm ochre highlights, deep desaturated purple shadows. NOT photorealistic, NOT 3D render, no fine noisy detail. Wide landscape 3:1 canvas, TWO equal 1.5:1 cells, LEFT ruined, RIGHT fully restored of exactly the SAME structure. Camera front view slightly from above, see roof/top planes, almost no side perspective. Each structure isolated, whole silhouette inside its own half with clear transparent margins, identical scale and ground baseline at 92% canvas height. Intact structure fills about 85% height and 88% cell width. Ruins remain a low heap on SAME baseline. Actual transparent background, no terrain patch, no cast shadow, no background, no lettering, no captions, no people, no watermark. Create a NEW design independent of existing temporary buildings.
```

Subject lều Silas:

```text
Silas's coastal merchant tent: a sturdy small walk-in trading pavilion made from salvaged ship sailcloth in faded dark turquoise and warm ivory, muted burgundy trim, chunky crooked driftwood posts, heavy rope lashings, broad scalloped canopy, brass shell finial, rolled fabric at entrance, wooden counter with three simple jars and one closed chest. RIGHT: rebuilt, open shaded front and warm amber hanging lantern. LEFT: unusable collapsed tent, snapped posts, torn sagging cloth over broken counter, tipped chest, unlit lantern on ground; no functional standing canopy. Same scale and baseline.
```

Subject lò rèn Tortuga:

```text
Master Tortuga's coastal BOULDER BLACKSMITH FORGE. Huge irregular weathered blue-gray natural stone boulders, NOT brick courses. Massive boulder pillars and broad rough stone lintel arch around an open orange coal hearth, chunky tapering boulder chimney at rear-left, stepped stone foundation, iron anvil on stone pedestal at front-right, iron tongs and hammer, tiny ship-rope details and small muted burgundy sailcloth shade to one side. Stone occupies at least 80 percent of architecture; chipped rock planes, warm beige edges, muted teal moss. RIGHT: intact forge, restrained orange coal glow, no smoke plume. LEFT: severely collapsed low heap of cracked boulders, broken lintel and chimney, cold black hearth, tipped anvil and torn cloth, no fire/glow. Same baseline.
```

Sprite được tạo bằng ImageGen tích hợp, nền trong suốt. Ghép prompt chung dưới đây với
`Subject: <mô tả>.` cho từng file.

> Game art: landscape two-frame sprite atlas, 2 equal side-by-side cells. Two depictions of the same freestanding structure, identical front-facing slightly top-down perspective, same scale and common baseline. LEFT fully ruined, collapsed into a low broken heap, no glow. RIGHT beautifully rebuilt, taller upright and intact. Each complete silhouette stays entirely within its own half, with a wide transparent gutter. Heavy warm-black ink outlines, painterly storybook pirate RPG, readable broad shapes, muted warm lighting. Transparent background, no captions, lettering, scenery, ground plane, or shadow.

| PNG | Mô tả |
| --- | --- |
| `fire_pillar.png` | trụ đá biển chuẩn, huy hiệu lửa và kênh khảm cam; sập thấp khi chưa sửa |
| `wind_pillar.png` | cùng kiến trúc, huy hiệu gió xoáy và khảm xanh nhạt/ngà |
| `grass_pillar.png` | cùng kiến trúc, huy hiệu mầm lá và khảm xanh ngọc |
| `water_pillar.png` | mẫu kiến trúc chung, huy hiệu sóng và khảm ngọc lam |
| `forge.png` | lò rèn đá tảng xám xanh, vòm đá và ống khói lớn, bệ đe đá, lò than cam; bản đổ nát lạnh và sập vòm |
| `merchant_tent.png` | lều vải buồm xanh biển/ngà, viền đỏ trầm, cột gỗ dạt buộc dây, quầy và đèn đồng; bản đổ nát sập mái, rách vải |
| `waystone/checkpoint_waystone_v2.png` | a sea-worn standing stone with a brass compass medallion; broken and unpowered on the left, restored with turquoise inlays on the right |
| `quest_board.png` | bảng gỗ dạt buộc dây, chân đá biển và huy hiệu mỏ neo đồng, mặt bảng trống; bản đổ nát gãy cột, sập ván |
