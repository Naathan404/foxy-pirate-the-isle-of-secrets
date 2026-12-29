# Gimmick của Misty Swamp

Bản 29/12/2026. Người dùng thấy Misty có quá nhiều gimmick, mỗi cái chỉ dùng một hai lần nên loãng, còn câu đố thì
quá dễ. Bản này **bỏ 23 gimmick**, dùng lại những cái còn giữ và làm khó sáu phòng giải đố.

Vai trò của gimmick và thang độ khó: [`misty_district_gimmicks.md`](misty_district_gimmicks.md).
Vòng dưới chân và thẻ phím: [`gimmick_cues.md`](gimmick_cues.md).
Phòng, cửa, quái: [`misty_swamp_layout.md`](misty_swamp_layout.md).

## Quy tắc

- **Không thêm gimmick mới.** Phòng cần trò chơi thì dùng lại một cái ở bảng dưới, đổi cách sắp đặt.
- Gimmick chỉ làm được một việc nhỏ ở một phòng thì bỏ.
- Câu đố phải bắt người chơi nghĩ: có thông tin bị thiếu, có thứ tự, hoặc có cách làm hiển nhiên mà sai.
  Không có đường vòng để bỏ qua câu đố.
- Chữ hướng dẫn chỉ là một gợi ý ngắn: không số giây, số máu, số đợt, không giải thích cơ chế. Bộ đếm
  tiến độ kiểu "2/3" thì giữ. Dòng dưới tên phòng có thể mang giọng cốt truyện, chỉ nêu vấn đề.
- Mọi gimmick đánh được phải chớp khi trúng đòn và nhận mọi vũ khí, mọi bùa.
- Gimmick không nói ra lore bằng chữ. Chỗ nào gợi ký ức phải được duyệt lore.

## Gimmick đang dùng

Script và scene ở `world/gimmick/misty_mechanisms/` trừ khi ghi khác.

| Gimmick | Phòng | Luật |
| --- | --- | --- |
| Trụ chim `misty_bird_chorus`, `misty_bird_statue` | 16, 37 | Đánh các tượng chim đúng thứ tự |
| Tời và bè `misty_raft_line`, `misty_winch` | 12, 43 | Quay một tời thì bè của nó và các bè kề bên đổi trạng thái nổi, chìm. Rương trên đảo chỉ mở được khi mọi bè cùng nổi. Hông bè có rào vô hình để không bước ra đầm được |
| Gương `misty_mirror_beam`, `misty_mirror` | 15, 40 | Mỗi đòn xoay gương 45°; dẫn ánh sáng tới tượng trùm áo |
| Khe máu và đá lăn `misty_blood_vent`, `misty_shove_object` | 18, 44 | Lăn đá bịt khe thì suối máu cạn, trụ mới thắp được. Đá cán quái |
| Trụ Duy Trì, Trụ Đồng Bộ | 16, 18, 21, 24–27, 30, 41, 44 | Đánh để thắp; các trụ phải cùng sáng |
| Chuông `misty_anchor_bell` | 08, 10, 25, 27, 36, 41 | 08, 10, 25, 27, 36: làm choáng quái. 41: giữ trụ không tắt |
| Quan tài `misty_coffin` | 24, 41 | Trồi lên và thả quái tới khi bị đập vỡ |
| Bầu Nổ (`swamp_flora/blast_gourd`) | 08, 19, 20, 21, 22 và vài phòng khác | Đánh để hất quả bầu vào quái |
| Bướu rễ `misty_root_knot` | 17, 19, 20, 26 | Kéo quái quanh đó vào một chỗ. 17: kéo vào giữa vạch giáo và giữ 6 giây. 20: gom quái cho Bầu Nổ |
| Tay bùn `misty_mud_hand` | 11, 28 | Nắm chân ai đứng trên ổ bùn sủi |
| Vạch giáo `misty_spear_lane` | 14, 17 | Giáo lao dọc theo vạch, trúng cả Foxy lẫn quái |
| Đèn Soi Sương `misty_fog_lantern` | 13, 25, 27, 36 | Đánh để thắp, đòn của quái dập đèn |
| Cầu nâng `misty_raising_bridge` | 16, 28 | Nổi lên khi giải xong câu đố hoặc thắng Raid |
| Nấm bật `misty_bounce_mushroom` | 16, 28, 34, 39, 42 | Bước lên thì bị hất sang bờ bên kia |
| Bông Bật Gió, Hạt Soi Sáng (`swamp_flora/`) | Phòng có bùn; phòng sương dày (Hạt Soi Sáng: 05, 13, 25, 36) | Chạy nhanh qua bùn; tan sương |
| Đom đóm dẫn đường `misty_firefly_guide` | 32, 39 | Đi theo đàn đom đóm tới rương. 39: rương trên đảo tây nam, phải đạp nấm bật sang |
| Vệt nắng | 02, 10, 33, 39 | Đứng trong nắng |
| Tráo thùng `misty_crate_shuffle` | 09, 38 | Nhìn thùng có vàng rồi chọn đúng thùng |

Riêng một phòng nhưng gắn với cốt truyện hoặc nhiệm vụ nên giữ: ghế đá (01), mặt nước trong (03), bóng người
kéo xuồng (11), hoa sen sương (16), vỏ ốc (23), phố đèn (35), đèn đợi khách, thủy thủ lạc, Đèn Sao.

## Sáu câu đố

| Phòng | Cần nghĩ gì | Lời giải |
| --- | --- | --- |
| 15 | Bài học đầu về gương: ánh sáng phải đi vòng qua hai gương | Gương tây nấc 1, gương đông nấc 3. Mở bệ mảnh Đèn Sao |
| 37 | Đài phun đã cạn nên không có gì chỉ thứ tự. Số hoa dưới chân chim là số thứ tự; bốn bông của con thứ tư đã héo sẫm nên dễ bỏ sót | Tây, đông bắc, nam, tây bắc (bốn bông héo), đông |
| 40 | Lối thẳng bị cột đá chắn; tia phải đi vòng phía tây, rồi gương nam phải xoay nghiêng mép để tia lọt qua | Bắc 3, tây 3, tây nam 1, nam 0 |
| 41 | Ba trụ xa nhau, sáng 2,5 giây, chạy một vòng không kịp; phải gõ chuông trước (giữ 7 giây). Hai quan tài trồi lên từ lúc trụ đầu sáng | Chuông → trụ bắc → trụ tây → trụ đông nam (hoặc chiều ngược lại) |
| 43 | Năm bè, năm tời xếp lộn xộn. Bè 2 và 4 chìm, nhưng quay tời 2 và 4 thì không được | Tời 1, 2, 3 |
| 44 | Bốn khe máu, chỉ hai tảng đá. Khe bắc nuôi hai khe tây và đông | Bịt khe bắc và khe nam, rồi thắp ba trụ |

Các chi tiết dễ sai khi sửa:

- **Bè 43:** với năm bè, có thế không bao giờ giải được. `floating = [true, false, true, false, true]` giải được;
  đổi thế đầu thì phải thử lại mọi tổ hợp tời.
- **Khe máu 44:** `keeps_rock = false`, đá chỉ đậu trên khe và lăn đi được, nên không có thế kẹt. Phòng 18 vẫn khóa đá
  hẳn (`keeps_rock = true`).
- **Trụ 41:** Foxy chạy 10 m/s. Chạy hết ba trụ mất khoảng 5,5 giây; `light_seconds` phải ngắn hơn hẳn số đó.
- **Cột 40:** dùng `misty_light_column.tscn`, không dùng cột thành phố vì cột đó phá được.
- **Nấm bật:** nấm không hất Foxy khi Foxy đang bay ngang phía trên nó.

Khi giải xong, phòng nhớ trạng thái đã xong ở các lần vào sau.

## Số quái

Phòng đánh có 6–8 quái (Coral 4–7; phòng mở đầu 29 có 5), Raid có 15–25 quái, riêng 24 có 29 vì tính cả quái từ quan tài (Coral thường 8–15), phòng giải đố 12, 16, 40, 43, 44 có 4 quái.
Phòng có lửa trại (15, 37) không có quái. Đom Đóm chỉ ở 10, 25, 30. Dùng tạm loại quái hiện có. Phòng 31: hạ hết quái lần
đầu để lấy rương, các lần vào sau chỉ còn ba Nấm nhỏ.
