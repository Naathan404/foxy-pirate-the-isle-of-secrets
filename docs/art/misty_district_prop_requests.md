# Misty Swamp: ảnh cần sinh (gửi Codex)

Soạn lại 19/12/2026 theo gimmick bản 2 ([`misty_new_gimmicks.md`](../world/misty_new_gimmicks.md))
và khung 3 phòng mỗi khu (1 đánh, 1 giải đố, 1 thường). Bản này thay danh sách cũ.

> **29/12/2026:** người dùng cho bỏ bớt gimmick, nên ảnh của bù nhìn, vại màu, túi bào tử, bụi rào, cây chết đổ,
> cổng cống, thùng pháo hoa, thuyền độc mộc, tổ ong, cành khô, cây thẹn và câu cá đã rời khỏi game. Đừng vẽ thêm cho
> các món đó. Danh sách đang dùng: [`misty_new_gimmicks.md`](../world/misty_new_gimmicks.md).

> **29/12/2026:** người dùng cho bỏ bớt gimmick, nên ảnh của bù nhìn, vại màu, túi bào tử, bụi rào, cây chết đổ,
> cổng cống, thùng pháo hoa, thuyền độc mộc, tổ ong, cành khô, cây thẹn và câu cá đã rời khỏi game. Đừng vẽ thêm cho
> các món đó. Danh sách đang dùng: [`misty_new_gimmicks.md`](../world/misty_new_gimmicks.md).

## Tình trạng (19/12/2026)

Đã nhận gói 116 ảnh từ Codex. Bản gốc ở `output/imagegen/misty_2026-12-19/` (không commit).

**Đã đưa vào game:**
- Ảnh gimmick (34 file, `assets/sprites/biomes/misty_swamp/props/district/`, tổng 1,8 MB, từ 26,2 MB): quan tài (nguyên, nứt), thùng pháo hoa, tảng đá đỏ, miệng mạch máu (chảy, đã bịt), cụm giáo (đầy, trống) và giáo bay, đoạn rễ, chuông neo (yên, rung), bù nhìn (đứng, 3 khung quay, gãy), 4 vại màu, túi bào tử (căng, nổ), nấm bật (thường, nén), bụi rào (nguyên, chém, đang mọc), cây chết (đứng, nứt) và thân cây đổ, 3 bóng người trong xóm, bệ gương 8 hướng, tượng áo choàng (tối, sáng), tia sáng, tượng chim (khô, ướt), cổng cống (đóng, mở) cho phòng 15, tời và bè (nổi, chìm) cho phòng 12, vệt nắng cho phòng 02, đèn lồng giấy (tắt, sáng, bay) cho phòng 35. Chạy lại bằng `scripts/import_gimmick_art.py`.
- Prop thành phố vẽ lại từ ảnh mới (`make_district_props.py`): mộ gỗ, xác xuồng, bù nhìn, đụn rơm, cổng cống, bụi cảnh, đài phun, ghế đá.

**Chưa dùng (chờ gimmick hoặc chờ đặt vào khu):** ụ đất xốp, bóng người kéo xuồng, sàn ván, thuyền độc mộc, đèn lồng giấy và đèn bay, sạp và bia bắn, bậc đá, vũng máu; prop mục C còn lại (bia neo, bờ ruộng, guồng nước, cổng công viên, cầu ván, giàn lưới, dây đèn lồng, trống, cổng chào, giếng mái ngói, thân cây khổng lồ, vòm rễ, khiên, cờ rách, nấm khổng lồ, đèn đá); toàn bộ mục D. Vại vỡ không dùng: vại trong game không vỡ, chỉ đầy lại.

Thứ tự ưu tiên:
- **A**: vật gimmick đã chạy trong game nhưng đang dùng ảnh tạm. Làm trước.
- **B**: vật gimmick sắp làm. Có ảnh trước thì không phải mượn ảnh tạm.
- **C**: prop cảnh trang trí theo khu.
- **D**: hiệu ứng và dấu trên đất.

## Quy cách chung

- Phong cách giống bộ thành phố đã duyệt trong `assets/sprites/biomes/misty_swamp/props/city/`:
  - vẽ tay, viền mực mềm;
  - tông rêu, ô-liu, bùn;
  - nhìn nghiêng 3/4 từ trên xuống (camera 45°), ánh sáng từ trên trái.
- Một vật mỗi ảnh, đứng thẳng, chân chạm đáy ảnh. Nền trong suốt (PNG RGBA).
- Không đổ bóng xuống đất, vì game tự vẽ bóng.
- Không chữ, không logo, không mặt người.
- Ảnh gốc 1024 px. Khi đưa vào game, thu nhỏ theo chiều cao thật (0,0107 m mỗi px).
- **Ảnh nằm trên đất** (cột Kiểu ghi "nằm"): nhìn thẳng từ trên xuống, ảnh vuông. Game đặt phẳng xuống đất.
- **Nhiều trạng thái**: mỗi trạng thái một ảnh riêng, cùng kích thước khung và cùng điểm chân, để thay ảnh không bị giật.
- Màu riêng theo khu:
  - Hồ máu: đỏ sẫm, gỉ sắt.
  - Rừng nấm: xanh lục lam phát sáng, **không tím** (trùng màu quái Nấm).
  - Xóm phai màu: vẽ màu thường; game tự làm xám.
- Bóng người (phòng 11, 37): dáng người bằng sương, mờ, **không mặt, không chữ**. Lore đã duyệt.

## A. Gimmick đã có trong game, đang dùng ảnh tạm

| Phòng | Tên file đề xuất | Món | Cao (m) | Kiểu | Trạng thái | Ảnh tạm hiện tại |
| --- | --- | --- | --- | --- | --- | --- |
| 24 | `misty_shove_coffin` | Quan tài gỗ thủy thủ, nắp đóng, dây thừng quấn | 1,7 (dài 3,4) | đứng | nguyên, nứt | rương hành lý |
| 22 | `misty_firework_crate` | Thùng pháo hoa gỗ, ngòi thò ra, giấy đỏ bạc màu | 1,1 | đứng | — | thùng hàng |
| 18 | `misty_blood_vent` | Miệng mạch máu: khe đá nứt có máu trào | — | nằm, 1,6 m | chảy, đã bịt đá | — |
| 18 | `misty_blood_rock` | Tảng đá đỏ tròn, lăn được | 1,0 | đứng | — | đá tròn thành phố |
| 14 | `misty_spear_cluster` | Cụm giáo cũ cắm đất, mũi chĩa về một hướng | 2,2 | đứng | đầy giáo, trống (đang nạp) | hàng rào cọc |
| 14 | `misty_spear_flying` | Một ngọn giáo bay, nhìn ngang | dài 1,6 | đứng | — | khối hộp nâu |
| 17 | `misty_root_wall_segment` | Đoạn rễ khổng lồ uốn vòng, ghép nối tiếp thành hàng | 2,0 (rộng 2,4) | đứng | — | tường bị rễ nuốt |
| 44 | `misty_blood_hollow` | Vũng trũng ngập máu, mép bùn đỏ | — | nằm, tròn 8 m | ngập, cạn | mảng màu đỏ phẳng |

## B. Gimmick sắp làm

| Phòng (vai) | Tên file đề xuất | Món | Cao (m) | Kiểu | Trạng thái |
| --- | --- | --- | --- | --- | --- |
| 41 (giải đố) | `misty_anchor_bell` | Chuông đồng treo trên cột buồm gãy | 3,5 | đứng | yên, đang rung |
| 41 | `misty_soft_mound` | Ụ đất xốp có thể đào | — | nằm, 1,5 m | kín, đã đào |
| 11 (thường) | `misty_ghost_haulers` | Bóng sương vài người kéo xuồng vào bờ | 2,0 | đứng | 3–4 dáng |
| 19 (đánh) | `misty_scarecrow` | Bù nhìn áo rách, nón lá, tay tre | 2,7 | đứng | đứng, đang quay (3 khung), gãy |
| 31 (thường) | `misty_haystack` | Đụn rơm ướt, xẹp, đủ to cho Foxy chui vào | 2,0 | đứng | — |
| 15 (giải đố) | `misty_sluice_gate` | Cổng cống gỗ có tay quay | 2,8 | đứng | đóng, mở |
| 33 (đánh) | `misty_regrow_hedge` | Bụi cảnh cắt tỉa trong chậu đá | 2,4 | đứng | nguyên, bị chém (gốc trơ), đang mọc |
| 16 (giải đố) | `misty_bird_statue` | Tượng chim đá trên bệ | 2,2 | đứng | thường, đang sáng (bị nước bắn) |
| 01 (thường) | `misty_park_bench` | Ghế đá công viên nứt | 1,5 | đứng | — |
| 25 (đánh) | `misty_rotten_plank` | Tấm sàn ván trên nước | — | nằm, 2×2 m | nguyên, nứt, gãy |
| 12 (giải đố) | `misty_winch` | Tời quay gỗ có dây chão | 1,6 | đứng | — |
| 12 | `misty_raft` | Bè gỗ | — | nằm, 2×3 m | nổi, chìm |
| 34 (thường) | `misty_dugout` | Thuyền độc mộc | — | nằm, dài 3 m | — |
| 35 (thường) | `misty_paper_lantern` | Đèn lồng giấy trên cột | 2,4 | đứng | tắt, sáng |
| 35 | `misty_lantern_flying` | Đèn lồng giấy bay lên | 0,6 | đứng | — |
| 36 (giải đố) | `misty_target_stall` | Sạp bắn bia mái vải | 2,6 | đứng | — |
| 36 | `misty_wooden_target` | Bia gỗ vẽ hình quái cách điệu | 1,4 | đứng | dựng, đổ (3 hình) |
| 20 (đánh) | `misty_dye_vat` | Vại sơn của thợ nhuộm | 1,3 | đứng | đầy, vỡ (4 màu) |
| 37 (giải đố) | `misty_ghost_villagers` | Bóng sương người trong xóm: phơi đồ, kéo nước, trẻ con chạy | 1,2–1,8 | đứng | mỗi dáng 1 ảnh |
| 39 (đánh) | `misty_dead_giant_tree` | Cây chết khổng lồ, vết nứt sáng ở gốc | 7,0 | đứng | đứng, nứt |
| 39 | `misty_fallen_tree_bridge` | Cây đổ nằm ngang làm cầu | — | nằm, dài 10 m | — |
| 27 (đánh) | `misty_spore_sac` | Túi bào tử treo trên cột nấm | 2,4 | đứng | căng, đã nổ |
| 42 (giải đố) | `misty_bounce_mushroom` | Nấm bật mũ tròn căng | 1,3 | đứng | thường, bị nén |
| 40 (giải đố) | `misty_mirror_pedestal` | Bệ đá có khung gương | 1,8 | đứng | 8 hướng xoay (hoặc 1 ảnh nếu xoay bằng code) |
| 40 | `misty_cloaked_statue` | Tượng đá áo choàng, **không mặt** | 3,2 | đứng | tối, được chiếu sáng |
| 10 (đánh) | `misty_stepping_stones` | Bậc đá trên nước | — | nằm, 1,5 m | chìm, nổi |

## C. Prop cảnh theo khu

| Khu | Tên file đề xuất | Món | Cao (m) | Chặn đường? |
| --- | --- | --- | --- | --- |
| Nghĩa địa | `misty_city_grave_cross` | Mộ gỗ thủy thủ: cọc gỗ, dây thừng, vòng neo nhỏ | 2,5 | có |
| Nghĩa địa | `misty_city_grave_stone` | Bia đá khắc hình neo | 1,6 | có |
| Nghĩa địa | `misty_city_boat_wreck` | Xác xuồng gỗ úp nửa, mục (ảnh ngang, dài ~3 m) | 2,0 | có |
| Ruộng | `misty_city_paddy_bank` | Bờ ruộng đất đắp ngắn | 0,6 | không |
| Ruộng | `misty_city_water_wheel` | Guồng nước gỗ vỡ | 3,0 | có |
| Công viên | `misty_city_fountain` | Đài phun nước cạn, rêu phủ (rộng ~2,6 m) | 2,6 | có |
| Công viên | `misty_city_park_gate` | Cổng sắt công viên hoen gỉ | 3,2 | có (hai trụ) |
| Làng nhà sàn | `misty_city_plank_bridge` | Cầu ván nối hai nhà sàn | 0,8 | không |
| Làng nhà sàn | `misty_city_net_rack` | Giàn phơi lưới cá | 2,4 | có |
| Phố lễ hội | `misty_city_lantern_string` | Dây đèn lồng giăng giữa hai cột | 3,2 | có (chân cột) |
| Phố lễ hội | `misty_city_festival_drum` | Trống lễ trên giá | 1,8 | có |
| Phố lễ hội | `misty_city_festival_arch` | Cổng chào tre treo cờ | 4,0 | có (hai chân) |
| Xóm phai màu | `misty_city_well_roof` | Giếng có mái ngói | 2,6 | có |
| Rừng khổng lồ | `misty_giant_trunk` | Thân cây khổng lồ (cắt khung, không thấy tán) | 7,0 | có |
| Rừng khổng lồ | `misty_root_arch` | Vòm rễ đi xuyên dưới được | 3,5 | có (hai chân) |
| Hồ máu | `misty_city_broken_shield` | Khiên gỗ vỡ dựng nghiêng | 1,2 | có |
| Hồ máu | `misty_city_torn_banner` | Cờ rách trên cán gãy, không biểu tượng phe | 3,0 | có |
| Rừng nấm | `misty_giant_mushroom` | Nấm khổng lồ phát sáng (cao, thấp, cụm) | 3–5 | có |
| Thánh địa | `misty_city_stone_lantern` | Đèn đá | 1,6 | có |

## D. Hiệu ứng và dấu trên đất

Ảnh "nằm", nền trong suốt, thường kèm vài khung cho chuyển động.

| Phòng | Món | Dùng để |
| --- | --- | --- |
| 14 | Vạch đỏ dài trên đất (ghép được theo chiều dài) | Báo trước đường giáo bay |
| 44 | Vạch máu ở mép vũng | Báo trước nước sắp dâng |
| 17 | Vết đất nứt theo hàng | Báo trước rễ sắp trồi |
| 41 | Dấu chân phát sáng (trái, phải) | Dẫn đường từ mộ tới ụ đất |
| 27 | Đám bào tử xanh lục lam (4 khung) | Vòng ru ngủ 3,5 m |
| 20 | Vệt sơn bắn tung (4 màu) | Vòng tô màu 4 m |
| 22 | Tia pháo hoa hổ phách, tia lửa rơi | Vụ nổ của thùng pháo |
| 02 | Vệt nắng xiên | Chỗ đứng hồi máu |
| 40 | Tia sáng thẳng | Tia dẫn qua gương |

## Ghi chú cho người tích hợp

- "Chặn đường = có": `DestructibleProp` có hộp va chạm ở chân, như bộ thành phố. "Không": đi xuyên được.
- Prop cảnh mới nằm trong `NEW_PROPS` của `.claude/skills/misty-swamp-room-art/scripts/make_district_props.py`. Cần thêm hai chỗ:
  - kích thước chân vào `CITY_PROPS` trong `build_swamp_room.py`;
  - món vào `kinds` của layout khu tương ứng.
- Vật gimmick (mục A, B) gắn vào scene trong `world/gimmick/misty_mechanisms/`. Khi có ảnh thật chỉ cần đổi `texture` và `sprite_pixel_size` trong scene đó.
- Sau khi đưa ảnh vào: tối ưu theo `AGENTS.md`. Báo kích thước, dung lượng trước/sau và kiểm alpha.
