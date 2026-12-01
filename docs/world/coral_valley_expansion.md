# Coral Valley: các vòng mở rộng

Mười phòng `room_25`–`room_34` tái sử dụng nền, biển, cầu tàu, cọ, san hô và
đồ phá hủy của Coral Valley. Scene là dữ liệu chỉnh trực tiếp trong Inspector;
không sinh layout ngẫu nhiên lúc chạy. Các hệ Raid, FlatTide, TideSandbar,
MovingPlatform và ShuttleDirector vẫn sở hữu hành vi của mình.

## Kết nối

Mọi mũi tên dưới đây đều đi hai chiều. Tuyến mới có sáu điểm nối vào map cũ:
`18`, `19`, `21`, `23`, `11`, `14`. Không có phòng mới nào là ngõ cụt.

```mermaid
flowchart LR
    R18[18: Raid Hai Đảo] --- R25[25: Wreckwash Stockade]
    R25 --- R26[26: Twin Fang Ferry]
    R26 --- R27[27: Undertow Crossing]
    R27 --- R19[19: Silas]
    R26 --- R28[28: Three Sluice Redoubt]
    R28 --- R29[29: Crosswind Pontoons]
    R29 --- R21[21: Bãi Cọc Neo]
    R29 --- R30[30: Smuggler Crossfire]
    R30 --- R31[31: Last Ferry Siege]
    R31 --- R23[23: Vòng Thời Gian]
    R11[11: Vách San Hô] --- R32[32: Shellbreaker Approach]
    R32 --- R33[33: The Stranded Anvil / Tortuga]
    R33 --- R34[34: Emberwash Gauntlet]
    R34 --- R14[14: Vườn San Hô]
```

Các tuyến cũ khép vòng:

- `02 → 17 → 18 → 25 → 26 → 27 → 19 → 04 → 03 → 02`.
- `04 → 19 → 27 → 26 → 28 → 29 → 21 → 05 → 04`.
- `21 → 22 → 23 → 31 → 30 → 29 → 21`.
- `04 → 11 → 32 → 33 → 34 → 14 → 13 → 05 → 04`.

Không nối tuyến mới vào `06`, `07`, `08`: cổng ba Ngọc Triều tại `05` vẫn bắt
buộc trước boss. Các phòng ẩn và phần thưởng ngọc/Charm cũ vẫn giữ nguyên.

## Nội dung từng phòng

| Scene | Tên / tên Việt | Bố cục và nội dung chính | Cửa |
| --- | --- | --- | --- |
| `room_25` | **Wreckwash Stockade — Đồn Hàng Dạt** | Đảo giữa, hai cầu tàu. Raid 3 đợt: phá đội canh cargo, pháo thủ theo nước rút, Elite Hermit cùng hộ vệ. Ba cần xả triều tạo cơ hội phá vây. | Trái `18`, phải `26` |
| `room_26` | **Twin Fang Ferry — Phà Nanh Đôi** | Hai đảo, phà gọi bằng cần gạt. Mỗi bờ phục kích 2 đợt; dọn bờ nào mở cần bờ đó. Sóng quét hai mép ngoài, boong phà nằm ngoài vùng sóng. Có thể tiếp cận từ cả hai bờ. | Trái `25`, phải `28`, trên `27` ở đảo tây |
| `room_27` | **Undertow Crossing — Lạch Nước Rút** | Hai mảnh đất bắc/nam, doi cát chìm khi triều cao. Hai ổ phục kích trên bờ khô, ổ phía bắc tới theo nước rút. Đợt nước cao ngắn để tránh chờ lâu. | Trên `19`, dưới `26` |
| `room_28` | **Three Sluice Redoubt — Đồn Ba Cửa Xả** | Đảo trung tâm có ba làn nước và ba cần gạt. Raid 3 đợt ép lựa chọn làn để xả, đợt cuối có Elite Crab theo nước rút. Không tự chạy sóng giữa các lần kích hoạt. | Trái `26`, phải `29` |
| `room_29` | **Crosswind Pontoons — Cầu Phao Gió Chéo** | Đất tây và bến đông, hai bệ trượt ghép thành cầu; cần trên bệ điều khiển bệ đối diện. Phục kích ba quái ở bờ tây và một Barrel bắn vào tuyến cầu. | Trái `28`, phải `30`, trên `21` |
| `room_30` | **Smuggler Crossfire — Bãi Hàng Kẹp Lửa** | Đảo trung tâm với cụm san hô/đá và cargo làm mốc di chuyển. Hai đợt phục kích gọng kìm rồi hàng pháo, không khóa cửa. | Trái `29`, phải `31` |
| `room_31` | **Last Ferry Siege — Vây Hãm Bến Cuối** | Hai đảo, mỗi đảo một raid 2 đợt. Sóng quét luân phiên; Elite Crab tới cùng nước rút ở bờ đông. Cần gạt được mở sau khi dọn từng bờ; cửa trên nằm ở đảo đông để phải vượt phà. | Trái `30`, trên `23` |
| `room_32` | **Shellbreaker Approach — Lối Vỡ Giáp** | Hai đợt phục kích: ốc kẹp hai bên rồi pháo thủ chặn đường tới tiếng búa. Cargo và cụm san hô/đá tạo các hướng vòng qua. Không khóa cửa. | Dưới `11`, phải `33` |
| `room_33` | **The Stranded Anvil — Lò Rèn Mắc Cạn** | Phòng cốt truyện Tortuga, không quái. Lò rèn, đèn ấm, vật tư và cọ tạo một khoảng nghỉ giữa hai tuyến combat. Lần nói chuyện đầu tuyển Tortuga về hub, đồng thời cho dùng shop ngay. | Trái `32`, phải `34` |
| `room_34` | **Emberwash Gauntlet — Bãi Triều Tàn Than** | Raid 3 đợt: gọng kìm ốc, bộ xương/pháo theo triều, Elite Hermit giữ đường về vườn. Tận dụng ba làn xả và khoảng đất khô ở tâm. | Trái `33`, dưới `14` |

## Nhịp và tính công bằng

- Đợt mới có thể bắt đầu khi còn 1 quái; nghỉ giữa đợt 0,5–0,6 giây.
- Vết nứt thường báo trước 0,85 giây, elite vẫn dùng cảnh báo riêng của hệ spawn.
  Không tăng sát thương hoặc tốc độ tấn công của quái toàn cục.
- Cần gạt triều dùng hệ stagger/quét sóng sẵn có; phần tâm đảo vẫn khô.
- Phà đi 6,5 m/s, xác nhận lên boong 0,3 giây; chỉ rời bờ sau khi người chơi
  lên và chỉ về giữa sau khi người chơi xuống. Không dùng bộ hẹn giờ ép rời boong.
- Các raid khóa cửa có cổng vật lý ở mọi cửa mở và bật
  `locked_exit_paths_walkable`, tránh sóng đẩy Foxy vào vùng bị kẹt giữa hai biên.
- Bờ đông của `31` cũng khóa cửa, vì giờ có thể vào từ `23`; không còn giả định
  người chơi luôn xuất phát ở bờ tây.
- Rương mới dùng `raid_chest.tscn`, không nhân bản phần thưởng ngọc, bản vẽ hay
  ghi chép riêng của các phòng mẫu. Cờ hoàn thành của từng stage có ID riêng.
- Phòng `33` không có lửa trại và không bật `safe_room`. Các lửa trại `00`, `05`,
  `07` vẫn là nơi nghỉ/lưu; đây chỉ là khoảng nghỉ về nhịp combat.

## Tuyển Master Tortuga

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

## Kiểm tra thủ công

Đi cả hai chiều mỗi vòng, nhất là `23 → 31` và `28 → 26`. Kiểm tra lúc triều
cao tại `27`, gọi phà từ hai bờ, rời rồi vào lại raid đang đánh/chưa dọn, và
nói chuyện ở `33` trước khi quay về hub. Dùng New Game hoặc save chưa có cờ
tuyển Tortuga để kiểm tra lần gặp đầu.
