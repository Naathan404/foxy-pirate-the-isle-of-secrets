# Cấu hình tạm về vũ khí công trình và nguyên liệu

## Vũ khí

Giữ nguyên giá trị từ bảng thiết kế. Đơn vị của sát thương, tầm đánh, tốc độ đánh
và máu tăng thêm chưa được chốt; chưa quy đổi sang chỉ số runtime.

| Loại | Vũ khí | Sát thương | Tầm đánh | Tốc độ đánh | Máu tăng thêm | Mana tiêu hao | Ghi chú | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Cận chiến | Dagger | 100 | 100 | 100 | 0 | 0 | Trung bình | 100% | Mặc định |
| Cận chiến | Greatsword | 175 | 125 | 50 | 2 | 0 | Đánh chậm, máu trâu | 100% | Map ẩn |
| Cận chiến | Thunderpike | 125 | 200 | 75 | 1 | 0 | Đánh xa, kiểm soát | 100% | Map ẩn |
| Đánh xa | Bow | 90 | 750 | 125 | 0 | 0 | Bắn xa nhất, tốn mũi tên | 100% | Thợ rèn |
| Đánh xa | Hellfire Blunderbuss | 35 mỗi viên đạn | 350 | 50 | 0 | 0 | Damage to nhất nếu đứng gần | 100% | Map ẩn |
| Pháp sư | Meteor Staff | 150/25/s | 500 | 100 | 0 | 75 | Sát thương lớn, tiêu tốn nhiều mana | 100% | Map ẩn |
| Pháp sư | Frost Staff | 100/25/s | 500 | 100 | 0 | 50 | Sát thương bé, tiêu tốn ít mana | 100% | Map ẩn |
| Pháp sư | Blood Staff | 125/25/s | 500 | 100 | 0 | 75 | Sát thương trung bình, có hồi máu | 100% | Map ẩn |

Ký hiệu sát thương của ba staff được giữ nguyên như bảng gốc; chưa chốt thời
gian duy trì hay cách áp dụng phần sát thương theo giây.

### Phân bổ blueprint theo map

| Map | Blueprint vũ khí | Số blueprint |
| --- | --- | --- |
| Coral Valley | Bow (cung), Thunderpike (thương) | 2 |
| Misty Swamp | Hellfire Blunderbuss, Blood Staff | 2 |
| Ice — Nghĩa địa băng giá | Frost Staff, Greatsword | 2 |
| Lava — Núi của thợ rèn | Meteor Staff | 1 |

Tổng cộng 7 blueprint vũ khí trên bốn map. Dagger là vũ khí mặc định.
Phân bổ này xác định vùng nhận blueprint; vị trí phòng và nguồn rơi cụ thể
trong từng vùng chưa được chốt.

## Công trình

Gỗ cây (Wood Log), Fiber và Stone (Pebble) là nguyên liệu xây dựng dùng chung,
thu thập được ở cả Coral Valley, Misty Swamp, Lava và Ice; không thuộc riêng
Coral Valley. Gỗ từ cây đước ở Misty Swamp cũng là Wood Log, không phải item riêng.

### Trụ mở map

Coral Valley mở miễn phí. Ba map còn lại được mở theo thứ tự người chơi chọn:

1. Lần mở đầu tiên dùng nguyên liệu Coral Valley.
2. Lần mở thứ hai dùng nguyên liệu Coral Valley và map thứ hai đã mở.
3. Lần mở thứ ba dùng nguyên liệu Coral Valley, map thứ hai và map thứ ba đã mở.

Nguyên liệu của mỗi vùng ở bảng dưới là phần vùng đó đóng góp để mở map tiếp
theo. Map thứ hai/thứ ba nói về thứ tự mở vùng, không mặc định là Swamp/Lava.

| Công trình | Nguyên liệu ghi nhận |
| --- | --- |
| Trụ đá lửa | 10 đất đỏ, 10 đất đen, 10 quặng sắt, 5 đá nguyền rủa |
| Trụ đá gió | 10 băng vĩnh cửu, 10 hoa tuyết, 10 rêu mộ, 5 đá nguyền rủa. |
| Trụ đá nước | 10 quả dừa, 10 đá, 10 san hô, 5 đá nguyền rủa |
| Trụ đá cỏ | 10 cỏ dại, 10 gỗ cây, 10 nhựa cây, 5 đá nguyền rủa |

### Xưởng rèn

Nguyên liệu mỗi loại ở tầng 2 và 3 không bao gồm nguyên liệu rớt từ quái.

| Tầng | Điều kiện | Công dụng | Chi phí |
| --- | --- | --- | --- |
| 1 | Xây dựng xưởng | Mở khóa chế tạo vũ khí | 3 quả dừa, 3 đá, 3 san hô, 5 gỗ, 5 rong biển, 3 đá nguyền rủa |
| 2 | Đã mở map thứ hai | Mở khóa forge vũ khí | 5 dừa, 5 đá, 5 san hô, 5 nguyên liệu mỗi loại của map thứ hai, 5 đá nguyền rủa |
| 3 | Đã mở map thứ ba | Xây dựng xong để giảm 1 nguyên liệu và 3 vàng khi rèn | 7 nguyên liệu mỗi loại của map thứ hai, 7 nguyên liệu mỗi loại của map thứ ba, 7 đá nguyền rủa |

### Chi phí mỗi lần forge

| Trạng thái xưởng | Vàng | Tổng nguyên liệu rớt từ quái |
| --- | --- | --- |
| Tầng 2, đã mở forge | 10 | 3 |
| Tầng 3 | 7 | 2 |

Mỗi công thức forge cố định dùng 2 đơn vị nguyên liệu chính cùng một loại item
và 1 đơn vị nguyên liệu phụ khác loại. Tầng 3 trừ 1 đơn vị nguyên liệu chính:
2 chính + 1 phụ trở thành 1 chính + 1 phụ. Mức giảm áp dụng cho lượt forge,
không áp dụng cho chế tạo vũ khí. Nguyên liệu không được roll lại theo lượt rèn.

#### Pool nguyên liệu theo nhóm vũ khí

Mỗi vũ khí lấy cả nguyên liệu chính và phụ từ pool của nhóm mình. Các pool
phủ đủ 13 loại nguyên liệu quái khác nhau của bốn map; xương skeleton là cùng
một loại item rơi ở cả bốn vùng. Đây là pool cho chi phí forge, độc lập với
pool thuộc tính forge và công thức chế tạo vũ khí.

| Nhóm | Vũ khí | Pool nguyên liệu |
| --- | --- | --- |
| Cận chiến | Dagger, Thunderpike, Greatsword | Càng cua (Coral), dây leo (Misty), đá golem (Ice), xương skeleton (cả bốn map) |
| Đánh xa | Bow, Hellfire Blunderbuss | Vỏ ốc (Coral), đạn thuốc súng (Coral), đuôi đom đóm (Misty), đạn pháo (Lava) |
| Pháp sư | Blood Staff, Frost Staff, Meteor Staff | Đầu nấm (Misty), dịch slime hỏa (Lava), bóng tuyết (Ice), áo choàng ghost (Ice), lửa song sinh (Lava), xương skeleton (cả bốn map) |

#### Công thức forge cho từng vũ khí

| Vũ khí | Nguyên liệu chính | Nguyên liệu phụ | Vàng tầng 2 | Vàng tầng 3 |
| --- | --- | --- | --- | --- |
| Dagger | 2 xương skeleton | 1 càng cua (Coral) | 10 | 7 |
| Thunderpike | 2 càng cua (Coral) | 1 dây leo (Misty) | 10 | 7 |
| Greatsword | 2 đá golem (Ice) | 1 xương skeleton | 10 | 7 |
| Bow | 2 đuôi đom đóm (Misty) | 1 vỏ ốc (Coral) | 10 | 7 |
| Hellfire Blunderbuss | 2 đạn thuốc súng (Coral) | 1 đạn pháo (Lava) | 10 | 7 |
| Blood Staff | 2 đầu nấm (Misty) | 1 dịch slime hỏa (Lava) | 10 | 7 |
| Frost Staff | 2 bóng tuyết (Ice) | 1 áo choàng ghost (Ice) | 10 | 7 |
| Meteor Staff | 2 lửa song sinh (Lava) | 1 xương skeleton | 10 | 7 |

Ở tầng 3, mọi hàng trên còn 1 nguyên liệu chính + 1 nguyên liệu phụ.
Ví dụ Bow: tầng 2 cần 10 vàng + 2 đuôi đom đóm + 1 vỏ ốc; tầng 3 cần
7 vàng + 1 đuôi đom đóm + 1 vỏ ốc. Bảng này áp dụng cho cả 8 vũ khí, gồm Dagger.
Dagger là vũ khí mặc định, không cần chế tạo nhưng vẫn được forge;
nguyên liệu forge của Dagger đều có thể thu thập tại Coral.

Toàn bộ nguyên liệu trong các pool đều xuất hiện trong công thức thực tế:
Coral gồm vỏ ốc, càng cua, đạn thuốc súng; Misty gồm đuôi đom đóm, dây leo,
đầu nấm; Ice gồm bóng tuyết, đá golem, áo choàng ghost; Lava gồm lửa song sinh,
đạn pháo, dịch slime hỏa; cộng xương skeleton dùng chung giữa bốn vùng.

### Công trình dịch vụ

| Công trình | Công dụng | Điều kiện và chi phí |
| --- | --- | --- |
| Lều trại cho thương nhân | Giảm 10% giá tiền cho mọi sản phẩm | Đã mở map thứ hai; 500 vàng |
| Nhà cho phù thủy | Cho phép nâng cấp chỉ số bản thân | 200 vàng, 5 đá nguyền rủa |
| Lửa trại | Hồi máu cho nhân vật | Chưa ghi chi phí |
| Bảng nhiệm vụ | Hoàn thành nhiệm vụ để nhận vàng và nguyên liệu tương ứng | 100 vàng, 5 đá bị nguyền rủa |

### Điểm dịch chuyển

Mỗi map có 2–3 checkpoint, tương ứng 2–3 công trình tele. Công trình nằm ở
trung tâm checkpoint và dùng nguyên liệu của chính vùng đó để sửa lại. Xây xong
cho phép dịch chuyển trực tiếp checkpoint → Hub và Hub → checkpoint đã chọn.

| Công trình | Chi phí |
| --- | --- |
| Tele checkpoint Coral | 15 gỗ, 20 rong biển, 3 đá nguyền rủa |
| Tele checkpoint Swamp | 5 cỏ dại, 5 gỗ cây, 5 nhựa cây, 3 đá nguyền rủa |
| Tele checkpoint Lava | 5 đất đỏ, 5 đất đen, 5 quặng sắt, 3 đá nguyền rủa |
| Tele checkpoint Ice | 5 băng vĩnh cửu, 5 hoa tuyết, 5 rêu mộ, 3 đá nguyền rủa |
| Tele tại Hub | 200 vàng |

Tên gỗ/gỗ cây, rong biển và đá trong bảng công trình lần lượt chỉ Wood Log
(`wood_log`), Fiber (`fiber`) và Stone/Pebble (`pebble`). Rong biển là một nguồn
thu thập Fiber; Fiber cũng có thể thu thập từ cỏ ở các map khác.

## Nguyên liệu và phần thưởng trên map

### Giá bán nguyên liệu

Cập nhật theo bảng thiết kế ngày 03/12/2026. Nguyên liệu rơi từ quái và object
trong các bảng dưới bán được **5 vàng/món**, riêng **càng cua biển 3 vàng/món**.
Giá này là số vàng người chơi nhận khi bán, không phải giá mua từ thương nhân.
Gỗ, Fiber và Stone vẫn là nguyên liệu chung ở cả bốn map; gỗ từ cây đước
ở Misty Swamp cũng dùng cùng item Wood Log.

Các tỉ lệ và giá bán trong mục này là cấu hình thiết kế được ghi nhận;
chưa đồng bộ vào resource drop và catalog thương nhân trong game.

### Nguyên liệu chung ở cả bốn map

| Vật phẩm | Nguồn rơi | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- |
| Gỗ cây (Wood Log) | Chặt cây hoặc khúc gỗ | 50% | Object ngoài map ở cả bốn map |
| Fiber | Chặt cỏ hoặc rong biển | 25% | Object ngoài map ở cả bốn map |
| Stone (Pebble) | Phá đá | 50% | Object ngoài map ở cả bốn map |

Ba loại này bổ sung cho các bảng riêng từng vùng bên dưới. Tỉ lệ ở đây là cấu
hình cân bằng tạm, không thay đổi tỉ lệ runtime hiện hành của gathering props.

### Thung lũng san hô

| Vật phẩm | Nguồn rơi | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- |
| Vỏ ốc | Tiêu diệt ốc mượn hồn | 50% | Thương nhân, quái |
| Càng của cua biển | Tiêu diệt cua biển | 50% | Thương nhân, quái |
| Đạn thuốc súng | Tiêu diệt thùng thuốc súng | 50% | Thương nhân, quái |
| Xương của skeleton | Tiêu diệt skeleton | 50% | Thương nhân, quái |
| Quả dừa | Chặt cây dừa | 50% | Object ngoài map |
| San hô | Chặt san hô | 50% | Object ngoài map |

### Đầm lầy sương mù

| Vật phẩm | Nguồn rơi | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- |
| Đuôi của đom đóm | Tiêu diệt đom đóm | 50% | Thương nhân, quái |
| Dây leo | Tiêu diệt dây leo | 50% | Thương nhân, quái |
| Đầu nấm | Tiêu diệt nấm | 50% | Thương nhân, quái |
| Xương của skeleton | Tiêu diệt skeleton | 50% | Thương nhân, quái |
| Cỏ dại | Chặt bụi cây cỏ dại | 50% | Object ngoài map |
| Nhựa cây | Chặt cây đước | 50% | Object ngoài map |

### Núi của thợ rèn

| Vật phẩm | Nguồn rơi | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- |
| Lửa của song sinh | Tiêu diệt song sinh hỏa | 50% | Thương nhân, quái |
| Đạn pháo | Tiêu diệt hỏa pháo | 50% | Thương nhân, quái |
| Dịch slime hỏa | Tiêu diệt slime hỏa | 50% | Thương nhân, quái |
| Xương của skeleton | Tiêu diệt skeleton | 50% | Thương nhân, quái |
| Đất đỏ | Phá khối đất đỏ | 50% | Object ngoài map |
| Đất đen | Phá khối đất đen | 50% | Object ngoài map |
| Quặng sắt | Phá quặng sắt | 50% | Object ngoài map |

### Nghĩa địa băng giá

| Vật phẩm | Nguồn rơi | Tỉ lệ drop | Địa điểm thu thập |
| --- | --- | --- | --- |
| Bóng tuyết của snowman | Tiêu diệt người tuyết | 50% | Thương nhân, quái |
| Đá của golem | Tiêu diệt golem tuyết | 50% | Thương nhân, quái |
| Áo choàng của ghost | Tiêu diệt bóng ma tuyết | 50% | Thương nhân, quái |
| Xương của skeleton | Tiêu diệt skeleton | 50% | Thương nhân, quái |
| Băng vĩnh cửu | Phá khối băng | 50% | Object ngoài map |
| Hoa tuyết | Chặt bông hoa tuyết | 50% | Object ngoài map |
| Rêu mộ | Phá bia mộ | 50% | Object ngoài map |

### Vàng từ quái

Áp dụng cho cả bốn biome. Bảng thiết kế ghi địa điểm thu thập tiền vàng là
thương nhân và quái; tỉ lệ dưới đây mô tả rơi từ quái.

| Loại quái | Lượng vàng mỗi lần rơi | Tỉ lệ drop |
| --- | --- | --- |
| Quái thường | 2–5 | 50% |
| Quái tinh anh | 9–12 | 100% |

### Phần thưởng boss

Mỗi vật phẩm liệt kê dưới đây có tỉ lệ 100% khi tiêu diệt boss tương ứng theo
bảng thiết kế tạm.

| Biome | Boss | Phần thưởng |
| --- | --- | --- |
| Thung lũng san hô | Thuyền Trưởng Cá Nóc | Ancient Key of Tides; Tide Grapple; nhật kí của boss |
| Đầm lầy sương mù | Medusa | Ancient Key of Flora; Devil Contract; nhật kí của boss |
| Núi của thợ rèn | Tuyết Ưng Lãnh Chủ | Ancient Key of Embers; Meteor Strike; nhật kí của boss |
| Nghĩa địa băng giá | Nham Cự Giải | Ancient Key of Gale; Glacial Spikes; nhật kí của boss |

Tên boss và nguồn nhận Tide Grapple giữ theo bảng người dùng. Đây là cấu hình
tạm; luồng Tide Grapple đã triển khai trước đó lấy từ rương Raid `room_16`, xem
[Coral Valley progression](../systems/coral_valley_progression.md).

### Rương báu

| Phần thưởng | Số lượng hoặc công dụng | Tỉ lệ drop | Địa điểm |
| --- | --- | --- | --- |
| Vàng | 10–20 vàng | 100% | Rương ngoài map |
| Giấy ghi chú | Miêu tả quái; thu thập đủ như một dạng thành tựu | 100% | Rương ngoài map |
| Đá bị nguyền rủa | 1 viên mỗi rương đặt sẵn, 2 viên mỗi rương thưởng Raid hoặc boss. Dùng để xây dựng. | 100% | Rương Coral Valley |

Coral Valley có 7 rương đặt sẵn, 8 rương Raid và 1 rương boss, tổng cộng 25 viên. Stone/Pebble dùng
`pebble`, gỗ/Wood Log dùng `wood_log`, rong biển/Fiber dùng `fiber`;
đá nguyền rủa là nguyên liệu riêng, không phải Stone/Pebble.
