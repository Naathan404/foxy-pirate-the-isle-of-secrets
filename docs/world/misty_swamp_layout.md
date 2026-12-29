# Bố cục Misty Swamp

Layout **V2 có 45 phòng**, gồm **16 trung gian và 29 đặc thù**. ID hiện tại xếp theo
loại phòng; bảng lối nối có cột số cũ để đối chiếu tài liệu và bản thiết kế trước khi đánh số lại.
Cửa nối đã đổi ngày 18/12, 24/12 và 25/12/2026 (mục [Đổi thứ tự 25/12/2026](#đổi-thứ-tự-25122026)).
Bảng lối nối bên dưới là bản đang chạy trong game.

Scene khung dùng ID từ `room_00.tscn` đến `room_44.tscn`. NPC, đội hình quái,
cơ chế Raid, rương và cách mở lối Secret chưa được dựng trong các phòng này.
Cốt truyện của vùng và từng khu: [cốt truyện Misty Swamp](../lore/FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md).
Cơ chế vùng xem [thiết kế màn chơi](level_design.md#33-misty-swamp-mộc).
Ground và cảnh quan xem [art direction Misty Swamp](../art/misty_swamp_art_direction.md).

## Mục tiêu khám phá và sử dụng minimap

Giữ cảm giác mê cung nhẹ, hướng khám phá từ phải sang trái, bốn checkpoint
00 / 01 / 02 / 03 và boss 05 ở phía tây nam. Các nhánh có thể hội lại thành vòng hoặc
kết thúc tại Raid, Secret và Boss; người chơi dùng minimap để nhớ đường.
Chỉ các phòng có đường nối trên sơ đồ mới thông nhau, kể cả khi nằm sát nhau.

## Phân bổ phòng đã chốt

| Loại phòng | Số lượng | ID |
| --- | ---: | --- |
| Campfire / Checkpoint | 4 | 00–03 |
| Materials / Tài nguyên | 2 | 04, 44 |
| Boss | 1 | 05 |
| NPC / Shop | 2 | 06–07 |
| Secret / Kho báu | 3 | 08–10 |
| Gimmick / Bùn lầy và sương mù | 4 | 11–14 |
| Quiz / Thử thách | 4 | 15–18 |
| Mobs | 2 | 19–20 |
| Raid cuối nhánh | 3 | 21–23 |
| Raid đi xuyên | 5 | 24–28 |
| Trung gian | 15 | 29–43 |
| **Tổng** | 45 | 00–44 |

## Raid đi xuyên và phần mở rộng

- Raid cuối nhánh gồm **21, 22, 23**.
- Raid đi xuyên gồm **24–28**. Mỗi phòng có hai cửa. Dự kiến dọn hết quái để mở cửa và nhận
  một rương, theo kiểu phòng Raid Coral Valley. Đội hình, số đợt và vật phẩm chưa chốt.
- **07 — Lều Người Hái Thuốc** hiện là phòng trung gian phía bắc. **06 — Lều Ếch Phù Thủy** là phòng thứ tư tính từ Hub, nơi Foxy gặp Bà Croak.
- Secret **08 — Hốc Đước Phát Sáng** chỉ nối với Quiz **15**, là nhánh kho báu tùy chọn.

| Raid | Tuyến kết nối hiện tại |
| --- | --- |
| 24 | 11 ↔ **24 Raid** ↔ **43 Trung gian** ↔ 38 |
| 25 | 34 ↔ **25 Raid** ↔ **42 Trung gian** ↔ 32 |
| 26 | 04 ↔ **26 Raid** ↔ **07 NPC / Shop** ↔ 35 |
| 27 | 06 ↔ **27 Raid** ↔ **42 Trung gian** ↔ 32 |
| 28 | 39 ↔ **28 Raid** ↔ **44 Tài nguyên** ↔ 14 |

### Cơ chế của năm phòng Raid đã dựng

| Phòng | Cơ chế hiện tại |
| --- | --- |
| 21 — Gốc Cây Rỗng | Raid gọi bằng trụ ở giữa phòng. Phòng chỉ có cửa nam: chém trụ thì cổng đá chặn cửa. Đợt 1 (phục kích) gồm 4 Nấm và 2 Dây Leo: ba Nấm trồi quanh Foxy, phần còn lại trồi trên đất khô phía sau. Đợt 2 (trùm) gồm 2 Nấm tinh anh ở gốc cây, sau đó 2 Nấm, 1 Dây Leo và 1 Dây Leo tinh anh vây Foxy. Rương xuất hiện khi dọn xong đợt hai. Bùn phủ khoảng 80% sàn và ba Bông Bật Gió cho phép lội bùn, lướt bình thường trong 6 giây. |
| 24 — Bãi Lau Ngập | Raid gọi bằng trụ ở giữa phòng. Vừa vào, cổng đá chặn cửa còn lại (bắc hoặc tây); chém trụ thì chặn nốt cửa vừa vào. Đợt 1: 3 Nấm, 2 Dây Leo. Đợt 2: 3 Nấm, 1 Dây Leo tinh anh. Đợt 3: 2 Nấm, 2 Dây Leo, 1 Nấm tinh anh. Đợt 4 (trùm): 1 Nấm tinh anh, 1 Dây Leo tinh anh, 3 Nấm. Ba đợt đầu mỗi đợt trồi hai quan tài, cứ 5 giây mỗi cái đẻ thêm một quái tới khi bị đập vỡ (10 HP). Dọn sạch quái và quan tài của từng đợt để sang đợt kế và nhận rương sau đợt cuối. Bốn mảng bùn chừa lối khô giữa cửa bắc và cửa tây. |
| 25 — Bến Nấm Độc | Raid gọi bằng trụ cạnh Hạt Soi Sáng, trụ tự làm tan sương quanh nó. Vừa vào, cổng đá chặn cửa còn lại (tây hoặc nam); chém trụ thì chặn nốt cửa vừa vào. Đợt 1 gồm 1 Nấm tinh anh giữa phòng, 3 Nấm từ ba phía và 1 Đom Đóm. Đợt 2 (trùm) gồm 1 Nấm tinh anh và 3 Nấm, sau đó 3 Đom Đóm lao vào Foxy. Không có Dây Leo: quái phải di chuyển thì hai chuông mới có việc. Rương xuất hiện sau đợt cuối. Ba Đèn Soi Sương và Hạt Soi Sáng giúp nhìn trong sương dày. |
| 26 — Vườn Rễ Siết | Chém Trụ Đồng Bộ ở khoảng đất khô phía nam để bắt đầu năm đợt. Đợt 1 có 2 Nấm và 1 Dây Leo. Đợt 2 có 1 Nấm và 2 Dây Leo. Đợt 3 có 3 Dây Leo. Đợt 4 có 1 Nấm tinh anh. Đợt 5 có 2 Dây Leo tinh anh. Quái sinh trên đất khô, đợt sau chờ dọn hết đợt trước và rương xuất hiện sau đợt cuối. |
| 27 — Đầm Rêu Cổ | Bảo vệ Trụ Hộ Mệnh 25 HP trong 60 giây. Chém trụ thì cổng đá chặn hai cửa. Chín đợt Nấm và Dây Leo thường tiến vào từ bốn hướng. Đợt đầu xuất hiện khi bật trụ, các đợt sau cách nhau 6 giây. Bốn đèn soi lối quái tiến vào và một đèn soi khu vực gần trụ. |

Phòng 21 và 24–27 đã có đợt quái.

Phòng 21, 24, 25 và 26 là Raid gọi bằng trụ có cổng đá: vừa vào, mọi cửa trừ cửa Foxy đi qua đã bị
đá chặn, nên có thể quay lui hoặc đánh. Chém trụ thì cửa vừa vào cũng đóng. Dọn đợt cuối thì
rương xuất hiện; **mở rương thì mọi cổng mới chìm xuống**, và các lần vào sau không còn chặn. Cả tám phòng
Raid (19, 21, 24–28, 36) theo luật này từ 27/12/2026. Vào phòng hiện thẻ tên kèm
lời chỉ dẫn, thẻ này thôi hiện sau khi dọn. Ở phòng 27, chém trụ thì đá chặn hai cửa và
chỉ hạ khi mở rương.
Nếu Foxy chết, lượt raid kết thúc theo luồng hồi sinh ở lửa trại. Ở phòng 27, nếu trụ vỡ
trong khi Foxy còn sống, cửa mở lại. Khi trụ hồi, chém trụ để thử tiếp sẽ khóa cửa lần nữa.

Phòng 24 và 42 dựng theo dạng Đầm Cỏ Ngập: phần lớn đất trống ngập nước nông, lau sậy mọc dày
quanh bờ. Đường giữa các cửa vẫn khô; nước không làm chậm Foxy.

Mọi phòng có bùn đều có Bông Bật Gió (`SpeedPlants`) trên đất khô trước bãi bùn, thường mỗi cửa một
bông. Khi còn gió, Foxy chạy nhanh hơn 30%, không bị bùn hay quái làm chậm. Phòng 11, 12, 16, 33, 34 cho 6 giây, 24 cho 9 giây, 26 cho 10 giây; bông mọc lại sau 12 giây.

## Thẻ tên phòng

Phòng đặc biệt hiện thẻ tên mỗi lần Foxy vào (`Announcement`, `ui/room_banner/room_announcement.gd`;
chữ EN/VI trong `gameplay_en.tres` / `gameplay_vi.tres`): 00, 01 (Checkpoint, vàng), 08, 09 (Secret,
xanh ngọc, nói mục tiêu mở rương), 15 (Quiz, xanh lá, nói mục tiêu), 19 (Mobs, cảnh báo đỏ), 21, 24, 25
(Raid, cảnh báo đỏ, thôi hiện sau khi dọn), 04 (Tài nguyên, xanh lá), 26, 27 (Raid, cảnh báo
đỏ, thôi hiện sau khi dọn) và 34 (có rương thử thách, vàng, thôi hiện sau khi nhận). Các phòng
trung gian khác không có thẻ. 06 và 07 chưa có thẻ vì chưa chốt NPC và lều.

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
| 11 — Ngã Ba Lau Sậy | Sương nhẹ che hai hướng rẽ bắc / nam; dùng mốc lau sậy và minimap để chọn đường. | Làm quen định hướng khi tầm nhìn giảm. |
| 12 — Bìa Rừng Rễ Chằng | Dải bùn xen rễ và bờ khô nối ba cửa; dùng `MudZone` làm chậm và khóa Dash. | Chọn tuyến đi qua địa hình, tránh phụ thuộc Dash. |
| 13 — Dốc Rễ Quanh Co | Sương trôi theo Foxy che kín quái; thắp trụ thì sương quanh trụ tan 10 giây. | Chọn chỗ đánh: dụ quái về cạnh trụ sáng. |
| 14 — Khúc Quanh Đước Đen | Bùn lầy trong sương ở khúc ngoặt; quan sát bờ khô để tới cửa đông. | Kết hợp đọc đường và chọn địa hình trước cụm cuối. |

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
3. **Ở ngoại ô, không có hai phòng lấy chiến đấu làm nội dung chính nối trực tiếp với nhau.**
   Trong thành phố người dùng chọn đánh nhiều hơn (25/12/2026), nên 36–20, 36–22, 39–28 và
   14–18 được phép liền nhau.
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

Các phòng thêm trong đợt mở rộng V2 mang dấu **MỚI** trên sơ đồ. Bảng dưới khớp kết nối
đã lưu trong các scene V2. Tọa độ dùng x sang đông, y xuống nam;
các lối nội vùng đều hai chiều. Lối Secret vẫn cần cơ chế phát hiện/mở lối ở bước sau.

### Điểm vào và tuyến boss

- **00 — Bến Rừng Sương:** checkpoint đầu, sau phòng đánh mở màn 29 (cửa đông của 29 về Hub).
- **01 — Trại Đước Già:** checkpoint giữa, nối Rừng nấm với khu giữa.
- **35 — Ngã Ba Đom Đóm:** cổng thành phố, có lửa trại; Đèn Sao chặn cửa tây, lối duy nhất vào trong.
- **02 — Trại Rễ Cuối:** checkpoint giữa thành phố, trước chặng cuối.
- **03 — Lối Vào Tâm Đầm:** checkpoint cuối, có sạp Silas, ngay trước cửa boss.
- **05 — Tâm Đầm Cổ Thụ:** Boss **Seraphina, the Venomous** ở cuối nhánh tây nam (nền Large).
  Vào sâu trong sân thì cổng đá trồi lên chặn cầu bắc; hạ boss thì cổng chìm và rương rơi giữa sân.

Đường chính từ Hub tới boss (**25 phòng**):

`29 → 00 → 30 → 06 → 27 → 42 → 32 → 01 → 33 → 16 → 35 → 36 → 20 → 37 → 13 → 17 → 02 → 39 → 28 → 44 → 14 → 18 → 40 → 03 → 05`.

Đường chính đi qua mảnh 27 và cổng thành phố 35. Mảnh 12 và 24 nằm trên vòng nam, mảnh 15 nằm trên
vòng bắc; cả hai vòng đều quay về trước cổng.

Từ checkpoint 02 tới boss: `02 → 39 → 28 → 44 → 14 → 18 → 40 → 03 → 05`.
Raid 28 nằm trên tuyến cuối; phòng 03 là điểm nghỉ và lưu trước khi vào boss.

### Nội dung phụ của ngoại ô: bù nhìn đi lạc (phòng 15 và 31)

Không bắt buộc, không ghi vào nhật ký nhiệm vụ. Code ở `world/gimmick/straw_hat/`.

- **Phòng 15:** bù nhìn đứng im cạnh mũ rơm. Foxy nhặt mũ thì nó đuổi theo đòi lại.
- **Luật nhìn:** nó ở nửa vòng (180°) trước mặt Foxy thì đứng im, ở nửa sau lưng thì nhảy tới (6 m/s,
  Foxy chạy 10 m/s). Áp sát lưng thì giơ tay 0,6 giây rồi đánh 1 máu và nghỉ 3 giây; quay lại kịp
  thì hủy đòn. Foxy chém thì nó lùi, không hạ được. Foxy nấp trong đụn rơm thì nó mất dấu.
- **Quái:** nó không dụ quái và quái không để ý nó. Con nào vào tầm tay (1,7 m) thì nó đánh 2,5 máu,
  kể cả khi Foxy đang nhìn nó.
- **Phòng 31:** chỉ tính khi mang mũ vào thẳng từ phòng 15. Vào sâu trong phòng thì cổng đá chặn hai
  cửa; quái cũ còn thì đánh đám đó, đã dọn rồi thì trồi 4 Nấm và 1 Dây Leo. Dọn sạch thì cổng mở và
  treo được mũ lên cọc. Treo xong: rương 100 vàng, bù nhìn đứng gác, quái không trở lại phòng 31.
- **Rời đường hoặc chết:** mũ và bù nhìn về phòng 15. Save chỉ nhớ cờ `misty_straw_hat_hung` và
  `misty_straw_hat_reward_earned`.

### Pico báo tin cho hai nhiệm vụ phụ

`PicoMistyErrands`. Nhiệm vụ chỉ mở sau khi Pico nói xong, một lần. Phòng còn quái, đang khóa hoặc Raid
chưa xong thì Pico chờ; Foxy rời đi thì Pico xuống ở phòng yên tiếp theo.

- **Thủy thủ, tới xuồng (11) trước:** bấm "Xem thử" thì Pico bay xuống, bản đồ khoanh vàng chỗ ba người.
- **Thủy thủ, gặp bóng người trước:** nút là "Hỏi chuyện". Pico xuống, bản đồ chỉ khoanh chỗ xuồng. Tới
  đó bấm "Xem thử" thì hiện thêm chỗ những người còn lại.
- **Đèn đợi khách:** Pico xuống sau chiếc đèn đầu tiên. Bản đồ không khoanh gì, người chơi tự tìm.

### Nhiệm vụ phụ của ngoại ô: chuyến thuyền cuối

Không bắt buộc. Code ở `world/gimmick/last_boat/`; hình thủy thủ vẽ riêng dáng đi (27/12/2026),
xuồng và cảnh cả nhóm kéo xuồng tách từ `misty_ghost_haulers`.

| Thủy thủ | Phòng | Hiện ra khi |
| --- | --- | --- |
| Đội mũ rộng vành | 42 | Hạ hết quái |
| Quấn khăn | 34 | Hạ hết quái |
| Đội mũ ba góc | 41 | Có sẵn (phòng này cần cung, nên không bắt giải trụ) |

"Chỉ đường về xuồng" thì thủy thủ tan vào sương, rồi đứng bên chiếc xuồng ở phòng 11 (`LastBoat`). Đủ ba
người và Foxy lại gần thì cả nhóm kéo xuồng vào sương, để lại rương 100 vàng. Phòng 11 ở ngay trên mảnh sao của phòng 24.

Lúc chưa được gọi, thủy thủ đi lang thang quanh chỗ đặt (`MistWander`, tối đa
7 m), tránh cây và bờ nước, dừng lại khi Foxy tới gần.

### Nhiệm vụ phụ của thành phố: Đèn đợi khách

Không bắt buộc, chỉ kể chuyện, boss không phụ thuộc vào nhiệm vụ này. Code ở `world/gimmick/guest_lantern/`.
Một gia đình treo đèn khắp phố để đợi vị khách từng ở nhờ. Foxy thắp lại từng chiếc, theo thứ tự nào cũng
được; mỗi chiếc cho xem một ký ức ngắn rồi sáng mãi.

| Đèn | Phòng | Ký ức |
| --- | --- | --- |
| `meal` | 37 | Người mẹ mời khách ngồi ăn |
| `story` | 08 | Khách kể chuyện cho đứa bé |
| `farewell` | 21 | Người mẹ rủ khách cùng đi, khách từ chối |
| `boat` | 44 | Xuồng sắp đi, người mẹ xin đợi thêm một đêm |
| `hanging` | 10 | Mẹ con treo chiếc đèn xa nhất; về sau có giọng khách vọng lại |
| `home` | 02 | Bên nôi, chỉ thắp được khi đủ năm đèn kia. Cả nhà chừa một chỗ trống. Rương 100 vàng |

- Phòng còn quái, đang khóa hoặc Raid chưa xong thì chưa thắp được.
- Khách luôn mang tên "???" và chỉ là bóng đen không thấy mặt. Không ai nói tên, Foxy và Pico không đoán.
- Gục giữa ký ức thì chưa tính, đèn tắt lại.
- Đang dùng hình tạm: đèn lồng của phòng 35, bóng dân phố của phòng 37, bóng khách là tượng áo choàng tô đen.

### Vòng khám phá và nhánh cụt

- **Ngoại ô** (25 phòng): vòng bắc `06 → 19 → 31 → 15 → 26 → 04 → 33`, vòng nam
  `33 → 34 → 11 → 24 → 43 → 38 → 12 → 16`; từ 25 cũng xuống được 41 rồi 11. Chợ đen 09 rẽ bắc từ 01.
- **Thành phố** (20 phòng): 36 rẽ nam qua Raid 22 tới Secret 08; 20 rẽ đông sang chợ 07; 17 rẽ bắc
  tới Raid 21; 02 rẽ đông sang chợ 23.
- Raid cuối nhánh: **21**; Secret cuối nhánh: **08, 10**; chợ cuối nhánh: **07, 09, 23**; Boss: **05**.

### Danh sách phòng và lối nối V2

| Phòng | Tên tạm | Loại | Ô (x, y) | Lối nối | Vai trò / ghi chú | Số cũ |
| --- | --- | --- | --- | --- | --- | --- |
| 00 | Bến Rừng Sương | Checkpoint | (10, 3) | Tây: 30; Đông: 29 | Checkpoint 1, lửa trại đầu tiên của Misty, chỉ tới được sau phòng đánh 29. Không quái, có trạm dịch chuyển. | 00 |
| 01 | Trại Đước Già | Checkpoint | (6, 3) | Bắc: 09; Đông: 32; Tây: 33 | Lửa trại gần giữa phòng và trạm dịch chuyển dùng chung cấu hình với checkpoint 00 để về Castaway Cove. | 08 |
| 02 | Trại Rễ Cuối | Checkpoint | (1, 3) | Tây: 39; Đông: 23; Bắc: 17 | Checkpoint 3, trước chặng cuối tới boss. Chiếc nôi và chiếc đèn cuối của Đèn đợi khách ở đây. Cửa đông (đèn tím) sang chợ đen 23. | 26 |
| 03 | Lối Vào Tâm Đầm | Checkpoint | (0, 5) | Đông: 40; Bắc: 14; Nam: 05 | Checkpoint 4, ngay trước boss: lửa trại và sạp Silas. Cửa nam xuống 05 luôn mở. | 31 |
| 04 | Vườn Dược Đầm Lầy | Tài nguyên | (5, 2) | Bắc: 26; Nam: 33 | Bãi tài nguyên với 5 cây đước lấy gỗ và 7 cục đá, thêm ba bụi cây thẹn phải đứng yên mới hái được. Đi nam về 33 hoặc bắc qua Raid 26. | 20 |
| 05 | Tâm Đầm Cổ Thụ | Boss | (0, 6) | Bắc: 03 | Boss cuối vùng (**Seraphina, the Venomous**); phòng cuối nhánh ở góc tây nam, nền Large. | 34 |
| 06 | Lều Ếch Phù Thủy | NPC / Shop | (8, 3) | Đông: 30; Bắc: 19; Nam: 27 | Phòng thứ tư tính từ Hub, mọi đường vào đầm đều đi qua. Lần đầu tới, Bà Croak (`MadameCroak`) tự gọi Foxy lại nói chuyện. Có lửa trại. | 21 |
| 07 | Chợ Đèn Tím | Silas | (4, 1) | Tây: 20 | Chợ đen của Silas giữa xóm phai màu. Không quái, không lửa trại. Giàn chai gõ ra nhạc, chơi trọn một điệu được 10 vàng. | 42 |
| 08 | Hốc Đước Phát Sáng | Secret | (3, 4) | Bắc: 22 | Hai Nấm tinh anh và một Dây Leo tinh anh đang ngủ: lách qua cành khô để đánh lén, hoặc đánh thẳng. Hạ hết để hiện rương Blueprint Hellfire Blunderbuss, 20–30 vàng và 1 đá nguyền. | 07 |
| 09 | Chợ Thuyền Mắc Cạn | Silas | (6, 2) | Nam: 01 | Chợ đen đầu tiên của Misty, ngay phía bắc lửa trại 01. Vòng đèn quay ăn vàng (4, 6, 10). Blueprint Blood Staff của phòng cũ dời sang rương 28. Sau khi đọc bia ở 35, Silas bán tin về mảnh Đèn Sao, 75 vàng một tin. | 11 |
| 10 | Kho Báu Đầm Sâu | Secret | (2, 5) | Tây: 40 | Kho báu ẩn cuối nhánh phía đông của 40; quay lại để đi tới boss. | 32 |
| 11 | Ngã Ba Lau Sậy | Gimmick | (5, 5) | Đông: 41; Bắc: 34; Nam: 24 | Sương mù nhẹ ở đầu Nghĩa địa: vào từ làng nhà sàn (34) hoặc từ 41, đi nam xuống Raid 24. Bốn Nấm và sáu hố tay bùn; không có bãi bùn nào khác để khỏi lẫn (29/12/2026). Rương 20–35 vàng giấu trong vòng lau ở góc tây, xa cả ba cửa. | 02 |
| 12 | Bìa Rừng Rễ Chằng | Gimmick | (4, 4) | Đông: 34; Bắc: 16; Nam: 38 | Các dải bùn xen rễ và bờ khô giữa ba cửa; chọn tuyến vượt bùn. Dùng `MudZone` làm chậm và khóa Dash. | 14 |
| 13 | Dốc Rễ Quanh Co | Mobs | (2, 2) | Bắc: 37; Tây: 17 | Quái nấp trong sương bám theo Foxy; thắp trụ để tan sương quanh đó. Hạ 2 Nấm, 1 Nấm tinh anh, 2 Dây Leo để nhận rương. | 24 |
| 14 | Khúc Quanh Đước Đen | Gimmick | (0, 4) | Tây: 44; Đông: 18; Bắc: 39; Nam: 03 | Sương và bùn ở khúc ngoặt cuối; từ đoạn nối 44 đi đông tới Quiz 18. Hạ hết 5 quái để nhận rương. Đã đổi cửa bắc thành cửa tây. | 28 |
| 15 | Cầu Rễ Đứt | Quiz | (6, 1) | Đông: 31; Tây: 26 | Đòn của Foxy và đòn quái đều làm Trụ Duy Trì sáng trong 1,5 giây. Khi cả bốn trụ cùng sáng, bệ [mảnh Đèn Sao](../systems/misty_star_lantern.md) trồi lên ở phía nam. | 06 |
| 16 | Lối Bùn Đổi Nhịp | Quiz | (4, 3) | Nam: 12; Bắc: 35; Đông: 33 | Ba khu đất cách nhau bởi nước, đi bằng hố chui và cầu nâng. Đánh đủ bốn tượng chim theo thứ tự nước phun thì cầu nam nổi; qua cầu thắp hai Trụ Duy Trì để nhận rương. Hai Nấm ở dải giữa. | 15 |
| 17 | Cầu Gỗ Lạc Hướng | Quiz | (1, 2) | Bắc: 21; Đông: 13; Nam: 02 | Quiz mở đường qua đầm tới checkpoint 02. | 25 |
| 18 | Mê Lộ Rễ Cây | Mobs | (1, 4) | Tây: 14; Nam: 40 | Đánh giữa các khe máu; lăn đá đè quái hoặc bịt khe cho máu ngừng chảy. Hạ 2 Nấm, 1 Nấm tinh anh, 1 Dây Leo, 1 Dây Leo tinh anh để nhận rương. | 29 |
| 19 | Bãi Phục Kích | Raid | (8, 1) | Nam: 06; Tây: 31 | Ba vũng bùn nhỏ, hai Bông Bật Gió và ba Bầu Nổ. Raid bị động ba đợt nối liền nhau: đi vào sân là đá chặn hai cửa, dọn hết thì rương hiện giữa sân, mở rương thì đá hạ. Ba bù nhìn thỉnh thoảng tự quay để dụ quái. Đợt 1: 2 Nấm, 1 Dây Leo · Đợt 2: 2 Dây Leo, 1 Nấm tinh anh, 1 Nấm · Đợt 3: 3 Nấm, 1 Dây Leo. | 04 |
| 20 | Bãi Săn Trong Sương | Mobs | (3, 1) | Nam: 36; Tây: 37; Đông: 07 | Phòng chiến đấu thường thứ hai; quái mờ dần khi ở xa, đánh vại sơn để nhuộm cho lộ ra. Hạ hết để nhận rương. | 18 |
| 21 | Raid Gốc Cây Rỗng | Raid | (1, 1) | Nam: 17 | Sương nền và bùn phủ khoảng 80% nền. Ba Bông Bật Gió nằm ở các khoảng trống nhỏ, hai trên đất khô và một dưới nước nông. Mỗi cây cho vài giây chạy nhanh hơn 30%, qua bùn không bị chậm. Ba tổ ong đánh vỡ thì ong đuổi quái. Raid chặn đá hai đợt, rương sau đợt cuối. | 10 |
| 22 | Raid Ao Độc | Mobs | (3, 3) | Bắc: 36; Nam: 08 | Phòng đánh trên nhánh từ 36 xuống Secret 08: đánh thùng để phóng pháo, hạ hết quái để nhận rương. | 23 |
| 23 | Chợ Hốc Rễ | Silas | (2, 3) | Tây: 02 | Chợ đen cuối trước boss. Vỏ ốc thì thầm mẹo đánh Seraphina. Phòng Raid 23 cũ ở (2, 0) đã bỏ ngày 24/12/2026; số phòng dùng lại. | 33 |
| 24 | Raid Bãi Lau Ngập | Raid | (5, 6) | Tây: 43; Bắc: 11 | Sương nền, bốn mảng bùn phủ khoảng 35% nền và lối khô nối hai cửa. Đi sâu vào phòng thì cổng đá chặn hai cửa; đấu bốn đợt quái, đập vỡ quan tài đẻ quái và nhận rương sau đợt cuối. | 35 |
| 25 | Raid Bến Nấm Độc | Raid | (6, 4) | Tây: 34; Đông: 42; Nam: 41 | Sương dày ở khu giao tranh, ba Đèn Soi Sương và một Hạt Soi Sáng ở giữa. Đi sâu vào phòng thì cổng đá chặn hai cửa; đấu hai đợt quái và nhận rương sau đợt cuối. | 37 |
| 26 | Raid Vườn Rễ Siết | Raid | (5, 1) | Nam: 04; Đông: 15 | Bùn phủ khoảng 65% nền, tập trung ở phía bắc. Hai bướu rễ kéo quái lại một chỗ, đánh vào hoặc để tự quất theo nhịp. Chém Trụ Đồng Bộ ở khoảng đất khô phía nam để đấu năm đợt quái và nhận rương sau đợt cuối. | 39 |
| 27 | Raid Đầm Rêu Cổ | Raid | (8, 4) | Tây: 42; Bắc: 06 | Bảo vệ Trụ Hộ Mệnh 25 HP trong 60 giây. Chín đợt Nấm và Dây Leo thường xuất hiện cách nhau 6 giây, bắt đầu ngay khi bật trụ. Trong lượt thủ, trụ chỉ mất máu khi quái đánh. Bốn đèn soi các lối tiến quân. Đèn thứ năm ở tây bắc, cách trụ khoảng 5 m, soi riêng khu vực bảo vệ. | 41 |
| 28 | Raid Bãi Đước Đổ | Raid | (-1, 3) | Đông: 39; Nam: 44 | Raid bị động ba đợt ở bờ bắc; thắng thì cầu nâng lên và rương (có bản vẽ Trượng Huyết) rơi, mở rương thì đá hạ. Trong trận các ổ bùn sủi bọt rồi tay bùn trồi lên nắm chân ai đứng đó. Hai hố chui vẫn nối hai bờ. | 43 |
| 29 | Lối Rừng Ướt | Trung gian | (11, 3) | Tây: 00; Đông: Hub | Phòng đánh mở màn, chưa có lửa trại. Lần đầu từ Hub vào, bóng Seraphina hiện trong sương đuổi Foxy về rồi trườn đi (tên hiện "???"); xong cảnh thì 2 Nấm và 1 Dây Leo mới chui lên ngay trên lối đi. Các lần sau quái có sẵn. Xong trận, Pico tới dạy lội bùn và đánh Bông Bật Gió. Bùn phủ khoảng 60% nền về phía tây; bông mọc lại sau 12 giây. | 01 |
| 30 | Bờ Rễ Nổi | Trung gian | (9, 3) | Đông: 00; Tây: 06 | Phòng thứ ba tính từ Hub, nằm giữa lửa trại 00 và lều bà Croak từ 27/12/2026. Hai cửa luôn mở. Rương xuất hiện sau khi gây 6 sát thương vào Trụ Dồn Lực trong 2,6 giây (hoặc dụ Đom Đóm nổ cạnh trụ) và hạ Đom Đóm cùng Nấm tinh anh. | 03 |
| 31 | Ngã Rẽ Cây Mục | Trung gian | (7, 1) | Đông: 19; Tây: 15 | Trời quang. Hạ 3 Nấm thường và 1 Nấm tinh anh để nhận rương. Mang mũ rơm vào thì có trận bù nhìn khóa phòng; thắng thì rương riêng rơi, mở rương mới mở khóa. | 05 |
| 32 | Đường Ven Đầm | Trung gian | (7, 3) | Tây: 01; Nam: 42 | Sương nhẹ trên lối nối từ Rừng nấm (42) đến checkpoint 01; bầy đom đóm dẫn tới rương giấu ở góc đông nam, quái chặn dọc đường; bỏ đi 5 giây thì bầy về chỗ cũ. | 09 |
| 33 | Ngã Ba Bùn Nâu | Trung gian | (5, 3) | Đông: 01; Nam: 34; Bắc: 04; Tây: 16 | Bốn bãi bùn nhỏ xen giữa các lối rẽ. Hạ 3 Nấm, 1 Nấm tinh anh, 1 Dây Leo thì rương rơi trong vòng hàng cây ở góc tây bắc; chặt một hàng cây để vào. | 12 |
| 34 | Bờ Đầm Phía Nam | Trung gian | (5, 4) | Tây: 12; Đông: 25; Bắc: 33; Nam: 11 | Bùn lầy. Hạ hết Nấm và Dây Leo để nhận rương. Người thủy thủ lạc đứng sẵn trong phòng. | 13 |
| 35 | Ngã Ba Đom Đóm | Cổng / Nghỉ | (4, 2) | Nam: 16; Tây: 36 | Cổng thành phố. Foxy đọc bản đồ khắc trên Đèn Sao ở đây, mở nhiệm vụ tìm bốn mảnh. Sương chặn cửa tây tới khi lắp đủ bốn mảnh vào [Đèn Sao](../systems/misty_star_lantern.md). Có lửa trại. | 16 |
| 36 | Ngã Rẽ Sương Đặc | Raid | (3, 2) | Đông: 35; Bắc: 20; Nam: 22 | Trận chào sân của thành phố: Raid bị động ba đợt, ba đèn phố sáng sẵn, quái dập đèn, Foxy thắp lại. Trò bắn đèn vẫn chơi được. | 17 |
| 37 | Ngã Ba Cổ Thụ | Trung gian | (2, 1) | Đông: 20; Nam: 13 | Lửa trại và ba Trụ Dồn Lực; đi tiếp về nam. Cửa bắc sang 23 cũ đã bỏ. | 19 |
| 38 | Chợ Gầm Cầu Tàu | Silas | (4, 5) | Nam: 43; Bắc: 12 | Chợ đen trên đường vòng phía nam. Không quái, không lửa trại. Trò tráo thùng miễn phí ở phía nam Silas: ba lần thưởng 5, 8, 12 vàng. Sau khi đọc bia ở 35, Silas bán tin về mảnh Đèn Sao, 75 vàng một tin. | 22 |
| 39 | Bờ Tây Sương Mù | Trung gian | (0, 3) | Đông: 02; Tây: 28; Nam: 14 | Từ checkpoint 02 đi tây qua Raid 28; tuyến mới ngoặt xuống 44 rồi về Gimmick 14. Đã đổi cửa nam thành cửa tây. | 27 |
| 40 | Ngã Ba Vũng Tĩnh | Trung gian | (1, 5) | Bắc: 18; Tây: 03; Đông: 10 | Rẽ tây tiến boss hoặc rẽ đông khám phá kho báu 10. | 30 |
| 41 | Lối Bờ Lau | Trung gian | (6, 5) | Tây: 11; Bắc: 25 | Đánh ba Trụ Duy Trì bằng bất kỳ vũ khí hay bùa nào. Mỗi trụ sáng 4,5 giây. Khi cả ba cùng sáng, trụ khóa trạng thái và rương xuất hiện. | 36 |
| 42 | Bờ Nước Lặng | Trung gian | (7, 4) | Tây: 25; Đông: 27; Bắc: 32 | Sương nhẹ. Hạ 1 Dây Leo và 1 Nấm thường để nhận rương (3 quái kia dời vào Raid 27, 19/12/2026). | 38 |
| 43 | Bờ Rêu Vòng | Trung gian | (4, 6) | Đông: 24; Bắc: 38 | Cần câu ở bờ bắc hồ: ba món mỗi lần nghỉ. Phòng trung gian đổi vị trí với NPC 07; nối Raid 27 về 38, giãn nhịp trong vòng phía nam. | 40 |
| 44 | Bờ Đước Ngoài | Tài nguyên | (-1, 4) | Bắc: 28; Đông: 14 | Bãi nguyên liệu nghỉ tay giữa Raid 28 và phòng đánh 14, không có quái: 5 cây đước, 7 đá, 6 dương xỉ. Ba vũng máu dâng theo nhịp; vài tảng đá nằm trong vũng. | 44 |

### Chợ đen của Silas (24/12/2026)

Bốn phòng 09, 07, 38, 23 (theo thứ tự gặp từ Hub). Dựng bằng dạng `cho_den`; đồ của chợ ở
`world/biomes/misty_swamp/objects/market/`. Đèn tím (`silas_sign_lantern.tscn`) đứng cạnh cửa của
mỗi phòng kề: thấy đèn tím là biết sau cửa có Silas. Không đặt lửa trại trong chợ đen.

### Kiểm tra sơ đồ V2

- Đủ **45 phòng**: 16 trung gian và 29 đặc thù; room 08 là Secret và room 03 là checkpoint.
- Tất cả phòng tới được từ 00; **51 liên kết nội vùng hai chiều** (54 trước khi tách ngoại ô và thành phố; bỏ 6, thêm 3).
- Năm Raid mới đều có hai cửa. Ngoại ô không có kết nối trực tiếp giữa Mobs, Raid hoặc Boss;
  trong thành phố có 36–20, 36–22, 39–28 và 14–18 (người dùng chọn thành phố nghiêng về đánh).
- Chỉ 05, 07, 08, 09, 10, 21, 23 có một lối.
- Bỏ phòng 06 thì từ 00 không tới được phòng nào khác, nên ai cũng gặp Bà Croak.
- Bỏ lối 35 – 36 thì không tới được phòng nào trong 20 phòng thành phố, nên Đèn Sao ở 35 chặn đủ; cả bốn mảnh đều nằm trước cổng.
- Mọi liên kết đi ngang hoặc dọc giữa hai ô kề nhau, trừ `06 ↔ 19` đi thẳng qua ô trống (8, 2); không trùng ô hay cắt đường.
- Đã đối chiếu bảng phòng, đường nối SVG và 45 scene; kiểm tra chuyển phòng thực tế
  và kết quả chạy Godot được ghi tại phần triển khai bên dưới.

### Đổi thứ tự 25/12/2026

Người dùng chốt bốn điều; sơ đồ và bảng trên đã theo bản này.

| Yêu cầu | Cách xếp |
| --- | --- |
| Đánh một phòng trước khi có lửa trại đầu tiên, như Coral Valley | Đổi chỗ 00 và 29: Hub → **29** (2 Nấm, 1 Dây Leo) → **00** (lửa trại) |
| Gặp Bà Croak sau 3–4 phòng, bắt buộc | Đổi chỗ khu Rừng nấm (06, 27, 42) với Nghĩa địa (11, 24, 41): **06** là phòng thứ ba |
| Khóa Đèn Sao không đặt trước boss | Đèn và sương rời khỏi **03**; cùng ngày chuyển về cổng thành phố **35** (mục dưới) |
| Trước boss luôn có Silas và lửa trại | Thêm sạp Silas vào **03**, cạnh lửa trại; đèn tím ở cửa tây 40 và cửa nam 14 |

### Tách ngoại ô và thành phố (25/12/2026)

Người dùng chốt chia Misty làm hai phần: ngoại ô 25 phòng và thành phố 20 phòng (khu dân cư cũ).
Muốn vào thành phố phải lắp đủ bốn mảnh vào Đèn Sao ở **35**.

| Thay đổi | Chi tiết |
| --- | --- |
| Cổng | Đèn Sao và sương dời từ 02 về cửa tây **35**, thêm lửa trại ở 35 |
| Bốn mảnh | 27 (Rừng nấm), 12 (Nhà sàn), 24 (Nghĩa địa), **15** (Ruộng). Bỏ mảnh ở 36 và 37 |
| Lối bỏ | 07–26, 07–35, 08–15, 21–31, 16–22, 09–30 |
| Lối thêm | 22 nam – 08 bắc; 17 bắc – 21 nam; 01 bắc – 09 nam |
| Phòng dời | 08 xuống dưới 22; 21 lên trên 17; chợ 09 về phía bắc 01, cách chợ 38 năm cửa |
| Thành phố | 36, 22, 08, 20, 07, 37, 13, 17, 21, 02, 23, 39, 28, 44, 14, 18, 40, 10, 03, 05 |

### Thành phố nghiêng về đánh (25/12/2026)

Ngoại ô cân bằng đánh và đố; thành phố có **9 phòng đánh** (36, 22, 20, 13, 21, 39, 28, 14, 18) và
**3 phòng đố** (17, 37, 40). Dùng quái hiện có; sẽ thay loại quái riêng cho thành phố sau.

| Phòng | Trận | Quái |
| --- | --- | --- |
| 36 | Raid bị động, cổng đá ba cửa. Đèn phố sáng sẵn; bụi độc của quái dập đèn, Foxy đánh để thắp lại | Đợt 1: 2 Nấm, 1 Dây Leo · Đợt 2: 1 Dây Leo tinh anh, 1 Nấm, 1 Dây Leo · Đợt 3: Nấm tinh anh, 1 Nấm |
| 13 | Quái đặt sẵn trong sương; thắp trụ thì sương tan quanh trụ | 2 Nấm, Nấm tinh anh, 2 Dây Leo |
| 28 | Raid bị động, cổng đá hai cửa; thắng thì cầu nâng | Đợt 1: 3 Nấm · Đợt 2: 2 Dây Leo, 1 Nấm · Đợt 3: Nấm tinh anh, Dây Leo tinh anh, 1 Nấm |
| 18 | Quái đặt sẵn quanh khe máu; đá lăn đè quái 8 sát thương | 2 Nấm, Nấm tinh anh, 1 Dây Leo, Dây Leo tinh anh |

Cờ thưởng cũ giữ nguyên, nên save đã nhận rương vẫn thấy phòng đã xong; riêng Raid 36 và 28 là
trận mới. Trang trí: mọi phòng thành phố trừ 05 (boss) và 21 (gần như toàn bùn) có thêm đường lát,
tường, cửa vòm, đèn đường; số món ghi ở khóa `city` trong layout của từng phòng.

## Scene khung V2 đã triển khai

Các scene trong `world/biomes/misty_swamp/map/` kế thừa trực tiếp base Misty.
`open_exits`, `destination_scene` và `destination_trigger_id` khớp bảng layout;
cửa đến là hướng đối diện. Tên và loại phòng ghi trong `editor_description`.
Các phòng thêm trong V2 và Secret 08 có metadata `room_role` để tra trong Inspector.

| Base | Phòng | Vai trò |
| --- | --- | --- |
| Medium | 08, 09, 10, 21, 22, 23 | Sáu phòng cuối nhánh: Secret hoặc Raid. |
| Ngang | 29 | Hai cửa đông / tây. |
| Dọc | 38 | Hai cửa bắc / nam. |
| Large | 00, 01, 02, 03, 04, 05, 06, 07, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 36, 37, 39, 40, 41, 42, 43, 44 | Phòng nhiều cửa, đi xuyên, lối ngoặt hoặc Boss rộng. |

Tổng cộng **6 Medium, 1 ngang, 1 dọc và 37 Large**.
Phòng ngang là 29, phòng dọc là 38; Quiz 16 dùng Large.
Lửa trại (phòng bật `safe_room`, nghỉ và lưu được) có ở **8 phòng**: bốn checkpoint 00 / 01 / 02 / 03
và bốn trạm nghỉ 06 (Lều Ếch Phù Thủy), 15, 35 (cổng thành phố), 37. Từ phòng bất kỳ đi tối đa 4 cửa là tới một
đống lửa. Chỉ đặt lửa ở phòng không có quái, và cập nhật `safe_room` trong `world_map.tres`.
Phòng 00 giữ nguyên lửa trại và điểm tele; cửa đi bộ về Hub nằm ở phòng 29.
Phòng 11 có nền Large, ba cửa bắc / đông / nam và các mảng bùn nhập môn. `BaseRoom` cập nhật cửa theo `open_exits`.

Ground từng phòng được gán cố định theo [bảng phân bổ ground](../art/misty_swamp_ground_assignments.md).

Cửa đông 00 vẫn nối hai chiều với `gate_swamp` ở
`world/biomes/hub/map/castaway_cove.tscn`; cần sửa trụ cỏ tại Hub để mở cổng.
Tele `built.swamp_waystone` và scene tương thích save cũ
`world/biomes/swamp/map/checkpoint.tscn` vẫn dẫn tới 00.
Các nhánh Secret hiện đi được bình thường; cơ chế phát hiện/mở lối chưa dựng.

Đã đối chiếu tĩnh đủ 45 scene, 92 chiều kết nối nội vùng, ID cửa đối diện,
mask cửa mở và đường dẫn resource.

Kiểm tra ngày **2026-12-04** bằng Godot **4.7.2 Standard**, ghi theo **số cũ**:

- Import project headless: mã thoát 0, không có `ERROR:` / `SCRIPT ERROR:`;
  editor còn cảnh báo hai ObjectDB instance chưa giải phóng khi thoát.
- Chạy headless `--quit-after 3` cho **21 scene đã sửa hoặc thêm**:
  02, 07, 08, 09, 13, 16, 20, 21, 22, 27, 28 và 35–44.
  Cả 21 thoát mã 0, không có lỗi script/resource.
- Dữ liệu người dùng và log kiểm tra đặt tại `.cache_local/misty_v2_validation/`
  bằng biến môi trường `APPDATA` và tham số `--log-file`.
- Chưa kiểm tra trực quan trong renderer thật hoặc đi thử toàn bộ cửa V2;
  đối chiếu 92 chiều nối ở trên là kiểm tra file, không phải lượt chuyển phòng thực tế.

## Nội dung tạm cho phòng trống (13/12/2026, chờ designer duyệt)

Các phòng dưới đây chưa có gameplay. Theo yêu cầu "ưu tiên khám phá và giải đố hơn Raid", mỗi
phòng được đặt nội dung bằng cơ chế sẵn có (`MistyRoomReward`, `misty_sustain_pillar`,
`DenseFogZone`, `MudZone`, harvestable). Đây là bản dựng tạm để phòng nào cũng có việc làm; số
lượng, vị trí và phần thưởng chờ designer chốt. Các phòng Raid 22, 23, 28 **chưa** có Raid nhiều
đợt như bảng ở trên.

| Phòng | Nội dung đã đặt |
| --- | --- |
| 02, 03 | Cây và đá thu hoạch |
| 36 | Raid bị động ba đợt (mục "Thành phố nghiêng về đánh"); rương ở (3, 11). Trò bắn 10 đèn giữ nguyên rương riêng |
| 37 | Ba Trụ Dồn Lực quanh làng (một đòn là nạp, nhưng phải đúng trụ có bóng sương đứng cạnh) nối vào một Trụ Đồng Bộ cạnh giếng; đủ ba trụ thì rương hiện |
| 10 | 3 Dây Leo + 1 Dây Leo tinh anh + 1 Nấm tinh anh canh rương (20–30 vàng); Nấm tinh anh và 1 Dây Leo dời từ 40 (19/12/2026) |
| 13 | 5 quái trong đám sương 17 × 15 m bám theo Foxy; mỗi trụ sáng 10 giây và làm tan sương trong 10 m |
| 14 | Một dải sương dày phía nam, bốn bãi bùn ở bốn góc; lối đông–tây giữa phòng vẫn khô |
| 17 | 4 Trụ Duy Trì quanh tâm, mỗi trụ sáng 3,5 giây; cả bốn cùng sáng thì rương hiện |
| 18 | 5 quái quanh ba khe máu; đá lăn gây 8 sát thương cho quái, bịt khe là phần thêm, không còn là điều kiện mở rương |
| 20 | 2 Nấm, 2 Dây Leo, 1 Nấm tinh anh; hạ hết thì rương hiện |
| 22 | 3 Trụ Duy Trì (3 giây) quanh sân giữa thay cho Raid |
| 23 | 2 Dây Leo + 1 Dây Leo tinh anh ở sân nam; rương (25–35 vàng) hiện trên đảo nhỏ giữa vịnh bắc. Muốn tới đảo phải phá đống thùng ở bờ tây để lộ hố chui (xem mục dưới) |
| 28 | Raid bị động ba đợt ở dải đất bắc. Kênh nước sâu chia phòng làm hai (xem mục dưới) |
| 39 | 3 Dây Leo + 1 Dây Leo tinh anh + 1 Nấm; hạ hết thì rương hiện. Dây Leo tinh anh và 1 Dây Leo dời từ 17 (19/12/2026) |
| 40 | Trụ Đồng Bộ giữa sân đền cần cả hai việc: hai Trụ Duy Trì phía nam cùng sáng (3 giây mỗi trụ) và hai Trụ Dồn Lực ở chân vòm đền đã dồn đủ lực; xong thì rương 25–35 vàng hiện |
| 44 | Từ 27/12/2026 là phòng nguyên liệu: bỏ quái và rương, đặt 5 cây đước, 7 đá, 6 dương xỉ |

Trụ Duy Trì ở đây không cần cung: đòn nào của Foxy cũng làm trụ sáng.

## Phòng chia nước và hố chui (13/12/2026, chờ designer duyệt)

Một số phòng không còn giữ nguyên hình đảo của base scene: builder khoét **nước sâu** vào đảo
(kênh, vịnh, hồ, đảo nhỏ), giống cách Coral Valley chia đảo. Nước sâu không bơi qua được: Foxy
và quái đều dừng ở bờ (cọc vô hình ở lớp va chạm biên), còn tên, phép và đòn bắn vẫn bay qua.
Có ba cách vượt nước:

- **Hố chui** (`world/gimmick/misty_mechanisms/misty_burrow_hole.tscn`): đứng cạnh hố, bấm
  Tương tác ("Chui vào"). Màn hình khép lại quanh Foxy rồi mở ra ở hố bên kia. Hố đi được hai
  chiều, không giới hạn số lần, không mất máu. Hố có thể bị một vật phá được che (`cover`): vành
  đất của hố vẫn ló ra quanh vật đó để gợi ý, phá vật đó thì mới chui được. Vật đã phá ở lần trước vẫn tính khi quay lại phòng.
- **Cầu nâng** (`misty_raising_bridge.tscn`): cầu ván chìm dưới kênh, nổi lên khi Trụ Đồng Bộ
  nối với nó hoàn tất, rồi giữ nguyên cho cả lượt chơi (cờ `open_flag`).
- **Bắn qua nước:** trụ đặt ở bờ bên kia vẫn đánh được bằng đòn tầm xa.

| Phòng | Dáng phòng | Giải đố |
| --- | --- | --- |
| 16 | Hai kênh chia ba dải đất, góc tây bắc và đông nam bị khoét | Dải giữa sang dải bắc bằng một cặp hố (giữa đông ↔ bắc). Dải nam chỉ tới được bằng cầu nam, và cầu chỉ nổi khi giải xong bốn tượng chim (29/12/2026: bỏ cặp hố xuống nam và cầu bắc vì đi tắt được qua câu đố). Hai Trụ Duy Trì cùng sáng (7 giây mỗi trụ) thì rương 15–25 vàng hiện. Vào từ cửa nam mà cầu chưa nổi thì vòng qua 12 → 34 → 33 |
| 23 | Vịnh bắc mở ra đầm, đảo nhỏ ở giữa | Phá đống thùng ở bờ tây để lộ hố; hố sang đảo, nơi rương hiện sau khi hạ ba Dây Leo |
| 28 | Kênh chéo tách dải nam (cửa nam) khỏi dải bắc (cửa đông, quái); vịnh nhỏ ở bờ bắc | Từ nam sang bắc bằng hố phía tây. Thắng Raid ở dải bắc thì cầu nâng lên, mở đường tắt về cửa nam |
| 43 | Đất hình chữ L ôm một hồ lớn mở ra đầm, đảo nhỏ trong hồ | Hố ở bờ bắc sang đảo; đánh Trụ Duy Trì trên đảo thì rương 15–25 vàng hiện |

**Room 16 đổi khỏi đề xuất cũ:** bảng V2 ghi "vượt bùn chọn thời điểm" (bùn và hai Bông Bật
Gió, chưa chốt cơ chế). Bản dựng tạm thay bằng giải đố chia nước ở trên; `MudPatches` và
`SpeedPlants` đã gỡ khỏi scene. Designer có thể trả lại bùn nếu muốn giữ đề xuất cũ.

Các phòng chỉ đổi dáng, không thêm giải đố: 22 (mũi nam nhọn), 32 (vịnh đông bắc), 35 (lưỡi
liềm, nửa đông là hồ), 36 (vịnh tây), 38 (đường chữ S giữa ba vịnh so le), 39 (ba vịnh bắc, đông
bắc, tây nam), 41 (góc tây nam khoét), 44 (vịnh tây nam). Cửa, nội dung và vị trí quái giữ nguyên.

## Đề xuất khu theo cốt truyện và lối nối mới (18/12/2026, chờ designer và lore duyệt)

**Tám lối nối mới đã mở trong scene (18/12/2026)**, cùng bảng V2, SVG và `world_map.tres`; hình
ảnh theo khu đang dựng lại. Loại phòng (Checkpoint, Raid, Secret...) và vị trí ô của từng phòng giữ nguyên như V2.

### Mười khu, xếp từ bờ vào nguồn sương

Foxy dạt vào bờ phía đông rồi đi dần vào trong đảo: qua ngoại ô, thị trấn, xóm ở rìa trong, rừng
già rồi tới nơi sương bắt nguồn ("sâu trong đảo"). Mỗi khu tối đa 3 phòng, có bảng màu, nền đất
và một cơ chế riêng để người chơi nhận ra ngay đây không còn là đầm lầy.

| Thứ tự | Khu | Phòng | Lý do theo cốt truyện | Màu chủ đạo | Cơ chế riêng |
| --- | --- | --- | --- | --- | --- |
| vòng nam | Nghĩa địa thủy thủ | 11, 24, 41 | Bờ nam, nơi chôn người chết khi chờ tàu sơ tán năm 46 | Đen trắng, lân tinh xanh lục | Thủy triều che và lộ lối đi |
| nhánh bắc | Ruộng bỏ hoang | 19, 31, 15 | Ruộng ngoại ô; người dân bỏ đi giữa mùa gặt | Vàng rơm xỉn, nâu đất, trời soi trên ruộng ngập | Mở, đóng cống để tháo nước giữa các ruộng |
| 2 | Công viên hoang tàn | 01, 33, 16 | Ngoại ô thị trấn | Xanh non, hồng hoa giấy, sỏi trắng | Hàng rào cây chém được |
| vòng nam | Làng nhà sàn | 34, 25, 12 | Khu nhà ở quanh thị trấn | Gỗ xám bạc, vải chàm, tường vôi trắng | Đi trên sàn, mái nhà và cầu ván giữa các nhà |
| 3 | Phố lễ hội | 35, 36, 22 | Trung tâm thị trấn, nơi diễn ra lễ hội (cutscene F02) | Đèn lồng cam vàng, hoàng hôn | Thắp đèn lồng để mở lối |
| 4 | Xóm phai màu | 20, 37, 07 | Rìa trong thị trấn, gần nguồn sương nhất nên bị sương ập tới đầu tiên | Xám hoàn toàn; chỉ Foxy, quái, đồ nhặt và lửa có màu | Chạm đồ vật để thấy bóng ký ức chỉ đường |
| 5 | Rừng cây khổng lồ | 17, 02, 39 | Rừng già sau xóm; 02 là trại trong hốc cây | Thân đỏ nâu, lá khô, nắng xiên | Đi trên thân cây đổ và cầu treo |
| 6 | Hồ máu | 44, 14, 18 | Nơi các nhóm giết nhau năm 46 để giành đường vào sâu trong đảo | Đỏ thẫm, bazan đen, trắng xương | Nước đỏ làm mất máu; vỡ "tim hồ" để rút nước |
| 1 | Rừng nấm | 42, 06, 27 | Nơi bà Croak sống (06), ở bìa đầm, tách khỏi thị trấn | Đêm, nấm sáng tím hồng lam | Nấm nhún bật nảy |
| 7 | Thánh địa ngập | 40, 10, 03 | Đền nhỏ của dân Misty, không phải nơi ban điều ước; cửa vào boss | Cẩm thạch trắng, nước ngọc, vàng kim | Xoay gương dẫn tia sáng, hạ mực nước |
| 8 | Boss | 05 | Nơi sương bắt nguồn | Chưa chốt | Chưa chốt |

Đường chính: 29 → 00 → **Rừng nấm** (06, 27, 42) → 32 → **Công viên** (01, 33, 16) → **Phố lễ
hội** (35, 36) → **Xóm phai màu** (20, 37) → 13 → **Rừng cây khổng lồ** (17, 02, 39) → 28 →
**Hồ máu** (44, 14, 18) → **Thánh địa** (40, 03) → 05.

14 phòng còn lại giữ đầm lầy: 00, 29, 30, 09, 21, 08, 26, 04, 32, 43, 38, 13, 23, 28. Trên mọi
đường đi, không có quá **2 phòng đầm liền nhau** (26 → 04, 38 → 43), trừ đoạn mở đầu
29 → 00 → 30 từ khi 30 dời vào giữa 00 và 06 (27/12/2026); kiểm tra bằng cách duyệt hết các đường đi đơn giữa các phòng đầm.

**Xóm phai màu:** vẽ asset nền, cây, nhà màu xám ngay từ đầu, không làm xám bằng grade toàn màn
hình (grade sẽ làm xám luôn Foxy và quái).

**Màu dễ lẫn:** Ruộng bỏ hoang giữ vàng rơm xỉn, nâu; không dùng vàng chanh gắt. Xóm phai màu
xám sáng, phẳng; Nghĩa địa gần đen, có lân tinh xanh lục.

### Tám lối nối mới

Các phòng đều liền nhau trên lưới và đều dùng base Large hoặc Medium (đủ cửa bốn hướng).

| Lối | Mục đích |
| --- | --- |
| 15 – 26 | Nhánh bắc 30 → 19 → 31 → 15 hết cụt, đi tiếp sang 26 và 04 |
| 20 – 07 | Nối hai phòng của Xóm phai màu, thành vòng 36 → 20 → 07 → 35 |
| 22 – 16 | Phòng 22 hết là ngõ cụt; tạo vòng 35 → 36 → 22 → 16 |
| 16 – 33 | Công viên đi thẳng vào phố |
| 25 – 41 | Từ Nghĩa địa vào Làng nhà sàn |
| 11 – 34 (trước 25/12/2026 là 06 – 34) | Thêm lối vào vòng nam từ giữa bản đồ |
| 39 – 14 | Vòng quanh Hồ máu (39 → 28 → 44 → 14) |
| 14 – 03 | Lối tắt từ Hồ máu vào Thánh địa |

Sau khi thêm, mọi phòng có ít nhất hai lối, trừ:

- 00 (lối vào) và 05 (boss);
- 08, 09, 10 (Secret) và 21, 23 (Raid ngõ cụt): trên lưới chỉ có một phòng liền kề. Mỗi phòng
  gắn vào một ngã ba (15, 30, 40, 31, 37 đều có ba lối), nên xong phòng chỉ lùi một phòng là đi
  được đường khác. Không còn chỗ nào phải lùi 2–3 phòng.

Muốn bỏ hẳn phòng cụt thì phải dời 21, 23, 10 sang ô khác và sửa `world_map.tres`.

### Việc cần làm sau khi duyệt

- Designer duyệt khu và lối mới; mở cửa, đích chuyển cảnh, cầu gỗ cho 14 phòng có lối mới
  (15, 26, 20, 07, 22, 16, 33, 25, 41, 06, 34, 39, 14, 03), cập nhật `world_map.tres` và
  `misty_swamp_layout.svg`, chạy `check_connections.py`.
- Lore duyệt: trận đánh xưa ở Hồ máu, nội dung từng bóng ký ức ở Xóm phai màu, ruộng và làng
  nhà sàn của người dân cũ, việc đặt nguồn sương ở phòng boss. Không đặt đồ của con Seraphina,
  không hé lộ sự thật về Kraken.
- Code mới: cơ chế riêng của từng khu (10 cơ chế ở bảng trên), quái Hài cốt Sương Mù (Nghĩa
  địa), Raid thật cho 22.
- Dựng lại art cho 17 phòng đã dựng theo dạng đầm: 01, 06, 07, 11, 12, 15, 16, 19, 24, 25, 27,
  31, 33, 34, 35, 41, 42.
