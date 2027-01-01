# Business logic: Misty Skeleton

Hài cốt Sương Mù là quái của Misty Swamp, có bản thường và bản tinh anh. Nó dùng chung hệ
thống máu, stagger, hit, death và loot của `EnemyBase`, và dùng chung bộ xương Spine của Coral
Skeleton với atlas vẽ lại. Nó cầm đèn lồng thay cho súng và không có điểm để quay về.

Bản thường đang thử ở đợt 3 của Raid phòng 24 (`room_24.tscn`, khu Nghĩa địa thủy thủ). Bản tinh anh hiện chỉ có
trong `world/tests/misty_skeleton_playground.tscn`.

## Luật thưởng, phạt

Chỉ đòn đánh bung ra trong vùng cảnh báo mới gây sát thương, mỗi đòn tối đa một lần. Đốm lửa linh
hồn lúc bay, khói sương và thân quái (kể cả thân ảo ảnh) đều không làm Foxy mất máu.

| Kết quả | Chuyện gì xảy ra |
| --- | --- |
| Foxy né được | Đèn tắt, quái đứng choáng có sao xoay (`exposed_duration` 1 giây), nhận ×1,25 sát thương |
| Foxy trúng đòn | Hồn bay từ Foxy về đèn, quái tan sương đi ngay, không để hở |

**Lửa là linh hồn, xương là đòn đánh.** Lửa xanh trong đèn là linh hồn của nó: nhỏ vừa lòng đèn lúc
bình thường để còn thấy cái đèn, phồng to khi gồng hoặc hóa lửa, có mặt ma và luôn vô hại. Đuôi lửa vẽ
dưới mặt ma (`RENDER_PRIORITY - 1`) nên bay hướng nào cũng thấy mặt. Mọi thứ gây sát thương đều là xương. Không dùng lửa hoặc màu xanh ngọc cho đòn đánh.

**Thấy xương thì chém được, thấy lửa thì không:** lúc ẩn trong sương nó chỉ là đốm lửa linh hồn,
không trúng đòn và cũng không gây hại. Lửa bay lơ lửng nên qua mặt nước hay khoảng trống không bị tính là
rơi xuống vực (`dies_falling_over_void` tắt khi ẩn); nó chỉ hiện hình trên nền đất.

**Không đứng yên cho chém dồn.** Bị vũ khí chém đủ số nhát thì nó hóa lửa chuồn ngay (`slip_dissolve_duration`
0,5 giây, không đánh trúng được nữa) và hiện ra ở phía khác. Độc và bùa gây sát thương theo nhịp không tính.

| | Lúc thường (`slip_hits`) | Lúc choáng (`exposed_slip_hits`) |
| --- | --- | --- |
| Bản thường | 1 nhát | 2 nhát |
| Bản tinh anh | 2 nhát | 4 nhát |

Nó chỉ chuồn được sau khi đã gọi chiêu xong (35% đầu thời gian gồng, `CALL_SHARE`). Vòng báo và xương đã gọi vẫn ở lại và
đánh xuống như thường, nên chém xong phải rời vòng. Nó chết thì đòn đó bị hủy.

## Vòng đời hành vi

1. **Roam:** trạng thái lúc xuất hiện. Đứng idle cầm đèn sáng, đi lang thang và thỉnh thoảng tan
   sương sang chỗ khác. Nhận ra Foxy trong `detection_radius` (11 m) thì đứng nhìn
   `notice_duration` (0,4 giây, bản tinh anh 0,45 giây) rồi mới ẩn vào sương; đã thấy rồi thì chỉ mất
   dấu khi Foxy ra khỏi `pursuit_radius` (18 m), lúc đó bay tới nơi thấy Foxy lần cuối.
2. **Stalk:** ẩn trong sương rình Foxy, chỉ thấy lửa linh hồn. Hết cooldown và còn trong
   `attack_range` (11 m) thì vào Attack; có `feint_chance` (20%) bay vòng
   thêm một lần rồi mới đánh. Ở dạng lửa quá `mist_limit` (2,4 giây, bản tinh anh 2,6 giây) thì không bay thêm
   nữa mà hiện ra đánh luôn.
3. **Attack:** hiện **nguyên hình** trong `reform_duration` (0,6 giây, bản tinh anh 0,55), xong mới vẽ cảnh báo và gồng. Lửa
   trong đèn phồng dần khi gồng. Ra đòn xong xét trúng hay hụt sau `follow_through` (0,65 giây).
4. **Exposed:** đánh hụt thì choáng như bảng trên, hết choáng mới tan sương.
5. **Drift:** thân nhạt dần thành hồn ma, kéo theo ba lớp dư ảnh ở phía nó rời đi
   (`misty_ghost.gdshader`, `MistyAfterImage`; 0,95 giây, bản tinh anh 0,85), lửa trong đèn bùng lên
   rồi chỉ còn lại đốm lửa. Lúc hiện hình thì ngược lại: các dư ảnh nhập về thân. Sau đó nó bay tới cách nơi Foxy đang chạy tới
   `flank_distance` (8 m, để nó kịp hiện hình trước khi Foxy áp sát). Đường bay cong ngẫu nhiên sang hai bên (`drift_swing`), lúc nhanh lúc chậm,
   trung bình 8 m/giây. Còn mục tiêu thì ở lại trong sương; không còn thì hiện ra.

**Chết là hết phép.** Không tan vào sương nữa: đèn tắt, mũ, đầu lâu, thân, tay chân rời ra, rơi, nảy
rồi nằm lại trên đất (`MistyBoneFall`), văng về phía ngược với Foxy. Ảo ảnh bị chém tan thì không có
xương, chỉ để lại một dư ảnh bay lên.

`MistyDriftPath` chọn chỗ hiện ra: nền bằng, cách mép 0,9 m, không đè lên vật hay nhân vật, và
có đường thẳng không cắt qua tường, cổng đóng hay khoảng trống. Vì vậy quái không lọt qua cổng
Raid. Không tìm được chỗ thì nó ở nguyên và đánh tiếp, quá xa thì đi bộ lại gần.

## Chiêu

| Chiêu | Báo hiệu | Hiệu ứng | Cách né |
| --- | --- | --- | --- |
| Tay xương (`MistyGrasp`) | Vòng tròn 1,6 m, gồng 1,1 giây; đất nứt, đầu ngón tay ló lên rồi vươn dần trong 0,4 giây cuối | Năm ngón chụp lại và giữ nguyên 0,65 giây. Chỉ cú chụp gây 1 sát thương và giữ chân 0,9 giây | Đổi hướng hoặc dừng lại, đừng chạy vào vòng |
| Xương chặn đường (`BONE_WALL`), **chỉ bản tinh anh** | 5 vòng tròn 1,25 m xếp ngang trước hướng Foxy chạy, thêm một vòng ở chỗ Foxy đang đứng nếu Foxy đang chạy, gồng 1,3 giây. Xương bắn thẳng từ thân quái lên trời rồi rơi xuống các vòng | Xương cắm xuống đất, đứng 0,6 giây; 1 sát thương | Dừng lại, quay đầu hoặc rẽ sang bên; Foxy đứng yên thì vòng giữa ở dưới chân |
| Vòng xương quanh mình (`BONE_RING`) | Vòng tròn 3 m quanh quái, gồng 1,15 giây. Đầu xương nhú dần thành vòng, đất nứt từ chân nó | Xương sườn đâm lên khắp vòng, đứng 0,6 giây; 1 sát thương | Chạy ra khỏi vòng |

Hai chiêu sau dùng chung `MistyBoneSpikes`.

**Trúng đòn phải thấy rõ.** Foxy vào trạng thái bị thương như với mọi quái. Xương nhọn và vòng xương hất Foxy
ra khỏi tâm đòn (`MistyBoneSpikes.PUSH`); tay xương giật Foxy lên tại chỗ rồi giữ lại (`MistyGrasp.PUSH`, `HOP_RATIO`).

**Nhịp đánh:** nghỉ giữa các chiêu ngắn (0,3 giây, bản tinh anh 0,25 giây), nhưng từng chiêu phải chậm để
nhìn rõ: gồng dài, xương lên từ từ, đứng lại rồi mới rút. Muốn khó hơn thì giảm thời gian nghỉ, đừng giảm
thời gian gồng.

Bản thường có 8 máu, mỗi đòn 1 sát thương, ra liền tối đa 2 đòn (`combo_length`) và chỉ dùng tay xương với
vòng xương. Xương chặn đường (`calls_bone_wall`), chuỗi 3 đòn và phân thân để dành cho bản tinh anh, để gặp nó
là gặp cái mới.

**Chọn chiêu** (`choose_attack`): Foxy ở trong `ring_radius` thì dùng vòng xương, nhưng không dùng hai lần
liền; còn lại thì dùng tay xương; bản tinh anh thay phiên tay xương với xương chặn đường. `ambush_chance` (50%) là tỉ lệ lần bay
tới nó hiện ra ngay cạnh Foxy (1,9 m) để dùng vòng xương.

**Vùng báo là vùng trúng.** Đòn chỉ trúng khi chân Foxy nằm trong vòng đã vẽ (`MistyStrike`), dù thân có
chạm vào vòng. Xương và sóng bụi không tràn ra ngoài vòng. Xương gây sát thương suốt lúc còn đứng
(0,6 giây), mỗi đòn tối đa một lần; đang rút xuống thì không.

**Ngắm một lần rồi giữ nguyên.** Lúc bắt đầu gồng, quái lấy vận tốc hiện tại của Foxy để đoán chỗ
Foxy sẽ tới khi đòn bung ra (xa nhất `max_lead_distance` 5 m, không vượt tường hay mép đất). Dấu đã
vẽ thì không dời nữa: chạy thẳng sẽ trúng, đổi hướng là thoát, đứng yên thì dấu ở ngay dưới chân.
Đã báo là chắc chắn đánh: Foxy chạy khỏi tầm nhìn thì đòn vẫn bung ra ở chỗ đã vẽ, và tính là đánh
hụt. Đòn chỉ bị hủy khi quái bị khựng, choáng vì bùa hoặc chết. Mỗi đòn
kế tiếp trong chuỗi của bản tinh anh đoán lại một lần. Phân thân cũng theo luật này.

**Học cách né.** Sau mỗi đòn, quái so quãng Foxy thật sự chạy với quãng nó đoán
(`learn_dodge`). Foxy hay dừng hoặc quay đầu thì đòn sau nhắm gần hơn, hay chạy thẳng thì nhắm xa
hơn. `learning_rate` là 0,35 ở bản thường và 0,6 ở bản tinh anh.

**Đánh so le.** Một con vừa bắt đầu gồng thì con khác đợi ít nhất `group_spacing` (0,45 giây), để
phòng đông quái không ra đòn cùng một lúc. Chuồn hoặc bị khựng ngoài lúc choáng thì nó trở lại đánh sau ít
nhất `slip_cooldown` (0,3 giây).

Chỗ không có đất thì không có xương. Quái bị ngắt
lúc gồng thì xương thụt xuống hoặc biến mất, không gây sát thương.

## Bản tinh anh

- 18 máu, mỗi đòn 2 sát thương, to gấp 1,5 lần, phát hiện từ 13 m, mất dấu ở 22 m, đánh từ 12 m.
- **Chuỗi đòn:** tối đa 3 đòn (`combo_length`), đổi chiêu sau mỗi đòn. Tay xương rộng 1,8 m; xương chặn
  đường như bảng trên; vòng xương rộng 3,6 m. Đòn đầu
  gồng 1 giây (tay), 1,2 (chặn đường) hoặc 1,05 (vòng xương); đòn sau 0,9, 1,05 hoặc 0,95. Trúng thì
  dừng chuỗi, đòn cuối hụt mới choáng 1,2 giây. Giữa chuỗi có `combo_flight_chance` (50%) hóa lửa bay sang
  phía khác rồi đánh tiếp; đã bị chém đủ số nhát thì luôn bay. Bay trung bình 8,5 m/giây.
- **Phân thân:** sau `attacks_before_mirage` (3) lượt, nó tan thành một đốm lửa. Đốm lửa tách làm ba,
  bay vòng quanh Foxy (`mirage_circle_duration`, 2,8 giây) rồi hiện hình ở cách Foxy 5,5 m: một con thật
  và 2 ảo ảnh.
  - Lúc còn là lửa thì không đánh trúng được. Lửa của ảo ảnh **nhạt hơn** con thật, cả lúc bay lẫn lúc
    nằm trong đèn; đó là dấu hiệu duy nhất để phân biệt.
  - Hiện hình xong đứng yên `mirage_standoff` (0,8 giây), rồi **từng con một** ra đòn, xong đòn này nghỉ
    `mirage_turn_gap` (0,45 giây) mới tới con khác. Mỗi lượt cả ba con đều được đánh, thứ tự ngẫu nhiên.
    Ảo ảnh dùng đủ ba chiêu, sát thương như con thật; đánh hụt thì không choáng.
  - Ảo ảnh **không tự tan theo giờ**. Nó ở lại đến khi bị chém tan hoặc con thật bị đánh trúng. Foxy
    chạy xa quá `attack_range` thì cả bọn hóa lửa bay theo; Foxy thoát hẳn thì ảo ảnh tan.
  - Ảo ảnh chịu `mirage_hits` (3) nhát. Mỗi nhát nó chớp trắng và lửa nhạt thêm, nhưng vẫn ra đòn; một
    lần vung chỉ tính một nhát. Nhát cuối làm nó tan và hủy đòn nó đang gồng.
  - Đánh trúng con thật thì các ảo ảnh hóa lại thành lửa bay về nó, chiêu vỡ và nó choáng 2 giây.
  - Hết ảo ảnh thì con thật trở lại cách đánh thường.
- Ảo ảnh nào không có chỗ trống quanh Foxy để hiện hình thì mất; con thật luôn có thể quay về chỗ cũ.

Ảo ảnh không phải `EnemyBase`: không tính vào đợt Raid, không rơi đồ và không mở sổ tay.

## Hình ảnh

- `tools/art/make_misty_skeleton_art.gd` tạo atlas, ngón tay xương, xương nhọn (`bone_spikes.png`) và cụm sương từ atlas Coral
  Skeleton và asset có sẵn; vùng lửa súng và khói súng trong atlas bị xóa. Sửa atlas Coral thì chạy lại tool này.
- Mọi ngọn lửa dùng chung `misty_flame.gdshader`, `face` hiện mặt ma. Sương ở `misty_mist.gd`; vết nứt, vòng bụi, bùn và vụn xương ở `misty_impact.gd`.
- Chân dung sổ tay: `assets/sprites/enemies/portraits/misty_skeleton.png`, dùng cho cả hai bản.
