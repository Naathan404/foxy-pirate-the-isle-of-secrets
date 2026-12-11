# Bà Croak (Madame Croak)

Phù thủy ếch pha thuốc từ nguyên liệu đầm lầy. Silas bán thuốc bằng vàng, Tortuga rèn vũ khí,
còn Croak đổi nguyên liệu thành thuốc và nâng chỉ số vĩnh viễn.

## Vị trí

| Nơi | Điều kiện |
|---|---|
| Misty Swamp `room_06` (`MadameCroak`) | Luôn có |
| Hub `Landmarks/CroakWitch`, cạnh lều (`lives_at_cove = true`) | Đã gặp bà (`madame_croak_met`), giống Silas |

Bà vẫn ở `room_06` sau khi đã có mặt ở Hub. Lore §5.4 ghi bà về Hub sau Boss; game designer
chốt cho về ngay sau lần gặp đầu.

Không cần sửa lều để bà về Hub. Sửa lều (`data/buildings/croak_hut.tres`, cờ
`built.croak_hut`) chỉ giảm 10% **tiền vàng** khi pha và nâng cấp; nguyên liệu giữ nguyên.
Menu sửa lều mở được từ khi bà đã về; trước đó lều vẫn là tàn tích để xem xét.

Lượt nói chuyện: thoại chào → cửa hàng → thoại tạm biệt. Lần gặp đầu mở cửa hàng luôn, không
có nhiệm vụ thu thập đi trước, và mở ghi chú "Công thức của bà Croak" trong nhật ký.

## Dữ liệu

Giá nằm hết trong `data/croak/croak_catalog.tres`. Giá dưới đây là giá khi lều chưa sửa.

**Pha thuốc** (mỗi lần 1 bình, tính vào giới hạn mang theo)

| Thuốc | Nguyên liệu | Vàng |
|---|---|---|
| Hồi máu nhỏ | 1 mũ nấm | 10 |
| Thể lực nhỏ | 1 đuôi đom đóm | 10 |
| Hồi phục kép nhỏ | 1 mũ nấm, 1 đuôi | 10 |
| Hồi máu | 2 mũ nấm, 1 cỏ đầm lầy | 15 |
| Thể lực | 2 đuôi, 1 cỏ | 10 |
| Hồi phục kép | 2 mũ nấm, 2 đuôi, 1 dây leo độc | 15 |

**Nâng cấp** (uống ngay, vĩnh viễn)

| Nâng cấp | Mỗi cấp | Số cấp | Vàng theo cấp |
|---|---|---|---|
| Máu tối đa | +1 (gốc 8) | 4 | 40 / 70 / 110 / 160 |
| Thể lực tối đa | +25 (gốc 350) | 4 | 40 / 70 / 110 / 160 |
| Sức mang thuốc hồi máu | +1 (gốc 3) | 2 | 60 / 120 |
| Sức mang thuốc thể lực | +1 (gốc 5) | 2 | 60 / 120 |
| Sức mang thuốc hồi phục kép | +1 (gốc 3) | 2 | 60 / 120 |

## Mã nguồn

- `gameplay/npcs/croak/`: NPC và hình tạm (`CroakVisual`).
- `gameplay/croak/`: `CroakPanel` (hai tab), `CroakService` (thanh toán), `CroakUpgrades`,
  resource và shader đổi sắc đỏ của art menu dùng chung sang tím.
- Mỗi cấp nâng là một story flag `croak_upgrade.<id>.<cấp>`, nên đi theo save, chết và đổi
  phòng sẵn có; **không đổi định dạng save**. `GameManager.register_player` gọi
  `CroakUpgrades.apply` để Foxy mới dựng nhận lại chỉ số.
- Đổi `id` của một nâng cấp sẽ làm mất cấp đã mua trong save cũ.

## Còn tạm

- Hình bà Croak (`assets/sprites/npcs/madame_croak/`, 256 × 256) và icon trong
  `assets/ui/croak_shop/` (128 × 128) là hình giữ chỗ, chưa có animation.
- Âm thanh dùng lại `potion_equip.wav` và `charm_awaken.wav`.
- Giá và mức nâng là số đề xuất, chưa cân bằng qua chơi thử.
