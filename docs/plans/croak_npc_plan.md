# Kế hoạch làm NPC Bà Croak

> **Đã triển khai (2026-12-11)** theo chốt của game designer: hai tab Pha thuốc và Nâng cấp,
> dùng được ở đầm và Hub, không cần sửa lều. Không làm nhiệm vụ thu thập. Tài liệu hiện hành:
> [Bà Croak](../gameplay/npcs/madame_croak.md); nội dung dưới đây là kế hoạch ban đầu.

> Trạng thái: **đề xuất, chờ chốt** (11/12/2026). Chưa có code nào được viết.
> Lore: [Narrative Context](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md)
> §5.4, §11–14. Phòng: [Misty Swamp layout](../world/misty_swamp_layout.md).

## Mục tiêu

Bà Croak là người **pha thuốc từ nguyên liệu đầm lầy**. Người chơi có lý do gom nguyên liệu
Misty thay vì chỉ bán cho Silas, và có thêm một NPC để đưa về Hub.

| NPC | Dịch vụ | Trả bằng |
| --- | --- | --- |
| Silas | Bán thuốc làm sẵn, nâng sức mang | Vàng |
| Tortuga | Chế tạo, cường hóa vũ khí | Nguyên liệu + vàng |
| **Croak** | **Pha thuốc rẻ hơn mua** | **Nguyên liệu đầm lầy + ít vàng** |

## Đã có sẵn

- Phòng `misty_swamp/map/room_06` tên "Lều Ếch Phù Thủy": có lửa trại, đang đặt tạm NPC Nấm.
- Lều Croak ở Hub, đủ ảnh đổ nát và hoàn chỉnh (`croak_hut.tscn`).
- Trang nhật ký `madame_croak_formulas`, tự mở khi có cờ `madame_croak_met`.
- 6 loại thuốc và nguyên liệu: Mushroom Cap, Fireflies Tail, Venom Vine, Misty Swamp Weed.
- Hệ thống dùng lại được: `BaseNpc`, Dialogic, `BuildingDefinition` (sửa công trình),
  story flag (giữ qua chết và save).

**Còn thiếu:** hình nhân vật. Chưa có sprite hay Spine nào của Croak, chỉ có icon nhật ký.

## Luồng người chơi

1. **Gặp lần đầu (room_06):** Croak mải thí nghiệm, hỏi Foxy có mang nguyên liệu không.
   Đặt `madame_croak_met`, nhật ký mở.
2. **Nhờ gom nguyên liệu:** 3 Mushroom Cap + 2 Misty Swamp Weed. Giao xong được pha thử miễn
   phí 2 bình máu nhỏ và mở quầy pha thuốc ngay trong đầm.
3. **Sau khi hạ Seraphina:** Croak muốn chuyển về Castaway Cove (không phải được cứu khỏi giam
   giữ; lore không nói bà bị bắt). Đặt `madame_croak_recruited`.
4. **Hub:** sửa lều (nguyên liệu + vàng), sau đó Croak dọn vào và mở đủ công thức.

Nếu người chơi hạ Seraphina trước khi gặp Croak, room_06 gộp bước 1 và 3.

## Công thức (số liệu nháp, cần playtest)

| Thành phẩm | Nguyên liệu | Vàng | Giá mua ở Silas |
| --- | --- | --- | --- |
| Máu nhỏ | 1 Mushroom Cap | 5 | 25 |
| SP nhỏ | 1 Fireflies Tail | 5 | 20 |
| Song Linh nhỏ | 1 Mushroom Cap + 1 Fireflies Tail | 5 | 30 |
| Máu lớn | 2 Mushroom Cap + 1 Swamp Weed | 15 | 50 |
| SP lớn | 2 Fireflies Tail + 1 Swamp Weed | 10 | 35 |
| Song Linh lớn | 2 Mushroom Cap + 2 Fireflies Tail + 1 Venom Vine | 10 | 60 |

Mỗi nguyên liệu bán cho Silas được 5 vàng, nên pha vẫn rẻ hơn bán rồi mua. Thuốc bán lại chỉ
2–6 vàng, không tạo vòng lặp kiếm tiền. Pha thuốc vẫn tuân theo giới hạn mang thuốc hiện có.
Tên hiển thị lấy đúng theo catalog dịch và glossary §13 khi làm.

## Giai đoạn triển khai

| # | Nội dung | Xong khi |
| --- | --- | --- |
| M1 | `CroakNpc` + dữ liệu, hình tạm, thay NPC Nấm ở room_06, hội thoại gặp lần đầu EN/VI | Vào phòng nói chuyện được, nhật ký mở, save/load và chết không lặp cảnh |
| M2 | Công thức dạng `Resource`, dịch vụ pha thuốc, bảng pha theo style Tortuga/Silas | Trừ đúng nguyên liệu và vàng; thiếu đồ hoặc đầy thuốc thì không trừ gì |
| M3 | Nhiệm vụ gom nguyên liệu, hiện trên HUD nhiệm vụ và bản đồ | Nhận, theo dõi, giao được; quà chỉ phát một lần |
| M4 | Tuyển mộ sau Seraphina, `croak_hut.tres`, Croak xuất hiện ở Hub | Đủ cả hai thứ tự gặp trước/sau boss; room_06 không còn Croak sau khi chuyển đi |
| M5 | Hình chính thức và animation (idle, khuấy nồi, nói chuyện), âm thanh, soát EN/VI, test | Ảnh được tối ưu theo `AGENTS.md`; chụp màn hình cả hai ngôn ngữ |

M1–M2 đã đủ để chơi thử. M5 có thể chạy song song nếu có người vẽ.

**Để sau (không thuộc đợt này):** thuốc hiệu ứng mới, ví dụ đóng chai tác dụng của Bông Bật
Gió (đi qua bùn không chậm) và Hạt Soi Sáng (nhìn trong sương). Cần thêm loại thuốc, HUD và dữ
liệu save, nên chỉ làm sau khi vòng pha thuốc cơ bản đã ổn.

## Cần kiểm tra khi bắt đầu

- Nguồn rơi của từng nguyên liệu trong Misty, nhất là Misty Swamp Weed, có đủ cho công thức.
- Trận Seraphina đã ghi nhận chiến thắng đúng vào `boss_encounters` để M4 đọc được.
- NPC Nấm còn được dùng ở đâu khác trước khi gỡ khỏi room_06.

## Cần chốt trước khi làm

| Câu hỏi | Đề xuất |
| --- | --- |
| Croak làm dịch vụ gì? | Pha thuốc như trên, chưa thêm nâng cấp vĩnh viễn |
| Pha được ngay trong đầm hay chỉ sau khi về Hub? | Ngay trong đầm, vì đó là lúc cần thuốc nhất |
| Có bắt sửa lều mới cho Croak về Hub không? | Có, giống Tortuga và lò rèn |
| Hình nhân vật do ai làm? | Dùng hình tạm cho M1–M4; Spine nếu có họa sĩ, không thì sprite |
