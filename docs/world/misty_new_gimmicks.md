# Gimmick mới cho từng phòng của Misty Swamp (thiết kế 19/12/2026, bản 2)

Bản này **thay** mục 3 của [`misty_district_gimmicks.md`](misty_district_gimmicks.md).

Bản 1 chỉ dùng lại cơ chế có sẵn: mạch phun, sét, hoa, sương đổi màu. Vì vậy phòng nào chơi
cũng giống nhau. Ở bản này, mỗi phòng khu có **một cơ chế mới của riêng nó**, sinh ra từ khu
đó: người chơi nhớ phòng nhờ việc mình đã làm trong phòng, không chỉ nhờ cảnh.

Những phần vẫn giữ từ bản 1:
- loại phòng theo bảng V2;
- thang độ khó và nguyên tắc nhịp (mục 2 bản 1);
- bốn vai trò: Hỗ trợ / Ngắm cảnh / Giải đố / Dùng chung.

Gimmick bản 1 đang có trong 11 phòng là **bản tạm**. Bỏ chúng khi gimmick mới của phòng đó vào game.

Chữ hướng dẫn (người dùng chốt 27/12/2026): chỉ một gợi ý ngắn về việc cần làm. Không ghi số giây, số
máu, số đợt hay giải thích cơ chế; người chơi tự khám phá. Bộ đếm tiến độ kiểu "2/3" thì giữ.
Dòng dưới tên phòng có thể mang giọng cốt truyện: chỉ nêu vấn đề, không nói cách giải (ví dụ 18: "Cần thứ gì
đó để ngăn dòng máu này"). Thẻ cạnh đồ vật thì nói thẳng thao tác.

Điểm tựa lore (nguồn LOCALIZED §2, §3, §6.2, §8.3; story 14/12 §4):
- Sương bám vào ký ức và cảm xúc.
- Misty là khu dân cư của người ngoại lai.
- Lễ hội lớn năm 42.
- Sơ tán và tàn sát năm 46.
- Seraphina là người mẹ đi tìm thuốc cứu con.

Cách gimmick tự giải thích cho người chơi (vòng dưới chân, thẻ phím): [`gimmick_cues.md`](gimmick_cues.md).
Các mục dưới còn nhắc "nhãn" hay "chữ trên trụ" là bản cũ, đã thay bằng `GimmickCue`.

Gimmick không nói ra lore bằng chữ. Chỗ nào cần chữ hoặc gợi ký ức đều ghi **cần duyệt lore**.

Khối lượng code:
- **S**: cấu hình scene, script dưới 80 dòng.
- **M**: một script và scene mới.
- **L**: hệ thống mới hoặc nhiều art mới.

## 0. Khung 3 phòng mỗi khu (người dùng chốt 19/12/2026)

Mỗi khu có đúng ba phòng:
- **1 phòng đánh**: trận chính của khu; gimmick là công cụ để đánh quái.
- **1 phòng giải đố**: hiểu luật là qua.
- **1 phòng thường**: ngắm cảnh, farm nguyên liệu hoặc ít quái.

Khung này đứng trên bốn vai trò ở mục 1. Vai trò Hỗ trợ và Ngắm cảnh nằm trong phòng thường.

Khung chỉ áp cho 30 phòng thuộc 10 khu. **15 phòng ngoài khu giữ nguyên loại phòng như cũ** (người dùng chốt 19/12/2026): 00 Checkpoint, 04 Tài nguyên, 05 Boss, 08 và 09 Secret, 13 Gimmick, 21, 23, 26, 28 Raid, 29, 30, 32, 38, 43 Trung gian.

Trong khu chỉ **phân bổ lại**: không thêm hay bớt nội dung, chỉ đổi phòng nào giữ vai nào và dời quái giữa các phòng cùng khu.

Gán theo nội dung phòng đang có trong game (quái, trụ, Raid):

| Khu | Đánh | Giải đố | Thường |
| --- | --- | --- | --- |
| Nghĩa địa thủy thủ | 24 Quan Tài Trồi (Raid) ✔ | **41** Chuông Neo (đổi từ 11) | **11** Bóng Người Kéo Xuồng (đổi từ 41) |
| Ruộng bỏ hoang | 19 Bù Nhìn Mồi | 15 Cổng Cống Điều Nước | 31 Đụn Rơm Ẩn Mình |
| Công viên hoang tàn | **33** Bụi Rào Giam Quái (đổi vai) | 16 Chim Đá Đài Phun | 01 Ghế Đá Nghỉ Chân |
| Làng nhà sàn | 25 Sàn Ván Mục (Raid) | **12** Bè Nổi Theo Tời (mới) | **34** Thuyền Độc Mộc |
| Phố lễ hội | 22 Pháo Hoa Xịt (Raid) ✔ | 36 Bắn Bia Hội + hai trụ Duy Trì | 35 Đèn Lồng Bay |
| Xóm phai màu | 20 Vại Màu | **37** Bóng Xóm Chỉ Trụ (đổi vai) | 07 lều Người Hái Thuốc |
| Rừng cây khổng lồ | **39** Cây Đổ Đè Quái (đổi vai) | 17 Rễ Trồi ✔ | 02 Nắng Xuyên Tán |
| Hồ máu | 14 Giáo Trận ✔ | 18 Đá Bịt Mạch Máu ✔ | **44** Nước Máu Dâng, nhẹ đi (đổi vai) |
| Rừng nấm | 27 Bào Tử Ru Ngủ (Raid) | **42** Nấm Bật (đổi vai) | 06 lều Bà Croak |
| Thánh địa ngập | **10** Kho báu có lính canh (đổi vai) | 40 Gương Thánh Địa | 03 Mặt Nước Trong |

✔ = đã có trong game. Số in đậm là phòng đổi so với mục 2.

Thay đổi so với mục 2:
- **11 ↔ 41 đổi thiết kế.** 41 có ba trụ Duy Trì và không có quái, nên làm phòng giải đố: Chuông Neo đặt trên cột buồm của xác xuồng. 11 có ba Nấm, nên làm phòng thường: cảnh bóng người kéo xuồng chuyển sang bãi mộ. Bậc đá ở 10 giờ nối với chuông ở 41.
- **33 thành phòng đánh.** Bụi rào vẫn mọc lại sau 8 giây, nhưng không còn là mê cung lấy rương. Quái đứng ở chỗ bụi mọc lại bị giam 3 giây. Hai quái của 16 dời sang: 33 có 5, 16 còn 0.
- **12 thành phòng giải đố, gimmick mới: Bè Nổi Theo Tời.** Ba tời bên bờ; quay một tời thì bè của nó nổi lên và bè bên cạnh chìm xuống. Tìm thế để ba bè cùng nổi thành lối qua dải bùn tới rương. Lưới Cá bỏ, vì phòng 12 không có quái để lưới.
- **34 là phòng thường**: giữ 2 trong 5 quái, 3 con còn lại dời vào đợt Raid của 25.
- **36 giữ hai trụ Duy Trì**, xếp vào giải đố; Bắn Bia Hội là thử thách phụ trong cùng phòng.
- **37 thành phòng giải đố.** Bóng người vẫn không chữ, không mặt; mỗi lúc chỉ một bóng đứng cạnh trụ Dồn Lực cần đánh tiếp theo. Đánh đúng thứ tự mới nạp được trụ Đồng Bộ cạnh giếng.
- **39 thành phòng đánh.** Cây chết vẫn đổ thành cầu tắt, nhưng giờ là công cụ đánh: cây đổ đè quái (10 máu). Cần thêm quái (đề xuất 3 → 5).
- **44 là phòng thường** (2 Đom Đóm). Nước máu dâng giữ lại làm cảnh nguy hiểm nhẹ, độ khó hạ từ ★3 xuống ★1.
- **42 thành phòng giải đố.** Chuỗi Nấm Bật dẫn tới rương là câu đố đường đi. Giữ 2 trong 5 quái, 3 con còn lại dời vào đợt Raid của 27.
- **10 thành phòng đánh.** Giữ hai Dây Leo và một Dây Leo tinh anh canh rương. Bậc đá nổi (khi chuông 41 đã đánh) cho Foxy chỗ đứng cao để bắn. Hai quái của 40 dời sang: 10 có 5, 40 chỉ còn câu đố.

Tổng quái mỗi khu không đổi. Còn giữ quái ở phòng thường 31 (4 Nấm của nhiệm vụ), 07 (2) và 44 (2): đều là "ít quái". 36 giữ 2 quái vì chúng đứng che bia trong Bắn Bia Hội.

## 1. Danh mục gimmick mới, theo vai trò

| Vai trò | Gimmick (phòng) |
| --- | --- |
| **Hỗ trợ** (chỉ có lợi cho Foxy) | Đụn Rơm Ẩn Mình (31), Thuyền Độc Mộc (34), Nấm Bật (42), Ghế Đá Nghỉ Chân (01) |
| **Ngắm cảnh** (không đánh, có một khoảnh khắc đáng nhớ) | Xác Thuyền Sương (41), Đèn Lồng Bay (35), Bóng Xóm Cũ (37), Nắng Xuyên Tán (02), Mặt Nước Trong (03) |
| **Giải đố** (hiểu luật là qua) | Chuông Neo (11), Cổng Cống Điều Nước (15), Hàng Rào Mọc Lại (33), Chim Đá Đài Phun (16), Rễ Trồi Theo Nhịp (17), Cây Đổ Làm Cầu (39), Đá Bịt Mạch Máu (18), Gương Thánh Địa (40), Bậc Đá Theo Tiếng Chuông (10) |
| **Dùng chung** (tác động cả Foxy lẫn quái; người chơi giỏi dùng nó đánh quái) | Quan Tài Trồi (24), Bù Nhìn Mồi (19), Sàn Ván Mục (25), Lưới Cá (12), Bắn Bia Hội (36), Pháo Hoa Xịt (22), Vại Màu (20), Nước Máu Dâng (44), Giáo Trận (14), Bào Tử Ru Ngủ (27) |

Kiểm tra cân bằng vai trò:
- Mỗi khu có ít nhất hai vai trò khác nhau.
- Phòng Raid luôn là **Dùng chung**: Raid đông quái, nên gimmick phải là công cụ để đánh quái.
- Phòng ngắm cảnh đặt sau phòng ★4–5.

## 2. Thiết kế từng phòng

### Nghĩa địa thủy thủ (11, 24, 41)

**11 · Chuông Neo** — Giải đố · ★1 · M
- Giữa bãi mộ có một chiếc chuông treo trên cột buồm gãy. Đánh chuông thì sương lùi lại 8 giây.
- Trong lúc sương lùi, trên đất hiện **dấu chân phát sáng** đi từ một ngôi mộ tới một chỗ đất xốp. Đánh vào chỗ đất đó thì đào lên rương.
- Có 3 ngôi mộ, mỗi lần đánh chuông chỉ hiện dấu chân của một mộ, theo vòng.
- Sương quay lại thì dấu chân tắt, nên người chơi phải nhớ đường hoặc đánh chuông lại.
- Dạy luật chung của Misty: sương che những thứ đã từng ở đây.
- Ba Nấm có sẵn không đổi.

**24 · Quan Tài Trồi** — Dùng chung · Raid ★4 · M · bản thiết kế đầu; bản đang chạy ở mục "Đã dựng"
- Từ đợt 2, mỗi đầu đợt có 3–4 quan tài gỗ trồi lên khỏi đất, có vòng bùn báo trước 1 giây. Ai đứng ở chỗ đó bị hất ra, cả Foxy lẫn quái.
- Quan tài chặn đạn và chặn đường, nên Foxy dùng làm chỗ nấp.
- **Đánh vào quan tài** thì nó trượt thẳng theo hướng đòn khoảng 6 m. Quái trên đường trượt bị đè: 8 máu, choáng 1,5 s. Quan tài trượt vào Foxy thì Foxy mất 1 máu.
- Quan tài vỡ sau 2 lần trượt.
- Thay mạch phun bản 1.

**41 · Xác Thuyền Sương** — Ngắm cảnh · ★1 · M · **cần duyệt lore**
- Khi Foxy tới gần xác xuồng, sương tụ thành **bóng mờ** vài người kéo xuồng vào bờ và đỡ người khác lên (gợi vụ cứu người đắm tàu năm 38). Cảnh dài 6 giây, không chữ, rồi tan.
- Mỗi lần vào phòng chỉ phát một lần.
- Giữ ba trụ Duy Trì có sẵn.

### Ruộng bỏ hoang (19, 31, 15)

**19 · Bù Nhìn Mồi** — Dùng chung · Mobs ★3 · M
- Đánh bù nhìn thì nó quay vòng và kêu lục cục trong 6 giây. Mọi quái trong 10 m bỏ Foxy, lao vào đánh bù nhìn.
- Bù nhìn đang quay có cánh tay tre: quái đứng sát bị quật 2 máu mỗi giây. Foxy đứng sát cũng bị quật.
- Mỗi bù nhìn dùng được 2 lần rồi gãy.
- Dải bùn ruộng giữ như cũ: dụ quái vào bùn quanh bù nhìn để chúng chậm lại.

**31 · Đụn Rơm Ẩn Mình** — Hỗ trợ · ★1 · S–M
- Bước vào đụn rơm thì Foxy ẩn: quái mất dấu sau 1 giây.
- Ra khỏi đụn rơm rồi đánh trúng quái đang mất dấu thì đòn đầu tiên gây gấp đôi sát thương.
- Có 3 đụn rơm. Phòng có 4 Nấm (nhiệm vụ có sẵn), nên đây là nơi dạy lối đánh lén.

**15 · Cổng Cống Điều Nước** — Giải đố · Quiz ★2 · M
- Ruộng chia ba ô. Hai cổng cống: đánh cổng nào thì nước chảy sang ô bên cạnh. Ô ngập thành bùn (chậm, khóa Dash), ô cạn đi được.
- Bốn trụ Duy Trì nằm ở các ô khác nhau.
- Người chơi phải xoay nước để từng ô cạn đúng lúc. Không có cách nào làm cả ba ô cùng cạn: luôn còn một ô ngập.
- Nước đổi dần trong 1,5 giây, có tiếng nước chảy.

### Công viên hoang tàn (01, 33, 16)

**01 · Ghế Đá Nghỉ Chân** — Hỗ trợ / Ngắm cảnh · Checkpoint ★0 · S
- Tương tác ghế đá thì Foxy ngồi, camera kéo xa để thấy cả công viên và đài phun.
- Ngồi đủ 3 giây thì nhận hiệu ứng "nghỉ chân": chạy nhanh hơn 10% trong 60 giây.
- Chỉ nhận một lần mỗi lần vào phòng.

**33 · Hàng Rào Mọc Lại** — Giải đố · ★1 · M
- Bụi cảnh xếp thành mê cung. Chém đổ được, nhưng **mọc lại sau 8 giây**, cành vươn ra từ gốc.
- Rương ở giữa mê cung. Đường ngắn nhất phải chém 4 bụi liên tiếp, nên người chơi phải chém nhanh và đi ngay.
- Bụi mọc lại đè lên chỗ Foxy đứng thì đẩy Foxy ra, không gây sát thương.
- Quái ở trong mê cung bị bụi mọc lại giam 3 giây.

**16 · Chim Đá Đài Phun** — Giải đố · Quiz ★2 · S–M
- Cạnh đài phun có bốn tượng chim đá. Đài phun bắn **tia nước** vào lần lượt 4 tượng theo một thứ tự.
- Foxy đánh các tượng theo đúng thứ tự đó. Đúng cả 4 thì nước chảy lại và mở cầu nâng có sẵn.
- Sai một tượng thì đài phun làm lại, và thứ tự mới dài hơn một bước (tối đa 6).
- Hố chui có sẵn giữ nguyên.

### Làng nhà sàn (34, 25, 12)

**34 · Thuyền Độc Mộc** — Hỗ trợ · ★1 · M
- Tương tác thuyền buộc ở bến thì Foxy ngồi lên, thuyền tự chèo theo kênh tới một nhà sàn trên đảo nhỏ có rương. Chuyến đi 8 giây, Foxy không bị tấn công.
- Trên đường thấy cảnh làng từ dưới nước.
- Thuyền quay về khi tương tác lần nữa.
- Quái và nhiệm vụ có sẵn không đổi.

**25 · Sàn Ván Mục** — Dùng chung · Raid ★4 · M
- Sân Raid là các sàn ván nối nhau trên nước. Ai đứng trên một tấm ván quá 1,5 giây thì ván kêu răng rắc, rồi gãy. Kẻ trên ván rơi xuống nước:
  - Foxy mất 1 máu và trồi lên ở mép gần nhất.
  - Quái thường bị loại.
  - Quái tinh anh làm gãy ván ngay khi đứng lên.
- Ván gãy sửa lại sau 10 giây.
- Người chơi phải liên tục di chuyển, và dụ tinh anh đứng lên ván.
- Giữ sương và đèn có sẵn, bỏ cột thu lôi bản 1.

**12 · Lưới Cá** — Dùng chung · Gimmick ★2 · M
- Giàn phơi lưới đứng trên bờ khô. Đánh giàn thì lưới chụp xuống một vòng 3 m, có bóng lưới báo trước 0,8 giây.
- Ai trong vòng bị trói 3 giây: không di chuyển, vẫn đánh được.
- Foxy bị trói thì thoát nhanh hơn nếu bấm tấn công liên tục.
- Mỗi giàn hồi lưới sau 12 giây.
- Dải bùn có sẵn giữ nguyên: lưới quái đứng bên kia bùn rồi đi vòng qua.

### Phố lễ hội (35, 36, 22)

**35 · Đèn Lồng Bay** — Ngắm cảnh · ★0 · S
- Đi qua mỗi đèn lồng trên phố thì đèn sáng lên.
- Thắp đủ 8 đèn thì cả dãy đèn lồng bay lên trời trong 5 giây, rồi phòng hơi sáng hơn khi quay lại.
- Không thưởng gì ngoài khoảnh khắc đó. Là lễ hội năm 42 kể bằng hình.

**36 · Bắn Bia Hội** — Dùng chung · ★2 · M
- **Đã làm (20/12/2026) dưới dạng trò bắn đèn lồng**, vì chưa có art bia gỗ: `misty_shooting_gallery.tscn`, node `DistrictGimmicks/LanternGame`.
- Sạp ở phố lát gạch phía bắc, ngoài vùng sương dày; đặt ở giữa sương thì đèn, Foxy và dòng đếm đều chìm.
- Tương tác ở sạp ("Chơi bắn đèn lồng") thì bắt đầu 20 giây. Đèn lồng giấy bật lên ở 7 chỗ trên phố, 2 cái cùng lúc, mỗi cái treo 2,2 giây rồi tắt; không bao giờ bật lại ngay chỗ vừa dùng.
- Chém hoặc bắn trúng đèn thì đèn sáng lên rồi bay lên trời, đèn khác bật ra ngay. Trên đầu Foxy hiện "Đèn lồng 4/10 · còn 12 giây".
- Thắp đủ 10 đèn thì có rương ở góc phố (cờ `misty_room_36_lantern_game_won`, chỉ một lần). Thắng lại thì chỉ báo "Lại thắp đủ rồi!".
- Đòn của quái trúng đèn thì không tính. Đèn **không** chặn đường như bản thiết kế, để trò chơi không cản trận đánh.
- Thua thì ra sạp chơi lại ngay, không mất gì.
- Kiểm tra: `test_lantern_game.gd` (thua khi không đánh, đòn quái không tính, thắng có rương và cờ, thắng lần hai không thêm rương).

**22 · Pháo Hoa Xịt** — Dùng chung · Raid ★4 · M
- Thùng pháo hoa nằm rải rác trên sân Raid.
- Đánh thùng thì nó bay theo hướng đòn khoảng 8 m rồi nổ tại chỗ chạm: vòng 2,5 m, 6 máu cho quái, 1 máu cho Foxy.
- Đòn của quái trúng thùng cũng làm thùng bay, theo hướng ngẫu nhiên.
- Đầu mỗi đợt có thêm 2 thùng.
- Thay vòng nổ ngẫu nhiên bản 1.

### Xóm phai màu (20, 37, 07)

**20 · Vại Màu** — Dùng chung · Mobs ★3 · M
- Phòng xám. Quái xám gần như lẫn vào nền: chỉ thấy viền khi ở gần dưới 4 m.
- Vại sơn của thợ nhuộm đứng ở bốn góc. Đánh vại thì màu tung ra một vòng 4 m. Quái trong vòng **có màu trong 12 giây**: thấy rõ từ xa và nhận thêm 20% sát thương.
- Foxy trong vòng cũng có màu, nên quái ở xa thấy Foxy và lao tới.
- Bỏ sương dày bản 1.

**37 · Bóng Xóm Cũ** — Ngắm cảnh · ★0 · M · **cần duyệt lore**
- Bóng người mờ đi lại như ngày thường: phơi đồ, kéo nước giếng, trẻ con chạy.
- Foxy lại gần thì bóng tan rồi hiện lại chỗ khác.
- Không chữ, không mặt.

**07 · NPC** — giữ nguyên lều Người Hái Thuốc, không thêm gimmick.

### Rừng cây khổng lồ (17, 02, 39)

**17 · Rễ Trồi Theo Nhịp** — Giải đố · Quiz ★2 · M
- Ba hàng rễ khổng lồ chắn ngang phòng, trồi lên rồi chìm xuống theo nhịp 3 giây. Mỗi hàng lệch nhịp nhau.
- Trụ của quiz nằm sau ba hàng rễ.
- Rễ trồi lên dưới chân thì đẩy Foxy hoặc quái về phía sau, không gây sát thương.
- Đánh vào gốc rễ thì hàng đó đứng yên 5 giây.

**02 · Nắng Xuyên Tán** — Ngắm cảnh · Checkpoint ★0 · S
- Một vệt nắng lớn rọi từ ngoài mép trên màn hình xuống, trôi chậm trên mặt đất. Mỗi phòng chỉ một vệt; có ở 02, 10, 33, 39.
- Foxy đứng trong vệt nắng thì hồi 1 máu mỗi 2 giây, tối đa 2 máu mỗi phòng. Hồi đủ thì nắng tắt, nghỉ ở lửa trại mới có lại.

**39 · Cây Đổ Làm Cầu** — Giải đố · ★1 · M
- Một cây khổng lồ chết có vết nứt sáng ở gốc. Chém 5 lần thì cây đổ theo hướng nhát chém cuối, nằm ngang kênh nước và thành **cầu tắt** sang Raid 28.
- Quái dưới chỗ cây đổ bị đè: 10 máu.
- Chỉ đổ được về phía có kênh, nên không thể làm hỏng lối đi.
- Bỏ chuỗi Hoa Gió bản 1.

### Hồ máu (44, 14, 18)

**44 · Nước Máu Dâng** — Dùng chung · ★3 · M
- Hồ đỏ dâng và rút theo nhịp 10 giây: dâng 4 giây, rút 6 giây. Mép nước có vạch báo trước 1,5 giây.
- Ai đứng trong nước đang dâng mất 1 máu mỗi giây, cả Foxy lẫn quái.
- Có gò đất cao không bao giờ ngập.
- Dụ quái đứng ở chỗ trũng lúc nước sắp dâng.
- Thay vòng máu sủi bản 1.

**14 · Giáo Trận** — Dùng chung · Gimmick ★5 · M
- Những cụm giáo cũ cắm trong sương. Ai bước vào **vạch đỏ** trước một cụm giáo thì sau 0,8 giây giáo phóng thẳng theo vạch: 2 máu cho Foxy, 8 máu cho quái.
- Cụm giáo nạp lại sau 6 giây.
- Trong sương, vạch đỏ chỉ thấy khi ở gần dưới 5 m.
- Phòng khó nhất trước boss: phải vừa đánh, vừa đọc vạch, vừa dụ quái vào vạch.
- Thay máu sủi quanh Foxy bản 1.

**18 · Đá Bịt Mạch Máu** — Dùng chung · Mobs ★3 · M
- **Đổi 25/12/2026:** phòng thành phòng đánh. Đá lăn đè quái 8 sát thương; bịt khe chỉ làm khô bùn máu. Rương mở khi hạ hết quái.
- Ba mạch máu chảy ngang lối đi, ai lội qua thì chậm. Cạnh đó có tảng đá đỏ.
- Đánh đá thì đá lăn một ô theo hướng đòn. Lăn đá bịt cả ba mạch thì lòng hồ cạn, lộ lối tới trụ.
- Đá lăn vào góc thì kẹt, nên có cần gạt để đưa đá về chỗ cũ.
- Phòng nghỉ sau 14: không quái mới.

### Rừng nấm (42, 06, 27)

**42 · Nấm Bật** — Hỗ trợ · ★1 · M
- Nấm mũ căng mọc cạnh mặt nước. Bước lên thì Foxy nảy theo một đường cong cố định sang nấm hoặc bờ bên kia. Bay 0,8 giây, không bị đòn trong lúc bay.
- Chuỗi 3 nấm dẫn tới gò đất có rương.
- Quái không dùng được nấm.
- Bỏ Hoa Gió bản 1.

**06 · NPC** — giữ nguyên lều Bà Croak.
- Thêm nấm "thở": nấm quanh lều sáng lên theo bước chân Foxy. Thuần hình ảnh, S.

**27 · Bào Tử Ru Ngủ** — Dùng chung · Raid ★4 · M
- Túi bào tử treo trên các cột nấm. Đánh túi thì bào tử phủ vòng 3,5 m trong 3 giây. Ai ở trong vòng **ngủ 2 giây**, cả Foxy lẫn quái.
- Túi nổ thì làm túi bên cạnh (trong 4 m) nổ theo sau 0,5 giây, thành nổ dây chuyền.
- Quái ngủ nhận gấp đôi sát thương ở đòn đầu.
- Giữ trụ Hộ Mệnh: bảo vệ trụ bằng cách ru ngủ cả đợt quái.

### Thánh địa ngập (40, 10, 03)

**40 · Gương Thánh Địa** — Giải đố · ★1 · M
- Một tia sáng chiếu từ khe vòm đền. Ba bệ gương xoay được (mỗi lần đánh xoay 45°).
- Dẫn tia sáng tới bức tượng áo choàng thì sương ở lối đông tan, mở đường ngắn tới kho báu 10.
- Lối tây tới boss luôn mở. Câu đố chỉ để lấy thưởng.

**10 · Bậc Đá Theo Tiếng Chuông** — Giải đố · Secret ★1 · S–M
- Bậc đá chìm dưới nước. Mỗi khi chuông của phòng 11 đã được đánh (cờ lưu), bậc đá ở đây nổi lên dẫn tới rương thứ hai.
- Liên kết hai đầu map: người chơi nhớ chiếc chuông đầu tiên.

**03 · Mặt Nước Trong** — Ngắm cảnh · Checkpoint ★0 · S
- Vũng nước trong phản chiếu Foxy. Lửa trại cuối trước boss.

### Phòng ngoài khu (04, 13, 21, 26, 32) — đã dựng 25/12/2026

Năm phòng này trước đây chỉ có cảnh, tài nguyên hoặc dùng lại cơ chế của phòng khác. Mỗi phòng
nay có một trò riêng, không phòng nào khác có.

**04 · Cây Thẹn** — Hỗ trợ · ★0 · `misty_shy_bloom`
- Ba bụi hoa hồng. Foxy chạy trong vòng 8 m quá 0,5 giây thì hoa khép; đứng yên 1,1 giây thì nở lại.
- Chỉ cắt được khi hoa đang nở, chắc chắn rơi 3 Cỏ đầm lầy. Mọc lại sau khi nghỉ ở lửa trại.
- Vòng dưới chân là đồng hồ bình tĩnh: cạn dần khi Foxy chạy. Bắn từ xa cũng được.

**13 · Sương Bám Theo** — Dùng chung · Mobs ★3 · `misty_living_fog`
- **Đổi 25/12/2026** (thay luật bên dưới): sương che quái; trụ thắp lúc nào cũng được, sáng 10 giây và tan sương trong 10 m. Rương mở khi hạ hết quái.
- Một đám sương thấp trôi theo Foxy (4,5 m/s, Foxy chạy 10 m/s). Hai trụ ngủ khi trời quang, chỉ
  nhận đòn khi sương phủ lên; đã thắp thì sáng luôn. Đủ hai trụ: rương hiện, sương tan hẳn.
- Bỏ lớp mờ toàn màn hình của phòng (`enable_screen_veil = false`) để thấy rõ đám sương ở đâu.

**21 · Tổ Ong** — Dùng chung · Raid · `misty_hornet_nest`
- Đánh vỡ tổ (quái đánh trúng cũng vỡ): ong đuổi quái gần nhất trong 9 m suốt 6 giây, đốt 1 máu mỗi
  0,6 giây, hạ con này thì sang con khác. Không có quái thì quay sang Foxy; lội xuống bùn là thoát.
- 18 giây sau có tổ mới. Thay ba Bầu Nổ cũ của phòng.

**11, 28 · Tay Bùn** — Dùng chung · `misty_mud_hand` (29/12/2026, thay mạch phun mượn của Coral)
- Sáu ổ bùn mỗi phòng. Khi còn quái, `MistyGimmickClock` cho từng ổ sủi bọt lần lượt (11: 3,5 s; 28: 3 s). Phòng sạch quái thì yên.
- Sủi bọt 1,6 giây rồi tay bùn trồi lên, nắm chân mọi kẻ đứng trong 1,8 m: cả Foxy lẫn quái. Không gây sát thương. Bỏ qua Đom Đóm đang bay.
- Quái bị giữ 2,5 giây, đứng yên chịu đòn. Foxy bị giữ thì không lướt được, vẫn đánh được; vung vũ khí 2 lần là thoát.
- Hình tay bùn và bọt bùn là hình tạm.

**25 · Chuông Neo** — Dùng chung · Raid · `misty_anchor_bell` (29/12/2026, thay cột thu lôi mượn của Coral)
- Hai chuông ở bờ nam, đông và tây. Đánh chuông thì quái trong 9 m choáng 2 giây; 10 giây sau đánh lại được. Chuông
  sẵn sàng thì có quầng sáng nhẹ quanh thân, đang nghỉ thì tắt.

**26 · Bướu Rễ Siết** — Dùng chung · Raid · `misty_root_knot`
- Đánh vào bướu: rễ phóng ra, kéo mọi quái trong 9 m về cách bướu 2 m và giữ 2,5 giây. Kéo được cả
  Dây Leo (Móc Thủy Triều thì không). Nghỉ 12 giây. Không có quái trong tầm thì không tốn lượt.
- Hai Bầu Nổ còn lại đặt gần bướu để nổ cả cụm.

**32 · Đom Đóm Dẫn Đường** — Ngắm cảnh · ★0 · `misty_firefly_guide`
- Bầy đom đóm vàng đợi cạnh lối đi. Foxy tới gần (3,2 m) thì chúng bay sang điểm kế tiếp; qua năm
  điểm thì tụ lại trên chỗ giấu và rương hiện. Quái đứng dọc đường để cản Foxy. Foxy không theo
  trong 5 giây thì cả bầy quay về chỗ ban đầu.

### Ba phòng còn mỏng (08, 38, 43) — đã dựng 25/12/2026

**08 · Lính Canh Ngủ** — Lén lút · ★2 · `misty_sleeping_guards`
- Ba quái canh rương đang ngủ (bong bóng phập phồng bên má). Đòn đầu vào con đang ngủ lấy nửa máu,
  chỉ đánh thức con đó. Bong bóng vỡ là đã tỉnh.
- Cành khô xếp vòng cung quanh hai Nấm tinh anh, chừa một khe ở phía xa cửa. Giẫm lên thì cành gãy,
  mọi quái đang ngủ trong 9 m tỉnh dậy với đầy máu. Cành trong 3,4 m quanh Foxy hiện vòng đỏ.
- Đom Đóm ngay cạnh lối vào không có cành khô: người chơi học đòn đánh lén ở đây trước.

**38 · Tráo Thùng** — Trò chơi chợ đen · ★0 · `misty_crate_shuffle`
- Đánh một thùng để bắt đầu: một thùng nhảy lên cho thấy vàng, rồi ba thùng đổi chỗ. Đánh đúng thùng
  có vàng thì được thưởng 5, 8, rồi 12 vàng (mỗi mức một lần, cờ `misty_38_shuffle_prize_N`).
- Chơi không mất tiền. Thắng một lần thì ván sau thêm 2 lượt tráo và nhanh hơn (0,60 → 0,36 giây).
  Hết thưởng vẫn chơi được cho vui.

**43 · Câu Bên Hồ** — Thư giãn · ★0 · `misty_fishing_spot`
- Tương tác để thả câu. Phao nhấp nhô nhẹ là chưa cắn; chìm hẳn, vòng nước hóa vàng thì bấm trong
  0,9 giây. Giật sớm hoặc muộn chỉ mất lượt đó. Đi chỗ khác thì cất cần.
- Ba món mỗi lần nghỉ: 2 Cỏ đầm lầy, túi 6–10 vàng, 2 Khúc gỗ. Nghỉ ở lửa trại thì hồ có đồ lại.

Kiểm (25/12/2026): chơi thử cả ba bằng script ngoài repo, đủ nhánh đúng và sai, EN và VI.

### Ba chợ của Silas mỗi chợ một trò (07, 09, 23) — đã dựng 25/12/2026

**07 · Giàn Chai Hát** — Đồ chơi âm nhạc · ★0 · `misty_bottle_chimes`
- Năm chai treo trên giàn, mỗi chai một nốt ngũ cung nên gõ kiểu nào cũng ra điệu. Khách trùm mũ
  nhún theo nhịp. Một nhát chém chỉ gõ một chai: chai gần hướng ngắm của Foxy nhất.
- Gõ 10 nốt liền, không gõ lại chai vừa gõ, không ngừng quá 1,3 giây thì khách ném 10 vàng (một lần,
  cờ `misty_07_chimes_prize`). Sau đó chỉ còn là nhạc cụ.

**09 · Vòng Đèn Quay** — Căn nhịp · ★1 · `misty_light_wheel`
- Đánh chuông thì ánh sáng chạy quanh chín cây đèn; đánh lần nữa để dừng đúng cây có vòng vàng. Vòng
  vàng luôn ở phía gần camera để Foxy không che.
- Thưởng 4, 6, rồi 10 vàng, mỗi mức một lần (`misty_09_wheel_prize_N`). Mỗi lần thắng đèn chạy nhanh
  hơn (0,27 → 0,17 giây một cây). 0,9 giây đầu không dừng được để phần còn lại của chuỗi chém không
  dừng nhầm.

**23 · Vỏ Ốc Thì Thầm** — Mách nước trước boss · ★0 · `misty_whisper_shell`
- Mỗi lần nghe, vỏ ốc nói một mẹo, xoay vòng bốn câu, đều đúng với code của Seraphina: mắt đỏ thì quay
  lưng; bà nhảy đón đầu hướng chạy; vòng gai phá được sau hai nhát; lớp da lột vỡ thành khói độc. Đổi
  chiêu của boss thì phải soát lại các câu `MISTY_23_SHELL_N`.

### Chỉnh cho người chơi mới (25/12/2026)

- **18:** khe máu có vòng đỏ và máu phun; đứng cạnh đá thì giọt máu bay từ đá sang khe của nó; vòng
  hóa vàng khi hướng đánh đưa đá đúng về phía khe.
- **25:** hai đèn bắc cháy sẵn, sương loãng hơn (0,72 → 0,60). Chấm đỏ của đèn tắt to hơn và phập
  phồng. Phòng 27 dùng chung đèn nhưng giữ nguyên độ dày sương.
- **28:** hai Trụ Dồn Lực từ 15 sát thương trong 1 giây xuống 8 trong 3 giây. Dao ban đầu chỉ gây được
  khoảng 4,5 trong 1 giây nên trước đây người chơi mới không thể nâng cầu.
- **30:** Trụ Dồn Lực giữ 6 sát thương nhưng thời gian từ 2 lên 2,6 giây (dao ban đầu cần đúng 1,8
  giây, trước đây không được sai nhịp nào). Đom Đóm nổ cạnh trụ thì trụ đầy ngay
  (`receives_enemy_attacks`), nên dụ quái cũng là một cách giải.
- **33, 39:** một nhát chém từng bị tính nhiều lần nên hàng rào và cây khô đổ ngay nhát đầu. Giờ hàng
  rào cần đúng 2 nhát, cây khô đúng 5 nhát (`GimmickBlow`).
- **37:** bóng sương to và sáng hơn, đứng tách khỏi trụ, có vệt sương bay theo khi sang trụ kế. Đánh
  nhầm trụ thì thẻ nói rõ là chưa phải trụ này.

## 3. Độ khó trên tuyến chính (bản 2)

```
29 00 06 27 42 32 01 33 16 35 36 20 37 13 17 02 39 28 44 14 18 40 03 05
 1  0  0  4  1  ·  0  3  2  0  2  3  2  ·  2  0  3  4  1  5  2  1  0 Boss
```

Đã chỉnh theo khung mục 0: 11 xuống ★0, 33 và 39 lên ★3, 37 lên ★2, 44 xuống ★1.

### Cân lại độ khó (20/12/2026)

Đo "áp lực quái" mỗi phòng (Nấm 1, Dây Leo và Đom Đóm 1,3, bản tinh anh ×3, cộng cả quái Raid). Ba chỗ lệch so với số sao:
- **22** (phòng đánh của Phố lễ hội) có 0 quái từ khi Raid đổi thành ba trụ Duy Trì, nên thùng pháo hoa không có gì để bắn. Thêm 2 Nấm, 1 Dây Leo, 1 Đom Đóm quanh sân trụ: thắp trụ trong lúc đánh, dùng thùng pháo hoa dọn quái.
- **14** (★5, đỉnh tuyến chính) chỉ có 3 quái thường, nhẹ hơn 20 và 39 (★3). Thêm 1 Dây Leo tinh anh, 1 Nấm, 1 Đom Đóm gần các vạch giáo.
- **28** (★4) thêm 1 Nấm tinh anh và 1 Dây Leo; cả hai tính vào điều kiện mở rương.

Điểm sau khi chỉnh trên tuyến chính (thứ tự trước 25/12/2026): 29 3,3 · 11 3 · 24 18 (Raid) · 33 5,9 · 36 2,3 · 20 7,6 · 39 8,8 · 28 8,9 · 44 2,6 · 14 9,8. Phòng giải đố và phòng thường để gần 0 cho nhịp nghỉ giữa các trận.

## 4. Thứ tự làm đề xuất

**Đã dựng (19/12/2026):** script chung `world/gimmick/misty_mechanisms/misty_shove_object.gd` (chế độ Trượt và Bay, trồi theo đợt Raid).
- Đòn đánh trúng gimmick (29/12/2026, `world/gimmick/gimmick_hurt_box.gd`): mọi gimmick đánh được đều chớp sáng, rung và có tiếng khi trúng đòn, và nhận đòn của mọi vũ khí lẫn bùa. Gimmick mới kế thừa `MistyGimmickProp` là có sẵn.
- 24 Quan Tài Trồi (làm lại 29/12/2026, `misty_coffin.gd`): 6 quan tài, ba đợt đầu mỗi đợt trồi 2. Không đẩy được nữa. Mỗi cái 10 HP, cứ 5 giây đẻ một quái cạnh nó (tối đa 3 con còn sống); còn quan tài thì chưa sang đợt sau.
- 22 Pháo Hoa Xịt: 6 thùng. Đã bỏ vòng pháo hoa ngẫu nhiên bản tạm.
- Ảnh đang tạm: quan tài dùng ảnh rương hành lý, thùng pháo hoa dùng ảnh thùng hàng.
- Kiểm thùng pháo hoa bằng `test_shove_objects.gd`.
- 18 Đá Bịt Mạch Máu (đổi luật so với bản thiết kế): mạch còn chảy thì máu tràn chân trụ Duy Trì, đánh không sáng; dòng máu là bùn đỏ chảy từ mạch tới trụ. Mỗi trụ một mạch và một tảng đá, mỗi lần đánh đá lăn 3 m. Đá kẹt chỗ khác 25 giây thì tự về chỗ cũ (thay cho cần gạt). Mạch đã bịt được lưu cờ `misty_18_vent_N_plugged`. Kiểm bằng `test_blood_vents.gd`. Miệng mạch đang mượn ảnh hố chui tô đỏ, bị bùn che: cần art riêng.
  - Lý do đổi luật: trụ chỉ sáng 3,5 giây và phải sáng cả ba cùng lúc, nên người chơi buộc dùng cung, bùn làm chậm không cản được.

Làm trước các cơ chế dùng lại được nhiều lần và đổi cảm giác chơi nhiều nhất:
- Nhóm vùng có nhịp: lớp nền `misty_rhythm_zone.gd` (hình vùng, chu kỳ báo trước → kích hoạt → nghỉ, mảng màu trên đất). Kiểm bằng `test_rhythm_zones.gd`. Foxy có 8 máu.
  - 44 Nước Máu Dâng: 3 vùng trũng thay nhau ngập theo chu kỳ 11,5 s (báo trước 1,5 s, ngập 3 s). Trong lúc ngập mất máu mỗi 1,5 s: Foxy 1, quái 3. Đứng lì cả lượt ngập thì Foxy mất 2 máu. (Bản đầu ngập 4 s, mỗi giây 1 máu: mất 4/8 máu, quá nặng.)
  - 14 Giáo Trận: 3 vạch dài 16–20 m. Ba vạch tự phóng lần lượt theo nhịp (lệch nhau 2,7 s), có báo trước: Foxy mất 2, quái mất 8.
  - 17 Rễ Trồi: 3 hàng rễ, mỗi hàng chu kỳ 6 s (báo 1 s, trồi 3 s), lệch nhau 2 s. Rễ trồi thì chặn người và chặn đạn, đẩy ai đứng trên sang bên gần hơn, không gây sát thương. Đánh vào rễ đang chìm thì rễ nằm yên 5 s.
  - Ảnh đang tạm: vùng chỉ là mảng màu phẳng; cụm giáo mượn ảnh hàng rào cọc; rễ mượn ảnh tường bị rễ nuốt.
- Nhóm hiệu ứng trạng thái (19/12/2026). Kiểm bằng `test_status_gimmicks.gd`:
  - 27 Bào Tử Ru Ngủ: 6 túi thành từng cặp trên các lối quái tiến vào trụ. Đánh túi thì vòng 3,5 m phủ bào tử 3 giây; quái trong vòng đứng im 2 giây, Foxy bị chậm còn 20% và choáng váng 2 giây. Túi cách nhau dưới 4 m nổ dây chuyền sau 0,5 giây. Túi mọc lại sau 12 giây. Đòn đầu tiên trúng quái đang ngủ gây gấp đôi sát thương (`test_spore_sleep.gd`).
  - 20 Vại Màu: quái mờ dần khi cách Foxy hơn 4 m (gần như mất hẳn từ 8 m). Bốn vại ở bốn góc, mỗi vại một màu. Đánh vại (hoặc chờ vại tự sôi, lần lượt mỗi 7 s khi còn quái) thì quái trong vòng 4 m bị nhuộm 12 giây: hiện rõ, nhận thêm 20% sát thương. Foxy bị nhuộm thì mọi quái trong 14 m lao vào Foxy. Vại đầy lại sau 10 giây. Đã bỏ sương bản 1. Thêm `damage_taken_multiplier` vào `EnemyBase` (mặc định 1).
  - 19 Bù Nhìn Mồi: 3 bù nhìn cạnh các bãi bùn. Đòn của Foxy làm bù nhìn quay (6 giây); trong trận, cứ 14 giây một bù nhìn tự quay mà không tốn lượt. Quái trong 10 m bỏ Foxy để đánh bù nhìn. Tay bù nhìn quật mọi thứ trong 3 m mỗi giây: quái 2 máu, Foxy 1. Gãy sau 2 lần quay.
- 42 Nấm Bật (giải đố): hồ khoét ở góc đông nam có hai đảo; rương thưởng (hiện khi hạ 2 quái còn lại) nằm trên đảo xa. Nấm bờ → đảo giữa → đảo rương, nấm thứ ba đưa Foxy về. Bay 0,8–1,1 giây, không bị đòn. Kiểm bằng `test_bounce_mushrooms.gd`.
- Phòng đánh (19/12/2026). Kiểm bằng `test_fight_gimmicks.gd`:
  - 33 Bụi Rào Mọc Lại: 8 hàng cây quây kín chỗ rương rơi ở góc tây bắc (29/12/2026, trước đây là 4 bụi giữa sân, người chơi không hiểu chặt để làm gì). Foxy chém 2 đòn thì bụi đổ, mọc lại sau 8 giây (báo trước 1 giây). Quái đứng trong bụi lúc mọc lại bị giữ chặt 3 giây; Foxy bị đẩy ra ngoài, không mất máu. Quái không chém được bụi.
  - 39 Cây Chết Đổ: 2 cây chết giữa rừng. Foxy đánh 5 đòn thì cây đổ về phía đông hoặc tây, ngược hướng đòn cuối. Đường đổ dài 7 m, sáng lên 0,6 giây rồi đè trúng mọi thứ trong đó (quái 10 máu, Foxy 2). Thân cây nằm lại làm tường thấp. Đã bỏ chuỗi Bông Bật Gió bản 1.
- Chuông Neo (19/12/2026). Kiểm bằng `test_anchor_bells.gd`:
  - 41 (giải đố): chuông treo cạnh xác thuyền. Đánh chuông thì ba trụ Duy Trì ngừng tắt trong 6 giây, đủ để thắp cả ba. Không có chuông thì mỗi trụ sáng 4,5 giây; vũ khí và bùa nào cũng thắp được (29/12/2026: bỏ điều kiện dùng cung). Gợi ý (20/12): khi chưa ai đánh chuông, cứ trụ tắt hai lần thì chuông tự rung nhẹ và toả một vòng sáng mờ, để người chơi bí vì trụ tắt quá nhanh nhìn thấy nó. Đã bỏ phần dấu chân và đào rương ở bản 1: phòng không có rương thứ hai, mà "không thêm nội dung".
  - 10 (phòng đánh): một Đom đóm, một Nấm tinh anh và ba Dây Leo canh rương. Đánh chuông làm Đom đóm trong 8 m rơi xuống, nằm nghỉ 1,5 giây và có thể bị đánh. Nấm trong vùng bị choáng 1,5 giây. Chuông dùng được ngay khi vào phòng và đánh lại sau 8 giây. Thay cho bậc đá nổi ở bản 1.
- 37 Bóng Xóm Chỉ Trụ (giải đố, 19/12/2026). Kiểm bằng `test_ghost_order.gd`: một bóng người bằng sương (không mặt, không chữ) đứng cạnh trụ Dồn Lực cần nạp tiếp theo. Thứ tự đổi mỗi lần vào phòng. Nạp đúng trụ thì bóng sang trụ kế, mỗi lần một dáng khác (phơi đồ, kéo nước, trẻ con chạy). Nạp sai trụ thì chỉ trụ đó mất sức; các trụ đã nạp đúng vẫn giữ (bản đầu mất cả ba). Nạp đủ ba trụ đúng thứ tự thì trụ Đồng Bộ hoàn tất.
- 40 Gương Thánh Địa (giải đố, 19/12/2026). Kiểm bằng `test_mirrors.gd`: tia sáng đi từ lối bắc xuống. Ba bệ gương, mỗi nhát chém xoay 45° (25/12/2026: trước đây đòn cách đòn trước dưới 0,45 giây không tính, nên bấm nhanh thì gương đứng im như bị hỏng). Xoay đúng (bắc 1 đòn, tây 3, nam 5) thì tia vòng qua phía tây rồi rọi vào tượng áo choàng: tượng sáng và hai trụ Duy Trì sáng hẳn, chỉ còn nạp hai trụ Dồn Lực. Vẫn bắn sáng hai trụ Duy Trì bằng cung như cũ được. Lưu cờ `misty_room_40_mirror_lit`. Thay cho "sương lối đông tan" ở bản 1: phòng không có lối tắt nào để mở. Quay lại sau khi giải xong thì ba gương đứng ở góc đã giải (`solved_step`), tia vẫn chiếu tới tượng.
- 16 Chim Đá Đài Phun (giải đố, 19/12/2026). Kiểm bằng `test_bird_chorus.gd`: đài phun cạn ở phía tây, bốn tượng chim quanh. Foxy lại gần (7 m) thì đài phun tưới lần lượt 4 tượng (tượng ướt sáng lên 0,6 giây). Foxy đánh đủ bốn tượng rồi mới xét (29/12/2026): đúng thứ tự thì đài phun chảy lại và cầu nam nổi, sai thì cả bốn tượng chớp và phát lại đúng giai điệu cũ (bản đầu đổi sang giai điệu mới dài hơn: sai một lần là khó hơn, cắt mạch chơi). Mỗi lượt nước phun đủ bốn con, mỗi con một lần; con đã đánh thì sáng, đánh thêm không tính. Đánh vào đài phun khi chưa đánh tượng nào thì phát lại giai điệu; đang trả lời dở thì không mất gì. Lưu cờ `misty_room_16_fountain_flowing`.
- 15 Cổng Cống (giải đố, 19/12/2026). Kiểm bằng `test_sluice_gates.gd`: ba ô ruộng (nam có 2 trụ Duy Trì, tây 1, đông 1), nước luôn ngập đúng một ô, ban đầu là ô nam. Ô ngập thành bùn (chậm, không lướt) và trụ trong ô không thắp được; nhưng trụ đã cháy trước khi nước tới vẫn cháy hết thời gian. Cổng tây nối ô tây với ô nam, cổng đông nối ô đông với ô nam. Đánh cổng thì nước chảy sang ô kia sau 1,5 giây (ô mới ngập ngay, ô cũ cạn sau). Cổng không có nước ở hai bên chỉ rung. Trụ cháy 8 giây (trước là 2 giây). Cách giải: dồn nước sang đông, thắp 2 trụ nam và trụ tây, dồn nước về nam, thắp trụ đông. Bỏ cổng cống trang trí khỏi phòng để không lẫn với cổng thật.
- 12 Bè Nổi Theo Tời (giải đố, 19/12/2026). Kiểm bằng `test_rafts.gd`: góc tây nam thành hồ sâu, giữa hồ có đảo nhỏ với rương. Ba bè nối bờ với đảo (bè bờ, bè giữa, bè đảo), lúc vào phòng bè giữa chìm. Ba tời trên bờ (cả một combo chỉ quay một lần, vì quay hai lần là về như cũ); quay một tời thì bè của nó và các bè kề bên đổi nổi/chìm (tời bờ đổi bè 1–2, tời giữa đổi cả ba, tời đảo đổi bè 2–3). Bè chìm chặn lối. Lời giải: quay mỗi tời một lần (quay tời giữa trước chỉ làm bè giữa nổi, hai bè kia chìm). Không cho bè đang chở Foxy chìm. Ba bè cùng nổi thì giữ luôn (cờ `misty_room_12_rafts_up`). Rương là nội dung thêm của phòng giải đố này. Bầu Nổ cũ giữ nguyên.
- 02, 10, 33, 39 Nắng Xuyên Tán (thường; làm lại 27/12/2026). Kiểm bằng `test_sunbeams.gd`: mỗi phòng một vệt nắng rộng, rọi từ ngoài mép trên màn hình, trôi thành vòng 1 m trong 40 giây. Chỗ nắng chạm đất rộng 6 m, có vòng xanh bạc hà báo đứng vào được. Foxy đứng trong vòng thì cứ 2 giây hồi 1 máu, vòng đếm chạy theo. Hồi đủ 2 máu thì nắng tắt tới lần nghỉ sau (`RoomStateRegistry`); đầy máu thì không mất lượt. Không hiện chữ (người dùng chốt 27/12/2026): vòng và đồng hồ là đủ.
- 35 Đèn Lồng Bay (thường, 19/12/2026). Kiểm bằng `test_lanterns.gd`: tám đèn lồng giấy dọc các phố. Foxy đi qua trong 1,8 m thì đèn sáng. Đủ tám đèn thì cả dãy bay lên trời trong khoảng 5 giây rồi tan vào sương. Lần sau quay lại, cột đèn trống và phòng sáng hơn (ánh sáng môi trường ×1,25). Cờ `misty_room_35_lanterns_flown`. Không có thưởng.
- 31 Đụn Rơm Ẩn Mình (thường, 19/12/2026). Kiểm bằng `test_haystacks.gd`: ba đụn rơm đi xuyên được, mỗi đụn rộng 1,1 m. Foxy ở trong 1 giây thì quái đang đuổi Foxy mất dấu, và không quái nào thấy Foxy khi Foxy còn ở trong. Bước ra thì mọi quái đang không đuổi ai bị bất ngờ: đòn đầu tiên trúng nó gây gấp đôi sát thương, chỉ một đòn. Quái nhìn lại xung quanh sau 1,5 giây. Thêm `EnemyBase.HIDDEN_META`: quái bỏ qua mục tiêu mang meta này. Bỏ đụn rơm trang trí khỏi phòng để không lẫn với đụn trốn được.
- 01 Ghế Đá Nghỉ Chân (thường, 19/12/2026). Kiểm bằng `test_rest_bench.gd`: hai ghế đá có ô tương tác "Ngồi nghỉ" / "Sit down". Ngồi thì Foxy khoanh chân trên mặt ghế như ở lửa trại và camera lùi ra thấy cả công viên (29/12/2026: ghế to gấp đôi, có mặt ghế thật để Foxy ngồi lên). Ngồi đủ 3 giây (một lần mỗi lần vào phòng) thì chạy nhanh hơn 10% trong 60 giây, có dòng chữ báo ở cả EN và VI. Bấm đi, lướt, đánh hoặc tương tác thì đứng dậy. Thêm `Player.apply_rest()` và hệ số `rest_move_speed_multiplier` trong `player_swamp_status.gd`. Bỏ ghế trang trí khỏi phòng để không lẫn với ghế ngồi được.
- 34 Thuyền Độc Mộc (thường, 19/12/2026). Kiểm bằng `test_dugout.gd`. Phòng có thêm một vịnh ở đông nam, giữa vịnh là đảo nhỏ đặt rương. Thuyền buộc ở bờ tây, có ô tương tác "Chèo ra đảo" / "Row to the islet". Thuyền tự chèo 8 giây; trong lúc đó Foxy không mất máu và quái không thấy Foxy. Tới đảo thì Foxy bước lên bờ, tương tác lần nữa ("Chèo về bờ" / "Row back") để quay lại. Dời Đá 01 và Dương xỉ 01 ra xa nước. Quái giữ nguyên.
- 11 Bóng Người Kéo Xuồng (thường, 19/12/2026). Kiểm bằng `test_ghost_haulers.gd`. Khi Foxy tới gần bờ đông (8 m), bóng sương bốn người hiện dần trên mặt nước, kéo một chiếc xuồng vào bờ trong 6 giây rồi tan. Cảnh không có chữ và không ảnh hưởng gameplay; mỗi lần vào phòng chỉ phát một lần. Chưa gắn với vụ cứu người năm 38, vì lore LOCALIZED chưa có chi tiết này. Ba Nấm và các mạch nước mộ giữ nguyên.
- 03 Mặt Nước Trong (ngắm cảnh, 19/12/2026). Kiểm bằng `test_clear_pool.gd`. Vũng nước trong ở tây bắc, quanh bờ không có cây hay tàn tích (khóa layout mới `view_spots`). Khi Foxy lội vào, bóng Foxy hiện mờ trên mặt nước, lộn ngược và ngả màu nước, đi theo đúng khung hình đang diễn. Bóng nhạt dần trước khi chạm mép vũng. Bóng chép khung hình từ Sprite3D ẩn mà animation vẫn cập nhật, nên không cần thêm shader hay bản Spine thứ hai.
- Quái ra khỏi vùng đất: `check_enemy_reach.gd` cho quái hoạt động trong từng phòng và đo chỗ Foxy không với tới. Lần chạy đầu: 4 phòng lỗi (32, 36, 38, 39), đều do quái đặt sẵn hoặc đáp xuống hồ khoét. Đã dời quái. Thêm node `EnemyLandGuard` vào 4 base scene Misty: quái đứng dưới đất mà ở ngoài vùng đất quá 0,6 giây thì bị đưa về bờ gần nhất. Quái đang bay không bị đụng tới.

1. **Vật đánh trượt / đánh bay** (Quan Tài Trồi 24, Pháo Hoa Xịt 22, Đá Bịt Mạch 18): chung một script "đánh thì vật trượt theo hướng đòn".
2. **Vùng dùng chung có nhịp** (Nước Máu Dâng 44, Giáo Trận 14, Rễ Trồi 17): chung một script "vùng bật/tắt theo nhịp, có báo trước".
3. **Hiệu ứng trạng thái lên cả hai phe** (Lưới Cá 12, Bào Tử Ru Ngủ 27, Vại Màu 20, Bù Nhìn Mồi 19).
4. Giải đố riêng (11, 15, 16, 33, 39, 40, 10).
5. Ngắm cảnh và hỗ trợ (01, 02, 03, 31, 34, 35, 37, 41, 42).

Mỗi gimmick có chữ cho người chơi (tên khi tương tác, gợi ý) phải có EN + VI trong catalog.

## 5. Cần chốt

- ~~Lore: bóng người ở 37 và 41~~: **người dùng duyệt 19/12/2026**. Vẫn không chữ, không mặt.
- ~~Hiệu ứng nghỉ chân 01, hồi máu trong nắng 02, đánh lén 31~~: **người dùng duyệt 19/12/2026**.
- Art: cần thêm quan tài, thùng pháo hoa, vại sơn, cụm giáo, chuông neo, nấm bật, giàn lưới, bia gỗ. Một phần đã có trong [`../art/misty_district_prop_requests.md`](../art/misty_district_prop_requests.md); phần còn lại cần bổ sung vào danh sách.

## Chạy thử trụ Duy Trì bằng dao (20/12/2026)

`sim_pillar_run.gd` cho Foxy chạy thật bằng input từ trụ này sang trụ kia theo đường ngắn nhất và chém mỗi trụ một nhát (đòn tính ngay, không có thời gian vung dao hay phản ứng). Foxy chạy khoảng 9 m/s. Người chơi thật chậm hơn khoảng 0,3 giây mỗi nhát, cộng thời gian ngắm.

| Phòng | Trụ | Chạy hết (sim) | Sáng trước | Sáng sau |
| --- | --- | --- | --- | --- |
| 17 | 4 | 3,3 s | 3,5 s | 5,5 s |
| 18 | 3 | ~3 s (ước theo khoảng cách) | 3,5 s | 5,0 s |
| 22 | 3, có quái | ~2,5 s (ước theo khoảng cách) | 3,0 s | 5,0 s |
| 36 | 2 | 4,1 s | 7,0 s | giữ |
| 15 | 2 ô khô | 1,0–1,4 s | 8,0 s | giữ |

Trước khi chỉnh, 17, 18 và 22 chỉ giải được nếu đi đường hoàn hảo, mà còn chưa tính thời gian vung dao. Sau khi chỉnh còn dư khoảng 1 giây cho người chơi thật. Room 41 từ 29/12/2026 không cần Cung, trụ sáng 4,5 giây.

## Nhịp tuyến chính (20/12/2026)

```
29 00 06 27 42 32 01 33 16 35 36 20 37 13 17 02 39 28 44 14 18 40 03 05
 Đ  L  L  R  G  t  L  Đ  G  t  G  Đ  G  t  G  L  Đ  R  t  Đ  G  G  L  Boss
```
L lửa trại · Đ đánh · R Raid · G giải đố · t phòng thường. Thứ tự đổi ngày 25/12/2026: 29 lên đầu,
Rừng nấm (06, 27, 42) thay chỗ Nghĩa địa (11, 24, 41), nay ở vòng nam.

- **Không phòng giải đố nào trên tuyến chính khóa cửa.** Câu đố chỉ để lấy thưởng, nên người chơi đang chán có thể đi tiếp. Đây là chỗ giữ mood quan trọng nhất; đừng thêm `ExitSeal` vào phòng giải đố. Khóa duy nhất là Đèn Sao ở cổng thành phố 35.
- Đoạn 16 → 17 có 4 phòng giải đố trong 7 phòng, nhưng xen trận ở 20 và lửa trại ở 35, 37. Giữ nguyên.
- **Đoạn 39 → 28 → 44 → 14 là ba trận nặng sau lửa trại 02**, không có chỗ hồi máu nào cho tới 03. Đây là đỉnh vùng nên có thể chấp nhận, nhưng nếu người chơi thử thấy đuối thì đặt ghế nghỉ hoặc lửa trại ở 44 (phòng thường, ★1). Đổi chỗ lửa trại là quyết định thiết kế, chưa làm.

## Đo lại độ khó (25/12/2026)

`sim_fight.gd` nay biết đi vòng qua cây và nước, và ngắm được mọi hướng (chạy không cửa sổ, tua nhanh).
Số cũ ở mục dưới bị cao vì Foxy giả kẹt sau cây. Vẫn là Foxy **không né, không Dash, không dùng gimmick**.

| Tuyến chính | ★ | Máu mất | Thời gian | | Phòng nhánh | Máu mất | Thời gian |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 11 | 0 | 2,0 | 8 s | | 34 | 7,1 | 18 s |
| 29 | 1 | 6,0 (3 quái trên lối đi) | 23 s | | 22 | 10,6 | 17 s |
| 36 | 2 | 4,5 | 14 s | | 31 | 14,5 | 44 s |
| 32 | 0 | 5,5 | 17 s | | 30 | 17,0 | 37 s |
| 13 | 2 | 11,5 | 33 s | | 27 | 20,7 | 32 s |
| 44 | 1 | 13,2 | 23 s | | 19 | 21,2 | 54 s |
| 20 | 3 | 14,5 | 54 s | | 10 | 21,8 | 32 s |
| 14 | 5 | 24,3 | 74 s | | 08 | 21,9 | 49 s |
| 33 | 3 | 27,5 | 41 s | | 26 | 26,2 | 120 s+ |
| 39 | 3 | 12,4–32,8 | 70 s+ | | 25 | 52,1 | 120 s+ |
| 28 | 4 | 34,5 | 45 s | | 21 | 54,4 | 107 s |
| 24 | 4 | 39,8 | 120 s+ | | | | |

Mọi phòng đều dọn được, không con quái nào nằm ngoài tầm với (`check_enemy_reach.gd`, 24 phòng).

## Mô phỏng đánh nhau (20/12/2026)

`sim_fight.gd`: Foxy chạy thẳng tới quái gần nhất và chém liên tục bằng dao, **không né, không Dash, không uống thuốc**, có 1000 máu để luôn dọn hết phòng. Số máu mất là mức người chơi không né phải chịu: chỉ dùng để so các phòng với nhau, không phải số tim thật (Foxy có 8). Mỗi phòng chạy một lần nên có nhiễu. Bản mô phỏng đi đường thẳng nên kẹt ở bờ nước; `gave_up` cao nghĩa là nó không tới được, không phải quái ở ngoài đất (`check_enemy_reach` vẫn đạt).

Tuyến chính (★ theo mục 3):

| Phòng | ★ | Máu mất | Thời gian | Ghi chú |
| --- | --- | --- | --- | --- |
| 11 | 0 | 4,5 | 19 s | |
| 29 | 1 | – | – | bản mô phỏng kẹt sau bùn và kênh, chưa đo được |
| 24 | 4 | 48,6+ | 120 s+ | Raid, chạm giới hạn thời gian |
| 33 | 3 | 45,2 | 52 s | |
| 36 | 2 | 3,0 | 15 s | |
| 20 | 3 | 31,0 | 106 s | |
| 39 | 3 | 12,0+ | 120 s+ | một quái không tới được |
| 28 | 4 | 57,8 | 109 s | |
| 44 | 1 | 34,4 → **19,2** | 51 → 30 s | đổi Đom Đóm thứ hai thành Nấm |
| 14 | 5 | 85,3 | 109 s | đỉnh tuyến, gần gấp đôi phòng ★3–4 |

- **44** là chỗ thở duy nhất giữa 28 và 14, mà hai Đom Đóm bay bổ nhào nặng ngang một phòng ★3. Đã đổi một con thành Nấm.
- Thứ tự chung khớp số sao: 36 < 20 < 33 < 28 < 14. 22 (4 quái quanh sân trụ) mất 42,7, ngang 33.
- Phòng ngoài tuyến: 08 26 · 10 38,7+ · 13 15 · 19 24,5 · 21 54,9+ · 23 24,5+ · 25 48,8+ · 26 35,5+ · 27 21,7 · 30 21,6 · 31 20 · 32 13,4 · 34 9,9 · 38 20,7 · 42 1,5.

