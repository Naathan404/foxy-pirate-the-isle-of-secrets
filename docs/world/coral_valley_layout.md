# Bố cục Coral Valley

Tài liệu của game designer: cấu trúc map, vai trò và nội dung của từng phòng. Cách đặt quái
trong phòng theo [enemy placement](coral_valley_enemy_placement.md); hình ảnh theo
[art direction](../art/coral_valley_art_direction.md); phòng kỳ quan theo
[wonder rooms](coral_valley_wonder_rooms.md).

![Sơ đồ phòng](coral_valley_layout.svg)

> Bản đồ hiện có **38 phòng (`room_00`–`room_37`)**. Sơ đồ trên bao gồm toàn bộ
> các tuyến mới, phòng gặp Master Tortuga (`33`), Silas (`19`, `35`, `36`, `37`) và cổng 5 Ngọc Triều.
> Vị trí và kết nối được đối chiếu với `world/world_map/world_map.tres` và các scene.
> Nội dung chi tiết của mười phòng mới: [các tuyến mở rộng](coral_valley_expansion.md).

## Bình hồi máu trong rương

Phân bố theo các chặng chiến đấu và phần thưởng khám phá, tránh cấp bình liên tục
ở những phòng liền nhau:

| Room | Bình hồi máu trong rương |
| --- | --- |
| `02`, `16`, `20`, `22`, `25`, `31`, `34` | 1 Small Healing Potion chắc chắn; 10% rơi thêm 1 Healing Potion, roll độc lập. |
| `21` | 1 Healing Potion chắc chắn ở rương trên đảo cần Tide Grapple. |
| Các rương còn lại, gồm rương boss | Không chứa bình hồi máu; giữ phần thưởng riêng. |

Cụm `22`–`23`–`24` chỉ cấp bình ở `22`; nhánh `18`–`25` chỉ cấp ở `25`.
Rương raid mặc định không chứa bình. Các raid `22`, `25`, `31`, `34` dùng biến thể
`raid_chest_healing.tscn`; `02` và `16` dùng rương thưởng riêng. `28` có lửa trại sau
raid nên không cấp thêm bình qua rương. Loot bình từ đồ vật phá được không đổi.

## Nhịp chiến đấu

Quái thường và elite phải cho hai cảm giác khác nhau:

- **Quái thường: đông, chết nhanh.** Crab, Hermit Crab và Coral Skeleton có 5 máu, bằng
  đúng một combo dao bốn nhát. Barrel đứng yên và bắn xa nên có 8 máu (khoảng hai combo). Đợt thường có 4–6 con (đợt dạy đầu tiên của `01` có 3). Khi thêm
  quân, ưu tiên Crab; hạn chế thêm quái bắn xa để màn hình không dày đạn.
- **Đợt sau tới sớm:** đợt thường (không phải đợt đầu) được gọi khi còn 2 quái, nghỉ giữa đợt
  tối đa 0,5 s, vết nứt 0,7 s.
- **Elite: trận riêng.** Máu giữ nguyên. Đợt có elite chỉ ra khi đã dọn sạch, đi kèm ít quái
  phụ, và spec của elite phải bật `is_elite` để có vết nứt lớn và rung mạnh.

## Mục tiêu thiết kế

Bản cũ là một đường thẳng từ lửa trại đầu tới boss. Người chơi bỏ qua được mọi nhánh, nhánh
cụt thì trống hoặc nhạt, thủy triều chỉ là cảnh, quái ngẫu nhiên. Bản này sửa bằng năm luật:

1. **Cổng Ngọc Triều chặn đường tới boss.** Lối từ lửa trại thứ hai (`room_05`) sang phía boss
   bị một cổng đá chặn, cần đủ **5 Ngọc Triều**. Hai viên nằm ở hai góc xa (`25`, `34`); ba viên nằm ở cuối ba thử thách, mỗi thử thách
   dạy và kiểm tra một kỹ năng: chiến đấu (Raid), suy nghĩ (giải đố bệ), đu móc (Tide Grapple).
   Người chơi thấy cổng ngay khi tới lửa trại thứ hai, nên mục tiêu luôn rõ.
2. **Mỗi phòng một trải nghiệm.** Không có hai phòng cùng một ý đồ. Bảng phòng bên dưới ghi ý
   đồ của từng phòng; phòng mới phải có ý đồ chưa ai dùng.
3. **Ngõ cụt luôn có lý do để tới:** cửa hàng, kho báu, thử thách có Ngọc Triều, hoặc phòng ẩn.
4. **Quái có kịch bản.** Quái đặt tay hoặc tới theo đợt đã thiết kế (vị trí, thứ tự, ý đồ). Không
   còn bộ quái ngẫu nhiên. Rong biển và vật trang trí vẫn có thể ngẫu nhiên.
5. **Thủy triều phải đổi cách chơi:** nó chở quái tới, cuốn quái đi, mở hoặc nhấn chìm đường đi,
   hoặc là vũ khí người chơi điều khiển. Phòng nào có thủy triều thì ghi rõ thủy triều làm gì.

### Ngôn ngữ màu

Màu biển của phòng báo trước điều sắp xảy ra, nên chỉ dùng cho các phòng có vai trò sau:

| Màu | Nghĩa | Phòng |
| --- | --- | --- |
| Đỏ (`red_tide`) | Phòng Raid: vào là bị nhốt tới khi dọn xong | `room_01`, `room_02`, `room_10`, `room_16`, `room_18`, `room_22`, `room_25`, `room_28`, `room_31`, `room_34` |
| Tím (`violet_glow`) | Bí ẩn: hai phòng ẩn và thử thách Vực Sâu | `room_12`, `room_13`, `room_20` |
| Thường | Mọi phòng còn lại | |

### Phòng an toàn

Sáu phòng luôn an toàn (`safe_room = true`): `room_05`, `room_07` có lửa trại; bốn phòng Silas
`room_19`, `room_35`, `room_36`, `room_37` không có lửa trại.
`room_01` thành phòng an toàn khi raid đầu tiên đã dọn xong và Pico đã dạy xong bản đồ.
`room_28` (vùng phía nam) thành phòng an toàn khi raid của nó đã dọn xong; lúc đó lửa trại bùng lên
cùng một Waystone đã sửa sẵn (cờ `built.coral_redoubt_waystone`). `room_32` thành phòng an toàn
khi dọn xong raid và lửa trại ở sân nam bùng lên. `room_00` không còn
lửa trại vì nằm ngay cạnh lửa trại của Hub. Phòng boss `room_08` trở thành phòng an toàn khi Blubberbeard đã bị hạ, và lửa
trại bùng lên ở giữa đấu trường (xem [phòng boss](#room_08-sào-huyệt-blubberbeard)). Không phòng
nào khác là phòng an toàn.

## Sơ đồ

Ô lưới trên bản đồ thế giới (`world/world_map/world_map.tres`), x sang phải, y xuống dưới.
`=` là lối đi thường, `#` là lối bị cổng hoặc bí mật chặn.

```text
-3                                                                                     [37]
                                                                                        #
                                                                                        #
                                                                                        #
-2                                                         [32]----------[33]----------[34]
                                                             |                           |
                                                             |                           |
                                                             |                           |
-1               [09]----------[10]                        [11]###[12]   [13]----------[14]---[15]---[16]
                   |             |                           |             |
                   |             |                           |             |
                   |             |                           |             |
 0 [00]----------[01]----------[02]---[35]---[03]----------[04]----------[05]##########[06]----------[07]----------[08]
                                 |                           |             |
                                 |                           |             |
                                 |                           |             |
 1                             [17]---[18]                 [19]###[20]   [21]---[22]---[23]##########[24]
                                        |                    |             |     |       |
                                        |                    |             |     |       |
                                        |                    |             |     |       |
 2                                      |                  [27]            |    [36]     |
                                        |                    |             |     |       |
                                        +------+             |             |     |       |
                                               |             |             |     |       |
 3                                           [25]----------[26]---[28]---[29]---[30]---[31]
```

Số đầu hàng là tọa độ y; các đường nối đều đi hai chiều. Hub nối vào cửa trái `00`.

| Ô | Phòng | Ô | Phòng | Ô | Phòng |
| --- | --- | --- | --- | --- | --- |
| (0, 0) | `room_00` | (9, -1) | `room_12` | (14, 1) | `room_24` |
| (2, 0) | `room_01` | (10, -1) | `room_13` | (6, 3) | `room_25` |
| (4, 0) | `room_02` | (12, -1) | `room_14` | (8, 3) | `room_26` |
| (6, 0) | `room_03` | (13, -1) | `room_15` | (8, 2) | `room_27` |
| (8, 0) | `room_04` | (14, -1) | `room_16` | (9, 3) | `room_28` |
| (10, 0) | `room_05` | (4, 1) | `room_17` | (10, 3) | `room_29` |
| (12, 0) | `room_06` | (5, 1) | `room_18` | (11, 3) | `room_30` |
| (14, 0) | `room_07` | (8, 1) | `room_19` | (12, 3) | `room_31` |
| (16, 0) | `room_08` | (9, 1) | `room_20` | (8, -2) | `room_32` |
| (2, -1) | `room_09` | (10, 1) | `room_21` | (10, -2) | `room_33` |
| (4, -1) | `room_10` | (11, 1) | `room_22` | (12, -2) | `room_34` |
| (8, -1) | `room_11` | (12, 1) | `room_23` | (5, 0) | `room_35` |
| (11, 2) | `room_36` | (12, -3) | `room_37` | | |

Phòng ẩn (`hidden = true` trên bản đồ, không hiện tới khi đã vào): `room_12`, `room_20`,
`room_24`, `room_37`.

### Luồng chơi

**Hồi 1, Bờ Biển (dạy):** `00` khởi động với bốn con cua → `01` dạy thủy triều, raid đầu tiên
và lửa trại đầu tiên → `02` dạy quái theo triều và sóng cuốn
→ `35` chợ đen của Silas (gặp Silas, học cửa hàng) → `03` dạy cần gạt và bệ → `04` câu đố bệ
xoay để tới lửa trại thứ hai. Lối `02` → `10` nằm ở
bờ bắc của `02`, và vòng `01`–`09`–`10`–`02` (phà ẩn, rừng dừa, rương) chỉ quay lại `02`, nên
không có đường vòng nào bỏ qua `35`. Nhánh phụ: vòng `01`–`09`–`10`–`02`; `35`–`17`–`18` (doi cát
và Raid hai đảo); `04`–`19` (cửa hàng Silas); `04`–`11` (đấu elite, vách san hô giấu phòng ẩn
`12`).

**Hồi 2, Ba thử thách (tự chọn thứ tự):** từ lửa trại `05`:
- Bắc: **`13` Nghĩa Địa Chìm** (Raid dễ: thưởng Charm **Tide Grapple**; Pico dạy gắn Charm và móc
  thử một cọc ngay trên bãi) → đu qua chuỗi đảo lấy Ngọc Vực Sâu → `14` → `15` → **`16` Raid Xác
  Tàu Neo**: Ngọc Dũng Khí và Charm **Abyssal Whirlpool**.
- Nam: `21` → **`22` Raid Đập Thủy Triều** → **`23` Thủy Triều Cơ Khí** → phòng ẩn `24`: Ngọc Trí Tuệ.

Tide Grapple mở thêm: đảo rương của `21`, mỏm đá cầu tàu của `23` (lối ẩn sang `24`).

**Các vòng mở rộng:** chọn đường đánh vòng thay vì quay lại cùng một tuyến:

- `18 → 25 → 26 → 27 → 19` (Vịnh Xác Tàu, mưa phùn): Raid đổ bộ bằng bè, hai bè ghép giữa biển,
  phòng dạy sét, nối về Silas.
- `26 → 28 → 29 → 21` (Mũi Bão): Raid cột thu lôi, chuyến bè giữa bão, nối về nhánh Ngọc Trí Tuệ.
- `22 → 36 → 30` (Mũi Bão): chợ đen giữa hai trận, đường tắt từ Raid Đập Thủy Triều xuống Bãi Hàng.
- `29 → 30 → 31 → 23` (Mũi Bão): chỗ nấp bị sét phá dần, Raid mắt bão, nối lại `23` Thủy Triều Cơ Khí.
- `11 → 32 → 33 → 34 → 14` (Ngục Rèn): sân ngục song sắt, lò rèn nơi Blubberbeard giam
  **Master Tortuga**, Raid bãi xỉ, rồi nối vào `14` Hốc Ốc Mượn Hồn. Hoàn tất hội thoại đầu để Tortuga
  xuất hiện ở Castaway Cove.

Lối ẩn `34 → 37`: dọn Raid Bãi Xỉ rồi phá đống xỉ ở bờ bắc để vào kho lậu của Silas.

Chi tiết ba vùng thời tiết: [các tuyến mở rộng](coral_valley_expansion.md).

Các tuyến này đều đi hai chiều; `33` là khoảng nghỉ không có lửa trại, không bật `safe_room`.
Không tuyến mới nào vượt qua cổng `05 → 06`.

**Hồi 3, Tiến vào hang boss:** cổng ở `05` mở khi đặt đủ 5 ngọc → `06` Eo Biển Neo (bài thi
cuối: móc + triều + quái) → `07` Trại Ven Bờ Cuối (lửa trại và Silas) → `08` boss.

## Bảng phòng

| Phòng | Kiểu nền | Vai trò | Ý đồ chính | Cửa |
| --- | --- | --- | --- | --- |
| `room_00` | Medium | **Bãi Đổ Bộ** (khởi động) | Điểm vào từ Hub, không lửa trại; hồ triều lớn, 4 Crab đứng riêng, về Hub qua cửa đi bộ | trái: Hub, phải: `01` |
| `room_01` | Small | **Bãi Triều Đầu** (dạy thủy triều, raid đầu tiên, lửa trại 1) | Lần đầu vào bị đá chặn; hai đợt trồi lên ngay, không chờ triều; lửa trại thắp sau khi dọn raid và Pico dạy xong bản đồ | trái `00`, phải `02`, trên `09` |
| `room_02` | Medium | **Bãi Phục Kích** (phục kích theo triều, raid) | Lần đầu vào bị nhốt, 3 đợt xen kẽ đất và sóng | trái `01`, phải `35`, trên `10` |
| `room_03` | Small, 2 mảnh | **Cầu Hai Bến** (dạy cần gạt) | Hai bệ ghép thành cầu qua lạch; mỗi cần kéo một bệ, cần thứ hai giấu giữa vòng đá; Barrel bắn vào đường cầu | trái `35`, phải `04` |
| `room_04` | 2 đảo | **Bệ Xoay** (câu đố) | Tính bước +3 / −2 để bệ xoay lấp ô trống của cầu | trái `03`, phải `05`, trên `11`, dưới `19` |
| `room_05` | Medium | **Ngã Ba Trụ Đá** (lửa trại 2 + Cổng Ngọc Triều) | Ngã tư có Waystone; cổng chặn lối phải | trái `04`, trên `13`, phải `06` (cổng), dưới `21` |
| `room_06` | Small, 3 mảnh | **Eo Biển Neo** | Bài thi cuối: hai vực móc, đảo giữa có triều quét, elite canh | trái `05`, phải `07` |
| `room_07` | Medium | **Trại Ven Bờ Cuối** (lửa trại 3) | Trại của Silas và Waystone trước boss | trái `06`, phải `08` |
| `room_08` | Đấu trường | **Sào Huyệt Blubberbeard** (boss) | Blubberbeard; an toàn sau khi thắng | trái `07` |
| `room_09` | 2 đảo | **Vịnh Phà Bí Mật** (phà ẩn) | Phà hai điểm, cần gạt giấu trong rong; rương | dưới `01`, phải `10` |
| `room_10` | Small, đỏ | **Vòng Vây Rừng Dừa** (Raid) | Nhốt, 2 đợt quái, không thưởng; cọ dừa tài nguyên giữ nguyên | trái `09`, dưới `02` |
| `room_11` | Small | **Vương Quốc Cua** | Đấu Elite Crab đầu tiên; vách san hô nứt giấu lối ẩn | dưới `04`, phải `12` (bí mật), trên `32` |
| `room_12` | Medium, tím | **Kho Xương** (ẩn) | Rương lớn; phá rương thì bị nhốt, 3 đợt xương | trái `11` |
| `room_13` | Medium, tím, chia mảnh | **Nghĩa Địa Chìm** | Đường đi bộ nối `05`–`14`; chuỗi đảo chỉ móc tới được có Ngọc Vực Sâu | dưới `05`, phải `14` |
| `room_14` | Small | **Hốc Ốc Mượn Hồn** | Tài nguyên san hô, 6 ốc mượn hồn đặt tay | trái `13`, phải `15`, trên `34` |
| `room_15` | Small, 3 mảnh | **Bãi Chướng Ngại** | Eo đất duy nhất bị rào gỗ chặn, hai Barrel bắn, đá làm chỗ nấp | trái `14`, phải `16` |
| `room_16` | Medium, đỏ | **Xác Tàu Neo** (Raid) | 4 đợt; Ngọc Dũng Khí + Abyssal Whirlpool | trái `15` |
| `room_17` | Small, chia mảnh | **Bãi Cát Chìm** | Doi cát chỉ đi được khi triều rút. Mạch nước phun bám theo bước chân Foxy khắp phòng. | trên `35`, phải `18` |
| `room_18` | 2 đảo, đỏ | **Đảo Đôi** (Raid) | Raid hai đảo nối bằng phà (giữ nguyên). Đảo đông có mạch nước phun trong lúc đánh. | trái `17`, phải `25` |
| `room_19` | Small, 3 mảnh | **Chợ Đen** (cửa hàng Silas) | Cửa hàng; doi cát lúc triều rút dẫn tới lối ẩn | trên `04`, phải `20` (bí mật), dưới `27` |
| `room_20` | Medium, tím | **Rạn San Hô Chìm** (ẩn) | Kho báu canh bởi elite | trái `19` |
| `room_21` | Small, chia mảnh | **Bãi Trụ Neo** | Ốc phục kích khi qua giữa bãi; đảo rương chỉ móc tới được. Trời bão; sét thưa quanh Foxy trong lúc phục kích. | trên `05`, phải `22`, dưới `29` |
| `room_22` | Medium, đỏ | **Đập Thủy Triều** (Raid) | Nhốt; người chơi gạt cần xả triều cuốn quái. Trời bão; từ đợt 3 sét đánh ba cột thu lôi. | trái `21`, phải `23`, dưới `36` |
| `room_23` | 2 đảo | **Thủy Triều Cơ Khí** | Hai bệ quay đối diện, dừng đúng nhịp thì lấp cả hai ô trống của cầu; lối móc sang `24`, nơi giữ Ngọc Trí Tuệ | trái `22`, phải `24` (móc), dưới `31` |
| `room_24` | Medium, chia mảnh | **Đảo Vỡ** (ẩn) | Một bãi chính; hai đảo nhỏ chỉ móc tới | trái `23` |
| `room_25` | Medium, đỏ, mưa phùn | **Tiền Đồn Trôi Dạt** (Raid) | Ba đợt đổ bộ bằng bè ở ba bãi (`RaftLanding`), vòng đồn thùng hàng giữa đảo; dọn xong bệ **Ngọc Hàng Dạt** trồi lên | Trái `18`, phải `26` |
| `room_26` | 2 đảo, mưa phùn | **Phà Nanh Đôi** | Hai bè chỉ ra tới giữa biển; gọi bè bờ kia ra rồi đi bè bờ này tới ghép, Barrel bắn người đi bè | Trái `25`, phải `28`, trên `27` ở đảo tây |
| `room_27` | Small, mưa phùn | **Bãi Tiên Phong** | Dạy sét: cú mở màn vào cột thu lôi đốt cua; vòng sét quanh Foxy để thử dụ quái | Trên `19`, dưới `26` |
| `room_28` | Medium, đỏ, bão | **Pháo Đài Cột Sét** (Raid) | Ba cột thu lôi, sét đánh từng cột và tóe tia phụ sang quái gần cột | Trái `26`, phải `29` |
| `room_29` | 2 mảnh, bão | **Bè Giữa Bão** | Bè lớn đi thẳng giữa hai bến; mỗi chuyến có một cú sét lên boong | Trái `28`, phải `30`, trên `21` |
| `room_30` | Small, bão | **Bãi Hàng Giữa Làn Đạn** | Phục kích không khóa; thùng hàng làm chỗ nấp bị sét phá dần | Trái `29`, phải `31`, trên `36` |
| `room_31` | Small, đỏ, bão | **Mắt Bão** (Raid) | Trận cuối vùng bão, một đảo; bão leo thang 1 → 2 → 3 vòng theo đợt; Elite Crab giữa mắt bão. Dọn xong: cột thu lôi ánh vàng gọi lại Ốc Sét Khổng Lồ, mỗi lần nghỉ một lượt | Trái `30`, trên `23` |
| `room_32` | Small, khói than | **Sân Nhà Giam** (Raid) | Hai dãy song sắt, mỗi dãy một đoạn gỉ phá được; lính canh trồi lên thì khóa cửa, song sắt chặn đạn; rương vàng; dọn xong lửa trại bật ở sân nam (góc tây) | Dưới `11`, phải `33` |
| `room_33` | Phòng NPC, khói than | **Lò Rèn Nhà Giam** | Master Tortuga bị nhốt sau song; cần chìa của Chief Jailer ở `34`, mở ngục thì bị phục kích 3 đợt; rèn món đầu rồi ông về hub ([chuỗi giải cứu](coral_valley_expansion.md#tuyển-master-tortuga)) | Trái `32`, phải `34` |
| `room_34` | Medium, đỏ, khói than | **Bãi Xỉ** (Raid) | Khe xỉ phun theo hàng, nhịp cố định học được; Elite Hermit chặn đường về vườn; dọn xong bệ **Ngọc Lò Rèn** trồi lên | Trái `33`, dưới `14`, trên `37` (bí mật) |
| `room_35` | Medium | **Chợ Đen của Silas** (gặp Silas lần đầu) | Cutscene giới thiệu khi bước vào; mọi cửa bị giữ cho tới khi mở cửa hàng một lần; không quái | Trái `02`, phải `03`, dưới `17` |
| `room_36` | Small, bão | **Chợ Đen Trú Bão** (cửa hàng Silas) | Chỗ nghỉ giữa Raid `22` và phục kích `30`; Silas bán hàng và tin đồn dưới mái bạt; không quái | Trên `22`, dưới `30` |
| `room_37` | Small, tối | **Kho Lậu của Silas** (ẩn) | Kho hàng Silas lấy trộm của Blubberbeard; kiện niêm phong giá kho 60 vàng; không quái | Dưới `34` |

## Cơ chế dùng chung

| Cơ chế | Dùng ở | Tài liệu / code |
| --- | --- | --- |
| Raid (nhốt, quái trồi theo đợt, rương) | `01`, `02`, `10`, `12`, `16`, `18`, `22`, `25`, `28`, `31`, `32`, `34` | [raid_room.md](../systems/raid_room.md), `world/gimmick/raid/` |
| Thủy triều nền phẳng | `01`, `02`, `06`, `17`, `19`, `22` | [flat_tide.md](flat_tide.md) |
| Đợt quái theo triều (`TideWaveDirector`) | chưa dùng | [flat_tide.md](flat_tide.md#đợt-quái-theo-kịch-bản) |
| Doi cát (`TideSandbar`) | `17`, `19` | [flat_tide.md](flat_tide.md#doi-cát) |
| Cần xả triều (`TideLever`) | `22` | [flat_tide.md](flat_tide.md#cần-xả-triều) |
| Cửa bị chặn (`ExitSeal`): Cổng Ngọc Triều, vách bí mật | `05`, `11`, `34` | [coral_valley_progression.md](../systems/coral_valley_progression.md) |
| Bệ thử thách (`TrialAltar`): Ngọc Triều, Charm | `13`, `16`, `23` | [coral_valley_progression.md](../systems/coral_valley_progression.md) |
| Phục kích không nhốt (`RaidStage.locks_room = false`) | `21`, `29`, `30` | [raid_room.md](../systems/raid_room.md) |
| Bệ di chuyển, cần gạt | `03`, `04`, `09`, `18`, `23`, `26`, `29` | `world/objects/moving_platform.gd` |
| Lan can bệ và cổng bến (không rơi, không dash tắt) | mọi phòng có bệ | [Luật cho bệ di chuyển](#luật-cho-bệ-di-chuyển) |
| Bè (gọi bè về bến, ghép bè) | `25`, `26`, `29` | [storm_hazards.md](../systems/storm_hazards.md#bè) |
| Sét, cột thu lôi, khe xỉ, mạch nước phun (`StormDirector`) | `06`, `15`, `25`, `17`, `18`, `21`, `22`, `27`, `28`, `29`, `30`, `31`, `34` | [storm_hazards.md](../systems/storm_hazards.md) |
| Thời tiết theo vùng (`RoomWeather`) | `21`, `22`, `25`–`34`, `36` | [storm_hazards.md](../systems/storm_hazards.md#thời-tiết) |
| Song sắt, đoạn gỉ phá được | `32`, `33` | `world/biomes/coral_valley/objects/prison_bars*.tscn` |
| Cọc neo Tide Grapple | `06`, `08`, `13`, `21`, `23`, `24` | [wonder rooms](coral_valley_wonder_rooms.md#đất-chia-mảnh) |

## Luật cho bệ di chuyển

Không phòng nào bắt người chơi dash qua mặt nước. Độ khó nằm ở cách đưa bệ tới, không nằm ở cú nhảy.

1. **Gỗ đỏ di chuyển, gỗ xám đứng yên.** Mặt bệ là `wooden_deck.tscn` (4,8 × 3,45 m, hình khớp đúng
   va chạm); cầu cố định là `platform_pier_long.tscn` / `platform_pier_short.tscn`.
2. **Khe khi cập bến là 0,05 m**, tính từ mép hình, nên hai mặt gỗ sát nhau mà không đè lên nhau.
3. **Bệ nào cũng có lan can dây thừng, bến nào cũng có cổng.** Node `Walkways`
   (`platform_walkways.gd`) giữ các bệ và các `DockGate` (`dock_gate.gd`) của phòng. Một cặp mép chỉ
   mở khi bệ đã đứng yên và chạm đúng chỗ; dây hạ xuống cho thấy lối đi. Cổng đóng lại thì đẩy Foxy
   hẳn về một phía.
4. **Không để kẹt.** Bệ làm cầu bật `holds_while_boarded`: Foxy đứng trên đó thì cần không ăn. Bệ
   chở người thì có cần ngay trên boong, hoặc tự chạy như phà của `18`. Bờ nào cũng có đủ cần để đi
   tiếp bằng vũ khí cận chiến.
5. **Mỗi phòng một kiểu câu đố:** `03` tìm cần thứ hai, `04` tính bước, `09` tìm cần giấu, `18` phà
   của Raid, `23` canh nhịp, `26` ghép hai bè, `29` đi bè né sét.

Thêm bệ vào phòng: đặt `boundary_openings` đúng chỗ bến, đặt `DockGate` ở giữa mép bến với trục +X
hướng ra nước, rồi gán bệ và cổng vào `Walkways` (để node này sau các bệ trong cây scene).

## Thẻ tên phòng, quái sau raid, lửa trại thưởng

- **Thẻ tên** (`ui/room_banner/room_announcement.gd`) hiện mỗi lần vào phòng. Phòng đặc biệt:
  `11` Crab Kingdom, `13` Drowned Graveyard, `14` Hermit Hollow, `33` The Prison Forge. Phòng
  nặng đô: `16`, `18`, `22`, `28`, `31`, `34`; thẻ cảnh báo này tắt khi raid đã dọn.
- **Dọn xong raid** (mọi phòng có `RaidLockdown`): thẻ "RAID CLEARED", chớp vàng, sóng xung và
  rung.
- **Quái sau raid** (`RaidAftermath`): `02`, `10`, `16`, `18`, `25`, `31`, `34` có 2 quái
  thường dọn tới từ lần vào sau; chết rồi thì hồi lại khi rest, không rơi rương.
- **Lửa trại thưởng** (`RaidCampfire`): `room_01`, `room_28`, `room_32`. `room_28` có thêm Waystone dựng sẵn.

## Thưởng

| Nguồn | Thưởng |
| --- | --- |
| Rương Raid (`16`, `18`, `22`) | 8–13 vàng; `18` thêm ghi chép Hermit Crab |
| Rương câu đố (`04`, `09`, `23`) | 10–20 vàng; `09` thêm bản vẽ Bow và ghi chép Coral Skeleton; `04`, `23` giữ ghi chép cũ |
| Rương đảo móc `21` | 8–13 vàng và 1 bình hồi máu |
| Phòng ẩn `12` | 30–50 vàng và bản vẽ Hellfire Blunderbuss |
| Phòng ẩn `20` | 30–50 vàng và ghi chép Elite Crab |
| Phòng ẩn `24` | 20–25 vàng và Charm Arrow Rain (rương trên đảo móc) |
| Bệ thử thách | 1 Ngọc Triều mỗi bệ; Charm Tide Grapple ở rương thưởng Raid `13`, Abyssal Whirlpool ở rương thưởng Raid `16` |
| Boss `08` | Rương: 10–20 vàng, 2 đá nguyền, Charm Kraken March, Nhật ký Thủy Triều; Trụ Hải Ấn: Chìa khóa Thủy Triều; đấu lại: 30 vàng |

Tide Grapple không còn là thưởng boss: nó là chìa khóa giữa map, nên các phòng móc nằm trong
luồng chơi chính thay vì chỉ là nội dung sau boss.

## Chi tiết từng phòng

Các bảng đợt quái dùng ký hiệu của Raid: neo `Foxy` hoặc `tâm` (tâm đảo/khu), độ lệch x
(đông) / y (nam) theo mét, độ trễ theo giây. Chi tiết cách hoạt động ở
[raid_room.md](../systems/raid_room.md#thiết-kế-đợt-quái).

### room_00 Bãi Đổ Bộ

Phòng đầu tiên sau cửa Đông của Hub. Không có lửa trại, vì Hub đã có lửa trại ngay cạnh. Phòng
là Bãi thường, một đường mòn liền nối hai cửa. Hồ triều lớn ở bãi nam là dấu ấn, có san hô và vỏ
sò quanh bờ; đây chỉ là hình vẽ trên nền, không nguy hiểm. Bốn con **Crab** (`CrabWest`,
`CrabEast`, `CrabSouth`, `CrabNorth`) đứng riêng ở giữa đảo, xa cả hai cửa, để Foxy đánh trận đầu tiên của thung lũng mà
không bị nhốt. Không có raid, không có rương.

Save cũ đứng ở lửa trại của phòng này được chuyển về lửa trại Hub khi đọc
(`GameSaveSnapshot.migrate`).

### room_01 Bãi Triều Đầu

Lần đầu người chơi gặp thủy triều. Một làn nước (`NorthShallows`) tràn từ bờ bắc xuống, cắt
ngang đường mòn trái–phải. Nhịp ngắn (nghỉ 6 s, dâng 4 s, đầy 4 s, rút 4 s) để người chơi thấy
cả vòng ngay khi bước vào: viền đỏ báo, sóng tới đẩy lùi, triều rút.

**Lần đầu vào phòng bị nhốt** (Raid, `coral_valley_room_01_cleared`). Khi Foxy đi sâu vào đảo, đá
chặn cả ba cầu tàu (tây, đông, bắc; đặt ở đoạn cầu hẹp 6 m). Quái **trồi từ cát ngay khi trận
bắt đầu** (khoảng 1 giây), không chờ triều rút để người chơi không bị hụt nhịp. Trong trận triều
vẫn chạy nhanh ×2,2, và đợt 2 được gọi khi đợt 1 còn 2 con.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 | Làm quen: cua hai bên đường mòn | Crab ×3: hai con quanh tâm, một con cạnh Foxy |
| 2 | Tiếp viện, vây quanh | Crab ×5: ba con như cũ, thêm hai con cạnh Foxy |

Dọn xong thì cầu mở, không có rương, trận không lặp lại trong lượt chơi và triều trở về tốc độ
thường. Chết giữa trận thì lần sau đánh lại từ đợt 1.

**Lửa trại** (`Camp/Campfire`, góc tây nam đảo, `RaidCampfire`): ẩn suốt trận. Nó chỉ bật sau khi
raid đã dọn **và** Pico dạy xong bản đồ (cờ `pico_valley_map_taught`), để thẻ "LỬA TRẠI ĐÃ CHÁY"
không chồng lên lời Pico. Lúc đó phòng thành phòng an toàn, lửa bùng lên và `CampfireBeacon` chỉ
vào lửa ở lần đầu. Nếu Pico chưa dạy xong (ví dụ đường đi bị chặn), lửa vẫn ẩn tới khi bài học
hoàn tất ở lần vào sau.

### room_02 Bãi Phục Kích

Hai làn triều trái và phải lần lượt dâng. **Lần đầu vào phòng bị nhốt** (Raid,
`coral_valley_room_02_cleared`): đá chặn ba cầu tàu (tây về `01`, đông sang `35`, bắc sang `10`); phòng không còn cầu tàu nam. Ba đợt xen kẽ quái chui
từ đất và quái do triều rút gọi ra, khó hơn `room_01` (11 quái, 1 elite, so với 8 quái
thường). Chỉ dùng hai họ **Crab và Hermit Crab**. Trong trận triều chạy nhanh ×1,7. Đợt
theo sóng được gọi khi còn 2 quái; đợt elite chỉ ra khi đã dọn sạch. Làn nào rút trước thì
mang quái tới. Triều của phòng dâng 4,5 s, đầy 3 s, rút 4,5 s ở tốc độ
thường.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 (đất) | Mở màn ngay | Crab ×4 quanh Foxy |
| 2 (sóng) | Sóng đưa quái tới | Crab ×3, Hermit Crab |
| 3 (sóng) | Chốt chặn | **Elite Crab** (tâm, 0/0, 0 s), Crab ×2 (từ 3 s) |

Nghỉ 0,5 s giữa các đợt.

Dọn xong thì cầu mở, rương thưởng `raid_chest_small.tscn` (5–8 vàng và 1 bình máu nhỏ) rơi
xuống giữa đảo, và trận không lặp lại trong lượt chơi. Chết giữa trận thì
lần sau đánh lại từ đợt 1. Vật cản là vài tảng đá và khúc gỗ đặt tay làm chỗ nấp,
không còn ngẫu nhiên.

### room_35 Chợ Đen của Silas

Phòng đệm giữa `02` và `03`/`17`: lần đầu người chơi chỉ vào được từ cầu tàu trái (từ `02`; `10`
nối về `02`, không có đường vòng), nên chắc chắn gặp Silas trước khi tới lửa trại thứ hai. Vùng
chặn nào Foxy xuất hiện bên trong (cầu tàu trái) chỉ hoạt động sau khi cô bước ra khỏi nó một lần. Không quái, không thủy triều, không lửa trại. Dùng khung và
khung của `room_02` nhưng có nền riêng (`ripple`, layout `room_35.json`, ba đường mòn trái,
phải, dưới) và không khí đêm trăng như `room_07`: môi trường, ánh sáng tím lam, grade và biển
chàm; ba đèn lồng đặt ở đầu cầu và đường nam. Quầy chợ đen là `objects/silas_black_market.tscn`
dời 3,5 m về phía đông để giá Charm không chắn cầu tàu nam. Silas đứng trước quầy, lệch khỏi
đường mòn. Bản đồ thế giới ghi phòng này ở ô (5, 0) với biểu tượng chợ đen.

Luồng giới thiệu do `black_market/silas_market_intro.gd` điều khiển, đọc lại từ flag và
`SilasProgress` nên chết hay nạp save vẫn tiếp tục đúng chỗ:

1. **Cutscene mở đầu** (story flag `silas_black_market_intro_seen`): khi Foxy vào phòng, dải đen
   hiện lên, Foxy bước tới `TalkMark` cạnh Silas, Silas thức dậy và nói
   (`black_market_intro.dtl`): ông là dân bản địa tránh được Lời Nguyền, buôn chợ đen trái phép
   khắp Isle of Secret, sẽ xuất hiện ở bất cứ nơi nào có người sẵn lòng kiếm tiền cho ông, và
   những nơi đó là các điểm đặc biệt trên bản đồ. Cuối cùng ông bảo Foxy bấm Space để xem
   cửa hàng. Xong cutscene, game trở lại bình thường và Silas ngủ lại.
2. **Mở cửa hàng lần đầu:** bấm Space cạnh Silas phát `first_meeting.dtl`, nay là bài hướng dẫn
   cửa hàng: mua (chọn món, số gói, Charm chỉ mua một lần), bán (đồ quái rơi, món ông không nhận
   ghi "No deal"), và hàng mới sau một quãng Foxy đi phiêu lưu (vùng mới hoặc đủ thời gian chơi).
   Sau đó cửa hàng mở như thường.
3. **Chưa mở mà bỏ đi:** cả ba cầu tàu (về `02`, sang `03`, xuống `17`) bị đóng cho tới khi
   Foxy gặp Silas xong. Ngay khi Foxy vừa rời đất của đảo (vào `GuardZones` ở đầu mỗi cầu,
   không chờ chạm trigger chuyển cảnh), Silas gọi lại bằng một cutscene ngắn
   (`black_market_leaving.dtl`: giọng đểu đểu, "chưa xem hàng của ta mà"). Hết thoại, Foxy quay lại và tự đi lùi khoảng 5 m về phía Silas để ra khỏi
   đầu cầu. Cutscene không mở
   cửa hàng: Foxy phải tự quay lại và bấm Space cạnh Silas. Vậy người chơi buộc phải qua giao
   diện cửa hàng để nghe hướng dẫn.
4. **Lời chia tay đầu tiên:** đóng cửa hàng lần đầu phát `first_farewell.dtl`: Silas bảo Foxy cứ
   đi khám phá hòn đảo, kiểu gì cũng gặp ông ở đâu đó. Các lần sau dùng lời chia tay thường.

Người chơi đã gặp Silas ở save cũ vẫn xem cutscene mở đầu một lần nhưng không bị giữ cửa.

### room_03 Cầu Hai Bến

Một lạch rộng 8,5 m tách bãi chính (phía tây, có cầu tàu trái) khỏi bến đông (một doi đá nhỏ có
cầu tàu phải). Phải kéo đủ hai bệ (`MovingPlatform`, hai điểm dừng) vào thì cầu mới liền:

- Bệ A nghỉ phía bắc lạch, bệ B nghỉ phía nam.
- Bãi tây: cần ở bờ lạch gọi bệ A, cần giữa vòng 5 tảng đá phía nam gọi bệ B.
- Bến đông có đủ hai cần cho hai bệ, nên đi ngược từ `room_04` về chỉ cần vũ khí cận chiến.
- Đánh lần nữa thì bệ về chỗ nghỉ. Đang đứng trên một bệ thì cần của bệ đó không ăn.

Bài học: một cần chỉ kéo một bệ, phải đi tìm cần còn lại. Barrel bắn vào đường cầu trong lúc
người chơi gạt cần.

### room_04 Bệ Xoay

Câu đố tính bước. Hai cầu gỗ xám từ hai đảo và một cầu dài ở giữa đều cố định, chừa hai ô trống
phía Tây và phía Đông. Bệ gỗ đỏ đi vòng quanh, dừng đúng ô nào thì lấp liền ô đó.

- Bệ đi vòng 8 điểm dừng theo chiều kim đồng hồ nhìn từ camera: Đông, Đông Nam, Nam, Tây Nam, Tây,
  Tây Bắc, Bắc, Đông Bắc. Bắt đầu ở **Tây Bắc**, ngay cạnh ô Tây.
- Mỗi đảo và cầu giữa có một cặp cần: **+3** bước (biển cam, thuận chiều) và **−2** bước (biển đỏ,
  ngược chiều). Khi bệ đang chạy hoặc Foxy đang đứng trên bệ thì cần không ăn.
- **Từ tây sang:** cần lùi 1 bước, nên đánh +3, −2, −2 (thứ tự nào cũng được). Đi ra cầu giữa,
  đánh −2, −2 để bệ sang ô Đông.
- **Từ đông về khi vừa vào phòng:** một cú +3 là tới.
- Đánh sai chỉ tốn thời gian, không chết. Không cần dash, không cần vũ khí tầm xa.

Camera lùi ra toàn cảnh (1,4 lần) khi Foxy ở gần câu đố (`PuzzleCameraArea`). Rương và hai Barrel
thường ở đảo phải.

### room_05 Ngã Ba Trụ Đá

Lửa trại 2. Cửa phải bị **Cổng Ngọc Triều** chặn: ba tảng đá trên cầu tàu và một bệ đá có năm
hốc ngọc cạnh cầu. Lại gần bệ thấy số ngọc đang có ("Tide Pearls 1/5"). Có đủ 5 viên, tương
tác để đặt ngọc: năm hốc sáng lần lượt, đá chìm xuống, cửa mở vĩnh viễn trong lượt chơi.

### room_06 Eo Biển Neo

Mạch nước phun dưới chân Foxy, cứ 3 s một cái, sau khi vào phòng 4 s.

Bài thi cuối trước boss, cần cả ba kỹ năng. Ba mảnh: đảo tây (từ `05`), đảo giữa (dải 6 × 24 m),
đảo đông (tới `07`). Hai vực rộng 4 m chỉ qua bằng Tide Grapple, cọc neo ở hai bờ mỗi vực (vực tây
trên đường z = −3, vực đông trên z = 4). Đảo giữa có một làn triều quét từ bắc xuống (nghỉ 6 s,
dâng 3 s, đầy 4 s, rút 3 s): tường biên giữ Foxy trên đảo, sóng chỉ đẩy anh về phía nam. Một
Elite Hermit Crab và một Coral Skeleton canh đảo giữa, thêm một Coral Skeleton bắn sang từ đảo
đông. Mỗi lần móc tốn 150 SP trên 350, nên đánh nhau ở đảo giữa phải chừa SP cho cú móc thứ hai.

### room_07 Trại Ven Bờ Cuối

Lửa trại 3 và Silas, phòng an toàn cuối trước boss. Bố cục khác mọi phòng: một xác thuyền lớn
mắc cạn làm phông phía bắc, sân gỗ lát quanh lửa trại, quầy hàng của Silas với thùng gỗ và
đèn lồng, đường mòn thẳng tới cầu tàu phía đông. Không quái, không thủy triều.

### room_08 Sào Huyệt Blubberbeard

Giữ trận đánh. Sau khi Blubberbeard gục, rương thưởng rơi xuống, rồi **Trụ Hải Ấn** mọc giữa đảo
(camera lia tới rồi lùi ra cho thấy toàn cảnh), kèm lửa trại và trụ đá dịch chuyển đã sửa sẵn.
Phòng thành phòng an toàn (đổi Charm, nghỉ, lưu, dịch chuyển được); vào lại thì mọi thứ đã có sẵn.

- **Chìa khóa:** nhận tại trụ, không còn nằm trong rương. Chưa nhận thì trụ vẫn giữ.
- **Rương:** đã mở thì lần vào sau không còn; Charm hoặc nhật ký chưa nhặt vẫn nằm trên sàn.
- **Đấu lại:** trụ đã trống cho gọi linh hồn thuyền trưởng, trả nguyên liệu Coral Valley (chỉnh ở
  `rematch_cost` của `boss_arena/tide_seal_pillar.tscn`). Trụ, lửa trại và trụ dịch chuyển biến
  mất, phòng tải lại, boss đấu như cũ. Thắng được rương 30 vàng; thua thì hồi sinh ở lửa trại
  trong phòng và không được hoàn nguyên liệu. Còn rương chưa mở hoặc đồ chưa nhặt thì chưa đấu
  lại được.

Cảnh trụ và trại do `TideSealReveal` (`boss_arena/tide_seal_reveal.gd`) điều khiển. Âm thanh tạo
bằng `tools/audio/make_tide_seal_sounds.py`.

### room_09 Vịnh Phà Bí Mật

Câu đố tìm kiếm: phà đậu giữa biển, cần gọi phà giấu sau rong ở góc bắc mỗi đảo. Cần bên nào luôn
gọi phà về bên đó; cần trên phà đưa phà sang bờ kia. Rương, quanh rương là một Elite Barrel và hai
Barrel thường.

### room_10 Raid Vòng Vây Rừng Dừa

Biển đỏ. Raid khóa cả hai cửa (trái về `09`, dưới về `02`) bằng cổng đá; vào sâu khoảng 7 m
qua cầu tàu thì trận bắt đầu. Dọn hết quái thì cửa mở lại. **Không có rương thưởng.** Giữ tài
nguyên cọ dừa ngẫu nhiên; 3 Crab đặt tay cũ được thay bằng các đợt dưới đây.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 Phục kích | Vây quanh Foxy | Crab ×5 |
| 2 Hàng pháo | Barrel ở mép bắc giữa hàng cọ, quái cận chiến ép quanh Foxy | Barrel ×2 (tâm, −7/−12, 7/−12), Hermit Crab, Crab ×3 |

### room_11 Vương Quốc Cua

Phòng đặc biệt **Crab Kingdom**. Trận elite đầu tiên: một Elite Crab đứng giữa bãi, sáu Crab
quanh nó. Phía đông, một vách
san hô nứt có vệt sáng (`DestructibleProp`, nhiều máu) chắn cầu tàu bên phải. Phá vách thì cầu
tàu lộ ra và lối sang phòng ẩn `12` mở, nhớ suốt lượt chơi.

### room_12 Kho Xương (ẩn)

Vào phòng hiện thẻ tên **BONE HOARD** ("The dead still guard their gold."); phá rương thì hiện thẻ
đỏ **THE HOARD WAKES** đúng lúc cổng đá dựng lên (`RaidLockdown.start_title`).

Biển tím (không dùng biển đỏ vì vào phòng chưa bị nhốt). Rương lớn ở cuối bãi là phần thưởng
(bản vẽ Thunderpike, 20–30 vàng). **Phá rương** thì đất rung, cổng đá chặn cầu tàu tây và trận
Raid bắt đầu; dọn hết 3 đợt cổng mới chìm. Không sinh thêm rương thưởng. Chết giữa trận thì
quay lại gần rương đã mở để đánh lại từ đợt 1. Coral Skeleton thức ngay khi trồi lên.

| Đợt | Ý đồ | Quái (neo, offset đông/nam, trễ) |
| --- | --- | --- |
| 1 | Phục kích | 4 Coral Skeleton quanh Foxy |
| 2 | Gọng kìm | Bắc Foxy: −3/−6 (0 s), 3/−6 (0,3 s); nam Foxy: −3/6 (1 s), 3/6 (1,3 s) |
| 3 | Trùm | Rung 1,8 s. **Elite Coral Skeleton** (tâm, −4/0, giữa Foxy và lối ra, 0 s); 3 Coral Skeleton quanh Foxy: −5/3 (2 s), 5/3 (2,25 s), 0/−5,5 (2,5 s) |

### room_13 Nghĩa Địa Chìm

Phòng đặc biệt **Drowned Graveyard**, nay là **Raid dễ** cho Charm đầu tiên. Biển tím. Năm mảnh:
bãi nam và bãi đông nối liền nhau (cầu tàu dưới về `05`, cầu tàu phải tới `14`); phía tây bắc
là chuỗi đảo nhỏ trên vực nước: đảo A → đảo B → đảo bệ thờ, mỗi bước một vực 4–4,5 m chỉ móc
qua được. Bệ thờ trên đảo cuối giữ **Ngọc Vực Sâu**.

**Raid (`coral_valley_room_13_raid_cleared`).** Hai cổng đá chặn cầu tàu dưới và phải. Vùng kích
hoạt ở giữa bãi nam (vào sâu khoảng 5–10 m từ hai cầu tàu). Quái chỉ trồi trên bãi (không bao giờ
trên đảo móc). Không có elite, 3 đợt:

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 Phục kích | Crab vây quanh Foxy | Crab ×5 |
| 2 Vỏ ốc | Hermit Crab áp sát, cua chen vào | Hermit Crab ×3, Crab ×2 |
| 3 Lễ cuối | Hai xương ở góc sau, quái cận chiến áp sát | Coral Skeleton ×2, Hermit Crab, Crab ×2 |

Dọn xong: rương `raid_chest_tide_grapple.tscn` (vàng, bình máu và Charm **Tide Grapple**, đặt lại
mỗi lần vào phòng tới khi Foxy sở hữu) hiện ở giữa bãi. Coral Skeleton thức ngay khi trồi lên.
Hai Coral Skeleton đặt tay cũ ở bãi (`Mourner`, `Digger`) đã bỏ; hai xương canh chuỗi đảo (canh
bệ thờ, bắn từ bờ đông) giữ nguyên vì thuộc thử thách Ngọc Vực Sâu.

**Bài học Pico.** Nhận Charm xong, Pico bay tới (`pico_charm_guide.gd`): giải thích Charm, bắt
Foxy gắn Tide Grapple vào socket Q, dạy dùng, rồi cho Foxy **móc thử cọc luyện tập** `PostPractice`
đứng ngay trên bãi (không ảnh hưởng gì sau đó). Móc xong, Pico nhắc tới chuỗi đảo tím và bay đi.

- Ba cú móc tốn 450 SP, hơn mức tối đa 350, nên phải đứng chờ hồi SP trên đảo A hoặc B. Một Coral
  Skeleton trên bờ đông bắn sang chuỗi đảo trong lúc chờ; một con nữa canh bệ thờ.
- Đường về chỉ một cú móc: từ mép đông đảo bệ thờ, móc vào cọc trên bờ đảo đông. Đảo bệ thờ
  không có cọc trên đường đó, nên từ đảo đông không móc ngược vào được (lối tắt một chiều).
- Lần đầu tới (chưa có móc) người chơi thấy bệ thờ sáng ở xa.

### room_14 Hốc Ốc Mượn Hồn

Phòng đặc biệt **Hermit Hollow**. Giữ: tài nguyên san hô ngẫu nhiên, 6 ốc mượn hồn đặt tay.
Mỗi 2,5 s, ba mạch nước (`water_geyser`) xuất hiện đồng thời: một dưới chân Foxy, hai quanh
Foxy trên nền đi được. Mỗi mạch báo trước 1,3 s trong vòng bán kính 1,7 m.
Có thể dụ ốc vào vòng để geyser gây sát thương và choáng chúng.

### room_15 Bãi Chướng Ngại

Mạch nước phun theo nhịp cố định 2,4 s ngang eo đất (tây-đông chéo, giữa, rồi chéo ngược): canh
nhịp mà qua.

Đảo chia hai nửa, nối nhau bằng một eo đất rộng khoảng 6 m; hai bên eo là nước sâu. Ba khúc gỗ
(phá được) chắn ngang eo. Hai Barrel đứng ở nửa đông bắn sang; ba tảng đá ở nửa tây làm chỗ
nấp. Người chơi tiến từ đá này sang đá khác, phá rào, rồi qua eo xử lý Barrel. Không có thủy
triều.

### room_16 Raid Xác Tàu Neo

Biển đỏ. Raid hệ mới, khóa cửa trái bằng cổng đá. Dọn xong: rương thưởng và **bệ thờ** có Ngọc
Dũng Khí; rương thưởng Raid giữ Charm **Abyssal Whirlpool** (cố định, đặt lại mỗi lần vào phòng
tới khi Foxy sở hữu). Charm chỉ gắn được ở lửa trại, gần nhất là `05`.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 Phục kích | Vây quanh Foxy | Crab ×5, Hermit Crab |
| 2 Hàng pháo | Barrel dọc mép bắc, xương và cua ép Foxy di chuyển | Barrel ×2 (tâm, −8/−9, 8/−9), Thùng Dễ Nổ (tâm, 0/−10), Coral Skeleton, Crab ×2 |
| 3 Gọng kìm | Hai nhóm từ tây và đông | **Elite Crab** (Foxy, −6/0, 0 s), Crab (Foxy, −5/−3, 0,2 s), **Elite Hermit Crab** (Foxy, 6/0, 0,8 s), Hermit Crab (Foxy, 5/3, 1 s) |
| 4 Thuyền trưởng ma | Rung lâu, elite ở tâm, hộ vệ vây | **Elite Coral Skeleton** (tâm, 0/−3, 0 s), **Elite Barrel** (tâm, 0/−10, 0,5 s), Crab, Hermit Crab, Coral Skeleton (tam giác quanh Foxy, 2–2,6 s) |

### room_17 Bãi Cát Chìm

Một lạch chéo rộng khoảng 5 m chia đảo: mảnh bắc có cầu tàu trên (về `35`), mảnh nam có cầu tàu
phải (tới `18`). Lúc triều rút, một doi cát rộng 4 m nối hai mảnh (`TideSandbar`). Khi nước dâng
quá 55% vùng, doi đóng: tường biên khép lại, và ai còn đứng trên doi bị sóng đẩy về bờ gần nhất
(có phản ứng trúng đòn, không mất máu). Doi mở lại khi nước rút dưới 10%. Nhịp: nghỉ 7 s, dâng
4 s, đầy 6 s, rút 4 s. Bốn Crab đặt tay ở mảnh nam; đánh nhau trên doi thì phải canh nước.

Mạch nước phun (`water_geyser_narrow`) trồi ngay chỗ Foxy đang đứng, cứ 2,5 s một cái, sau khi
vào phòng 2,5 s: đi tiếp thì cột nước phun phía sau, đứng yên thì trúng. Chỉ mọc trên nền đi
được; quái trong vòng cũng trúng.

### room_18 Raid Đảo Đôi

Giữ toàn bộ Raid hai đảo và phà. Biển đỏ. Rương: 8–13 vàng và ghi chép Hermit Crab.
Phà chỉ chạy khi Foxy đã lên hẳn, và đợi Foxy xuống rồi mới quay về giữa.

### room_19 Chợ Đen

Giữ Silas và quầy hàng, không quái. Bãi chính thu lại về phía tây; phía đông là một đảo nhỏ, nối
bằng doi cát như `room_17` (nhịp chậm hơn: nghỉ 10 s). Cầu tàu phải nằm trên đảo nhỏ đó và dẫn tới
phòng ẩn `20`. Trên bản đồ, `20` không hiện tới khi đã vào.

Không khí riêng của phòng là chợ đen ven biển: nền sáng xanh lạnh, biển sẫm, viền tối
tím và những vùng đèn vàng ấm quanh hàng hóa. Silas đứng trước quầy vải cũ phía tây;
thùng hàng xếp chồng, buồm trục vớt và giá treo Charm gợi nguồn hàng từ các hải tặc
đã chết. Charm đung đưa nhẹ, ánh sáng quầy và cổ vật dao động chậm trong
`objects/silas_black_market.tscn`. Đây là trang trí, không phải vật phẩm nhặt hay
rương thưởng. Quầy có collider riêng; lối từ cầu bắc tới Silas và doi cát phía đông
được chừa thoáng. Ánh sáng và trang trí chỉ áp dụng cho `room_19`.

### room_20 Rạn San Hô Chìm (ẩn)

Biển tím, vành đá ngầm. Rương 30–50 vàng ở giữa đảo, một Elite Crab và một Elite Hermit Crab
đặt tay canh rương.

### room_21 Bãi Trụ Neo

Bước vào giữa bãi thì ba Hermit Crab và hai Crab trồi lên quanh Foxy (phục kích không khóa cửa). Ở góc tây
bắc, một đảo nhỏ cách bãi 4 m có rương (8–13 vàng và bình hồi máu) và cọc neo; cọc thứ hai đứng
trên bãi, cùng đường bắc–nam. Thấy từ đầu, cần Tide Grapple mới tới được.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 | Ốc nằm dưới cát | Hermit Crab ×3, Crab ×2 |

### room_22 Raid Đập Thủy Triều

Biển đỏ. Raid khóa cửa, nhưng người chơi có vũ khí: ba làn triều (tây, bắc, đông), mỗi làn có
một cần xả triều (`TideLever`) ở mép đảo. Đánh cần thì làn đó dâng ngay, sóng cuốn và làm choáng
mọi quái trong làn, kể cả Foxy nếu đứng đó. Mỗi cần nạp lại sau một vòng triều. Đợt quái được
đặt để dồn quái vào các làn.
`FlatTide/EnemySpawner` tắt (`enemies_per_tide = 0`, `wave_chance = 0`): xả triều không sinh
thêm quái. Toàn bộ quái của trận đến từ bốn đợt `Raid/Spawner` bên dưới.

| Đợt | Ý đồ | Quái |
| --- | --- | --- |
| 1 Làm quen | Cua trong làn tây và quanh Foxy | Crab ×6 (ba con trong làn tây, ba con cạnh Foxy) |
| 2 Hai làn | Barrel ở làn bắc, xương ép từ làn đông | Thùng Dễ Nổ (tâm, −4/−12), Barrel (tâm, 4/−12), Coral Skeleton ×2 (tâm, 11/−3, 11/3), Crab ×2 |
| 3 Lũ | Elite ở mỗi làn, rồi một con sau lưng Foxy | **Elite Crab** (tâm, −11/0, 0 s), Barrel (tâm, 0/−12, 0,5 s), **Elite Hermit Crab** (tâm, 11/0, 1 s), Crab (Foxy, 0/5, 1,8 s) |
| 4 Chốt sổ | Mini boss một mình | **Ốc Sét Khổng Lồ** (tâm) |

Làn tây phủ từ mép tây tới x = −6, làn bắc từ mép bắc tới z = −8, làn đông từ x = 6 tới mép
đông. Ba cần đứng ngay ngoài làn của mình: (−5, 5), (0, −6,5), (5, 5).

Dọn xong: rương 8–13 vàng. Cầu tàu phía nam xuống chợ đen `36` cũng bị đá chặn trong lúc đánh.

### room_36 Chợ Đen Trú Bão

Nằm giữa Raid `22` và bãi phục kích `30`. Phòng an toàn, không quái, không lửa trại. Trời vẫn
mưa bão nhưng không có sét đánh xuống. Silas trú dưới mái bạt, bán hàng như các quầy khác ở
Coral Valley và có bán tin đồn. Một thuyền hàng mắc cạn, vệt kéo thùng từ thuyền tới quầy cho
thấy hàng từ đâu mà ra.

Nền `tide_flats` + `wrack_line` (`room_36.json`), quầy ở `objects/storm_shelter_market.tscn`.

### room_37 Kho Lậu của Silas (ẩn)

Lối vào là đống xỉ ở bờ bắc `34`. Trong Raid, đánh vào không có tác dụng và đống xỉ không lấp
lánh. Dọn xong Raid thì nó bắt đầu lấp lánh và phá được; cầu tàu lên `37` mở cho cả lượt chơi
(cờ `coral_valley_room_34_slag_heap_broken`). Một thùng hàng rơi gần đó là gợi ý.

Phòng an toàn, không quái. Hai kệ hàng đầy, tường thùng mang dấu của Blubberbeard bị gạch đi và
đóng đè dấu cua của Silas, nền ván có ô phấn chia chỗ và hình phấn của một thùng đã biến mất.
Lần đầu nói chuyện, Silas hốt hoảng vì bị phát hiện rồi hứa bán kiện niêm phong theo giá kho
(`stash_found.dtl`, cờ `silas_stash_found`).

Kiện giá 60 vàng thay vì 80; cửa hàng mở thẳng tab kiện. Đây vẫn là 3 kiện chung của đợt hàng:
mở ở quầy khác rồi thì ở đây cũng đã mở. Kho không bán tin đồn.

Nền `ripple` + sàn ván (`room_37.json`), đồ trong kho ở `objects/silas_stash.tscn`.

### room_23 Thủy Triều Cơ Khí

Câu đố canh nhịp, cùng khung cầu xám với `room_04` nhưng cách chơi khác. Hai bệ đỏ đối diện nhau
quay liên tục quanh cầu giữa. Mỗi đảo và cầu giữa có một cần dừng/chạy, dừng cả hai bệ ở điểm kế
tiếp. Đánh cần khi một bệ đang tiến vào ô Tây (bệ kia khi đó tiến vào ô Đông) thì cả hai ô cùng
được lấp, đi thẳng sang đảo phải. Dừng lệch thì đánh cần cho chạy tiếp. Cứ khoảng 7 giây có một
nhịp đúng, mỗi nhịp dài 1,5–2 giây. Khi Foxy đứng trên bệ thì cần không ăn.

Rương và hai Barrel thường ở đảo phải (Barrel lùi vào 3,5 m). Cầu tàu phải đứng trên
một mỏm đá tách khỏi đảo phải bởi một vực 4,5 m, có cọc neo hai bờ: lối sang phòng ẩn `24`.

### room_24 Đảo Vỡ (ẩn)

Giữ phòng chia mảnh cũ: một bãi chính liền đất (không còn lạch nước), hai đảo nhỏ chỉ móc tới. Rương
bí mật trên đảo phía đông có 20–25 vàng và Charm **Arrow Rain** (cố định, đặt lại mỗi lần vào
phòng tới khi Foxy sở hữu). Arrow Rain không còn bán ở Silas và không rơi từ quái.

## Định danh scene

Map có 38 phòng `room_00`–`room_37`. Với `room_00`–`room_24`, tên file và UID giữ nguyên để save cũ vẫn trỏ đúng lửa
trại và rương. Ngoại lệ duy nhất là lửa trại của `room_00`, đã bỏ; save đứng ở đó được chuyển về
Hub. Vai trò của nhiều phòng đổi, nhưng các node có trạng thái (`Campfire`,
`TreasureChest`) giữ tên.
