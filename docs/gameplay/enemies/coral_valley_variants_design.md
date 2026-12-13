# Biến thể quái Coral Valley (đề xuất)

Ba biến thể cho `room_25`–`room_34`. Các vùng này đã có cơ chế riêng (sét, khe xỉ, bè)
nhưng vẫn dùng bộ quái của nửa đầu. Mỗi biến thể đổi **một** điều trong cách đánh quái cũ
và gắn với một vùng.

Thùng Dễ Nổ đã dựng (`gameplay/enemies/barrel/volatile_barrel.tscn`) và đặt vào bảy phòng;
thử riêng bằng `world/tests/volatile_barrel_playground.tscn`.
Ốc Dẫn Sét đã dựng (`gameplay/enemies/hermit_crab/stormshell_hermit.tscn`),
đặt vào bảy phòng mưa và sét; thử riêng bằng `world/tests/stormshell_hermit_playground.tscn`. Cua Giáp Rèn
chưa làm.
Mọi con số là giá trị khởi điểm, chưa cân bằng qua chơi thử.

## Tổng quan

| Biến thể (VI / EN) | Quái gốc | Vùng | Người chơi phải làm gì khác | Độ khó làm |
| --- | --- | --- | --- | --- |
| Thùng Dễ Nổ / Volatile Barrel | Barrel | Vịnh Xác Tàu, Mũi Bão | Chọn lúc và chỗ kết liễu | Thấp |
| Ốc Dẫn Sét / Stormshell Hermit | Hermit Crab | Mũi Bão | Phản công nhanh rồi rút khỏi vòng sét | Trung bình |
| Cua Giáp Rèn / Forge-Plated Crab | Crab | Ngục Rèn | Đánh vòng sau hoặc đợi nó hạ càng | Cao |

Thứ tự làm: Thùng, Ốc, Cua.

## Luật chung

- Kế thừa scene của quái gốc; chỉ đổi phần ghi ở dưới. Sát thương, tốc độ, đồ rơi giữ nguyên.
- Máu cao hơn quái gốc, khai trong `data/enemies/` (mức Phiêu lưu): Thùng Dễ Nổ 12 (gốc 8),
  Ốc Dẫn Sét 10 (gốc 5). Độ khó khác nhân hệ số như mọi quái.
- Dùng lại `journal_entry` của quái gốc: không thêm mục sổ tay, nhiệm vụ diệt quái vẫn đếm.
- **Thay** quái thường trong đợt đã có, không cộng thêm số lượng.
- Lần đầu gặp chỉ có một con, đi với ít quái phụ, để người chơi kịp hiểu.
- Phải nhận ra được từ xa bằng hình dáng hoặc chi tiết sáng, không chỉ đổi màu.
- Chưa làm bản elite.

## Đợt chủ đề

Vài đợt chỉ xoay quanh một biến thể để có ý đồ riêng; các đợt khác chỉ trộn một con.

| Phòng | Đợt | Đội hình | Ý đồ |
| --- | --- | --- | --- |
| `room_21` | phục kích đầu | 3 Ốc Dẫn Sét | làm quen vòng sét của nhiều con cùng lúc |
| `room_28` | 2 | 3 Ốc Dẫn Sét | sét từ cột thu lôi và từ vỏ ốc |
| `room_31` | 1 | 4 Ốc Dẫn Sét | đỉnh điểm, lúc bão của phòng còn nhẹ |
| `room_30` | 2 | 3 Thùng Dễ Nổ, 2 Crab | kho thuốc súng: kích một thùng, cả cụm nổ theo |

## 1. Thùng Dễ Nổ

**Cách đánh:** nhịp bắn như Barrel thường nhưng đạn màu đỏ. Viên cuối mỗi loạt là quả bom
to hơn, nhấp nháy, bay cầu vồng tới chỗ Foxy đứng lúc bắn; vòng báo 1,2 m hiện sẵn ở đó
suốt 0,9 s rồi nổ (Foxy 1, quái 2). Đạn chạm tường hoặc trúng Foxy giữa đường, hay thùng
chết khi bom còn bay, thì bom không nổ. Khi chết, thùng để lại vòng báo rồi nổ to:

| Thông số | Giá trị |
| --- | --- |
| Thời gian báo | 1,0 s |
| Bán kính | 4,0 m (đường kính 8 m) |
| Sát thương | Foxy 1; quái 5 (đủ hạ Crab); elite nhận một nửa; boss không trúng |

- Vụ nổ không chọn phe, giống luật sét đã dạy ở `room_27`. Người chơi có thể hạ thùng giữa
  đám cua.
- Vụ nổ khi chết kích nổ luôn Thùng Dễ Nổ khác trong vòng, dù còn đầy máu. Thùng bị kích
  vẫn để lại vòng báo riêng, nên nổ dây chuyền vẫn né được.
- **Hình:** thùng quấn dây cháy chậm, ngòi có đốm lửa nhấp nháy.
- **Đặt ở:** trừ đợt chủ đề, mỗi phòng 1 con, trong đợt không phải đợt đầu và không có elite.

  | Phòng | Đợt | Cách đặt |
  | --- | --- | --- |
  | `room_16`, `room_22`, `room_31`, `room_34` | 2 | thay 1 Barrel |
  | `room_18` | đảo đông, đợt 2 | thay 1 Barrel |
  | `room_25` | 2 | thêm 1, đợt thành 6 quái |
  | `room_30` | 2 | đợt chủ đề 3 thùng |

  Không đặt ở phòng đi bè, hành lang hẹp và các phòng đầu game.
- **Kỹ thuật:** `StormStrike` với profile `barrel/volatile/powder_blast.tres`; hình sinh bằng
  `tools/art/make_powder_barrel_atlas.py`.

## 2. Ốc Dẫn Sét

**Cách đánh:** lao như Hermit Crab. Khi bắt đầu choáng sau cú lao, cột thu lôi gọi **ba cú
sét xếp tam giác** quanh nó (tâm cách ốc 3 m), một đỉnh quay về phía Foxy. Sát bên con ốc
là chỗ an toàn: áp sát thì được phản công, lùi ra thì dễ trúng.

Đây là quái đặc trưng của các phòng mưa và sét.

| Thông số | Giá trị |
| --- | --- |
| Profile | `storm_lightning` (vòng 1,9 m, báo 1,15 s) |
| Choáng sau cú lao | 1,6 s (giữ nguyên) |
| Số con tối đa mỗi đợt | 1 |

- Hạ nó trước khi sét giáng thì cú sét bị hủy.
- Sét trúng Foxy và quái khác, **không trúng chính nó**, nếu không nó tự chết khi người chơi
  chỉ đứng đợi.
- **Hình:** vỏ và càng xanh đá, cột thu lôi gãy thay cho san hô trên vỏ, tia điện lớn dần cùng
  vòng báo. Sinh bằng `tools/art/make_stormshell_atlas.py`.
- **Đặt ở:** các phòng mưa và sét, thay 1 Hermit Crab mỗi phòng. `room_21`, `room_28` và
  `room_31` dùng đội hình ở mục "Đợt chủ đề".

  | Phòng | Chỗ thay |
  | --- | --- |
  | `room_27` | ốc luyện tập (lần gặp đầu) |
  | `room_21`, `room_29` | đợt phục kích đầu |
  | `room_25`, `room_30`, `room_31` | đợt 1 |
  | `room_28` | đợt 2 |
- **Kỹ thuật:** nhóm `lightning_proof` bỏ qua mọi tia sét; `HermitCrab.on_dash_stun_started`
  là điểm móc khi bắt đầu choáng.

## Luật chung của ốc sét

- **Miễn nhiễm sét:** cả loại thường lẫn loại to không mất máu, không choáng vì tia sét nào: sét
  trời, cột thu lôi, sét của chính nó hay của con ốc khác. Khe xỉ và mạch nước phun vẫn có tác
  dụng.
- **Sét báo xuất hiện:** lần đầu người chơi nhìn thấy, một tia sét giáng xuống con ốc (không gây
  sát thương), ở mọi phòng và mọi lần. Loại to dùng tia lớn hơn (`giant_arrival.tres`, loại
  thường `stormshell_arrival.tres`, gán ở `StormRod.arrival_profile`).

## Mini boss: Ốc Sét Khổng Lồ

Đợt cuối của `room_22`, `room_28` và `room_31`, mỗi đợt chỉ có một con (`gameplay/enemies/hermit_crab/giant_stormshell.tscn`).
Đánh như Elite Hermit Crab: ba cú lao liên tiếp rồi choáng.

| Skill | Khi nào | Cách hoạt động |
| --- | --- | --- |
| Tam Giác Sét | từ nửa máu trở lên, khi choáng | 3 cú sét xếp tam giác quanh nó như ốc thường, tâm cách 4,5 m |
| Vệt Sét | luôn có | mỗi cú lao để lại dãy sét dọc đường lao (cách 2,6 m, vòng 1,6 m, báo 1,0 s) |
| Sét Truy Đuổi | dưới nửa máu, khi choáng, thay Tam Giác Sét | 5 cú sét, cách nhau 0,5 s, đánh vào chỗ Foxy đang đứng (vòng 1,9 m, báo 0,9 s) |

Máu 40 ở mức Phiêu lưu. Hạ nó thì sét đang chờ bị hủy.

Con to không nằm trong nhóm quái ngẫu nhiên nào. Raid đã dọn xong thì không diễn lại trong
cùng lượt chơi, nên mỗi phòng chỉ gặp một lần. `room_22` đứng trước `room_27` (lần gặp đầu
của Ốc Dẫn Sét); nếu khó quá khi chơi thử thì bỏ đợt ở phòng này trước.

### Gọi lại ở `room_31`

`world/gimmick/storm/storm_recall_rod.tscn`: cột thu lôi ánh vàng hiện ra khi raid đã dọn xong.
Bấm nút tương tác để gọi con to (`giant_stormshell_recall.tscn`); cửa không khóa. Hạ được thì
phải nghỉ lửa trại (hoặc chết) mới gọi lại được. Rời phòng hay chết giữa trận thì cột vẫn sẵn
sàng. Cột có spawner riêng nên không ảnh hưởng tiến trình raid.

## Đồ rơi

| Quái | Vật phẩm | Rơi kèm | Vàng |
| --- | --- | --- | --- |
| Thùng Dễ Nổ | 50% 1 túi thuốc súng | 2–3 đạn shotgun | 50% 2–5 |
| Ốc Dẫn Sét | 1 vỏ ốc | 25% 1 bình thể lực nhỏ | 50% 2–5 |
| Ốc Sét Khổng Lồ | 4 vỏ ốc | 1 bình thể lực nhỏ | 20–25 |
| Ốc Sét Khổng Lồ gọi lại | 2 vỏ ốc | 50% 1 bình thể lực nhỏ | 10–15 |

Ô "rơi kèm" là `bonus_drop_*` trong `EnemyData`, được tung độc lập với vật phẩm chính.

## 3. Cua Giáp Rèn

**Cách đánh:** cua đeo tấm giáp rèn ở phía trước. Đòn từ phía trước bật ra.

| Thông số | Giá trị |
| --- | --- |
| Góc được che | 120° phía trước |
| Sát thương qua giáp | 25%, không gây choáng, không đẩy lùi |
| Hạ càng sau khi kẹp | 1,2 s (cua thường 0,5 s), giáp mất tác dụng |
| Trễ khi quay mặt | 0,5 s |

- Hai cách thắng: lướt ra sau lưng, hoặc dụ nó kẹp hụt rồi đánh trong 1,2 s.
- Sét, khe xỉ và vụ nổ đi xuyên giáp.
- Phản hồi bắt buộc: tiếng kim loại và tia lửa khi giáp chặn, để người chơi không tưởng là lỗi.
- **Hình:** tấm sắt đinh tán che mặt trước; khi hạ càng thì tấm sắt chúi xuống đất.
- **Đặt ở:** `room_32` (lần đầu, một con), `room_34`. Tối đa 2 con mỗi đợt.
- **Kỹ thuật:** ghi đè `receive_damage`, so hướng nguồn sát thương với
  `last_facing_direction`; thêm trễ quay mặt khi đuổi. Cần thử kỹ với vũ khí tầm xa, Charm và
  đòn đẩy.

## Không làm biến thể

- **Coral Skeleton:** đã có ngủ, hai kiểu bắn và bản elite tạo mây độc.
- **Các elite:** đã là trận riêng; thêm biến thể làm loãng.

## Cần chốt trước khi làm

1. Tên VI/EN, đối chiếu với glossary §13 của hồ sơ cốt truyện. "Powder Barrel" đã là kỹ năng
   của Blubberbeard nên không dùng cho thùng.
2. Art: thêm attachment vào rig Spine hiện có hay chỉ gắn sprite phụ.
3. Đợt và vị trí cụ thể trong từng phòng, chốt khi đọc scene. Sau đó cập nhật
   [đặt quái](../../world/coral_valley_enemy_placement.md) và
   [các tuyến mở rộng](../../world/coral_valley_expansion.md).

## Kiểm tra khi triển khai

- Đợt kế vẫn được gọi đúng khi quái chết vì nổ hoặc sét.
- Cửa Raid mở và rương hiện đúng khi con cuối chết vì vụ nổ của chính nó.
- Thử trên bản web: vòng báo và hiệu ứng nổ không gây khựng lần đầu.
