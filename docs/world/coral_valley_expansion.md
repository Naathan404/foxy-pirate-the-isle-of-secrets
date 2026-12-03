# Coral Valley: các vòng mở rộng

Mười phòng `room_25`–`room_34` là ba vùng có thời tiết và cơ chế riêng, không lặp lại cách
chơi của các phòng cũ. Mỗi phòng có nền cát bake riêng (`.claude/skills/coral-valley-room-art/
scripts/layouts/room_XX.json`), dấu ấn riêng và một ý đồ chơi chưa phòng nào dùng. Cơ chế dùng
chung (sét, khe xỉ, thời tiết, bè) mô tả ở [Sét, khe xỉ, thời tiết và bè](../systems/storm_hazards.md).

## Kết nối

Mọi mũi tên dưới đây đều đi hai chiều. Tuyến mới có sáu điểm nối vào map cũ:
`18`, `19`, `21`, `23`, `11`, `14`. Không có phòng mới nào là ngõ cụt.

```mermaid
flowchart LR
    R18[18: Raid Hai Đảo] --- R25[25: Đồn Hàng Dạt]
    R25 --- R26[26: Phà Nanh Đôi]
    R26 --- R27[27: Bãi Sét Đầu]
    R27 --- R19[19: Silas]
    R26 --- R28[28: Đồn Thu Lôi]
    R28 --- R29[29: Chuyến Bè Giữa Bão]
    R29 --- R21[21: Bãi Cọc Neo]
    R29 --- R30[30: Bãi Hàng Kẹp Lửa]
    R30 --- R31[31: Mắt Bão]
    R31 --- R23[23: Vòng Thời Gian]
    R11[11: Vách San Hô] --- R32[32: Sân Ngục]
    R32 --- R33[33: Lò Rèn Ngục / Tortuga]
    R33 --- R34[34: Bãi Xỉ]
    R34 --- R14[14: Vườn San Hô]
```

Các tuyến cũ khép vòng:

- `02 → 17 → 18 → 25 → 26 → 27 → 19 → 04 → 03 → 02`.
- `04 → 19  27 → 26 → 28 → 29 → 21 → 05 → 04`.
- `21 → 22 → 23 → 31 → 30 → 29 → 21`.
- `04 → 11 → 32 → 33 → 34 → 14 → 13 → 05 → 04`.

Không nối tuyến mới vào `06`, `07`, `08`: cổng năm Ngọc Triều tại `05` vẫn bắt
buộc trước boss. Các phòng ẩn và phần thưởng ngọc/Charm cũ vẫn giữ nguyên.

## Ba vùng thời tiết

Thời tiết nặng dần khi đi sâu vào vòng phía nam, còn vòng phía bắc là trại tù của Blubberbeard.

| Vùng | Phòng | Thời tiết | Vai trò |
| --- | --- | --- | --- |
| Vịnh Xác Tàu | `25`, `26`, `27` | Sau bão: mưa phùn, trời xám, chớp xa hiếm | Dạo đầu; `27` dạy luật sét |
| Mũi Bão | `28`, `29`, `30`, `31` | Bão thật: mưa nặng, gợn mưa, chớp khi sét giáng, biển đen | Mỗi phòng dùng sét một kiểu |
| Ngục Rèn | `32`, `33`, `34` | Khói than: viền tối ấm, tàn lửa bay, tro rơi | Trại tù nơi Blubberbeard giam Master Tortuga |

Phòng Raid vùng nam và bãi xỉ (`25`, `28`, `31`, `34`) giữ biển đỏ theo ngôn ngữ màu, được làm sẫm theo vùng.

## Nội dung từng phòng

| Scene | Tên | Cách chơi | Cửa |
| --- | --- | --- | --- |
| `room_25` | **Đồn Hàng Dạt** (Raid, đỏ) | Ba đợt **đổ bộ bằng bè**: mỗi đợt một bè cập một bãi (bắc, đông nam, tây) trong lúc rung báo, quái trồi lên trước mũi bè. Vệt kéo bè trên cát chỉ ba bãi; giữa đảo là vòng đồn thùng hàng và gỗ trôi làm chỗ nấp. Đợt cuối là Elite Hermit cập bãi tây cạnh đường về `18`. | Trái `18`, phải `26` |
| `room_26` | **Phà Nanh Đôi** | Hai bè chạy vòng liên tục giữa hai đảo, lệch nhau nửa vòng, **không dừng ở bến**. Lên bè khi nó trượt dọc mép đảo, xuống khi nó trượt dọc mép đảo bên kia. Mỗi đảo một Barrel bắn vào người đang đi bè; thủy triều quét mép ngoài như cũ. Dấu ấn: hai xác bè vỡ dạt trên bãi nam. | Trái `25`, phải `28`, trên `27` ở đảo tây |
| `room_27` | **Bãi Sét Đầu** | Phòng dạy sét. Khi Foxy tới gần, sét giáng vào cột thu lôi giữa bãi, đốt hai con cua đang bới thùng hàng và làm thùng vỡ: luật "sét không chọn phe" hiện ra trước mắt. Sau đó vòng sét rơi quanh Foxy, hai quái luyện tập để thử dụ vào vòng. Nền cát ướt có vết sét hóa thủy tinh. | Trên `19`, dưới `26` |
| `room_28` | **Đồn Thu Lôi** (Raid, đỏ) | Ba cột thu lôi; bão chỉ chạy trong trận, mỗi lượt đánh một cột (đèn báo 2,2 s, vòng 3,4 m) và tóe **tia phụ** sang tối đa 3 quái trong 6,5 m. Đứng ngoài vòng, kéo quái lại gần cột. Đợt 2 có hai Barrel trồi ngay dưới chân cột; elite chỉ nhận 60% sát thương nhưng vẫn bị choáng. | Trái `26`, phải `29` |
| `room_29` | **Chuyến Bè Giữa Bão** | Một bè lớn chở Foxy giữa bờ tây và bến đông, mỗi chiều vòng ra biển (nam khi đi, bắc khi về), khoảng 12 s. Sét chỉ đánh lên boong khi bè đang chạy, vòng trôi theo bè; hai Barrel trên bờ tây bắn vào tuyến bè. Cần trên boong cho bè chạy, cần ở mỗi bến gọi bè về. | Trái `28`, phải `30`, trên `21` |
| `room_30` | **Bãi Hàng Kẹp Lửa** | Phục kích không khóa cửa. Bảy thùng hàng thành ba cụm chỗ nấp; Barrel bắn chéo từ bờ bắc rồi từ bờ nam. Bão nổi theo trận phục kích và **phá dần thùng hàng** trong vòng sét, nên chỗ nấp vơi đi và người chơi phải tiến lên. | Trái `29`, phải `31` |
| `room_31` | **Mắt Bão** (Raid, đỏ) | Trận cuối vùng bão trên một đảo. Đợt 1 tới theo nước rút, đợt 2 vòng xương vây Foxy, đợt 3 Elite Crab trồi giữa vòng vết sét. Bão leo thang theo đợt: 1, rồi 2, rồi 3 vòng mỗi lượt. Rương xuất hiện ở tâm. | Trái `30`, trên `23` |
| `room_32` | **Sân Ngục** (Raid) | Hai dãy song sắt cắt ngang sân, mỗi dãy có **một đoạn gỉ** phá được. Phá dãy nam, đi dọc hành lang buồng giam, phá dãy bắc để vào sân trong. Lính canh xương phục kích ở sân nam; hai Barrel bắn từ sân trong, song sắt nguyên chặn đạn. Lính canh trồi lên thì cổng đá chặn cả hai cầu tàu; dọn xong cổng mở và rương vàng (8–13) hiện ở sân nam. | Dưới `11`, phải `33` |
| `room_33` | **Lò Rèn Ngục** | Phòng cốt truyện, không quái. Master Tortuga bị Blubberbeard xích ở đe trước lò rèn hải tặc treo cờ đầu lâu râu; buồng giam song sắt có cửa đã bung, thùng vũ khí rèn cho hải tặc, đuốc và ánh lò. Lần nói chuyện đầu là cuộc giải cứu: Tortuga về Castaway Cove. | Trái `32`, phải `34` |
| `room_34` | **Bãi Xỉ** (Raid, đỏ) | Bãi đổ xỉ của lò rèn. Trong trận, **khe xỉ phun theo nhịp cố định** 2,8 s: hàng bắc, hàng giữa (chừa tâm), hàng nam, rồi chéo. Vị trí khe là vết cháy trên nền, nên nhịp học được. Đợt cuối là Elite Hermit chặn đường về vườn `14`. | Trái `33`, dưới `14` |

## Nhịp và tính công bằng

- Mọi vòng sét và khe xỉ đều có báo trước; vòng là toàn bộ vùng trúng. Sét trên bè không đẩy
  lùi để không hất Foxy xuống biển.
- Đợt Raid mới có thể bắt đầu khi còn 1 quái; nghỉ giữa đợt 0,5–0,6 giây. Không tăng sát thương
  hoặc tốc độ tấn công của quái toàn cục.
- Bão của Raid và phục kích tắt ngay khi dọn xong, kể cả vòng đang báo.
- Các Raid khóa cửa có cổng đá ở mọi cửa mở và bật `locked_exit_paths_walkable`.
- Rương mới dùng `raid_chest.tscn`; cờ hoàn thành giữ ID cũ của từng stage
  (`coral_valley_room_25_siege_cleared`, `…_28_siege_cleared`, `…_31_west_cleared`,
  `…_34_siege_cleared`, `…_30_ambush_cleared`, `…_32_ambush_cleared`). Raid hai đảo cũ của
  `26` và stage đảo đông của `31` đã bỏ; cờ cũ trong save không còn được đọc.
- Phòng `33` không có lửa trại và không bật `safe_room`.

## Tuyển Master Tortuga

Theo cốt truyện, Blubberbeard bắt Master Tortuga và giam ông ở Coral Valley để rèn vũ khí cho
hắn. `32` là sân ngục, `33` là lò rèn nơi ông bị xích, `34` là bãi đổ xỉ của lò.

`MasterTortugaNpc.first_meeting` bật trên NPC trong `room_33`.
`requires_recruitment` bật trên instance ở Castaway Cove.

1. Chưa có cờ `master_tortuga_recruited`: NPC xuất hiện ở `33`, chưa có ở hub.
2. Tương tác chạy `dialog/npcs/master_tortuga/first_meeting.dtl`; cờ chỉ được đặt
   khi hội thoại hoàn tất, không phải ngay khi bước vào phòng.
3. Shop mở sau hội thoại. NPC ở lại trong lần ghé hiện tại để tránh biến mất
   giữa cuộc nói chuyện; từ lần nạp scene tiếp theo, hắn ở hub và rời phòng `33`.
4. Cờ dùng `GameManager.set_story_flag`, đi cùng hệ save/load story flags hiện có.
   New Game xóa cờ như các cờ cốt truyện khác. Save cũ chưa có cờ cũng cần gặp
   Tortuga tại `33` để mở lại dịch vụ ở hub.

Thoại `first_meeting.dtl` đã viết lại theo bối cảnh tù nhân: Tortuga bị xích ở lò rèn, nhờ Foxy phá bãi xỉ để cả hai thoát, rồi dời đe về Castaway Cove.

## Kiểm tra thủ công

Đi cả hai chiều mỗi vòng, nhất là `23 → 31` và `28 → 26`. Ở `27` vào từ cả hai cửa để xem cú
sét mở màn. Ở `29` đi bè cả hai chiều và gọi bè từ hai bến. Ở `26` thử nhảy lên và xuống ở cả hai
đảo. Ở `32` thử đi xuyên song sắt nguyên (phải bị chặn). Nói chuyện ở `33` trước khi quay về hub.
Dùng New Game hoặc save chưa có cờ tuyển Tortuga để kiểm tra lần gặp đầu.
