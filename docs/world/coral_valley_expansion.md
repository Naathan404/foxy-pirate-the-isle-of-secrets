# Coral Valley: các vòng mở rộng

Mười phòng `room_25`–`room_34` là ba vùng có thời tiết và cơ chế riêng, không lặp lại cách
chơi của các phòng cũ. Mỗi phòng có nền cát bake riêng (`.claude/skills/coral-valley-room-art/
scripts/layouts/room_XX.json`), dấu ấn riêng và một ý đồ chơi chưa phòng nào dùng. Cơ chế dùng
chung (sét, khe xỉ, thời tiết, bè) mô tả ở [Sét, khe xỉ, thời tiết và bè](../systems/storm_hazards.md).

## Crate tiếp tế và loot

`CargoProp` (các scene `cargo_1`, `cargo_2`, `cargo_3`) chọn đúng một kết quả mỗi
lần bị phá, thay cho các lượt roll độc lập trước đây. `loot_weights` trong
`world/objects/cargo_prop.gd` là cấu hình chung; mặc định tổng trọng số bằng 100:

| Phần thưởng | Tỉ lệ |
| --- | --- |
| Healing Potion lớn | 5% |
| Small Healing Potion | 10% |
| Stamina Potion lớn | 3% |
| Small Stamina Potion | 7% |
| Wooden Arrow | 15% |
| Hellfire Shell | 10% |
| Vàng | 35% |
| Không có loot | 15% |

Mũi tên rơi 3–6 mũi (`arrow_min`/`arrow_max`), đạn shotgun rơi 1–3 viên
(`shotgun_shell_min`/`shotgun_shell_max`). Các vật phẩm còn lại rơi 1 món theo
`drop_quantity` mặc định. Vàng dùng `gold_min` và
`gold_max` của từng crate (mặc định 2–3). Đổi bảng crate không đổi loot rương thưởng.
Các crate có sẵn, kể cả tại Silas Tent/chợ đen, đều dùng bảng chung này.

Bổ sung nhóm `RaidSupplies` ở các raid khó, đặt quanh đấu trường thay vì giữa
đường ra vào, điểm thưởng hoặc tọa độ quái trồi lên:

| Room | Crate bổ sung |
| --- | --- |
| `16` | 4 |
| `22` | 2 |
| `25` | 2 |
| `28` | 2 |
| `31` | 3 |
| `34` | 2 |

Crate mới dùng cơ chế phá và ghi nhớ trạng thái đồ vật hiện có của phòng.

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
    R22[22: Đập Thủy Triều] --- R36[36: Chợ Đen Trú Bão]
    R36 --- R30
    R34 -. phá đống xỉ sau Raid .- R37[37: Kho Lậu của Silas]
```

Các tuyến cũ khép vòng:

- `02 → 17 → 18 → 25 → 26 → 27 → 19 → 04 → 03 → 02`.
- `04 → 19  27 → 26 → 28 → 29 → 21 → 05 → 04`.
- `21 → 22 → 23 → 31 → 30 → 29 → 21`, cắt ngang được qua `22 → 36 → 30`.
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
| `room_25` | **Đồn Hàng Dạt** (Raid, đỏ) | Ba đợt **đổ bộ bằng bè**: mỗi đợt một bè cập một bãi (bắc, đông nam, tây) trong lúc rung báo, quái trồi lên trước mũi bè. Vệt kéo bè trên cát chỉ ba bãi; giữa đảo là vòng đồn thùng hàng và gỗ trôi làm chỗ nấp. Đợt cuối là Elite Hermit cập bãi tây cạnh đường về `18`. Trong trận, mạch nước phun theo mẫu cố định 3 s (hai đường chéo rồi trục giữa), hất mạnh và trúng cả quái đổ bộ. | Trái `18`, phải `26` |
| `room_26` | **Phà Nanh Đôi** | Hai bè, mỗi bè chỉ chạy từ bến của mình **ra tới giữa biển**. Mỗi đảo có hai cần: một cần gọi bè bờ này về, một cần đưa bè bờ kia ra giữa. Gọi bè bờ kia ra, lên bè bờ này, đánh cần trên boong; hai bè ghép lại thì bước sang và đi tiếp. Mỗi đảo một Barrel bắn vào người đang đi bè; thủy triều quét mép ngoài như cũ. Dấu ấn: hai xác bè vỡ dạt trên bãi nam. | Trái `25`, phải `28`, trên `27` ở đảo tây |
| `room_27` | **Bãi Sét Đầu** | Phòng dạy sét. Khi Foxy tới gần, sét giáng vào cột thu lôi giữa bãi, đốt những con cua đang bới thùng hàng và làm thùng vỡ: luật "sét không chọn phe" hiện ra trước mắt. Sau đó vòng sét rơi quanh Foxy, các quái luyện tập để thử dụ vào vòng. Nền cát ướt có vết sét hóa thủy tinh. | Trên `19`, dưới `26` |
| `room_28` | **Đồn Thu Lôi** (Raid, đỏ) | Ba cột thu lôi; bão chỉ chạy trong trận, mỗi lượt đánh một cột (đèn báo 2,2 s, vòng 3,4 m) và tóe **tia phụ** sang tối đa 3 quái trong 6,5 m. Đứng ngoài vòng, kéo quái lại gần cột. Đợt 2 có hai Barrel trồi ngay dưới chân cột; elite chỉ nhận 60% sát thương nhưng vẫn bị choáng. Đợt cuối là Ốc Sét Khổng Lồ một mình. | Trái `26`, phải `29` |
| `room_29` | **Chuyến Bè Giữa Bão** | Một bè lớn chở Foxy đi thẳng giữa bờ tây và bến đông, khoảng 3 s một chuyến. Mỗi chuyến có một cú sét đánh lên boong, vòng trôi theo bè; hai Barrel canh bờ tây. Cần trên boong cho bè chạy, cần ở mỗi bến gọi bè về. | Trái `28`, phải `30`, trên `21` |
| `room_30` | **Bãi Hàng Kẹp Lửa** | Phục kích không khóa cửa. Bảy thùng hàng thành ba cụm chỗ nấp; Barrel bắn chéo từ bờ bắc rồi từ bờ nam. Bão nổi theo trận phục kích và **phá dần thùng hàng** trong vòng sét, nên chỗ nấp vơi đi và người chơi phải tiến lên. | Trái `29`, phải `31`, trên `36` |
| `room_31` | **Mắt Bão** (Raid, đỏ) | Trận cuối vùng bão trên một đảo. Đợt 1 tới theo nước rút, đợt 2 vòng xương vây Foxy, đợt 3 Elite Crab trồi giữa vòng vết sét. Bão leo thang theo đợt: 1, rồi 2, rồi 3 vòng mỗi lượt. Đợt cuối là Ốc Sét Khổng Lồ một mình. Rương xuất hiện ở tâm. | Trái `30`, trên `23` |
| `room_32` | **Sân Ngục** (Raid) | Hai dãy song sắt cắt ngang sân, mỗi dãy có **một đoạn gỉ** phá được. Phá dãy nam, đi dọc hành lang buồng giam, phá dãy bắc để vào sân trong. Lính canh xương phục kích ở sân nam; hai Barrel bắn từ sân trong, song sắt nguyên chặn đạn. Lính canh trồi lên thì cổng đá chặn cả hai cầu tàu; dọn xong cổng mở và rương vàng (8–13) hiện ở sân nam. | Dưới `11`, phải `33` |
| `room_33` | **Lò Rèn Ngục** | Phòng cốt truyện, không quái đặt sẵn; phục kích một lần khi mở ngục. Master Tortuga bị Blubberbeard nhốt ở đe trước lò rèn hải tặc treo cờ đầu lâu râu; buồng giam song sắt có cửa đã bung, thùng vũ khí rèn cho hải tặc, đuốc và ánh lò. Giải cứu theo chuỗi ở mục "Tuyển Master Tortuga". | Trái `32`, phải `34` |
| `room_34` | **Bãi Xỉ** (Raid, đỏ) | Bãi đổ xỉ của lò rèn. Trong trận, **khe xỉ phun theo nhịp cố định** 2,8 s: hàng bắc, hàng giữa (chừa tâm), hàng nam, rồi chéo. Vị trí khe là vết cháy trên nền, nên nhịp học được. Đợt cuối là Elite Hermit chặn đường về vườn `14`. | Trái `33`, dưới `14`, trên `37` (bí mật) |

## Nhịp và tính công bằng

- `room_02`: cua tinh anh ở đợt cuối trồi lên rồi có cutscene giới thiệu VI/EN.
  Camera zoom vào cua; Foxy và các quái còn sống giữ idle. Spawner tạm chờ,
  cua không nhận đòn trong cảnh; chỉ thả AI và điều khiển sau khi camera trở về.
  Dùng `elite_crab_intro_spawner.gd` riêng cho phòng này; phòng đã dọn không phát lại.
- Mọi vòng sét và khe xỉ đều có báo trước; vòng là toàn bộ vùng trúng. Sét trên bè không đẩy
  lùi để không hất Foxy xuống biển.
- Đợt thường mới bắt đầu khi còn 2 quái, đợt elite chờ dọn sạch; nghỉ giữa đợt tối đa 0,5 giây
  ([nhịp chiến đấu](coral_valley_layout.md#nhịp-chiến-đấu)). Không tăng sát thương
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
hắn. `32` là sân ngục, `33` là lò rèn nơi ông bị nhốt, `34` là bãi đổ xỉ của lò. Code của phòng:
`world/biomes/coral_valley/prison_forge/`.

| Bước | Điều xảy ra | Cờ đặt ra |
| --- | --- | --- |
| 1 | Lần đầu vào `33`, Foxy tự bước tới song, camera lấy khung, Tortuga kể chuyện và nhờ tìm chìa. Đã có chìa thì thoại khác (`cell_meeting_with_key.dtl`) | `tortuga_cell_met` |
| 2 | Raid `34`: elite của đợt cuối là **Chief Jailer** mang chìa trên đầu. Chìa chính là cờ dọn raid, nên đã dọn từ trước vẫn tính | `coral_valley_room_34_siege_cleared` |
| 3 | Tương tác ở cửa ngục: chưa có chìa thì bị từ chối; có chìa thì song chìm xuống | `tortuga_cell_opened` |
| 4 | Phục kích thoát ngục ở `33`, 3 đợt, cổng đá chặn hai cầu tàu. Chết giữa trận: cửa vẫn mở, đi vào sân là đánh lại từ đợt 1 | `tortuga_cell_freed` (`stage_id`) |
| 5 | Tortuga cảm ơn, hứa rèn món đầu không lấy công (thoại khác nếu Foxy đã có blueprint chờ rèn), rồi bắt đầu nhận việc | `tortuga_thanked` |
| 6 | Món vũ khí mới đầu tiên: **miễn vàng, vẫn tốn nguyên liệu**. Rèn lại (Forge) giữ giá | `tortuga_first_forge`, `master_tortuga_recruited` |
| 7 | Đóng quầy thì ông ngỏ ý về Castaway Cove sống (`forge_farewell.dtl`). Từ đó ông có mặt ở Cove và **vẫn ở lò rèn ngục `33`**, cả hai nơi đều rèn được | |
| 8 | Lần nói chuyện đầu ở Castaway Cove có lời chào riêng (`hub_welcome.dtl`) | `tortuga_met_at_hub` |

- Cửa ngục (`CellDoor`) gồm song không phá được và hai tường chắn mép bắc cầu tàu, để không đi
  vòng được. `MasterTortugaNpc.serves_after_flag` khóa tương tác tới sau lời cảm ơn.
- `MasterTortugaNpc.first_meeting` bật trên NPC trong `33` (chỉ miễn công cho món đầu);
  `requires_recruitment` bật trên instance ở Castaway Cove.
- Save đã có `master_tortuga_recruited`: cửa ngục mở sẵn, không cutscene, không phục kích, không
  Chief Jailer.
- Thoại ở `dialog/npcs/master_tortuga/`: `cell_*.dtl`, `first_meeting.dtl` (lời chào ở lò rèn
  ngục trước món đầu) và `forge_farewell.dtl`.
- Sau lời chào cốt truyện, các lần ghé lò rèn chọn ngẫu nhiên lời chào thường và lời ra về.
  Hai lời ra về nhắc dùng thử hoặc sửa thêm chỉ xuất hiện nếu lượt ghé đã chế tạo hoặc rèn lại
  thành công. Lời tạm biệt khi chế tạo món đầu vẫn ưu tiên `forge_farewell.dtl`.
- Icon chìa: `assets/ui/quests/cell_key.png`.

## Kiểm tra thủ công

Đi cả hai chiều mỗi vòng, nhất là `23 → 31` và `28 → 26`. Ở `27` vào từ cả hai cửa để xem cú
sét mở màn. Ở `29` đi bè cả hai chiều và gọi bè từ hai bến. Ở `26` đi cả hai chiều, thử
thứ tự cần sai. Ở `32` thử đi xuyên song sắt nguyên (phải bị chặn). Đi trọn chuỗi Tortuga theo cả hai thứ tự (`33` trước, `34` trước).
Dùng New Game hoặc save chưa có cờ tuyển Tortuga để kiểm tra lần gặp đầu.
