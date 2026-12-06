# Kế hoạch phát triển Queen Seraphina, the Venomous

> Bản thiết kế chiến đấu đã chốt cho boss Misty Swamp. Tài liệu này thay thế mục
> 7.3.3 Phase & Skill của bản dựng ban đầu; hồ sơ, ngoại hình và phần thưởng vẫn
> theo mô tả nhân vật đã thống nhất. Các thời lượng bên dưới là giá trị khởi đầu
> để cân chỉnh sau khi có boss room và bản chơi thử.

## 1. Vai trò và hiện trạng

Seraphina là nữ thuyền trưởng bị Mist Curse biến đổi thành sinh vật nửa người,
nửa rắn. Cô ta canh giữ **Ancient Key of Flora**. Trận đấu cần thể hiện một nữ
hoàng xảo quyệt **ngự trên vòng đuôi và rễ đước**, sai khiến độc, tóc rắn và
thực vật để khống chế các tuyến đến gần. Cô ta ít rời vị trí; áp lực đến từ
đấu trường phản ứng theo mệnh lệnh. **Devil Contract** là phần thưởng Charm
theo hồ sơ nhân vật.

Các cơ chế đã có trong dự án:

- [MudZone](../../world/gimmick/mud/mud_zone.gd) khiến Foxy đi còn **0,30×** tốc độ
  và khóa Dash. Mốc này là hành vi code hiện tại; tài liệu thiết kế màn chơi cũ
  còn ghi giảm 50%.
- [DenseFogZone](../../world/gimmick/fog/dense_fog_zone.gd) và
  [AmbientFogCloud](../../world/gimmick/fog/ambient_fog_cloud.gd) che tầm nhìn.
  [LuminousBloom](../../world/gimmick/swamp_flora/luminous_bloom.gd) cho Mist-Sight
  để làm mỏng sương.
- [GaleBulb](../../world/gimmick/swamp_flora/gale_bulb.gd) tăng tốc, bỏ qua hiệu
  ứng chậm và mở lại Dash trên bùn. [MireSporePod](../../world/gimmick/swamp_flora/mire_spore_pod.gd)
  gây chóng mặt, làm chậm và sát thương nhẹ. Cây cần nhiều lần đánh để kích hoạt,
  sau đó hồi lại theo thời gian.
- [Player](../../gameplay/player/player.gd) xử lý sát thương có `tag = &"poison"`
  bằng trạng thái độc **kèm chóng mặt**; trạng thái độc mặc định còn **0,45×**
  tốc độ. Hệ số trạng thái nhân với hệ số bùn: nếu trúng độc khi đang ở bùn
  0,30×, tốc độ còn khoảng **0,135×** trước các modifier khác. Gale Bulb bỏ
  hệ số bùn nhưng không tự xóa trạng thái độc/chóng mặt.
- [VenomVine](../../gameplay/enemies/venom_vine/venom_vine.gd) đã có phục kích
  dưới đất và vũng độc; biến thể Elite có dây gai trồi lên.
  [MushroomEnemy](../../gameplay/enemies/mushroom/mushroom.gd) đã có mây bào tử;
  [FireflyEnemy](../../gameplay/enemies/firefly/firefly.gd) đã tạo vùng độc từ trên
  không. Boss dùng các nguyên lý này để tạo **chuỗi lựa chọn về vị trí**, không
  triệu hồi hàng loạt enemy hoặc phóng to một chiêu của enemy thường.

Swamp hiện có [checkpoint](../../world/biomes/swamp/map/checkpoint.tscn) và
[scene thử fog, mud, flora](../../world/tests/fog_test.tscn), nhưng chưa có boss
room và Seraphina. Kích thước sân, sát thương, thời lượng, cooldown và khoảng
cách chiêu cần đo bằng bản chơi thử trước khi khóa thông số cuối cùng.

### Phác thảo hình thể và chuyển động

![Phác thảo Queen Seraphina ngự trên vòng đuôi, sai khiến rễ, phun nọc và quét đuôi](../../assets/sprites/bosses/seraphina/seraphina_concept_sheet_v2.png)

Ảnh là **concept tham chiếu hình thể và động tác**, chưa phải sprite sheet dùng
trực tiếp trong game ([prompt tạo ảnh](../../assets/sprites/bosses/seraphina/README.md)).
Giữ một thân rắn duy nhất nối từ eo, không có chân người hay nhiều đuôi. Phần
thân trên là nữ thuyền trưởng với áo khoác đỏ cũ, mũ tricorne như vương miện,
nanh nọc và tóc gồm nhiều đầu rắn; đuôi vảy lục đậm có bụng vảy nhạt. Rễ đước
ôm quanh vòng đuôi như ngai, nhưng khuôn mặt và đôi tay vẫn là tâm điểm ra lệnh.
Vân độc xanh sáng ở phase 2, chuyển đỏ ở phase 3, nhưng dáng người và chiều
dài đuôi không đột ngột thay đổi giữa các phase.

- **Di chuyển thường:** Seraphina giữ phần lớn thân rắn cuộn tại một bệ rễ
  cố định gần tâm sân. Đầu, vai, tóc rắn và đoạn thân trước xoay theo Foxy;
  vòng đuôi chỉ nhúc nhích theo nhịp thở hoặc siết rễ. Không có vòng lặp chạy,
  đuổi, trườn xa, đổi hướng liên tục hay lao hết sân.
- **Dịch vị trí:** Nếu cần thay bố cục sân, chỉ cho bệ rễ dịch đến một điểm
  đã định trong chuyển phase, có báo trước và thời gian dừng. Không dùng dịch
  chuyển này làm đòn bắt người chơi. Bản đầu có thể giữ boss ở cùng một bệ
  suốt trận; ưu tiên kiểm tra nhịp chiến đấu trước khi thêm việc đổi bệ.
- **Tư thế ra lệnh:** Tay và tóc rắn chỉ hướng chiêu; đầu ngẩng lên khi phun
  nọc, hạ thấp khi dọa cắn. Chỉ vòng đuôi ngoài cùng mở ra cho cú quét cận.
  Những phần khác vẫn cuộn để giữ dáng uy nghi và giảm khối lượng animation.
- **Hiển thị trong góc nhìn 2.5D:** Cần hình trước, nghiêng, sau; hướng trái
  có thể lật từ hướng phải nếu tay ra lệnh, đầu rắn và vệt độc vẫn đọc đúng.
  Bóng/tiếp xúc nằm dưới bệ rễ. Vòng đuôi tĩnh có thể nằm ngoài collider thân
  chính và không gây sát thương tiếp xúc; chỉ đoạn đuôi đang quét mới có hitbox.
- **Tầm đánh và HurtBox:** Boss vẫn có vùng nhận đòn rõ ở thân trên và gốc đuôi.
  Tránh để vòng đuôi che Foxy hoặc dấu cảnh báo trên đất. Bệ rễ cần chừa ít nhất
  một hướng tiếp cận cận chiến. Đo tỉ lệ thân và bệ rễ trong camera thật trước
  khi sản xuất sprite cuối.

## 2. Bố cục boss room

- Bệ rễ của Seraphina nằm gần tâm; có đất chắc để Foxy áp sát và **ít nhất hai
  tuyến vòng** nối các phía của sân. Bùn nằm thành dải ngắn ở rìa hoặc cắt một
  tuyến; không tạo vành bùn khép kín quanh bệ.
- Đặt hai cụm sương lệch nhau, có vật mốc nhìn được ở cửa vào. Tóc rắn và rễ
  của boss có thể tấn công từ các cụm này; dấu trồi lên phải đọc được. Boss
  vẫn hiện diện tại bệ để Foxy biết hướng tấn công và thời điểm phản công.
- Bố trí ít nhất hai Luminous Bloom ở rìa sương và hai Gale Bulb gần các tuyến
  vượt bùn. Một cây đang hồi không được làm biến mất mọi phương án đối phó.
  Vì cây cần nhiều lần đánh, Foxy phải có thể **chuẩn bị buff trước** khi bước
  vào sương hoặc bùn. Không thiết kế một đòn chỉ né kịp nếu Foxy vừa kích cây.
- Mire Spore Pod nằm trên đường tắt hoặc tại điểm tranh chấp, không chặn tất cả
  đường thoát. Đánh pod hiện gây hại trực tiếp cho người đánh; không mô tả việc
  phá pod như cách vô hiệu hóa miễn phí. Chừa đủ thời gian giữa các đợt để Foxy
  chuẩn bị cây có ích.
- Ranh giới đi được, bùn, cây và điểm rễ đước là dữ liệu boss dùng khi chọn chiêu.
  Điểm rơi độc và gai phải được kiểm tra trước khi thực thi, không chọn vị trí
  chỉ theo tọa độ Foxy.

### Vai trò của từng cơ chế trong trận boss

| Cơ chế | Seraphina tận dụng | Quyết định của Foxy | Giới hạn |
| --- | --- | --- | --- |
| **Độc** | Khâu Đường Độc cắt một tuyến đất chắc, buộc đổi đường. | Nhìn điểm rơi, chuyển sang tuyến còn sạch hoặc đợi vũng tan. | Trạng thái độc đã làm chậm và chóng mặt; tránh ghép độc với bùn hoặc snare bổ sung. |
| **Sương** | Rễ và tóc rắn của boss lẩn vào cụm sương để tấn công từ một góc khác; boss vẫn ở bệ. | Chuẩn bị Mist-Sight bằng Luminous Bloom để thấy hướng rễ sớm hơn; khi không có buff vẫn đọc dấu đất và âm báo ở gần. | Không làm sương dày đột ngột đúng lúc ra đòn. Dấu cảnh báo phải hiện được qua sương; cần giải pháp hiển thị riêng khi triển khai. |
| **Bùn** | Tuyến ngắn qua bùn là đường vòng có chi phí khi boss chia sân. | Đi đường đất chắc hoặc chuẩn bị Gale Bulb trước để đi nhanh và Dash qua bùn. | Không biến bùn thành lối thoát duy nhất trong lúc boss bắn độc hay bắt mục tiêu. |
| **Mire Spore Pod** | Lệnh Bào Tử biến một pod đã thấy trên sân thành điểm phát nổ có báo trước. | Nhớ vị trí pod và rời vùng báo nổ; chọn tuyến khác nếu pod nằm trong sương. | Cơ chế nổ theo vùng do boss cần triển khai mới; đánh pod hiện gây debuff trực tiếp cho Foxy. |

## 3. Bộ sáu chiêu

### 3.1. Captain's Tail — Quét Đuôi (cận)

Seraphina giữ gốc đuôi ở bệ, **nâng vòng ngoài cùng** và xoay vai trong khoảng
**0,75–0,9 giây**, rồi quật đoạn đó thành cung ngắn trước bệ. Các vòng đuôi
còn lại không phải diễn hoạt theo cú quét. Foxy có thể lùi hoặc vòng sang bên
không bị quét. Nếu Foxy tiếp tục bám sát, boss có thể nối một cú quật ngắn về
phía đó, nhưng phải nâng lại vòng đuôi và đổi tư thế rõ trước cú nối. Sau
chuỗi, boss thu vòng ngoài và hở thân trên khoảng **0,8–1 giây**. Đuôi cuộn
thường trực không gây sát thương tiếp xúc.

### 3.2. Fang Feint — Nanh Giả (trung)

Boss nhìn thẳng Foxy, **rút cổ và thân trên vào vòng đuôi** rồi khóa hướng
mục tiêu. Tư thế đầu rắn báo một trong hai đòn ở **cự ly ngắn đến trung**:
Seraphina vươn thân trên cắn thẳng, hoặc một cụm tóc rắn cắn lệch sang bên
trong khi đầu chính chỉ giả vờ. Gốc thân và bệ rễ không di chuyển. Hai kết
thúc có hình đầu và tiếng rít riêng để Foxy đọc và né; lựa chọn không đổi sau
khi đã báo. Sau cú cắn, thân trên cần một nhịp thu về, tạo cơ hội đánh trả.
Chiêu không kéo dài tầm cắn tới rìa sân và không bắt lại vị trí Foxy đã né.

### 3.3. Venom Stitch — Khâu Đường Độc (xa)

Seraphina bắn **2–3 giọt nọc** vào các điểm rơi nối thành một đường hoặc cung
hẹp. Dấu điểm rơi xuất hiện trước; vũng độc nhỏ, ngắt quãng, tồn tại khoảng
**4–5 giây**. Chiêu cắt một tuyến và buộc Foxy đổi đường, không phủ diện tích
theo tỷ lệ cố định. Nọc gây sát thương theo thời gian; `poison` hiện cũng gây
chóng mặt và giảm tốc, nên **không thêm snare riêng**. Vũng không đặt trên bùn
hoặc trên lối đất chắc duy nhất để rời bùn. Số vũng hoạt động có giới hạn và
vũng mới không lấp kín khe né của vũng cũ.

Động tác: boss dựng cao phần thân trước, ngửa cổ, mở nanh; đầu quét từng nhịp
theo hướng các điểm rơi. Đuôi giữ thân làm điểm tựa, nên boss không trườn theo
Foxy trong lúc phun. Vệt nọc rời khỏi miệng/nanh, không xuất hiện từ bàn tay.

### 3.4. Serpent Hunt — Rắn Săn Mồi (xa, sai khiến)

Seraphina **chỉ tay vào một tuyến rễ**; một hoặc hai đầu rắn trong tóc hạ xuống
và ánh độc chạy dọc rễ đến một điểm gần Foxy. Vệt đất chuyển động và đầu rắn
ló khỏi đất báo vị trí trước khi rễ bật lên cắn **một lần**. Foxy né ngang hoặc
đi khỏi điểm đã khóa. Boss vẫn cuộn ở bệ và hở thân trên khi đang duy trì lệnh;
có thể phản công nếu đã áp sát. Chiêu này tạo một điểm phục kích từ xa, khác
Rễ Chia Sân là hàng gai chia tuyến. Tóc rắn/rễ thu về sau đòn; không tạo minion
độc lập hay chuỗi năm lần bất tử như bản dựng đầu. Đây là đòn gây áp lực khi
Foxy đứng bắn xa quá lâu; nó không buộc boss rời bệ.

### 3.5. Thorn Divide — Rễ Chia Sân (trung, mở phase 2)

Seraphina **giơ tay như ban lệnh**, tóc rắn dựng lên và rễ từ bệ chạy tới mặt
đất. Một hàng gai trồi **lần lượt** từ gần ra xa, mỗi đoạn có dấu nứt riêng
trước khi gây sát thương. Foxy có thể vòng qua đầu hàng, bước vào ô vừa trồi
xong, hoặc chọn tuyến bùn nếu đã chuẩn bị Gale Bulb từ trước.
Gai rút sau đòn và không duy trì như tường lâu dài. Tầm và hướng hàng gai bị
giới hạn theo tuyến đi bộ còn lại; không đặt đầu hàng ngay trên Foxy đang bị
khóa Dash trong bùn.

Động tác: hai tay mở ra từ trước ngực, một tay giữ hướng hàng gai; các đầu rắn
trên tóc cùng nhìn về tuyến đó. Vòng đuôi và thân chính không cần dịch chuyển.

### 3.6. Crown's Spores — Lệnh Bào Tử (xa, mở phase 2)

Boss chỉ định **một Mire Spore Pod còn hoạt động**. Pod phát sáng, rung và phát
âm báo rồi mới phát **một đợt bào tử ngắn có bán kính hiển thị** quanh chính
pod. Đợt này gây hiệu ứng chóng mặt/làm chậm của pod, không để lại một vũng
độc lâu giống Khâu Đường Độc.
Foxy rời vùng đó bằng đường đi bộ; nếu pod ở sau sương, cảnh báo phải đọc được
trước khi Foxy bước vào. Nếu không còn pod dùng được, boss tạo một cụm bào tử
tạm tại điểm đã báo trước, với cùng luật cảnh báo và vùng tác dụng. Không gọi
đồng thời nhiều pod. Đây là **hành vi mới cần triển khai cho boss room**: pod
hiện chỉ nhận đòn phe người chơi và áp hiệu ứng trực tiếp lên người đánh, chưa
có cơ chế boss kích hoạt một vụ nổ theo vùng. Foxy đánh pod hiện là chấp nhận
debuff, không phải cách phá giải miễn phí.

Động tác: boss giữ vòng đuôi đứng yên, giơ tay trống; những rễ nhỏ trong tóc
vươn về pod được chọn và ánh sáng độc chạy dọc theo chúng. Đường nối tắt sau
khi pod đã được đánh dấu; cảnh báo chính nằm ở pod và vùng nổ, không buộc Foxy
phải thấy boss xuyên sương để biết chỗ né.

### Trạng thái phòng thủ — Root Mantle (Áo Choàng Rễ)

Để boss ít di chuyển mà không trở thành mục tiêu đứng yên cho vũ khí tầm xa,
Seraphina có thể kéo rễ từ bệ lên thành **một mảng chắn phía trước** sau khi
liên tục chịu áp lực bắn xa. Cô ta giơ hai tay, tóc rắn co quanh đầu và rễ
mọc lên trong khoảng báo trước. Mảng chắn giữ hướng đã chọn, tồn tại ngắn
(mốc thử **1,5–2 giây**) rồi hạ xuống; không tự xoay theo Foxy. Đòn từ góc
khác hoặc lúc chắn đang hạ vẫn đánh trúng thân trên. Trong lúc giữ chắn boss
không thi triển chiêu khác, và sau khi hạ có khoảng hở ngắn. Đây là trạng thái
phòng thủ có cooldown riêng, không là bất tử toàn thân hay lá chắn duy trì
suốt phase. Vị trí bệ phải cho Foxy ít nhất một đường vòng ra góc không chắn.

### Danh sách chuyển động cần dựng khi làm sprite

| Nhóm | Khung hình chủ đạo cần phân biệt |
| --- | --- |
| **Cơ bản** | Dáng ngự trên vòng đuôi, đuôi thở/siết rễ rất nhẹ; thân trên quay theo mục tiêu; nhận đòn; gục và vòng đuôi lỏng ra. Không cần chuỗi trườn dài cho bản đầu. |
| **Quét Đuôi** | Vòng ngoài nhấc lên → quét cung ngắn → hạ và cuộn lại; thân chính giữ ở bệ. |
| **Nanh Giả** | Rút cổ → đầu chính hoặc tóc rắn có tín hiệu riêng → vươn cắn ngắn → thu về. |
| **Khâu Đường Độc** | Dựng cổ → mở nanh → đầu quét theo các điểm bắn → hạ xuống. |
| **Rắn Săn Mồi** | Chỉ tay → đầu rắn chui vào rễ → vệt đất và đầu rắn trồi ở xa; boss giữ pose ra lệnh. |
| **Rễ Chia Sân** | Hai tay mở từ ngực → một tay chỉ tuyến gai → rễ lan từ bệ ra đất → tay hạ. |
| **Lệnh Bào Tử** | Tay và tóc rắn hướng về pod → truyền vân sáng → hạ tay. |
| **Áo Choàng Rễ** | Hai tay nâng → rễ chắn mọc theo một hướng → giữ ngắn → rễ hạ, thân trên lộ ra. |

Sprite cuối cần kiểm tra trong góc nhìn trước, nghiêng và sau của camera game.
Concept sheet là nguồn tham chiếu hình thể; không cắt các pose trên ảnh concept
để dùng trực tiếp như animation vì góc máy và tỉ lệ giữa các pose chưa đồng nhất.

## 4. Ba phase và nhịp AI

| Phase | Máu còn lại | Bộ chiêu và nhịp |
| --- | --- | --- |
| **1 — Thăm dò con mồi** | 100% đến trên 60% | Bốn chiêu đầu và phòng thủ Root Mantle theo cooldown. Không ghép hai đòn. Dạy vệt rắn trồi, dấu điểm rơi và thời điểm phản công khi boss đang ra lệnh. Phần lớn sân giữ sạch. |
| **2 — Cai trị đầm lầy** | 60% đến trên 30% | Mở Rễ Chia Sân và Lệnh Bào Tử. Từ bệ, boss đặt đường độc lên một tuyến tiếp cận hoặc dùng hàng gai chặn một hướng, luôn để Foxy một đường đến gần. Chỉ nối đòn cận nếu Foxy đã vào tầm vòng đuôi; khi Foxy giữ khoảng cách thì dùng Rắn Săn Mồi hoặc pod để gây áp lực. Sương ở các vùng đã bố trí làm Luminous Bloom có giá trị chiến thuật. |
| **3 — Mist Curse bùng phát** | 30% đến 0% | Giữ sáu chiêu, thay cách phối hợp: Khâu Đường Độc rồi Rắn Săn Mồi ở tuyến sạch còn lại; hoặc Rễ Chia Sân rồi cho rắn trồi ở một điểm khác. Nanh Giả chỉ nối sau đòn sân khi Foxy đã thực sự ở sát bệ. Mỗi chuỗi tối đa **hai chiêu**, kết thúc bằng cửa sổ phản công. Vân độc đỏ báo phase; dấu cảnh báo từng chiêu giữ màu và hình dạng nhất quán. |

Khi mới vào phase 3, dùng **một lần** nhịp đặc biệt *Queen's Garden*: Seraphina
nâng người trên vòng đuôi, dang tay và cho tóc rắn dựng thành vương miện.
Hai hàng rễ trồi nối tiếp cùng một pod chuẩn bị nổ. Các nguy cơ hiện theo thứ
tự, để Foxy đi qua ô vừa an toàn; Gale Bulb đã chuẩn bị từ trước giúp vượt bùn
nhanh hơn. Sau nhịp này
boss trở lại bộ sáu chiêu; đây không phải nguồn sát thương nền lặp liên tục.

AI chọn chiêu theo **cự ly, hướng quanh bệ, vị trí đất chắc/bùn/sương, cây còn
hoạt động, tuyến thoát và chiêu vừa dùng**. Cận ưu tiên Quét Đuôi hoặc Nanh
Giả; trung dùng Nanh Giả hoặc Rễ Chia Sân; xa dùng Khâu Đường Độc, Rắn Săn
Mồi hoặc Lệnh Bào Tử. Root Mantle chỉ phản ứng với áp lực từ một hướng; không
được xoay chắn tức thời để phủ mọi góc. Có cooldown và giảm trọng số chiêu vừa
dùng để tránh lặp máy móc. Không ép một chuỗi nếu kiểm
tra sân cho thấy Foxy không còn tuyến đi bộ an toàn. Khi Foxy đang trúng độc,
boss không nối ngay một đòn khóa hướng né vào lối bùn gần đó.

## 5. Luật công bằng và phản hồi

1. Luôn còn **ít nhất một đường từ Foxy tới đất chắc có thể đi bộ được**, kể cả
   khi Foxy không Dash. Kiểm tra đường này trước khi xác nhận điểm độc, gai,
   pod và điểm rắn trồi lên. Không dùng mục tiêu phủ sân 30%/50%/70% của bản cũ.
2. Vệt rắn đi dưới đất, dấu gai và điểm rơi nọc phải đọc được gần Foxy ngay
   cả khi có sương. Âm báo và động tác boss cung cấp tín hiệu bổ sung; không
   để hiệu ứng sương xóa thông tin cần thiết để né.
3. Độc hiện gây chóng mặt và giảm tốc, nên **độc + bùn là tổ hợp nguy hiểm**.
   Không đặt Venom Stitch, Lệnh Bào Tử hoặc đòn bắt mục tiêu chính xác vào Foxy
   đang ở trong bùn, trừ khi có tuyến đất chắc đi bộ ra được trước lúc đòn trúng.
   Không cộng thêm snare của boss lên độc/bùn. Ưu tiên kiểm soát đường đi hơn
   tăng sát thương thô trong phase 3.
4. Khi boss ra lệnh cho hazard từ xa, thân trên vẫn hiện diện ở bệ và có cửa
   sổ gây sát thương. Root Mantle chỉ chắn một hướng trong thời gian ngắn.
   Cây có ích cho lợi thế rõ rệt,
   nhưng Foxy vẫn né được bằng di chuyển thường nếu không kích hoạt cây. Bloom
   và Bulb là phần thưởng cho chuẩn bị vị trí trước, không phải phản xạ bắt buộc
   trong lúc đang bị tấn công.
5. Chỉ một cơ chế sân có mức đe dọa cao được mở cùng lúc ngoài đòn boss đang
   thực hiện. Cần giới hạn tổng số vũng độc, gai và pod đang báo nổ bằng trạng
   thái sân chung, thay vì để từng chiêu tự sinh hazard không kiểm soát.

## 6. Thứ tự triển khai và tiêu chí nghiệm thu

1. **Dựng boss room và bệ rễ.** Đặt bùn, sương, hai loại cây có ích, pod và điểm
   rễ. Thử đường áp sát/vòng ra sau bệ từ nhiều vị trí xấu nhất khi không Dash.
2. **Làm bốn chiêu phase 1, Root Mantle và AI theo hướng quanh bệ.** Khóa mục
   tiêu tại thời điểm báo chiêu, kiểm tra điểm rơi hợp lệ, cửa sổ phản công và
   chuyển phase theo dữ liệu boss. Bản đầu không cần animation trườn đường dài.
3. **Thêm hai chiêu phase 2 và tương tác pod.** Định nghĩa vùng bào tử do boss
   kích hoạt tách khỏi hiệu ứng hiện tại khi Foxy đánh pod; xử lý chỉ định,
   báo nổ, hủy khi boss chết hoặc trận đấu reset. Kiểm tra pod đang hồi và pod
   bị Foxy kích hoạt trong lúc boss gồng.
4. **Hoàn thiện phase 3, hình ảnh và âm thanh.** Dựng Queen's Garden, vân độc
   theo phase, các tín hiệu riêng cho hai hướng Nanh Giả và dấu cảnh báo xuyên
   sương.
5. **Chơi thử để cân bằng.** Đo tỷ lệ trúng độc trong bùn, số lần người chơi
   không tìm được đường an toàn, thời gian Root Mantle chắn đòn, cơ hội dùng
   Bloom/Bulb trước đòn và thời lượng trận. Điều chỉnh bán kính, thời gian cảnh báo,
   cooldown, sát thương theo dữ liệu thực tế; không tăng độ khó chỉ bằng diện
   tích độc hoặc rút toàn bộ thời gian hở.

Trận đấu đạt yêu cầu khi Foxy có thể nhận biết nguyên nhân mỗi lần trúng đòn,
né các chuỗi bằng đường đi thường, dùng flora để giành lợi thế, và tìm được
cửa sổ phản công trong lúc Seraphina sai khiến hoặc vừa hạ lá chắn rễ.
