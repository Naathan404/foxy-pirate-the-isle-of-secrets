# Bố cục Misty Swamp

Misty Swamp dự tính có **35 phòng**, gồm **14 phòng trung gian và 21 phòng đặc thù**,
trong đó có **4 phòng Gimmick** tại 02, 14, 24, 28. Ưu tiên phân bố các thử thách
địa hình để hạn chế chuỗi phòng trung gian liên tiếp. Toàn map chỉ có **một phòng
có NPC**. Chủ đề và cơ chế vùng xem [level design](level_design.md#33-misty-swamp-mộc).

Layout và phân loại hiện tại là mốc để dựng art. Ground và cảnh quan theo
[art direction Misty Swamp](../art/misty_swamp_art_direction.md), đồng bộ chất vẽ
với Hub và Coral Valley.

## Mục tiêu khám phá và sử dụng minimap

Sơ đồ map mang cảm giác **mê cung nhẹ**, với nhiều chỗ rẽ và các nhánh dẫn tới
những phòng nhỏ khác nhau. Người chơi dùng minimap để định hướng, nhớ những nhánh
đã đi và chọn đường chưa khám phá.

Các nhánh có thể nối lại nhau thành đường vòng hoặc kết thúc ở ngõ cụt có nội dung.
Không bắt buộc mọi nhánh phải thông sang một tuyến khác: **Raid có thể là phòng
cuối nhánh**, tương tự Boss và Secret. Người chơi tới khám phá hoặc hoàn thành
thử thách rồi quay lại chỗ rẽ để tiếp tục. Mục tiêu là tăng lựa chọn khám phá và
vai trò của minimap trong việc tìm đường.

## Phân bổ phòng dự tính

| Loại phòng | Số lượng |
| --- | ---: |
| Trung gian | 14 |
| Gimmick / Bùn lầy và sương mù | 4 |
| Campfire | 3 |
| Mobs | 2 |
| Quiz / Thử thách | 4 |
| Raid | 3 |
| Boss | 1 |
| Materials / Tài nguyên | 1 |
| NPC / Shop | 1 |
| Secret / Kho báu | 2 |
| **Tổng** | **35** |

## Phòng trung gian

Phòng trung gian **không có một nội dung gameplay riêng bắt buộc** như Raid,
Quiz, Gimmick, NPC hay bãi tài nguyên. Vai trò chính là nối đường và tạo không gian đi lại,
định hướng, khám phá. Hình dạng có thể là đường ngang, đường dọc, đường ngoặt,
bìa rừng hoặc phòng có nhiều ngã rẽ.

Có thể có quái hoặc không; vài con quái trên đường không tự biến phòng đó thành
phòng Mobs. Tên phòng và cảnh quan giúp nhận biết vị trí, không đặt thêm một
thử thách riêng bắt buộc cho mỗi phòng trung gian.

Số lượng từng hình dạng được cân chỉnh theo sơ đồ kết nối; giữ tổng số phòng
trung gian và quy tắc về lối đi đã nêu.

## Phòng Gimmick

Phòng Gimmick có thử thách cụ thể về di chuyển hoặc định hướng bằng bùn lầy và
sương mù. Đây là phòng đặc thù; mục tiêu chính là vượt môi trường. Giữ nguyên
các cửa và kết nối của bốn phòng khi đổi loại.

Cơ chế và thông số bùn/sương dùng chung [Fog, Mud & Swamp Flora](fog.md);
layout chỉ quy định vị trí và mục đích thử thách, không định nghĩa bộ thông số riêng.

| Phòng | Gimmick đề xuất | Mục đích |
| --- | --- | --- |
| 02 — Ngã Ba Lau Sậy | Sương nhẹ che hai hướng rẽ; dùng mốc lau sậy và minimap để chọn đường. | Làm quen định hướng khi tầm nhìn giảm. |
| 14 — Bìa Rừng Rễ Chằng | Dải bùn xen rễ và bờ khô nối ba cửa; dùng `MudZone` làm chậm và khóa Dash. | Chọn tuyến đi qua địa hình, tránh phụ thuộc Dash. |
| 24 — Dốc Rễ Quanh Co | Sương dày che khúc ngoặt và cửa tây; lần theo rễ cây, đối chiếu minimap. | Vận dụng định hướng trong đoạn đường ít tầm nhìn hơn. |
| 28 — Khúc Quanh Đước Đen | Bùn lầy trong sương ở khúc ngoặt; quan sát bờ khô để tới cửa đông. | Kết hợp đọc đường và chọn địa hình trước cụm cuối. |

## Quy tắc kết nối và nhịp chơi

1. **Mọi phòng không phải phòng cuối nhánh phải có ít nhất hai lối kết nối**,
   thường là hai đến ba đường: tối thiểu một đường đi vào và một đường đi tiếp.
   Boss, Secret, Raid cuối nhánh và những phòng được xác định là điểm kết thúc
   nhánh được phép chỉ có một lối; người chơi quay về qua lối đã vào. Raid cũng
   có thể là phòng đi xuyên nếu layout cần. Các phòng không phải điểm cuối vẫn
   phải có đường đi tiếp.
2. **Không bắt buộc xen kẽ phòng đặc thù với phòng trung gian.** Có thể có hai
   phòng trung gian liên tiếp, hoặc hai phòng đặc thù nối trực tiếp nếu tuân thủ
   quy tắc về chiến đấu bên dưới.
3. **Không có hai phòng lấy chiến đấu làm nội dung chính nối trực tiếp với nhau.**
   Khi dựng layout, tính Mobs, Raid và Boss vào nhóm này. Giữa hai phòng chiến đấu
   phải có ít nhất một phòng có vai trò khác; phòng ngăn cách không bắt buộc phải
   là phòng trung gian. Ngoại lệ về số lối của phòng cuối nhánh không miễn quy tắc này.

Ví dụ hợp lệ: `Mobs → Trung gian → Trung gian → Raid`,
`Quiz → Materials`, `Raid → Campfire → Boss`.
Ví dụ không hợp lệ: `Mobs → Raid`, `Raid → Raid`, `Raid → Boss`.

Ví dụ chia nhánh: một bìa rừng có ba lối gồm đường vừa đi vào, một đường tới Raid
ngõ cụt và một đường qua hai phòng trung gian để tiếp tục khám phá.

## Layout đề xuất V1

![Sơ đồ Misty Swamp đề xuất](misty_swamp_layout.svg)

Đây là sơ đồ thiết kế 35 phòng; tên phòng và nội dung đặc thù là đề xuất.
Đã tạo scene khung `room_00.tscn` đến `room_34.tscn` trong
`world/biomes/misty_swamp/map/`. Đã nối cửa theo layout; phòng 00 có lửa trại và
điểm tele sửa được, các phòng còn lại chưa đặt nội dung.
Hướng tiến tổng thể từ **phải sang trái**.

### Mẫu base của scene khung

Các scene kế thừa trực tiếp một trong bốn base Misty, giữ ground, camera và va
chạm của base. `open_exits` chọn hướng cửa theo bảng layout bên dưới. Các
`destination_scene` trỏ đúng scene đích; `destination_trigger_id` là cửa đối diện
(đi tây → tới cửa phải, đi bắc → tới cửa dưới và ngược lại).
Tên tạm và loại phòng
được ghi trong `editor_description` của node gốc để tra trong Inspector.

| Base | Phòng | Quy tắc chọn |
| --- | --- | --- |
| Medium | 10, 11, 23, 32, 33, 34 | Toàn bộ phòng cuối nhánh, chỉ có một cửa; bao gồm Boss 34. |
| Ngang | 01, 09 | Hai cửa đông và tây. |
| Dọc | 07, 15 | Hai cửa bắc và nam. |
| Large | 00, 02, 03, 04, 05, 06, 08, 12, 13, 14, 16, 17, 18, 19, 20, 21, 22, 24, 25, 26, 27, 28, 29, 30, 31 | Checkpoint đầu 00 dùng Large; các phòng còn lại có hai cửa vuông góc hoặc ba cửa, cần không gian rẽ nhánh. |

Tổng cộng **6 Medium, 2 ngang, 2 dọc và 25 Large**. Các checkpoint 00, 08, 26
bật `safe_room`; phòng 00 dùng lửa trại và điểm tele chung với hệ thống công trình.
Lửa trại ở 08/26, NPC, quái, gimmick, phần thưởng và cảnh quan sẽ được đặt ở bước
dựng nội dung.

31 phòng Large/Medium đã gán cố định một trong năm texture nền theo
[bảng phân bổ art](../art/misty_swamp_art_direction.md#phân-bổ-texture-cố-định-cho-large-và-medium).
Chỉ xáo ở bước dựng map, không random lại khi vào phòng. Hai phòng ngang 01/09
dùng mẫu ngang 1/2; hai phòng dọc 07/15 dùng mẫu dọc 1/2, cũng lưu cố định trong
scene. Xem [bộ nền ngang/dọc](../art/misty_swamp_art_direction.md#texture-cố-định-cho-phòng-ngang-và-dọc).

Đã nối đủ **37 liên kết nội vùng hai chiều**. Cửa phải của 00 nối với cửa trái
của `world/biomes/hub/map/castaway_cove.tscn`, cũng đi được hai chiều qua cổng
`gate_swamp`. Sửa trụ cỏ ở Hub để mở cổng. Trigger `left` cũ chỉ giữ mốc đến cho
tương thích; collision mask bằng 0 để không tự chuyển scene qua cổng chưa sửa.
Điểm tele `built.swamp_waystone` cũng dẫn tới 00. Scene
`world/biomes/swamp/map/checkpoint.tscn` chỉ kế thừa 00 để save cũ còn tải được,
không chứa một checkpoint độc lập. Đường phía đông Hub sang Coral giữ nguyên.
Các nhánh Secret hiện đi được bình thường; cơ chế phát hiện/mở lối chưa dựng.

### Điểm vào và tuyến boss

- **00 — Bến Rừng Sương:** checkpoint đầu giống vai trò room_00 của Coral:
  lửa trại an toàn, không quái, cửa phải về Hub và cửa trái vào map.
- **08 — Trại Đước Già:** checkpoint giữa, nơi hai đường của vòng đầu hội lại.
- **26 — Trại Rễ Cuối:** checkpoint cuối; tới boss vẫn phải qua đoạn đường nhiều lần rẽ.
- **34 — Tâm Đầm Cổ Thụ:** phòng boss cuối nhánh ở góc trái dưới; tên boss chưa chốt.

Một đường ngắn nhất từ điểm vào tới boss:

`00 → 01 → 02 → 09 → 08 → 12 → 20 → 16 → 17 → 18 → 19 → 24 → 25 → 26 → 27 → 28 → 29 → 30 → 31 → 34`.

Đường này có **19 lần chuyển phòng và 13 lần đổi hướng**.
Đoạn sau checkpoint cuối đi tây, nam, đông, nam, tây rồi nam vào boss.

### Vòng khám phá và nhánh cụt

- Vòng đầu: `02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 → 02`.
- Vòng giữa: `12 → 13 → 14 → 15 → 16 → 20 → 12`.
- Vòng qua NPC: `13 → 21 → 22 → 14 → 13`.
- Raid cuối nhánh: **10, 23, 33**; hoàn thành rồi quay lại chỗ rẽ.
- Secret cuối nhánh: **11, 32**. Phòng NPC duy nhất là **21**, có hai cửa đi xuyên.

14 phòng trung gian gồm **2 đường ngang, 1 đường dọc, 3 đường ngoặt và 8 ngã ba**.
Đây là hình dạng kết nối; các phòng này không có nội dung gameplay riêng bắt buộc.
Các phòng nằm sát nhau trên hình chỉ thông nhau khi có đường nối được vẽ.

### Danh sách phòng và lối nối

Tọa độ dùng x sang đông, y xuống nam. Mọi lối nối trong V1 đều đi được hai chiều;
lối Secret cần được phát hiện, chưa chốt cơ chế mở lối.

| Phòng | Tên tạm | Loại | Ô (x, y) | Lối nối | Vai trò / ghi chú |
| --- | --- | --- | --- | --- | --- |
| 00 | Bến Rừng Sương | Checkpoint | (10, 3) | Tây: 01; Đông: Hub | Checkpoint 1; lửa trại an toàn, không quái; cửa phải về Hub, cửa trái vào vùng. |
| 01 | Lối Rừng Ướt | Trung gian | (9, 3) | Đông: 00; Tây: 02 | Đường ngang làm quen không khí đầm lầy; gặp sương nhẹ. |
| 02 | Ngã Ba Lau Sậy | Gimmick | (8, 3) | Đông: 01; Bắc: 03; Tây: 09 | Sương mù nhẹ che hai hướng rẽ; quan sát mốc lau sậy và minimap để chọn đường bắc hoặc tây. Dạy định hướng khi tầm nhìn giảm. |
| 03 | Bờ Rễ Nổi | Trung gian | (8, 2) | Nam: 02; Bắc: 04; Đông: 11 | Đường dọc; nhánh đông tới kho báu ẩn đầu tiên. |
| 04 | Bãi Phục Kích | Mobs | (8, 1) | Nam: 03; Tây: 05 | Phòng chiến đấu thường đầu vùng, có chỗ nấp và quái bố trí sẵn. |
| 05 | Ngã Rẽ Cây Mục | Trung gian | (7, 1) | Đông: 04; Tây: 06; Bắc: 10 | Đường ngang; nhánh bắc kết thúc ở Raid 10. |
| 06 | Cầu Rễ Đứt | Quiz | (6, 1) | Đông: 05; Nam: 07 | Thử thách mở đường qua cầu rễ, làm quen tương tác môi trường. |
| 07 | Hành Lang Đước | Trung gian | (6, 2) | Bắc: 06; Nam: 08 | Đường dọc đưa người chơi trở lại checkpoint 2. |
| 08 | Trại Đước Già | Checkpoint | (6, 3) | Bắc: 07; Đông: 09; Tây: 12 | Checkpoint 2; điểm hội của vòng đầu và lối vào đầm lầy giữa. |
| 09 | Đường Ven Đầm | Trung gian | (7, 3) | Tây: 08; Đông: 02 | Đường ngang thay thế tuyến bắc, nối Ngã Ba Lau Sậy với checkpoint 2. |
| 10 | Raid Gốc Cây Rỗng | Raid | (7, 0) | Nam: 05 | Raid ngõ cụt; hoàn thành trận rồi quay về Ngã Rẽ Cây Mục. |
| 11 | Hốc Rễ Bí Mật | Secret | (9, 2) | Tây: 03 | Kho báu ẩn cuối nhánh; quay lại Bờ Rễ Nổi sau khi khám phá. |
| 12 | Ngã Ba Bùn Nâu | Trung gian | (5, 3) | Đông: 08; Nam: 13; Bắc: 20 | Chia đường lên bãi tài nguyên hoặc xuống khu shop và vòng bùn. |
| 13 | Bờ Đầm Phía Nam | Trung gian | (5, 4) | Bắc: 12; Tây: 14; Nam: 21 | Ngã rẽ giữa tuyến quiz và tuyến NPC; hỗ trợ tìm đường bằng minimap. |
| 14 | Bìa Rừng Rễ Chằng | Gimmick | (4, 4) | Đông: 13; Bắc: 15; Nam: 22 | Các dải bùn xen rễ và bờ khô giữa ba cửa; chọn tuyến vượt bùn. Dùng `MudZone` làm chậm và khóa Dash. |
| 15 | Lối Bùn Đổi Nhịp | Quiz | (4, 3) | Nam: 14; Bắc: 16 | Thử thách chọn thời điểm và đường vượt bùn; nội dung cơ chế còn ở mức đề xuất. |
| 16 | Ngã Ba Đom Đóm | Trung gian | (4, 2) | Nam: 15; Đông: 20; Tây: 17 | Hội tuyến bãi tài nguyên và tuyến quiz; mở đường sang khu tây. |
| 17 | Ngã Rẽ Sương Đặc | Trung gian | (3, 2) | Đông: 16; Bắc: 18; Nam: 23 | Chọn lên phía bắc để đi sâu hoặc xuống Raid 23 ngõ cụt. |
| 18 | Bãi Săn Trong Sương | Mobs | (3, 1) | Nam: 17; Tây: 19 | Phòng chiến đấu thường thứ hai; tập trung vào quan sát quái trong sương. |
| 19 | Ngã Ba Cổ Thụ | Trung gian | (2, 1) | Đông: 18; Nam: 24; Bắc: 33 | Nhánh bắc tới Raid 33; nhánh nam tiếp tục tuyến ngoằn nghèo tới boss. |
| 20 | Vườn Dược Đầm Lầy | Tài nguyên | (5, 2) | Tây: 16; Nam: 12 | Bãi tài nguyên chính, nằm trên đường đi xuyên giữa 12 và 16. |
| 21 | Lều Ếch Phù Thủy | NPC / Shop | (5, 5) | Bắc: 13; Tây: 22 | Phòng NPC duy nhất; hai cửa tạo tuyến đi xuyên trong vòng khám phá phía nam. |
| 22 | Đường Vòng Rêu Xanh | Trung gian | (4, 5) | Đông: 21; Bắc: 14 | Nối shop về Bìa Rừng Rễ Chằng; hoàn thành vòng nhỏ phía nam. |
| 23 | Raid Ao Độc | Raid | (3, 3) | Bắc: 17 | Raid ngõ cụt của khu giữa; quay lại Ngã Rẽ Sương Đặc khi hoàn thành. |
| 24 | Dốc Rễ Quanh Co | Gimmick | (2, 2) | Bắc: 19; Tây: 25 | Sương dày che khúc ngoặt và đường ra phía tây; lần theo rễ cây làm mốc, đối chiếu minimap để tìm đường đi tiếp. |
| 25 | Cầu Gỗ Lạc Hướng | Quiz | (1, 2) | Đông: 24; Nam: 26 | Quiz mở đường qua đầm, nằm trước checkpoint cuối. |
| 26 | Trại Rễ Cuối | Checkpoint | (1, 3) | Bắc: 25; Tây: 27 | Checkpoint 3; chuẩn bị cho cụm cuối, đường tới boss còn nhiều lần đổi hướng. |
| 27 | Bờ Tây Sương Mù | Trung gian | (0, 3) | Đông: 26; Nam: 28 | Từ trại đi sang tây rồi rẽ xuống phía nam. |
| 28 | Khúc Quanh Đước Đen | Gimmick | (0, 4) | Bắc: 27; Đông: 29 | Kết hợp sương mù và bùn lầy ở khúc ngoặt cuối: quan sát bờ khô, chọn đường tránh bùn giảm tốc và khóa Dash để tới cửa đông. |
| 29 | Mê Lộ Rễ Cây | Quiz | (1, 4) | Tây: 28; Nam: 30 | Quiz cuối về tìm lối qua rễ và sương; lối tiếp tục nằm phía nam. |
| 30 | Ngã Ba Vũng Tĩnh | Trung gian | (1, 5) | Bắc: 29; Tây: 31; Đông: 32 | Rẽ tây tiến boss hoặc rẽ đông khám phá kho báu 32. |
| 31 | Lối Vào Tâm Đầm | Trung gian | (0, 5) | Đông: 30; Nam: 34 | Ngoặt từ tây xuống nam để vào boss; có khoảng chuẩn bị trước cửa. |
| 32 | Kho Báu Đầm Sâu | Secret | (2, 5) | Tây: 30 | Kho báu ẩn cuối nhánh phía đông của 30; quay lại để đi tới boss. |
| 33 | Raid Cổ Thụ Độc | Raid | (2, 0) | Nam: 19 | Raid ngõ cụt của khu tây; phần thưởng khám phá tùy chọn. |
| 34 | Tâm Đầm Cổ Thụ | Boss | (0, 6) | Bắc: 31 | Boss cuối vùng; phòng cuối nhánh ở góc tây nam, tên boss chưa chốt. |

### Kiểm tra sơ đồ

- Đủ 35 phòng, đúng phân bổ 14 trung gian và 21 đặc thù, trong đó có 4 Gimmick.
- Tất cả phòng đều tới được từ 00; có 37 kết nối nội vùng và ba vòng độc lập.
- Mỗi phòng không cuối nhánh có hai hoặc ba lối, tính cả cửa về Hub của 00.
- Chỉ 10, 11, 23, 32, 33, 34 có một lối; đều là Raid, Secret hoặc Boss.
- Không có kết nối trực tiếp giữa hai phòng Mobs, Raid hoặc Boss.
- Mọi kết nối nội vùng đi ngang hoặc dọc giữa hai ô kề nhau; không chồng ô hay cắt đường.
- Đã đối chiếu địa chỉ scene và ID cửa đến với cả bảng trên và đường nối trong SVG.
- Đã kích hoạt đủ 76 chiều chuyển phòng trong Godot (74 nội vùng và 2 giữa Hub
  với 00), kiểm tra scene đích, cửa vào, vị trí nhân vật và sàn đỡ tại điểm đến.
