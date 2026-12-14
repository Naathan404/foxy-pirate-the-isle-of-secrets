# Mã Konami và Bùa Bước Vọng

Ngày: 14/12/2026. Trạng thái: **đã triển khai bản đầu**, chưa chơi thử cân bằng.

## 1. Ý tưởng và phạm vi

Người chơi nhập mã Konami để nhận một bùa bí mật. Trước khi nhận, bùa không xuất
hiện trong danh sách. Bùa Bước Vọng để lại bóng tại điểm bắt đầu lướt; đòn đánh
thường tiếp theo được bóng lặp lại từ vị trí đó, nhắm vào cùng chỗ Foxy đang
đánh và gây 40% sát thương. Bóng chờ tối đa 2 giây, chỉ tồn tại một bóng.

Mục tiêu là tạo một cách chiến đấu mới: chọn điểm đặt bóng bằng thao tác lướt,
sau đó căn vị trí để hai đòn cùng trúng một mục tiêu.
Ví dụ: đứng sát địch, lướt xuyên qua nó rồi quay lại đánh; bóng ở phía bên kia
cũng đánh vào chỗ đó, tạo thành đòn gọng kìm. Bóng vẫn giữ tầm của vũ khí, nên
đặt bóng quá xa thì cận chiến sẽ hụt.

**Đã được người dùng chọn:** ý tưởng bùa Bước Vọng trong cuộc trao đổi về phần
thưởng Konami, với bóng lặp đòn đánh kế tiếp. Mốc 2 giây, hệ số 40% và giới hạn
một bóng là thông số từ ý tưởng ban đầu, dùng làm điểm xuất phát cho bản thử.
Các quyết định chi tiết bên dưới là đề xuất để triển khai và thử nghiệm, chưa
phải xác nhận đã có trong game hay thông số cân bằng cuối cùng.

Phạm vi bản đầu: nhận bùa, ẩn/hiện danh sách, lưu quyền sở hữu, trang bị, bóng
lặp đòn thường, phản hồi nghe/nhìn và nội dung VI/EN. Không thêm nhiệm vụ, thành
tựu, hội thoại NPC, cốt truyện nguồn gốc hoặc một hệ thống trang bị riêng.

## 2. Định danh và vị trí trong hệ thống

| Thuộc tính | Đề xuất |
| --- | --- |
| ID ổn định | `echo_step` — kiểm tra trùng ID trước khi triển khai |
| Tên VI | Bùa Bước Vọng; trong ô tên ngắn dùng Bước Vọng |
| Tên EN | Echo Step |
| Loại | Bùa bị động, chiếm một ô trang bị bùa hiện có |
| SP riêng | Không; thao tác lướt và đòn gốc vẫn trả chi phí bình thường |
| Nguồn nhận | Mã bí mật; không bán, chế tạo, rơi từ quái hay có trong rương |
| Trang bị | Theo quyền đổi bùa tại khu an toàn hiện có; không tự gắn khi nhận |
| Hồi chiêu riêng | Chưa thêm ở bản thử; mỗi lần lướt hợp lệ thay bóng đang chờ |

Tên mới là đề xuất song ngữ cho tính năng này, chưa có trong glossary canon.
Không đổi tên, ID hoặc hiệu ứng của Tàn Ảnh / Shadow Remnant hiện có. Tàn Ảnh
tự phát nổ sau khi lướt; Bước Vọng chờ một đòn đánh do người chơi quyết định.

## 3. Nhập mã và nhận phần thưởng

### 3.1. Nơi nhập và chuỗi thao tác

Đề xuất chỉ nhận mã ở **màn gốc của menu tạm dừng**, khi đã tải hồ sơ chơi và
Foxy còn sống. Không nhận trong menu chính, hội thoại, phần cài đặt, đổi phím,
ô nhập chữ, màn nhận thưởng, chuyển phòng hoặc màn chết. Nhờ vậy người chơi có
thể thử bí mật sớm mà không vô tình kích hoạt giữa trận.

| Thiết bị | Chuỗi gồm đúng 10 lần nhấn |
| --- | --- |
| Bàn phím | ↑ ↑ ↓ ↓ ← → ← → B A |
| Tay cầm | D-pad ↑ ↑ ↓ ↓ ← → ← →, nút phía đông, nút phía nam |

Vị trí nút tay cầm là vị trí vật lý: tương đương B rồi A theo bố cục Xbox.
Không phụ thuộc chữ in trên tay cầm hay thứ tự nhãn Nintendo. Không dùng analog
stick trong bản đầu. Không yêu cầu Start/Enter sau chữ A.

Các phím mã cố định, độc lập với phím di chuyển và ngôn ngữ. Đây là quy tắc nhận
mã mới được đề xuất, không phải yêu cầu sửa binding gameplay đang có.

- Chỉ tính cạnh nhấn; giữ phím, key repeat và analog drift không cộng bước.
- Khoảng cách giữa hai bước không quá `code_step_timeout_seconds = 2.0` giây
  thực. Không đặt thêm giới hạn tổng để người chơi không phải nhập quá gấp.
- Sai bước hoặc quá hạn thì bỏ chuỗi cũ; nếu chính phím vừa nhấn là ↑, giữ nó
  làm bước đầu chuỗi mới. Sau thành công, xóa toàn bộ bộ đệm.
- Tám bước hướng **không bị tiêu thụ**: menu vẫn di chuyển focus bình thường,
  nên người chỉ đang xem menu không bao giờ mất phím. Chỉ hai lần nhấn cuối (B, A
  hoặc nút đông, nút nam) sau khi đã khớp đủ 8 hướng được xử lý trước GUI, để
  không đóng menu và không bấm mục đang chọn.
- Bấm ↑ lần thứ ba vẫn giữ hai bước ↑ đã đúng.
- Đóng menu, rời màn gốc, mất focus hoặc đổi thiết bị nhập sẽ xóa chuỗi dở dang.
- Không hiện tiến độ nhập, âm báo từng bước hoặc gợi ý mã trong danh sách bùa.

### 3.2. Luồng nhận

1. Nhận đủ mã, khóa nhận mã mới để tránh gọi hai màn thưởng đồng thời.
2. Nếu đã sở hữu, phát một âm xác nhận nhỏ rồi giữ menu; không tạo vật phẩm,
   thông báo dài, tiền hoặc bản sao bùa.
3. Nếu chưa sở hữu, chuyển từ menu sang trình diễn nhận bùa hiện có. Thế giới
   tiếp tục tạm dừng; không thả Foxy vào chiến đấu giữa hai giao diện.
4. Chỉ cấp quyền sở hữu tại bước hấp thụ thành công của trình diễn. Khi đó bùa
   mới xuất hiện trong danh sách; không tự thay bùa đang gắn.
5. Quyền sở hữu được lưu theo luật chung của game: ghi khi nghỉ ở lửa trại.
   Game không có đường lưu ngoài lửa trại, nên tính năng này không tự lưu. Sau
   trình diễn, quay lại menu tạm dừng; người chơi tự chọn tiếp tục.

Tái sử dụng trình diễn nhận bùa, nhưng cần một điểm gọi không phụ thuộc pickup
ngoài thế giới. Không giả định scene hiện có đã hỗ trợ trường hợp này. Phím cuối
của mã không được truyền sang màn thưởng; phải nhả nút trước khi nhận xác nhận mới.

Nếu đóng game trước commit, hoặc thoát mà chưa nghỉ ở lửa trại, thì chưa sở hữu
và có thể nhập lại. Không tạo cờ “đã dùng mã” độc lập khiến mất quà.

## 4. Ẩn danh sách và lưu game

“Không có trong danh sách” là quy tắc hiển thị cho người chơi. Definition vẫn
phải được đăng ký nội bộ để cấp, tải save, trang bị và dịch tên bình thường.

- Chưa sở hữu: không có ô, bóng icon, tên, mô tả, dấu `???`, gợi ý nguồn nhận
  hoặc thông báo thiếu bùa này trong giao diện người chơi.
- Đã sở hữu: xuất hiện như bùa bình thường trong tab, bộ lọc, tooltip và menu
  trang bị phù hợp; không mất đi sau khi tháo, chết hoặc chuyển phòng.
- Không đưa bùa vào mẫu số sưu tầm hay điều kiện 100%, kể cả sau khi nhận.
  Nếu UI có bộ đếm hoàn thành, cả tử và mẫu của bộ đếm đó đều bỏ qua bùa này;
  bộ đếm số bùa đang sở hữu có thể tính bùa sau khi nhận.
- Không tham gia nguồn thưởng ngẫu nhiên, shop, danh sách bản thiết kế chưa mở
  hay gợi ý loading. Công cụ debug nội bộ vẫn có thể tra definition.
- Mỗi hồ sơ nhận một lần; hồ sơ mới độc lập. Dùng ownership của `echo_step`
  làm nguồn xác định đã nhận, tránh một flag trùng dữ liệu.
- Save cũ không có ID này được hiểu là chưa sở hữu. Tải save có ID phải khôi
  phục quyền sở hữu và loadout trước khi áp dụng bộ lọc hiển thị.
- Chỉ lưu ownership/loadout theo hệ thống hiện có; không lưu bóng, bộ đệm mã
  hay đòn đánh đang phát. Tải game luôn bắt đầu không có bóng.

Metadata ẩn đến khi sở hữu và loại khỏi tiến độ là **khả năng cần bổ sung hoặc
đối chiếu khi triển khai**, không giả định schema hiện tại đã có các trường này.

## 5. Cơ chế Bước Vọng

### 5.1. Tạo và thay bóng

- Chỉ hoạt động khi bùa đang trang bị và Foxy còn sống.
- Khi một lần lướt thực sự bắt đầu, ghi vị trí xuất phát trên nền hợp lệ. Không
  tạo từ input bị từ chối, thiếu SP, di chuyển thường hay kỹ năng tự lao tới.
- Bóng hình thành tại vị trí đã ghi khi lần lướt kết thúc bình thường. Đây là
  lúc bắt đầu đếm 2 giây chờ; thời gian di chuyển trong lướt không trừ vào mốc này.
  Lướt bị ngắt không tạo bóng mới.
- Khi lần lướt mới bắt đầu, xóa bóng đang chờ trước đó; hoàn tất lần lướt mới
  mới tạo bóng thay thế. Không tích trữ bóng hoặc lượt đánh qua nhiều lần lướt.
- Bóng đứng yên trong tọa độ thế giới, không bám Foxy, không hút aggro, không có
  hurtbox, không chặn đường, không nhặt đồ hoặc kích hoạt công tắc.
- Nếu nền xuất phát không còn hợp lệ lúc tạo bóng, bỏ bóng; không đặt lên vực
  hoặc tự dịch sang bên kia vật cản. Bản đầu không cho bóng đi theo nền động.

### 5.2. Chọn đòn và hướng đánh

- Khi bóng đang chờ, lần đánh thường hợp lệ kế tiếp giữ chỗ sử dụng bóng ngay
  khi đòn bắt đầu. Input đánh bị từ chối không tiêu bóng.
- Tại thời điểm đòn gốc phát hitbox hoặc projectile đầu tiên, bóng phát đúng
  đòn đó từ vị trí của mình, **nhắm vào cùng điểm Foxy đang đánh**:
  - Cận chiến: mục tiêu/con trỏ nếu nằm trong tầm; nếu không, điểm giữa đường
    chém (nửa tầm vũ khí theo hướng Foxy).
  - Tầm xa: hướng về điểm ngắm, giới hạn trong tầm.
  - Đánh theo điểm (gậy thiên thạch): đúng điểm rơi của đòn gốc.
  Bóng không tự tìm địch.
- Nếu đòn gốc bị ngắt trước lần phát đầu tiên, bóng tan và không đánh. Bóng đã
  được giữ chỗ không nhận thêm đòn khác, kể cả đòn gốc hụt hoặc bị ngắt.
- Mốc 2 giây là thời hạn **bắt đầu đòn**: đòn đã được giữ chỗ trước khi hết hạn
  vẫn được phát sau thời gian vận bình thường. Không tăng tốc vận hoặc thời gian
  kết thúc động tác của Foxy.
- Một lượt chỉ sao chép một đòn, không sao chép cả chuỗi combo. Với đòn nhiều
  hit hoặc nhiều viên, giữ cấu trúc của chính đòn được chọn và nhân 40% từng hit;
  giữ nguyên quy tắc giới hạn trúng nhiều lần của loại đòn đó.
- Đòn cần giữ để nạp được xét khi thực sự bắt đầu đòn tấn công sau khi nhả;
  chỉ giữ nút nạp không được giữ bóng quá hạn. Cấp nạp lấy từ đòn gốc hợp lệ.
- Hỗ trợ đánh thường cận chiến và tầm xa. Đạn bóng xuất phát từ bóng, có cùng
  hướng, tầm và quy tắc va chạm của đòn gốc; không bắn xuyên tường. Không tiêu
  thêm SP hay đạn dược, không tạo thêm một lượt input tấn công của Foxy.
- Bùa chủ động, kỹ năng Hỗn Mang và đòn phụ do bùa khác sinh ra không tiêu bóng
  và không được sao chép. Đổi vũ khí khi bóng chờ dùng vũ khí của đòn thực tế.

Sau khi phát đòn, hình bóng tan. Hitbox hoặc đạn đã tạo được hoàn tất theo thời
gian sống của đòn; bùa vẫn theo dõi để dọn chúng khi chết, tháo bùa hoặc đổi phòng.
“Một bóng” giới hạn bóng đang chờ/giữ chỗ, không xóa đạn đã bắn mỗi lần lướt mới.

### 5.3. Sát thương và tương tác với bùa khác

Đề xuất bản đầu ưu tiên sát thương dễ dự đoán, tránh hiệu ứng tự nhân liên tục:

`sát thương bóng = sát thương đòn thường của vũ khí sau cường hóa × 0,40`

Giữ hệ số riêng của nhịp combo hoặc cấp nạp thuộc đòn vũ khí; không lấy số HP
thực tế đã trừ trên mục tiêu của Foxy để tính. Mục tiêu của bóng áp dụng giáp,
kháng, miễn nhiễm và giới hạn nhận đòn của chính nó theo pipeline chung. Quy tắc
làm tròn dùng cơ chế sát thương hiện có; kiểm tra cả vũ khí sát thương nhỏ.

- Bóng không nhận thêm nhân sát thương hoặc roll chí mạng từ các bùa khác;
  không nhân lại hiệu ứng Song Kích hay Đòn Quán Tính của đòn Foxy.
- Đòn bóng có nguồn phụ riêng: không cộng bộ đếm đánh thường, không hồi máu/SP,
  không gây Chảy máu từ Vòng Huyết Sắc và không kích hoạt bùa theo hit/hạ địch.
  Không thể tạo bóng mới hoặc chuỗi sao chép từ sát thương bóng.
- Giữ hình dạng, tầm và vật cản của đòn; bản đầu không sao chép hiệu ứng phụ,
  đẩy lùi hay khống chế. Đây là bản sao sát thương, không phải một Foxy thứ hai.
- Quái, boss và bia tập nhận sát thương phù hợp; boss giữ quy tắc miễn nhiễm.
  Foxy, NPC, đồng minh, vật phá được và rương không nhận sát thương bóng.
- Nếu bóng kết liễu địch, vẫn tính chiến công và phần thưởng hạ địch cho Foxy
  một lần; việc này độc lập với việc chặn proc bùa theo hạ địch ở trên.

### 5.4. Thời gian và dọn trạng thái

Thời gian bóng dùng đồng hồ gameplay: pause và hitstop dừng đếm; slow motion
làm chậm tương ứng. Khác với thời gian thực dùng cho nhập mã và trình diễn quà.

Xóa bóng, đòn đang giữ chỗ và mọi đòn bóng còn sống khi Foxy chết, tháo bùa,
chuyển phòng, tải save hoặc bắt đầu cutscene khóa điều khiển. Đóng menu tạm dừng
không xóa bóng; khi mở menu, bóng đứng yên và chờ tiếp sau khi tiếp tục game.
Foxy chỉ trúng đòn nhưng chưa chết không tự xóa bóng đang chờ; nếu việc trúng đòn
ngắt một đòn đang giữ chỗ thì xử lý như mục 5.2.

## 6. Hình ảnh, âm thanh và nội dung song ngữ

Bóng dùng chính bộ xương Spine của Foxy, nhuộm mờ và hơi lạnh màu, có vòng nhỏ
dưới chân để đọc vị trí. Khi chờ, bóng chỉ đứng yên (idle) và mờ dần để báo thời
gian. Khi Foxy đánh, bóng diễn cùng động tác với đúng vũ khí đang cầm rồi tan.
Riêng đòn đánh theo vùng (Gậy Thiên Thạch), bóng đánh trễ 0,35 giây để thấy được
thiên thạch thứ hai.
Hết hạn chỉ tan, không nổ, tránh nhầm với Tàn Ảnh. Còn cần kiểm tra khả năng phân
biệt trên nước và môi trường sáng; không chỉ dựa vào màu sắc.

Bóng tái sử dụng hình và animation Foxy, không cần ảnh riêng. Icon cần thể hiện hai dấu chân
hoặc hai bóng lệch nhau, đọc rõ ở kích thước ô thật. Nếu sinh ảnh mới, bắt buộc
tối ưu kích thước, dung lượng, alpha và kiểm tra import theo quy tắc repository
trước khi tích hợp. Tài liệu này chưa tạo asset.

Không gán bóng là linh hồn riêng, chủ cũ của bùa hoặc quyền năng liên quan tới
Mắt Đại Dương. Không có thoại bắt buộc hay tiết lộ cốt truyện khi nhận.

Các key và câu dưới đây là **bản đề xuất**, chưa thêm vào catalog runtime:

| Key | VI | EN |
| --- | --- | --- |
| `Echo Step` | Bước Vọng | Echo Step |
| `CHARM_ECHO_STEP_DESCRIPTION` | Sau khi lướt, một bóng đứng chờ ở chỗ xuất phát trong 2 giây. Khi bạn đánh tiếp, bóng đánh vào cùng chỗ đó, gây 40% sát thương vũ khí. Không kích hoạt bùa khác. | After you dash, an echo waits where you started for 2 seconds. On your next attack, it strikes the same spot for 40% weapon damage. It cannot trigger other charms. |

Một mô tả duy nhất, không tách phần chi tiết; cụm “sau cường hóa” được bỏ để câu
ngắn và không bị hiểu nhầm thành chế tạo. Số trong mô tả viết trực tiếp như các
bùa khác: đổi `effect_params` thì phải sửa cả hai bản dịch.

Hai key nằm trong `gameplay_en.tres` / `gameplay_vi.tres`. Đã xem thẻ nhận bùa
(VI) và tab Bùa (VI, EN): đủ dấu, không tràn.

## 7. Nơi triển khai

| Phần | File |
| --- | --- |
| Dữ liệu và số cân bằng | `gameplay/charms/charm_data/echo_step.tres` |
| Cơ chế | `gameplay/charms/passive/echo_step_effect.gd` |
| Bóng và đòn sao chép | `gameplay/charms/passive/echo_step_shade.gd` |
| Bản sao hình Spine và nhuộm mờ | `player_visual.gd`, `spine_idle_preview.gd` |
| Nhập mã | `ui/pause_menu/secret_code.gd`, `pause_menu.gd` |
| Trình diễn nhận bùa | `gameplay/charms/progression/charm_secret_presentation.gd` |
| Ẩn đến khi sở hữu | `CharmData.hidden_until_owned`, `charms_tab.gd` |

Bóng đóng vai `actor` của một bản sao đòn đánh, nên không đi qua
`WeaponController`: không cộng CP, không kích hoạt bùa. Sát thương mang tag
`DamageContext.ECHO_TAG` và vẫn quy công hạ địch cho Foxy. Ảnh:
`assets/sprites/charms/echo_step.png` (256×256): hai đầu Foxy chồng lệch,
đầu màu cam phía trước và dư ảnh xanh ngọc nhạt phía sau. Bản ngày 14/12/2026
bỏ khoen tròn, dây, toàn thân và khói. Dư ảnh cùng hướng, đơn sắc xanh ngọc,
nét mặt giảm tương phản và mép nhạt để gợi tiếng vọng thay vì hai mặt bùa riêng.
Sinh/chỉnh bằng imagegen; nét cọ và mảng đổ khối theo Berserker / Backstabber.
Thu nhỏ bằng Lanczos, giữ RGBA và nén PNG không mất dữ liệu.
Dung lượng icon cũ/mới: 65.694 / 72.237 byte; ảnh sinh gốc 1254×1254,
1.178.233 byte giữ ngoài asset runtime.
Prompt: [echo_step_icon_prompt.txt](../art/echo_step_icon_prompt.txt).
Đã xem icon ở 32/48/96 px trên nền sáng và tối; chưa xác minh giao diện trong
game đang chạy. Godot import giữ cấu hình lossless, không mipmap, sửa viền alpha;
texture RGBA8 256×256 tương đương 256 KiB chưa tính overhead engine.
Đã reimport riêng icon thành công qua editor; chưa kiểm tra bố cục trong game.
Bóng trong gameplay hiện dùng bản sao rig Foxy; icon độc lập với hình bóng.

## 8. Tiêu chí nghiệm thu và thử cân bằng

Đã chạy thử bằng script tạm: cả năm vũ khí đánh đúng 40%, đòn gọng kìm, hết hạn
2 giây, tháo bùa, mã bàn phím và tay cầm (sự kiện giả lập), ẩn/hiện trong tab
Bùa. Chưa thử: boss, bia tập, tường chắn, chết/chuyển phòng giữa lúc có bóng,
save–load, tay cầm thật và cân bằng.

| Nhóm | Tình huống và kết quả cần đạt |
| --- | --- |
| Mã đúng | Bàn phím và tay cầm nhận đúng 10 bước; không cần Start, không chọn nhầm mục hoặc đóng menu ở hai nút cuối. |
| Mã sai | Sai phím, timeout, giữ phím, nhập lại từ ↑, đổi thiết bị, mất focus và rời menu đều theo quy tắc reset. |
| Đúng ngữ cảnh | Không nhận trong gameplay, đổi phím, hội thoại, màn chết hoặc trình diễn đang chạy. |
| Nhận một lần | Nhập liên tục, nhập lại sau khi nhận, hủy trước commit và tải lại đều không nhân quà hoặc khóa mất quà. |
| Save | Save cũ/mới, tải hồ sơ khác, lưu thất bại rồi thử lại; ownership và danh sách thống nhất, loadout khôi phục đúng. |
| Bí mật | Trước nhận không lộ ô/tên/nguồn; sau nhận hiện ở mọi danh sách phù hợp; tiến độ 100% không đổi. |
| Trang bị | Không tự gắn, chiếm một ô, chỉ đổi tại khu an toàn; tháo bùa dọn hết bóng và đạn phụ. |
| Đặt bóng | Bóng ở điểm xuất phát sau lướt thành công; thiếu SP/lướt bị ngắt không tạo; lướt mới xóa bóng cũ. |
| Căn đòn | Khác điểm phát, cùng điểm nhắm; lướt xuyên địch rồi quay lại đánh trúng từ hai phía; ngoài tầm thì hụt. |
| Thời hạn | Bắt đầu đòn ngay trước/sau mốc 2 giây; đòn vận dài, đòn nạp, bị ngắt và đánh hụt đều xử lý đúng. |
| Vũ khí | Kiểm tra từng loại vũ khí có trong game: combo, nhiều hit, nhiều đạn, tầm xa, đổi vũ khí và sát thương nhỏ. |
| Va chạm | Tường chặn đạn/đòn đúng như đòn gốc; nền mất, mép vực, nền động và mục tiêu ngoài tầm không sinh đòn sai vị trí. |
| Sát thương | 40% theo cơ sở đã nêu, giáp/kháng đúng; không nhân charm hai lần, không chảy máu/hút máu/cộng đếm hoặc sinh proc dây chuyền. |
| Kết liễu | Phần thưởng/quest credit hạ địch cho Foxy đúng một lần; không kích bùa theo hạ địch. |
| Mục tiêu | Quái, boss, bia tập hợp lệ; NPC, Foxy, rương và vật phá được không bị bóng đánh. |
| Lifecycle | Pause, hitstop, slow motion, chết, cutscene, chuyển phòng và tải save không để lại bóng hoặc callback mồ côi. |
| Hai ngôn ngữ | Tên, mô tả, số động và đổi locale đúng; không mất dấu, tag thô, cắt `...` hoặc tràn thẻ ở EN/VI. |
| Phản hồi | Nhìn rõ bóng đang chờ, phát đòn và hết hạn; phân biệt với Tàn Ảnh khi gắn cả hai. |

Thử với ba cách chơi: chỉ lướt để né rồi đánh, chủ động bố trí bóng, và liên tục
lướt/đánh để tìm cách khai thác. So sánh với một ô bùa sát thương thông thường và
với Tàn Ảnh, gồm cả boss lẫn nhóm quái. Mục tiêu là bố trí bóng khéo đem lại lợi
thế rõ, còn đánh từ vị trí tùy tiện không mặc định tăng 40% tổng sát thương.

Nếu quá mạnh, ưu tiên chỉnh hệ số sát thương hoặc thêm hồi chiêu tạo bóng sau
khi có kết quả chơi thử. Nếu quá khó dùng, thử tăng thời gian chờ trước khi thêm
tự ngắm; tự ngắm sẽ làm đổi trọng tâm căn vị trí của ý tưởng. Mọi thay đổi số
phải cập nhật cấu hình và mô tả VI/EN cùng lúc.
