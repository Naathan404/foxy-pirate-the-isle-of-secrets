# Bố cục Misty Swamp

Layout đã chốt **V2 có 45 phòng**, gồm **17 trung gian và 28 đặc thù**.
So với V1, thêm **5 Raid đi xuyên, 1 phòng NPC và 4 phòng trung gian**.
Giữ nguyên ID của 35 phòng cũ; 10 phòng mới mang ID **35–44**.
Sau phần mở rộng, đổi trung gian 07 thành Secret và hoán đổi vị trí 40 / 42
để hai NPC cách xa nhau.
Toàn map có **2 phòng NPC / Shop**, tại **21 và 42**, cách nhau ít nhất **7 lần chuyển phòng**.
Chủ đề và cơ chế vùng xem [level design](level_design.md#33-misty-swamp-mộc).

**Trạng thái:** Layout V2 đã chốt ngày **2026-12-04**, là mốc để triển khai tiếp.
Đã áp dụng scene khung V2: đủ `room_00.tscn` đến `room_44.tscn`, nối cửa theo bảng bên dưới.
Phòng 07 đã đổi thành Secret, 09 đổi sang base Large cho lối ngoặt.
NPC, quái, cơ chế Raid, rương và cách mở lối Secret chưa được dựng.
Ground và cảnh quan theo [art direction Misty Swamp](../art/misty_swamp_art_direction.md).

## Mục tiêu khám phá và sử dụng minimap

Giữ cảm giác mê cung nhẹ, hướng khám phá từ phải sang trái, ba checkpoint
00 / 08 / 26 và boss 34 ở phía tây nam. Các nhánh có thể hội lại thành vòng hoặc
kết thúc tại Raid, Secret và Boss; người chơi dùng minimap để nhớ đường.
Chỉ các phòng có đường nối trên sơ đồ mới thông nhau, kể cả khi nằm sát nhau.

## Phân bổ phòng đã chốt

| Loại phòng | Số lượng |
| --- | ---: |
| Trung gian | 17 |
| Gimmick / Bùn lầy và sương mù | 4 |
| Campfire / Checkpoint | 3 |
| Mobs | 2 |
| Quiz / Thử thách | 4 |
| Raid đi xuyên | 5 |
| Raid cuối nhánh | 3 |
| Boss | 1 |
| Materials / Tài nguyên | 1 |
| NPC / Shop | 2 |
| Secret / Kho báu | 3 |
| **Tổng** | **45** |

## Raid đi xuyên và phần mở rộng

- Giữ **3 Raid cuối nhánh: 10, 23, 33**.
- Thêm **5 Raid đi xuyên: 35, 37, 39, 41, 43**; mỗi phòng có hai lối nối.
  Dự kiến bố trí quái và nhận **một rương thưởng khi dọn hết quái**, theo kiểu
  các phòng chiến đấu có thưởng của Coral Valley. Chưa chốt đội hình quái,
  số đợt, khóa cửa hay bảng vật phẩm; các cơ chế này chưa được dựng.
- Thêm **4 phòng trung gian: 36, 38, 40, 44**, tạo khoảng di chuyển sau Raid.
- Thêm **NPC 42 — Lều Người Hái Thuốc** trên tuyến phía bắc sau Raid 39,
  hoán đổi vị trí với trung gian 40 để cách xa NPC 21 ở phía nam.
  Tên phòng là đề xuất; nhân vật, hội thoại và chức năng chưa chốt.
- Đổi **trung gian 07 thành Secret — Hốc Đước Phát Sáng**, chỉ nối với Quiz 06;
  bỏ đường 07 ↔ 08 để kho báu là nhánh tùy chọn, không buộc đi xuyên Secret.

| Cụm | Tuyến V1 được thay | Tuyến V2 đã chốt |
| --- | --- | --- |
| 35 / 36 | 02 ↔ 09 | 02 ↔ **35 Raid** ↔ **36 Trung gian** ↔ 09 |
| 37 / 38 | 13 ↔ 21 | 13 ↔ **37 Raid** ↔ **38 Trung gian** ↔ 21 |
| 39 / 42 | 20 ↔ 16 | 20 ↔ **39 Raid** ↔ **42 NPC / Shop** ↔ 16 |
| 41 / 40 | 21 ↔ 22 | 21 ↔ **41 Raid** ↔ **40 Trung gian** ↔ 22 |
| 43 / 44 | 27 ↔ 28 | 27 ↔ **43 Raid** ↔ **44 Trung gian** ↔ 28 |

Các tuyến V2 thay thế trực tiếp năm liên kết V1 trong bảng; không giữ đường tắt
nối hai đầu tuyến cũ. Bốn phòng trung gian mới và NPC 42 đều có hai cửa,
không tạo thêm ngõ cụt. Riêng Secret 07 thay một trung gian cũ và trở thành
nhánh cụt mới. Phân bổ sau điều chỉnh giữ **hai vòng khám phá độc lập**.
Năm Raid mới tương ứng **5 rương thưởng dự kiến**; hiện chưa có rương nào được
thêm vào scene và chưa tính phần thưởng của các phòng cũ chưa dựng.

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
sương mù. Đây là phòng đặc thù; mục tiêu chính là vượt môi trường.
Bốn phòng vẫn giữ vai trò Gimmick trong V2; hướng cửa đề xuất xem bảng lối nối.

Cơ chế và thông số bùn/sương dùng chung [Fog, Mud & Swamp Flora](fog.md);
layout chỉ quy định vị trí và mục đích thử thách, không định nghĩa bộ thông số riêng.

| Phòng | Gimmick đề xuất | Mục đích |
| --- | --- | --- |
| 02 — Ngã Ba Lau Sậy | Sương nhẹ che hai hướng rẽ bắc / nam; dùng mốc lau sậy và minimap để chọn đường. | Làm quen định hướng khi tầm nhìn giảm. |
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

## Layout đã chốt V2

![Sơ đồ Misty Swamp V2 — 45 phòng](misty_swamp_layout.svg)

Phòng mới 35–44 được đánh dấu **MỚI** trên sơ đồ. Bảng dưới khớp kết nối
đã lưu trong các scene V2. Tọa độ dùng x sang đông, y xuống nam;
các lối nội vùng đều hai chiều. Lối Secret vẫn cần cơ chế phát hiện/mở lối ở bước sau.

### Điểm vào và tuyến boss

- **00 — Bến Rừng Sương:** checkpoint đầu, cửa đông về Hub.
- **08 — Trại Đước Già:** checkpoint giữa, nối tuyến Raid 35 với khu giữa.
- **26 — Trại Rễ Cuối:** checkpoint cuối, trước đoạn ngoặt qua Raid 43.
- **34 — Tâm Đầm Cổ Thụ:** boss cuối nhánh ở phía tây nam; tên boss chưa chốt.

Một đường ngắn nhất từ điểm vào tới boss (**25 lần chuyển phòng**):

`00 → 01 → 02 → 35 → 36 → 09 → 08 → 12 → 13 → 14 → 15 → 16 → 17 → 18 → 19 → 24 → 25 → 26 → 27 → 43 → 44 → 28 → 29 → 30 → 31 → 34`.

Sau checkpoint cuối: `26 → 27 → 43 → 44 → 28 → 29 → 30 → 31 → 34`.
Raid 43 nằm trên tuyến cuối; các phòng 44, 28, 29, 30, 31 giãn nhịp trước boss.

### Vòng khám phá và nhánh cụt

- Tuyến đầu: `02 → 35 → 36 → 09 → 08`; nhánh bắc qua 03 / 04 / 05 / 06
  kết thúc tại Secret 07; từ 05 còn rẽ tới Raid ngõ cụt 10.
- Vòng giữa: `12 → 13 → 14 → 15 → 16 → 42 → 39 → 20 → 12`.
- Vòng qua NPC phía nam: `13 → 37 → 38 → 21 → 41 → 40 → 22 → 14 → 13`.
- Hai NPC cách nhau ngắn nhất: `21 → 38 → 37 → 13 → 12 → 20 → 39 → 42`
  (7 lần chuyển phòng, 6 phòng nằm giữa).
- Raid cuối nhánh: **10, 23, 33**; Secret cuối nhánh: **07, 11, 32**; Boss: **34**.

### Danh sách phòng và lối nối V2

| Phòng | Tên tạm | Loại | Ô (x, y) | Lối nối | Vai trò / ghi chú |
| --- | --- | --- | --- | --- | --- |
| 00 | Bến Rừng Sương | Checkpoint | (10, 3) | Tây: 01; Đông: Hub | Checkpoint 1; lửa trại an toàn, không quái; cửa phải về Hub, cửa trái vào vùng. |
| 01 | Lối Rừng Ướt | Trung gian | (9, 3) | Đông: 00; Tây: 02 | Đường ngang làm quen không khí đầm lầy; gặp sương nhẹ. |
| 02 | Ngã Ba Lau Sậy | Gimmick | (8, 3) | Bắc: 03; Đông: 01; Nam: 35 | Sương mù nhẹ che hai hướng rẽ; đi bắc tới 03 hoặc nam qua Raid 35 và tuyến vòng về checkpoint 08. |
| 03 | Bờ Rễ Nổi | Trung gian | (8, 2) | Nam: 02; Bắc: 04; Đông: 11 | Đường dọc; nhánh đông tới kho báu ẩn đầu tiên. |
| 04 | Bãi Phục Kích | Mobs | (8, 1) | Nam: 03; Tây: 05 | Phòng chiến đấu thường đầu vùng, có chỗ nấp và quái bố trí sẵn. |
| 05 | Ngã Rẽ Cây Mục | Trung gian | (7, 1) | Đông: 04; Tây: 06; Bắc: 10 | Đường ngang; nhánh bắc kết thúc ở Raid 10. |
| 06 | Cầu Rễ Đứt | Quiz | (6, 1) | Đông: 05; Nam: 07 | Thử thách mở đường qua cầu rễ; dẫn tới Secret 07. Không còn nối qua 07 tới checkpoint 08. |
| 07 | Hốc Đước Phát Sáng | Secret | (6, 2) | Bắc: 06 | Secret mới thay phòng trung gian 07; nhánh ẩn từ Quiz 06, khám phá rồi quay lại. Đã bỏ liên kết 07 ↔ 08; cơ chế phát hiện và phần thưởng chưa chốt. |
| 08 | Trại Đước Già | Checkpoint | (6, 3) | Đông: 09; Tây: 12 | Checkpoint 2; nối tuyến Raid 35 qua 09 với khu giữa qua 12. V2 đã bỏ cửa bắc tới 07. |
| 09 | Đường Ven Đầm | Trung gian | (7, 3) | Tây: 08; Nam: 36 | Đoạn ngoặt nối checkpoint 08 với đoạn nối 36; tuyến này có Raid đi xuyên 35. Đã đổi cửa đông thành cửa nam. |
| 10 | Raid Gốc Cây Rỗng | Raid | (7, 0) | Nam: 05 | Raid ngõ cụt; hoàn thành trận rồi quay về Ngã Rẽ Cây Mục. |
| 11 | Hốc Rễ Bí Mật | Secret | (9, 2) | Tây: 03 | Kho báu ẩn cuối nhánh; quay lại Bờ Rễ Nổi sau khi khám phá. |
| 12 | Ngã Ba Bùn Nâu | Trung gian | (5, 3) | Đông: 08; Nam: 13; Bắc: 20 | Chia đường lên bãi tài nguyên hoặc xuống khu shop và vòng bùn. |
| 13 | Bờ Đầm Phía Nam | Trung gian | (5, 4) | Bắc: 12; Tây: 14; Đông: 37 | Ngã rẽ giữa tuyến Quiz 14 và tuyến Raid 37 dẫn tới khu NPC 21. Đã đổi cửa nam thành cửa đông. |
| 14 | Bìa Rừng Rễ Chằng | Gimmick | (4, 4) | Đông: 13; Bắc: 15; Nam: 22 | Các dải bùn xen rễ và bờ khô giữa ba cửa; chọn tuyến vượt bùn. Dùng `MudZone` làm chậm và khóa Dash. |
| 15 | Lối Bùn Đổi Nhịp | Quiz | (4, 3) | Nam: 14; Bắc: 16 | Thử thách chọn thời điểm và đường vượt bùn; nội dung cơ chế còn ở mức đề xuất. |
| 16 | Ngã Ba Đom Đóm | Trung gian | (4, 2) | Nam: 15; Bắc: 42; Tây: 17 | Hội tuyến Quiz 15 và tuyến tài nguyên qua Raid 39, NPC 42; tiếp tục sang khu tây. Đã đổi cửa đông thành cửa bắc. |
| 17 | Ngã Rẽ Sương Đặc | Trung gian | (3, 2) | Đông: 16; Bắc: 18; Nam: 23 | Chọn lên phía bắc để đi sâu hoặc xuống Raid 23 ngõ cụt. |
| 18 | Bãi Săn Trong Sương | Mobs | (3, 1) | Nam: 17; Tây: 19 | Phòng chiến đấu thường thứ hai; tập trung vào quan sát quái trong sương. |
| 19 | Ngã Ba Cổ Thụ | Trung gian | (2, 1) | Đông: 18; Nam: 24; Bắc: 33 | Nhánh bắc tới Raid 33; nhánh nam tiếp tục tuyến ngoằn nghèo tới boss. |
| 20 | Vườn Dược Đầm Lầy | Tài nguyên | (5, 2) | Bắc: 39; Nam: 12 | Bãi tài nguyên chính; đi nam về 12 hoặc bắc qua Raid 39, NPC 42 tới 16. Đã đổi cửa tây thành cửa bắc. |
| 21 | Lều Ếch Phù Thủy | NPC / Shop | (5, 5) | Đông: 38; Nam: 41 | NPC / Shop khu phía nam; đi đông qua 38 về 13 hoặc nam qua Raid 41, đoạn nối 40 về 22. Đã đổi hướng hai cửa. |
| 22 | Đường Vòng Rêu Xanh | Trung gian | (4, 5) | Nam: 40; Bắc: 14 | Nối đoạn trung gian 40 về Gimmick 14, hoàn thành vòng phía nam. Đã đổi cửa đông thành cửa nam. |
| 23 | Raid Ao Độc | Raid | (3, 3) | Bắc: 17 | Raid ngõ cụt của khu giữa; quay lại Ngã Rẽ Sương Đặc khi hoàn thành. |
| 24 | Dốc Rễ Quanh Co | Gimmick | (2, 2) | Bắc: 19; Tây: 25 | Sương dày che khúc ngoặt và đường ra phía tây; lần theo rễ cây làm mốc, đối chiếu minimap để tìm đường đi tiếp. |
| 25 | Cầu Gỗ Lạc Hướng | Quiz | (1, 2) | Đông: 24; Nam: 26 | Quiz mở đường qua đầm, nằm trước checkpoint cuối. |
| 26 | Trại Rễ Cuối | Checkpoint | (1, 3) | Bắc: 25; Tây: 27 | Checkpoint 3; chuẩn bị cho cụm cuối, đường tới boss còn nhiều lần đổi hướng. |
| 27 | Bờ Tây Sương Mù | Trung gian | (0, 3) | Đông: 26; Tây: 43 | Từ checkpoint 26 đi tây qua Raid 43; tuyến mới ngoặt xuống 44 rồi về Gimmick 28. Đã đổi cửa nam thành cửa tây. |
| 28 | Khúc Quanh Đước Đen | Gimmick | (0, 4) | Tây: 44; Đông: 29 | Sương và bùn ở khúc ngoặt cuối; từ đoạn nối 44 đi đông tới Quiz 29. Đã đổi cửa bắc thành cửa tây. |
| 29 | Mê Lộ Rễ Cây | Quiz | (1, 4) | Tây: 28; Nam: 30 | Quiz cuối về tìm lối qua rễ và sương; lối tiếp tục nằm phía nam. |
| 30 | Ngã Ba Vũng Tĩnh | Trung gian | (1, 5) | Bắc: 29; Tây: 31; Đông: 32 | Rẽ tây tiến boss hoặc rẽ đông khám phá kho báu 32. |
| 31 | Lối Vào Tâm Đầm | Trung gian | (0, 5) | Đông: 30; Nam: 34 | Ngoặt từ tây xuống nam để vào boss; có khoảng chuẩn bị trước cửa. |
| 32 | Kho Báu Đầm Sâu | Secret | (2, 5) | Tây: 30 | Kho báu ẩn cuối nhánh phía đông của 30; quay lại để đi tới boss. |
| 33 | Raid Cổ Thụ Độc | Raid | (2, 0) | Nam: 19 | Raid ngõ cụt của khu tây; phần thưởng khám phá tùy chọn. |
| 34 | Tâm Đầm Cổ Thụ | Boss | (0, 6) | Bắc: 31 | Boss cuối vùng; phòng cuối nhánh ở góc tây nam, tên boss chưa chốt. |
| 35 | Raid Bãi Lau Ngập | Raid | (8, 4) | Bắc: 02; Tây: 36 | Raid đi xuyên hai cửa; dự kiến đánh hết quái để nhận một rương thưởng, theo kiểu Coral Valley. Chưa dựng gameplay. |
| 36 | Lối Bờ Lau | Trung gian | (7, 4) | Đông: 35; Bắc: 09 | Đoạn nối sau Raid 35, tạo khoảng di chuyển trước phòng tiếp theo. |
| 37 | Raid Bến Nấm Độc | Raid | (6, 4) | Tây: 13; Nam: 38 | Raid đi xuyên hai cửa; dự kiến đánh hết quái để nhận một rương thưởng, theo kiểu Coral Valley. Chưa dựng gameplay. |
| 38 | Bờ Nước Lặng | Trung gian | (6, 5) | Bắc: 37; Tây: 21 | Đoạn nối sau Raid 37, tạo khoảng di chuyển trước phòng tiếp theo. |
| 39 | Raid Vườn Rễ Siết | Raid | (5, 1) | Nam: 20; Tây: 42 | Raid đi xuyên hai cửa; nối tài nguyên 20 với NPC 42. Dự kiến dọn hết quái nhận một rương thưởng, chưa dựng gameplay. |
| 40 | Bờ Rêu Vòng | Trung gian | (4, 6) | Đông: 41; Bắc: 22 | Phòng trung gian đổi vị trí với NPC 42; nối Raid 41 về 22, giãn nhịp trong vòng phía nam. |
| 41 | Raid Đầm Rêu Cổ | Raid | (5, 6) | Bắc: 21; Tây: 40 | Raid đi xuyên hai cửa; dự kiến đánh hết quái để nhận một rương thưởng, theo kiểu Coral Valley. Chưa dựng gameplay. |
| 42 | Lều Người Hái Thuốc | NPC / Shop | (4, 1) | Đông: 39; Nam: 16 | NPC thứ hai ở cụm phía bắc, giữa Raid 39 và ngã ba 16; cách NPC 21 ít nhất 7 lần chuyển phòng. Nhân vật và chức năng chưa chốt. |
| 43 | Raid Bãi Đước Đổ | Raid | (-1, 3) | Đông: 27; Nam: 44 | Raid đi xuyên hai cửa; dự kiến đánh hết quái để nhận một rương thưởng, theo kiểu Coral Valley. Chưa dựng gameplay. |
| 44 | Bờ Đước Ngoài | Trung gian | (-1, 4) | Bắc: 43; Đông: 28 | Đoạn nối sau Raid 43, tạo khoảng di chuyển trước phòng tiếp theo. |

### Kiểm tra sơ đồ V2

- Đủ **45 phòng**: 17 trung gian và 28 đặc thù; thêm 10 phòng và đổi trung gian 07 thành Secret.
- Tất cả phòng tới được từ 00; **46 liên kết nội vùng hai chiều**, hai vòng độc lập.
- Năm Raid mới đều có hai cửa; không có kết nối trực tiếp giữa Mobs, Raid hoặc Boss.
- Chỉ 07, 10, 11, 23, 32, 33, 34 có một lối; phòng cuối nhánh mới là Secret 07.
- Hai NPC ở hai cụm khác nhau, không sát ô; đường ngắn nhất giữa chúng dài 7 liên kết.
- Mọi liên kết đi ngang hoặc dọc giữa hai ô kề nhau; không trùng ô hay cắt đường.
- Đã đối chiếu bảng phòng, đường nối SVG và 45 scene V2; kiểm tra chuyển phòng thực tế
  và kết quả chạy Godot được ghi tại phần triển khai bên dưới.

## Scene khung V2 đã triển khai

Các scene trong `world/biomes/misty_swamp/map/` kế thừa trực tiếp base Misty.
`open_exits`, `destination_scene` và `destination_trigger_id` khớp bảng layout;
cửa đến là hướng đối diện. Tên và loại phòng ghi trong `editor_description`.
Phòng mới và Secret 07 có thêm metadata `room_role` để tra trong Inspector.

| Base | Phòng | Vai trò |
| --- | --- | --- |
| Medium | 07, 10, 11, 23, 32, 33, 34 | Bảy phòng cuối nhánh: Secret, Raid hoặc Boss. |
| Ngang | 01 | Hai cửa đông / tây. |
| Dọc | 22 | Hai cửa bắc / nam. |
| Large | 00, 02, 03, 04, 05, 06, 08, 09, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 24, 25, 26, 27, 28, 29, 30, 31, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44 | Phòng nhiều cửa, đi xuyên hoặc lối ngoặt. |

Tổng cộng **7 Medium, 1 ngang, 1 dọc và 36 Large**.
Phòng ngang là 01, phòng dọc là 22; Quiz 15 dùng Large.
Các checkpoint 00 / 08 / 26 tiếp tục bật `safe_room`.
Phòng 00 giữ nguyên lửa trại, điểm tele và kết nối Hub; 08 / 26 còn chờ đặt lửa trại.
Phòng 02 đã dọn toàn bộ cây, nhóm Scenery và va chạm rừng thử nghiệm để vẽ lại vùng cây.
Giữ nền Large và ba cửa bắc / đông / nam; `BaseRoom` cập nhật cửa theo `open_exits`.

Ground của 07 dùng bản Medium mẫu 1; 09 dùng Large mẫu 2.
Mười phòng mới dùng ground Large có biến thể cố định, không random khi vào phòng.
Bảng phân bổ đầy đủ nằm trong [art direction](../art/misty_swamp_art_direction.md).

Cửa đông 00 vẫn nối hai chiều với `gate_swamp` ở
`world/biomes/hub/map/castaway_cove.tscn`; cần sửa trụ cỏ tại Hub để mở cổng.
Tele `built.swamp_waystone` và scene tương thích save cũ
`world/biomes/swamp/map/checkpoint.tscn` vẫn dẫn tới 00.
Các nhánh Secret hiện đi được bình thường; cơ chế phát hiện/mở lối chưa dựng.

Đã đối chiếu tĩnh đủ 45 scene, 92 chiều kết nối nội vùng, ID cửa đối diện,
mask cửa mở và đường dẫn resource.

Kiểm tra ngày **2026-12-04** bằng Godot **4.7.2 Standard**:

- Import project headless: mã thoát 0, không có `ERROR:` / `SCRIPT ERROR:`;
  editor còn cảnh báo hai ObjectDB instance chưa giải phóng khi thoát.
- Chạy headless `--quit-after 3` cho **21 scene đã sửa hoặc thêm**:
  02, 07, 08, 09, 13, 16, 20, 21, 22, 27, 28 và 35–44.
  Cả 21 thoát mã 0, không có lỗi script/resource.
- Dữ liệu người dùng và log kiểm tra đặt tại `.cache_local/misty_v2_validation/`
  bằng biến môi trường `APPDATA` và tham số `--log-file`.
- Chưa kiểm tra trực quan trong renderer thật hoặc đi thử toàn bộ cửa V2;
  đối chiếu 92 chiều nối ở trên là kiểm tra file, không phải lượt chuyển phòng thực tế.
