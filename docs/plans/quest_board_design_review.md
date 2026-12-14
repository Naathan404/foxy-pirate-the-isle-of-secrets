# Đánh giá thiết kế bảng nhiệm vụ hiện tại

Ngày đánh giá: 14/12/2026.

Trạng thái: nhận xét thiết kế từ dữ liệu và logic hiện có, chưa kiểm chứng bằng chơi thử.
Các hướng cải thiện bên dưới là đề xuất, chưa phải yêu cầu triển khai đã chốt.
Tài liệu phục vụ phát triển nội bộ, không bổ sung nội dung hiển thị cho người chơi.

## 1. Phạm vi và nguồn đối chiếu

- [Danh sách nhiệm vụ và phần thưởng](../../data/quests/castaway_board.tres).
- [Định nghĩa nhiệm vụ và giá trị mặc định](../../data/quests/board_quest.gd).
- [Logic nhận nhiệm vụ, ghi tiến độ và nhận thưởng](../../gameplay/quests/quest_board_progress.gd).
- [Bản dịch tiếng Việt hiện có](../../ui/localization/gameplay_vi.tres).
- [Mô tả hệ thống bảng nhiệm vụ](../systems/base_building.md#nhiệm-vụ-lặp-tại-castaway-cove).

Đánh giá tập trung vào năm mặt: đa dạng, sáng tạo, thích thú, độ khó và phần thưởng.
Chưa đối chiếu đầy đủ mật độ xuất hiện của địch, tỉ lệ rơi vật phẩm, thời gian di chuyển
và giá trị nguyên liệu trong toàn bộ nền kinh tế. Vì vậy chưa thể chốt nhiệm vụ nào
khó nhất, sinh lợi nhất hoặc cần tăng giảm bao nhiêu phần thưởng.

## 2. Danh sách hiện tại

| ID | Tên nhiệm vụ | Mục tiêu | Phần thưởng |
| --- | --- | --- | --- |
| `shore_patrol` | Tuần tra bờ biển | Hạ 6 kẻ địch bất kỳ | 35 vàng + 1 Đá nguyền rủa |
| `pinching_tide` | Thủy triều kẹp càng | Hạ 4 Cua biển, tính cả tinh anh | 30 vàng + 2 Càng cua |
| `powder_watch` | Canh Chừng Thuốc Súng | Hạ 3 Thùng thuốc súng, tính cả tinh anh | 35 vàng + 2 Túi thuốc súng |
| `bone_tide` | Xương trên bãi biển | Hạ 3 Hài cốt San Hô, tính cả tinh anh | 40 vàng + 2 Xương khô |
| `coral_cuttings` | Thu thập san hô | Nhặt 4 San hô từ các rặng san hô | 30 vàng + 1 Đá nguyền rủa |
| `galley_stores` | Cho nhà bếp | Nhặt 3 quả Dừa từ cây dừa ven biển | 25 vàng + 2 Khúc gỗ |
| `shell_soundings` | Thu thập vỏ ốc | Nhặt 2 Vỏ ốc mượn hồn từ ốc mượn hồn | 35 vàng + 2 San hô |
| `dry_powder` | Giữ khô ráo | Nhặt 2 Túi thuốc súng từ thùng thuốc súng | 40 vàng + 2 Đạn đại bác |

Lưu ý: 25 vàng của `galley_stores` và số lượng 1 nguyên liệu của hai nhiệm vụ
thưởng Đá nguyền rủa được lấy từ giá trị mặc định trong `BoardQuest`.

Bảng đưa ra hai nhiệm vụ để chọn, mỗi lần chỉ nhận một nhiệm vụ. Mục tiêu thu thập
đếm vật phẩm mới nhặt sau khi nhận; vật phẩm đã có sẵn không cộng tiến độ.
Nhận thưởng không trừ vật phẩm mục tiêu đã nhặt. Khi nhận thưởng xong, bảng rút hai
nhiệm vụ mới và loại nhiệm vụ vừa hoàn thành khỏi lượt rút đó.

## 3. Nhận định tổng thể

Các nhiệm vụ dễ hiểu và phù hợp làm việc phụ trong lúc khám phá. Tuy nhiên, chúng
chưa tạo nhiều trải nghiệm khác nhau hoặc lý do đủ mạnh để mong chờ lượt tin mới.
Điểm yếu chính là nhiều mục tiêu dẫn đến cùng một hoạt động, còn phần thưởng chưa
thể hiện rõ lựa chọn giữa thời gian, rủi ro và nhu cầu tài nguyên.

Thang điểm dưới đây là nhận định chủ quan về cấu trúc thiết kế, không phải điểm
khảo sát người chơi. Với ba tiêu chí có điểm, 1 là thấp và 5 là cao.

| Tiêu chí | Đánh giá | Căn cứ |
| --- | --- | --- |
| Đa dạng | 2/5 | Tám nhiệm vụ nhưng chỉ có hai kiểu mục tiêu: hạ địch và nhặt vật phẩm. |
| Sáng tạo | 2/5 | Chủ đề ven biển thống nhất; chưa có tình huống hay cách giải quyết riêng. |
| Thích thú | 2,5/5 | Có mục tiêu ngắn để làm kèm chuyến đi, nhưng dễ lặp sau vài lượt. |
| Độ khó | Dự kiến thấp, chưa phân tầng rõ | Số lượng ít, không có điều kiện đặc biệt; thời gian thực tế chưa đo. |
| Phần thưởng | Có ích, ít bất ngờ | Tất cả đều là vàng và nguyên liệu; chưa có phần thưởng riêng tạo sức hút rõ. |

## 4. Độ đa dạng và sáng tạo

### Điểm tốt

- Mục tiêu ngắn, cụ thể; dễ biết cần làm gì và khi nào hoàn thành.
- Các đối tượng phù hợp chủ đề bờ biển, giúp bảng có tính thống nhất.
- Có cả chiến đấu và thu thập, phục vụ nhiều hoạt động sẵn có.
- Nhiệm vụ săn địch chấp nhận biến thể tinh anh, tránh bỏ phí công chiến đấu.

### Điểm hạn chế

`powder_watch` và `dry_powder` trùng trải nghiệm rõ nhất: cùng dẫn người chơi đi
đánh thùng thuốc súng, chỉ khác đếm địch hay vật phẩm nhặt được.

`coral_cuttings` và `galley_stores` khác tài nguyên nhưng cùng cấu trúc thu thập;
chưa có điều kiện khiến người chơi phải chọn cách tiếp cận khác.

`pinching_tide` và `shell_soundings` gần nhau về chủ đề giáp xác. Tuy nhiên, mục
tiêu là Cua biển và ốc mượn hồn khác nhau, nên không nên xem đây là hai nhiệm vụ
trùng loại địch khi chưa kiểm tra thêm phân bố và hành vi của chúng.

`shore_patrol` linh hoạt nhất nhưng ít bản sắc nhất: tiến độ có thể tăng chỉ bằng
việc tiếp tục chơi bình thường. Đây là vai trò hữu ích cho một nhiệm vụ nền, nhưng
không nên là khuôn mẫu cho phần lớn bảng.

## 5. Mức độ thích thú

Vòng lặp nhận nhiệm vụ, đi khám phá rồi trở về nhận thưởng dễ hiểu. Số lượng mục
tiêu nhỏ giúp nhiệm vụ phụ không chiếm quá nhiều sự chú ý. Việc giữ tiến độ sau
khi bán vật phẩm đã nhặt cũng giảm gánh nặng giữ đồ chỉ để hoàn thành nhiệm vụ.

Rủi ro lớn là cảm giác làm lại: người chơi đã có đủ nguyên liệu nhưng vẫn phải
kiếm thêm vì hệ thống chỉ tính lượt nhặt mới. Quy tắc này cần được trình bày rõ;
việc đổi sang giao vật phẩm có sẵn là một hướng thiết kế khác, cần cân nhắc riêng.

Nếu hai tin cùng dẫn đến một hoạt động, lựa chọn dễ biến thành so phần thưởng
thay vì chọn trải nghiệm muốn chơi. Cần đo mức lặp qua nhiều lượt rút và mức sẵn
lòng nhận nhiệm vụ sau vài chuyến đi, không chỉ đánh giá lượt đầu.

## 6. Độ khó và thời gian hoàn thành

Hiện chưa có phân tầng rõ giữa nhiệm vụ nhanh và an toàn, lâu nhưng chắc chắn,
hoặc nguy hiểm nhưng thưởng cao. Quái thường và tinh anh đều cộng một đơn vị
tiến độ, nên đánh tinh anh chưa có lợi thế riêng về tiến độ bảng nhiệm vụ.

Nhiệm vụ nhặt đồ có thể kéo dài do tỉ lệ rơi thấp hoặc khó tìm nguồn nhặt. Đây là
biến động về thời gian, không tự động đồng nghĩa với thử thách thú vị hơn.
Ví dụ cần kiểm tra: hạ ba thùng thuốc súng có thể nhanh hơn nhiều so với nhặt hai
túi thuốc súng, dù cả hai đều yêu cầu tìm và đánh cùng nhóm địch.

Không nên tăng số lượng mục tiêu như biện pháp chính để tăng độ khó. Cần phân
biệt kỹ năng chiến đấu, rủi ro, thời gian di chuyển và số lần phải lặp hành động.

## 7. Giá trị phần thưởng

Khoảng thưởng 25–40 vàng khá hẹp. Nếu thời gian hoàn thành chênh lệch lớn, một
vài nhiệm vụ có thể trở thành lựa chọn vượt trội. Giá trị nguyên liệu có thể đảo
ngược so sánh chỉ dựa vào vàng, nên chưa thể kết luận mức thưởng đang mất cân bằng.

| Nhiệm vụ | Điểm cần kiểm chứng |
| --- | --- |
| Tuần tra bờ biển | Điều kiện rộng và thưởng Đá nguyền rủa có khiến nhiệm vụ vượt trội không? |
| Thủy triều kẹp càng | Công tìm và hạ bốn cua có tương xứng với vàng và Càng cua không? |
| Canh Chừng Thuốc Súng | Thời gian hạ ba thùng so với nhiệm vụ nhặt hai túi thuốc súng ra sao? |
| Xương trên bãi biển | Mức 40 vàng có phản ánh rủi ro khi đối đầu Hài cốt San Hô không? |
| Thu thập san hô | Kiếm bốn San hô so với hạ sáu địch để cùng nhận một Đá nguyền rủa ra sao? |
| Cho nhà bếp | Dừa có đủ dễ kiếm để phần thưởng thấp nhất vẫn đáng nhận không? |
| Thu thập vỏ ốc | Tần suất gặp ốc mượn hồn và nhặt vỏ có làm nhiệm vụ kéo dài không? |
| Giữ khô ráo | Tỉ lệ nhặt Túi thuốc súng và nhu cầu Đạn đại bác có khiến thưởng hấp dẫn không? |

## 8. Hướng cải thiện đề xuất

1. Giữ một số nhiệm vụ đơn giản làm nền cho chuyến khám phá, thay vì thay toàn bộ.
2. Ưu tiên giảm trùng trải nghiệm của hai nhiệm vụ liên quan thùng thuốc súng.
3. Xem xét bổ sung mục tiêu khám phá địa điểm, giao vật phẩm hoặc thử thách chiến
   đấu ngắn. Đây là hướng mở rộng, cần kiểm tra khả năng hỗ trợ của hệ thống trước
   khi viết đặc tả; chưa giả định các kiểu mục tiêu này đã tồn tại.
4. Thiết kế hai lựa chọn trên bảng khác nhau về hoạt động hoặc mức rủi ro, thay
   vì chỉ khác đối tượng và số lượng.
5. Cân phần thưởng theo thời gian, rủi ro và độ hiếm của nguyên liệu. Chưa chốt
   con số mới trước khi đo thời gian và đối chiếu nền kinh tế.

Khi triển khai nội dung mới cho người chơi, phải đối chiếu canon hiện hành, viết
đồng thời VI/EN qua hệ thống dịch hiện có và kiểm tra bố cục ở cả hai ngôn ngữ theo
[quy tắc dự án](../project/conventions.md#localization).

## 9. Những việc cần xác minh khi chơi thử

- Ghi thời gian tìm mục tiêu, hoàn thành và quay về bảng của từng nhiệm vụ.
- Với nhiệm vụ nhặt đồ, ghi số nguồn đã tìm hoặc địch đã hạ để đạt số lượng yêu cầu.
- So sánh nhiều lượt, tránh chốt cân bằng từ một lần gặp may hoặc thiếu đồ rơi.
- Ghi chi phí chiến đấu, vật phẩm tiêu hao và lợi ích khác nhận trong chuyến đi.
- Đối chiếu giá trị nguyên liệu thưởng với nhu cầu chế tạo, cường hóa và giá mua bán.
- Quan sát nhiệm vụ thường được chọn, bị bỏ qua và lý do lựa chọn.
- Kiểm tra người chơi có hiểu quy tắc chỉ tính lượt nhặt mới và phải về bảng nhận thưởng.
- Chơi qua nhiều lượt rút để đánh giá cảm giác lặp và mức muốn nhận nhiệm vụ tiếp.

Chưa có kết quả chơi thử trong tài liệu này. Các nhận định về thời gian, độ khó
và sức hút phần thưởng cần được cập nhật sau khi có dữ liệu thực tế.
