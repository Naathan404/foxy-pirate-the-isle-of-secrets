# Bà Croak (Madame Croak)

Phù thủy ếch pha thuốc từ nguyên liệu đầm lầy. Silas bán thuốc bằng vàng, Tortuga rèn vũ khí,
còn Croak đổi nguyên liệu thành thuốc, bán bốn loại thuốc độc quyền và nâng chỉ số vĩnh viễn.

## Vị trí

| Nơi | Điều kiện |
|---|---|
| Misty Swamp `room_06` (`MadameCroak`), phòng thứ ba tính từ Hub | Tới khi bà về Hub |
| Hub `Landmarks/CroakWitch`, cạnh lều (`lives_at_cove = true`) | Đã giao đủ nguyên liệu cho bà (xem [Việc đầu tiên](#việc-đầu-tiên-mẻ-thuốc-nấu-dở)) **và** đã hạ Seraphina, thứ tự nào cũng được |

Lần gặp đầu là bắt buộc: mọi đường vào đầm đều qua `room_06`, và khi Foxy bước vào vùng
`CroakGreeting` (`greeting_area`) mà chưa có cờ `madame_croak_met`, bà tự gọi Foxy lại. Đang nhảy
hoặc đang hiện thẻ nhật ký thì bà đợi xong mới gọi; trong lúc đợi các cửa phòng tạm đóng.

Bà chỉ ở một nơi: về Hub rồi thì `room_06` còn lều trống, vạc nguội và đồ đạc. Bà đổi chỗ khi Foxy vào
phòng, không biến mất trước mặt. Trước 26/12/2026 bà về Hub ngay sau việc đầu tiên;
save đã gặp bà ở Hub (`croak_met_at_hub`) thì bà vẫn ở đó.

Không cần sửa lều để bà về Hub. Sửa lều (`data/buildings/croak_hut.tres`, cờ
`built.croak_hut`) chỉ giảm 10% **tiền vàng** khi pha, mua và nâng cấp; nguyên liệu giữ nguyên.
Menu sửa lều mở được từ khi bà đã về; trước đó lều vẫn là tàn tích để xem xét.

Lượt nói chuyện: thoại chào → cửa hàng → thoại tạm biệt. Lần gặp đầu bà chỉ nhờ việc, chưa mở
cửa hàng. Trang nhật ký "Sổ công thức của Bà Croak" là thưởng của việc thứ hai, hoa sen sương (mở
theo cờ `croak_lotus_sent`).

## Chỗ ở trong phòng 06

`world/biomes/misty_swamp/objects/croak/croak_camp.tscn`: lều (khung lành của `croak_hut.png`), vạc cạnh
bà, bàn pha thuốc và luống thảo dược phía tây lối đi, thùng hàng sau lửa trại. Không món nào vỡ được.
Vạc bốc hơi tím từ khi cửa hàng mở (`CroakNpc.is_serving`) tới khi bà dọn đi. Dời món nào thì sửa cả `keep_clear`
trong `layouts/room_06.json` để dựng lại phòng không mọc cây đè lên.

## Việc đầu tiên: mẻ thuốc nấu dở

Bà cần **2 Mũ nấm, 2 Đuôi đom đóm, 2 Cỏ đầm lầy** (`first_order` trong catalog). Nói chuyện khi đã
mang đủ thì bà lấy đúng số đó, thuốc sôi và cửa hàng ở `room_06` mở. Chưa đủ thì bà nhắc món đầu tiên còn thiếu.

- Cả ba thứ kiếm được ở ngoại ô, trước cổng Đèn Sao phòng 35: Nấm rơi mũ (50%), Đom đóm rơi đuôi (80%),
  lau sậy rơi cỏ. Đi một lượt 29, 27, 42, 30 được trung bình 2 mũ nấm, 2,4 đuôi và rất nhiều cỏ; nghỉ
  lửa trại thì quái trở lại. Không giao cũng không chặn đường đi tiếp.
- Cờ `croak_order_given` (sau thoại đầu) và `croak_order_done` (sau khi giao). Save cũ đã gặp bà mà
  không có `croak_order_given` thì cửa hàng vẫn mở như trước, và nói chuyện với bà một lần là bà nhờ tìm hoa sen sương.
- Rời phòng hoặc gục giữa thoại thì không mất nguyên liệu và chưa tính xong.
- Nhiệm vụ phụ `croak_order` ghi lại số lượng ở từng bước: đổi `first_order` thì sửa cả
  `story_quests.tres`, chữ `CROAK_ORDER_STEP_*` và câu `first_meeting_06`, `waiting_*`.
- Thoại theo cốt truyện Misty §5: mẻ thuốc là để cho mấy người bị thương đã hẹn hôm sau quay lại lấy.
  Thuốc vừa ra màu lạ là bà bỏ mặc họ để thử công thức mới, và vẫn tưởng mới hẹn hôm qua. Không
  nói rõ họ là ai, không để ai giải thích chấp niệm của bà.

## Việc thứ hai: hoa sen sương

Lần đầu đóng vạc sau khi xong việc đầu tiên, bà nhờ tìm một bông hoa sen sương (`lotus_ask.dtl`) thay cho
câu tạm biệt. Việc này dẫn người chơi tới phòng 16, ngay dưới Đèn Sao ở 35.

- Bông hoa: `world/gimmick/mist_lotus/`, trên mặt nước cạnh cầu bắc của phòng 16. Là nụ tới khi giải xong
  phòng 16; chỉ hái được khi bà đã nhờ.
- Hái xong Pico tới nói hai câu rồi mang hoa về (`PicoMistyEncounter.croak_lotus`), Foxy nhận sổ ngay.
  Câu sau nhắc Foxy ghé bà mua thuốc và nâng cấp; cửa hàng đã mở từ việc đầu tiên, hoa không mở thêm món nào.
  Thoát game giữa lúc đó thì Pico tới lại khi Foxy trở lại phòng 16.
- Cờ: `croak_lotus_asked`, `croak_lotus_picked`, `croak_lotus_sent`. Nhiệm vụ phụ: `croak_lotus`.
- Save cũ đã xong việc đầu tiên: sổ khóa lại tới khi đưa hoa.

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

**Thuốc độc quyền** (chỉ mua bằng vàng ở tab Thuốc, không có trong hàng/kiện của Silas)

| Thuốc | Hiệu ứng | Thời gian | Vàng |
|---|---|---|---|
| Cứng Da nhỏ | Giảm 20% sát thương khi trúng đòn và độc | 10 giây | 25 |
| Cứng Da lớn | Giảm 30% sát thương khi trúng đòn và độc | 15 giây | 45 |
| Nhanh Chân nhỏ | +20% tốc độ di chuyển | 8 giây | 20 |
| Nhanh Chân lớn | +30% tốc độ di chuyển | 12 giây | 35 |
| Tiết Sức | Giảm 20% thể lực tiêu hao | 15 giây | 30 |
| Hồi Lực | +30% tốc độ tự hồi thể lực | 20 giây | 40 |

- Dùng bằng nút **Dùng / Use** trong Inventory. Không gán vào thuốc chính/dự phòng,
  không xuất hiện trong vòng chọn 6 bình hiện tại. Không nhận tăng hiệu lực từ Thuốc đậm đặc.
- Mỗi loại mang tối đa **3 bình**, tính chung nhỏ/lớn; bốn loại có giới hạn riêng.
- Uống cùng cỡ làm mới thời gian, không cộng dồn; bình lớn thay hiệu ứng bình nhỏ.
  Bình nhỏ bị từ chối khi bình lớn còn hiệu lực và không bị trừ khỏi túi.
- Bốn hiệu ứng có thể cùng hoạt động. HUD có icon và giây còn lại. Menu tạm dừng thời gian;
  hết hạn hoặc chết sẽ xóa hiệu ứng. Đổi phòng giữ thời gian còn lại; hồi sinh xóa hiệu ứng.
- Cứng Da nhân sát thương cuối sau phòng thủ/bùa, không giảm hình phạt rơi vực.
  Nhanh Chân nhân với tốc độ di chuyển hiện tại, gồm nâng cấp vĩnh viễn và trạng thái địa hình.
- Tiết Sức giảm chi phí qua `StaminaComponent.can_consume/try_consume`, gồm kiểm tra đủ
  thể lực và lượng trừ thực tế. Hồi Lực nhân với hồi tự nhiên và nâng cấp Hồi sức vĩnh viễn;
  không tăng lượng hồi trực tiếp hoặc rút ngắn thời gian chờ. Hết hiệu ứng trả hệ số tạm về 1.
- Danh sách **4 cột × 3 hàng**, hiện đủ 12 ô: 3 bình cơ bản nhỏ trước, rồi 3 bình cơ bản
  lớn, tiếp đến 6 bình độc quyền. Hai loại mới chỉ có một cỡ lớn, mỗi loại mang tối đa 3.
  Chi phí nằm ngay dưới mô tả trong bảng bên phải, tối đa hai hàng; không che thông báo
  hay nút hành động. Quy tắc uống lại nằm ở tooltip mô tả và trong Inventory.
- Save **phiên bản 8** lưu ID thuốc và thời gian còn lại; tự chuyển save 6/7 (và chuỗi
  migration cũ) sang bản mới với danh sách hiệu ứng rỗng. Giữ nguyên ID của 6 bình cũ.

**Cây kỹ năng** (hiệu quả vĩnh viễn, học tuần tự trong từng nhánh)

| Nhánh | Mỗi cấp | Số cấp | Giá trị gốc → tối đa | Vàng theo cấp |
|---|---|---|---|---|
| Máu tối đa | Nấc đầu +2, sau đó +1 | 6 | 8 → 15 | 40 / 70 / 110 / 160 / 220 / 280 |
| Thể lực tối đa | +50 | 13 | 350 → 1000 | 40 / 70 / 110 / 160, rồi +60 vàng mỗi cấp |
| Túi thuốc hồi máu | +1 | 3 | 3 → 6 bình | 60 / 120 / 180 |
| Túi thuốc thể lực | +1 | 5 | 5 → 10 bình | 60 / 120 / 180 / 240 / 300 |
| Túi thuốc hồi phục kép | +1 | 3 | 3 → 6 bình | 60 / 120 / 180 |
| Tốc độ di chuyển | +3% tốc độ gốc | 5 | +0% → +15% | 50 / 90 / 140 / 200 / 270 |
| Thuốc đậm đặc | +10% lượng hồi từ thuốc | 3 | +0% → +30% | 80 / 160 / 260 |
| Hồi sức | +5% tốc độ tự hồi thể lực | 3 | +0% → +15% | 70 / 140 / 230 |

- Có **41 nút**, chia thành 8 nhánh độc lập, nối từ trên xuống. Bất kỳ nút nào cũng xem
  được hiệu quả/chi phí; chỉ cấp kế tiếp trong nhánh mới học được. Nút khóa/đã học không
  trừ vàng hay nguyên liệu. Cây cuộn dọc, hỗ trợ bàn phím và tự cuộn khi nút nhận tiêu điểm.
- Hai nhóm **Thể chất** (máu, thể lực, tốc độ, hồi sức) và **Dược thuật** (ba túi thuốc,
  thuốc đậm đặc), mỗi nhóm 4 cột. Nút tăng từ 48 lên 64 px; chỉ đổi nhóm để xem các
  nhánh còn lại, không phải thu nhỏ toàn bộ cây. Nhóm không tạo thêm điều kiện mở khóa.
- Khung ô, âm thanh, hiệu ứng mua thành công và màu tím dùng chung hệ UI hiện có.
  Các bình hồi phục vẫn pha bằng nguyên liệu như cũ. Cả hai tab và trạng thái khóa/đã học/có thể học có VI/EN.
- Giữ nguyên ID/cờ từng cấp; save cũ giữ số cấp đã học và nhận mức tăng mới. Ví dụ 4 cấp
  máu thành +5 máu; 4 cấp thể lực thành +200 thể lực. Chưa học nhánh khác không chặn nhau.
- Mức trần chỉ số trong bảng là chỉ số nền sau nâng ở Croak, trước các hiệu ứng/bùa khác.
  Tốc độ cộng 3 điểm phần trăm mỗi cấp, không nhân lũy thừa 1,03; vẫn kết hợp với bùa,
  trạng thái, bùn và môi trường theo cách tính tốc độ hiện có.

- Thuốc đậm đặc nhân lượng hồi của cả 6 loại bình với 1,1 / 1,2 / 1,3; bình kép tăng
  cả máu và thể lực. Không sửa resource dùng chung, không làm tròn lượng hồi và không
  vượt trần thanh chỉ số. Ví dụ bình kép lớn từ 5 máu/500 thể lực thành 6,5/650 ở cấp 3.
  Mô tả trong túi đồ, Croak và Silas hiển thị lượng hồi đã tăng; HUD báo lượng hồi thực tế.
- Hồi sức nhân tốc độ tự hồi hiện tại (gồm đoạn tăng dần và mức tối đa) với 1,05 / 1,1 /
  1,15; giữ thời gian chờ hồi và các trạng thái chặn hồi. Không tăng hồi trực tiếp từ thuốc,
  kỹ năng hay nguồn khác. Hai nâng cấp dùng cờ save riêng; gọi áp dụng nhiều lần không cộng dồn.

## Icon của cửa hàng

Bộ icon tạo bằng imagegen tích hợp, đồng bộ nét mực nâu đậm, màu vẽ tay, lá thảo dược
xanh và điểm nhấn vàng/tím. Prompt: một icon trong suốt, hình khối rõ ở 48 px, không chữ,
không nền/khung/ánh hào quang; biến thể trái tim, tia chớp, giày hải tặc, túi đựng bình
đỏ/xanh/đỏ–tím. Hai icon mới tiếp tục dùng imagegen tích hợp với chính trái tim và
túi kép làm ảnh tham chiếu. Prompt bổ sung: bình thuốc đỏ–tím/xanh có hai giọt thuốc,
lá và vòng cổ vàng cho Thuốc đậm đặc; tia chớp xanh ngọc giữa vòng lá xanh, điểm nhấn
vàng cho Hồi sức; cùng nét mực nâu đậm, không chữ/khung/nền/ánh hào quang, alpha thật.

Asset trong `assets/ui/croak_shop/`, đều **128 × 128 RGBA**; thu nhỏ Lanczos từ ảnh sinh
1254 × 1254, căn giữa silhouette, bỏ metadata và nén PNG lossless. Tám icon nâng cấp
tổng **129.960 byte**, texture RGBA8 khoảng **512 KiB**, không mipmap vì dùng trong UI.
Đã xem trên nền sáng/tối.

| File | Byte trước → sau |
|---|---|
| `upgrade_hp.png` | 4.720 → 17.492 |
| `upgrade_sp.png` | 5.750 → 14.539 |
| `upgrade_speed.png` | mới, 16.294 |
| `carry_healing.png` | mới, 15.921 |
| `carry_stamina.png` | mới, 18.570 |
| `carry_dual.png` | mới, 16.446 |
| `upgrade_potency.png` | ảnh sinh 845.829 → 14.339 |
| `upgrade_recovery.png` | ảnh sinh 916.573 → 16.359 |

Icon tab dùng SVG **64 × 64**, cùng nét đơn sắc với tab của Silas/Tortuga: vạc thuốc
cho Pha thuốc, sơ đồ nhánh cho Cây kỹ năng. Màu thường `#c49b86`, màu chọn `#ffe7e8`
lấy từ icon tab của Tortuga; mỗi tab có hai trạng thái riêng, dùng banner/animation chung.
Các file: `brew_idle.svg`, `brew_active.svg`, `skill_tree_idle.svg`,
`skill_tree_active.svg`. Tổng **1.590 byte**, texture RGBA8 khoảng **64 KiB** ở scale 1.
Import lossless, không mipmap. SVG được vẽ trực tiếp;
hai PNG tab nhiều màu cũ (tổng 32.632 byte) và bản giữ chỗ đã bỏ vì không còn dùng.

## Mã nguồn

- `gameplay/npcs/croak/`: NPC và hình tạm (`CroakVisual`).
- `gameplay/croak/`: `CroakOrder` (việc đầu tiên), `CroakPanel` (hai tab), `CroakSkillTree`, `CroakService` (thanh toán), `CroakUpgrades`,
  resource và shader đổi sắc đỏ của art menu dùng chung sang tím.
- `PotionEffects` tính lượng hồi; `PotionText` trình bày cùng số liệu đó.
  `PotionComponent.recovery_multiplier` áp dụng lúc uống.
- `StaminaComponent.set_regeneration_multiplier` chỉ đổi hồi tự nhiên;
  `get_current_regen_rate` trả tốc độ sau hệ số này.
- Mỗi cấp nâng là một story flag `croak_upgrade.<id>.<cấp>`, nên đi theo save, chết và đổi
  phòng sẵn có; **không đổi định dạng save**. `GameManager.register_player` gọi
  `CroakUpgrades.apply` để Foxy mới dựng nhận lại chỉ số.
- Đổi `id` của một nâng cấp sẽ làm mất cấp đã mua trong save cũ.

## Còn tạm

- Hình bà Croak (`assets/sprites/npcs/madame_croak/`, 256 × 256) vẫn là hình giữ chỗ,
  chưa có animation. Icon shop đã thay bằng bộ riêng ở trên.
- Âm thanh dùng lại `potion_equip.wav` và `charm_awaken.wav`.
- Giá và mức nâng là số đề xuất, chưa cân bằng qua chơi thử.

## Icon thuốc độc quyền

Sáu PNG trong `assets/ui/croak_shop/`, **128 × 128 RGBA**, nén lossless, không mipmap.
Tổng **87.712 byte**; texture RGBA8 khoảng **384 KiB**. Đã xem alpha trên nền sáng/tối.
Ảnh sinh 1254 × 1254 được cắt vùng alpha, thu Lanczos vào vùng 112 px và căn giữa canvas 128 px.

| File | Byte ảnh sinh → runtime |
|---|---|
| `ironskin_small.png` | 625.627 → 11.060 |
| `ironskin_large.png` | 1.029.619 → 17.605 |
| `haste_small.png` | 639.595 → 11.417 |
| `haste_large.png` | 1.071.875 → 17.838 |
| `frugality.png` | 847.682 → 14.918 |
| `rejuvenation.png` | 825.313 → 14.874 |

Dùng imagegen tích hợp, tham chiếu `assets/sprites/items/potions/Healing_Potion.png`.
Prompt cho từng icon: bình thuốc nút bần đứng giữa nền trong suốt, nét mực nâu đậm,
màu vẽ tay cùng bộ potion hiện tại; Cứng Da màu hổ phách với biểu tượng khiên màu kem,
Nhanh Chân màu xanh lá với biểu tượng lông vũ màu kem; bản nhỏ dáng thon, cổ đơn giản,
bản lớn thân tròn rộng, vòng cổ trang trí nhẹ. Không chữ, khung, hào quang hay cảnh nền.
Ảnh sinh lớn giữ ngoài runtime; game chỉ dùng bản đã tối ưu.

Hai icon mới tiếp tục dùng **imagegen tích hợp**, tham chiếu `haste_large.png` và
`ironskin_large.png`. Prompt set: một bình lớn thân tròn, nút bần, vòng cổ đồng đơn giản,
viền mực nâu đậm, màu vẽ tay cùng hai ảnh tham chiếu, nhận diện rõ ở 64 px, không chữ,
số, vật phụ, khung, cảnh nền hay hào quang, alpha thật. Tiết Sức: thuốc tím với biểu tượng
vỏ ốc xoắn màu kem. Hồi Lực: thuốc xanh ngọc với mũi tên vòng quanh tia chớp màu kem.
Cắt vùng alpha, fit 112 px trong canvas 128 px, Lanczos, PNG lossless không metadata.
Ảnh nguồn lớn lưu ở thư mục sinh ảnh của Codex, không đưa vào runtime.

Kiểm chứng thay đổi bố cục/thuốc mới: lint toàn bộ GDScript tracked (loại addons) và
các script Croak/Potion mới đạt; `git diff --check` đạt. Chạy shop/Inventory thật ở
1280×720 và 960×540, cả VI/EN; xem icon trên nền sáng/tối. Đã kiểm tra thứ tự 12 ô,
chi phí tối đa 4 ô, mô tả, chuyển tab cây kỹ năng, mua bằng vàng, nút Dùng thật,
giới hạn thuốc được gán không đổi, tạm dừng thời gian, chết/hết hạn, hệ số tiêu hao/hồi
thể lực, kết hợp nâng cấp vĩnh viễn, lưu JSON và khôi phục đồng thời 4 buff.
Godot import/runtime vẫn có lỗi chứng chỉ/UID và cảnh báo shutdown đã có sẵn;
không phát hiện lỗi script mới. Giá và mức buff chưa được cân bằng qua chơi dài.
