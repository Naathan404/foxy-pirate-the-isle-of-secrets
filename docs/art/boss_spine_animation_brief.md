# Brief skill và animation Spine cho boss

Tài liệu gửi artist để lên rig, animation và danh sách hiệu ứng cho boss của
**Foxy Pirate: The Isle of Secret**. Tổng hợp từ code và docs trong repository
ngày 07/12/2026.

**Ưu tiên sản xuất: Captain Blubberbeard ở room 08.** Đây là boss đã có bộ chiêu
triển khai. Các boss còn lại có phần tổng hợp thiết kế ở cuối file; mức độ hoàn
thiện của từng boss được ghi rõ để phân biệt phần có thể làm ngay và phần cần
chốt moveset.

Tên clip, cách chia clip và tên điểm gắn dưới đây là **đề xuất bàn giao Spine**.
Game hiện dùng sprite sheet; các tên này chưa phải API Spine đã được tích hợp.
Các thời lượng là mốc gameplay hiện tại, có thể tiếp tục cân bằng khi vào game.

## 1. Captain Blubberbeard

### Nhân vật và cảm giác chuyển động

- Thuyền trưởng bị lời nguyền biến thành cá nóc khổng lồ, boss vùng Coral Valley.
- Bụng phệ, gai nhọn, mũ thuyền trưởng đầu lâu; đạo cụ chính là mỏ neo, dây xích
  và thùng rượu chứa thuốc súng.
- To lớn, vụng về nhưng hung hăng. Động tác có sức nặng: lấy đà rõ, bụng và áo
  chuyển động trễ theo thân, chạm đất có độ nén rồi bật lại.
- Khi phồng, silhouette phải thay đổi rõ cả thân và gai. Khi nổi giận vẫn phải
  đọc được động tác báo chiêu giữa mưa và sét.
- Góc nhìn gameplay từ trên xuống, nhân vật hiển thị trong không gian 3D bằng
  hình 2D. Cần đọc rõ hướng mặt và vùng trước/sau thân.

### Bộ chiêu theo phase đang chạy

| Chiêu | Phase 1 | Phase 2 | Phase 3 |
| --- | --- | --- | --- |
| Barrel Barrage — ném thùng thuốc súng | Có | Có | Có, loạt cuối dày hơn |
| Sky Dive — nhảy đập bụng | Có | Có | Có |
| Spiky Inflation — phồng gai | Có | Có | Có, giữ lâu hơn |
| Anchor Slam — đập mỏ neo cận chiến | Có | Có | Có |
| Anchor Whirlwind — xoay mỏ neo | — | Có | Có, 3 vòng |
| Venom Spit — phun độc | — | Có | — |
| Thunder Rings — gọi các vành sét | — | — | Có |
| Phản đòn bằng phồng gai | Có | Có | Có |

Phase 1: từ đầy máu đến ngưỡng 60%. Phase 2 bắt đầu ở 60%; phase 3 bắt đầu ở
20%. Tổng máu hiện tại: 138. Anchor Slam là đòn cận chiến riêng, có thể được AI
chọn dù không nằm trong mảng skill của resource từng phase.

AI chọn chiêu theo tình huống và có thể nối đòn. Artist làm các clip độc lập,
không ghép toàn bộ trận hoặc một thứ tự combo cố định vào cùng timeline.

### 1.1. Barrel Barrage

**Hành vi:** ném thùng thuốc súng theo ba đợt tăng dần. Phase 1 là 1 → 2 → 3
thùng; phase 2 là 1 → 2 → 3–5; phase 3 là 1 → 2 → 4–6. Các thùng trong cùng
đợt có thể rời tay đồng thời, không cần từng động tác ném cho từng thùng.

**Động tác:** lấy thùng, nâng lên, kéo vai và tay ra sau, quăng mạnh, bụng lắc
theo lực ném rồi trở về tư thế sẵn sàng. Chu kỳ ném phải lặp được ba lần liên tiếp.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `barrel_throw`, có thể tách `barrel_prepare` nếu cần giữ tư thế |
| Nhịp hiện tại | Mỗi đợt ném khoảng 0,56 / 0,52 / 0,54 giây theo phase |
| Mốc quan trọng | Rời tay ở khoảng 35% chu kỳ ném; hình thùng trên tay phải biến mất đúng mốc |
| Prop tách riêng | Thùng thuốc súng nguyên vẹn; phần vỡ nếu làm hiệu ứng vỡ |
| VFX ngoài rig | Đường bay thùng, vòng cảnh báo trên đất, nổ thuốc súng, khói và mảnh vỡ |

Điểm thả thùng phải bám tay. Đường bay và vị trí rơi do game điều khiển; không
vẽ cố định cả đường bay trong animation của boss.

### 1.2. Sky Dive

**Hành vi:** chùng người lấy đà, nhảy theo quỹ đạo cong về vị trí mục tiêu đã
khóa, lao xuống đập bụng. Đây là đòn thay cho Belly Charge trong thiết kế cũ.

**Động tác:** bụng nén và chân chùng → bật lên → thân trên không → chúc người
lao xuống → bụng đập đất → nảy nhẹ rồi hồi sức. Gai, mũ, áo và bụng phải thể hiện
được hướng rơi và trọng lượng.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `skydive_prepare`, `skydive_air_loop`, `skydive_dive`, `skydive_land`, `skydive_recover` |
| Báo chiêu hiện tại | 0,55 / 0,50 / 0,55 giây theo phase |
| Thời gian bay hiện tại | 0,88 / 0,78 / 0,82 giây theo phase |
| Mốc quan trọng | Rời đất; chuyển sang lao xuống; bụng chạm đất |
| VFX ngoài rig | Bóng dưới boss, vòng cảnh báo, dư ảnh khi bay, bụi và vết đập khi tiếp đất |

Game điều khiển độ cao và quãng đường nhảy. Rig diễn tư thế tại chỗ để tránh
dịch chuyển hai lần. Hiện không có khói lớn ở lúc bật nhảy; điểm nhấn bụi/nổ đất
nằm ở lúc tiếp đất.

### 1.3. Spiky Inflation

**Hành vi:** hít hơi, phồng bụng và dựng gai, phát đòn diện rộng quanh người;
sau đó giữ thân gai nguy hiểm trước khi xì hơi. Gai trên thân gây nguy hiểm khi
chạm trong khoảng giữ.

**Động tác:** má và bụng căng dần → phồng bật mạnh → gai bung, giữ tư thế căng
có nhịp rung/thở → xì hơi và hạ gai → trở lại dáng bình thường.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `inflate_prepare`, `inflate_burst`, `inflate_hold_loop`, `deflate_recover` |
| Báo chiêu hiện tại | 1,05 / 1,00 / 1,05 giây theo phase |
| Giữ gai hiện tại | 1,20 / 1,35 / 1,65 giây theo phase |
| Biến dạng hiện tại | Thân gai có hệ số phồng 1,32 so với kích thước ở trạng thái tương ứng |
| Mốc quan trọng | Bắt đầu burst; thân gai hoạt động; kết thúc thân gai |
| VFX ngoài rig | Vòng cảnh báo, xung lực/phồng khí, bụi hoặc khí xì khi hồi phục |

Không làm bộ phóng kim gai tách rời theo mô tả cũ: đòn hiện tại là burst cự ly
gần và thân gai. `deflate_recover` ở đây là xì hơi hồi phục, không phải chiêu
chạy trốn bằng xì hơi.

### 1.4. Anchor Slam

**Hành vi:** nếu người chơi áp sát, boss có thể chọn đập mỏ neo xuống vùng phía
trước mặt. Đây là một cú đập riêng, không phải kết thúc mặc định của mọi chiêu.

**Động tác:** siết tay, nâng neo và ngả thân lấy đà → đập neo mạnh xuống phía
trước → cơ thể dồn theo lực đập → kéo neo và hồi thế. Cần đọc rõ đường đi của neo.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `anchor_slam_prepare`, `anchor_slam_hit`, `anchor_slam_recover` |
| Báo chiêu hiện tại | 0,65 / 0,57 / 0,62 giây theo phase |
| Cấu hình hồi phục riêng của đòn | 0,55 giây; khi tích hợp cần đối chiếu nhánh hồi phục thực tế của AI |
| Mốc quan trọng | Neo chạm đất, trùng lúc đòn gây sát thương |
| Prop và VFX | Neo, xích tách lớp; vòng cảnh báo, bụi, vết đập và xung lực trên đất tách khỏi rig |

### 1.5. Anchor Whirlwind

**Hành vi:** báo chiêu bằng ấn la bàn, sau đó xoay dây xích và neo quanh boss.
Người trúng có thể bị đẩy xoáy và chóng mặt. Phase 2 hiện cấu hình 2 vòng;
phase 3 là 3 vòng.

**Động tác:** hạ trọng tâm, kéo neo lấy đà → thân và tay xoay theo lực ly tâm
→ kết thúc quay bằng tư thế ghìm lại → loạng choạng/thở nặng khi hồi sức.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `whirlwind_prepare`, `whirlwind_spin_loop`, `whirlwind_brake`, `whirlwind_recover` |
| Báo chiêu hiện tại | Phase 2: 0,88 giây; phase 3: 0,95 giây |
| Hồi phục hiện tại | 2,00 giây |
| Mốc quan trọng | Bắt đầu xoay; ghìm neo; kết thúc nguy hiểm |
| Prop tách riêng | Neo đầu lâu và các mắt xích; cần đủ hình khi đi trước và sau thân |
| VFX ngoài rig | Ấn la bàn cảnh báo, vệt xoáy, dấu chóng mặt trên người chơi |

Game đang có rig riêng điều khiển quỹ đạo neo và xích. Spine của thân cần có
điểm gắn tay rõ; quỹ đạo va chạm của neo phải khớp với điều khiển trong game.
Không gộp vòng neo quay vào một ảnh phẳng che kín thân.

### 1.6. Venom Spit

**Hành vi:** chỉ có ở phase 2. Phun ba khối độc thành một chùm xòe; độc rơi
xuống thành vũng tồn tại 6 giây, gây độc theo nhịp. Trúng trực tiếp có hiệu ứng
mực/độc phủ màn hình. Không diễn thành đòn gây choáng thông thường.

**Động tác:** kéo đầu về sau, căng má và cổ → há miệng phun → đầu giật theo lực
phun → nuốt/thở và trở về idle. Miệng cần đọc rõ ở từng hướng nhìn.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `venom_prepare`, `venom_spit`, `venom_recover` |
| Báo chiêu hiện tại | 0,79 giây; hồi phục 0,80 giây |
| Mốc quan trọng | Khối độc rời miệng |
| Prop và VFX riêng | Khối độc bay, splash chạm đất, vũng độc sủi bọt và tan biến; lớp phủ màn hình |

Vũng độc nằm trên mặt đất, tồn tại độc lập sau khi boss kết thúc animation.
Không đặt vòng đời của vũng trong timeline của boss.

### 1.7. Thunder Rings

**Hành vi:** chỉ có ở phase 3. Boss đứng yên channel, gọi ba vùng sét đồng tâm
đánh lần lượt từ trong ra ngoài. Tất cả đường viền xuất hiện từ đầu; vùng tiếp
theo bắt đầu lấp cảnh báo khi vùng bên trong vừa đánh xuống.

**Động tác đề xuất cho Spine:** gồng người gọi bão → giữ tư thế channel có thể
lặp → nhấn lực theo từng lần sét đánh → hạ thế và hồi sức. Hiện sprite đang tái
sử dụng tư thế chuẩn bị phồng; đây chưa phải clip channel riêng đã có.

| Hạng mục | Yêu cầu |
| --- | --- |
| Clip đề xuất | `thunder_prepare`, `thunder_channel_loop`, `thunder_pulse`, `thunder_recover` |
| Báo chiêu trước channel | 0,80 giây |
| Nhịp trong channel | Vùng đầu đánh sau 1,25 giây; các vùng sau cách nhau 0,90 giây |
| Kết thúc | Giữ thêm 0,45 giây sau vùng cuối, rồi hồi phục 1,60 giây |
| VFX ngoài rig | Đường viền và lớp lấp cảnh báo trên đất, tia sét, chớp sáng và dấu sét chạm đất |

Vùng đầu phủ tâm; hai vùng sau là vành ngoài. Vùng đã đánh xong phải đọc được
là nơi có thể né vào. Thời tiết sét tự động của arena tạm dừng trong chiêu này;
không thêm sét gây sát thương ngẫu nhiên vào animation thân.

### 1.8. Phản đòn và các trạng thái chung

| Trạng thái | Diễn xuất và clip đề xuất |
| --- | --- |
| Idle | `idle_loop`: thở bụng, nhìn đe dọa, chuyển động phụ nhẹ ở áo/mũ |
| Di chuyển | `move_loop`: bước nặng, bụng và đạo cụ lắc; chạy tại chỗ để game dịch chuyển |
| Trúng đòn nhẹ | `hit`: giật ngắn, nối lại trạng thái phù hợp |
| Bị phá thế | `stagger_enter`, `stagger_loop`, `stagger_exit`: mất thăng bằng, lộ sơ hở, hồi thế |
| Phản đòn | `counter_shock`: giật lùi 0,22 giây → chuẩn bị phồng 0,68 giây → dùng bộ phồng gai |
| Hồi phục | `recover`: thở nặng, có thể rút ngắn hoặc kéo dài theo trạng thái |
| Thất bại | `death`: đổ/gục rõ, giữ được pose cuối; không tự thêm cảnh linh hồn được giải thoát |

Phản đòn phụ thuộc tích lũy hit và cooldown, không phải phát sau mọi hit.
Trong các đòn có giáp chống ngắt, boss vẫn nhận sát thương nhưng không bị cắt
animation bằng hit react. Cần cho phép flash hoặc phản ứng nhẹ mà vẫn giữ chiêu.

### 1.9. Chuyển phase và cảnh mở đầu

- **Mở trận:** pose đối thoại/đe dọa và gồng sức khi thanh máu nạp đầy. Nên có
  clip vào thế và loop giữ được để game chờ hội thoại; chưa có thời lượng thoại
  cố định cho artist khóa timeline.
- **Sang phase 2:** thể hiện nổi giận; hình hiện tại tăng kích thước 1,10 lần.
  Arena chuyển mưa, mặt biển xám và có sét. Mưa, màu màn hình và sét là hiệu ứng
  môi trường, không vẽ vào atlas thân boss.
- **Sang phase 3:** có cutscene, diện mạo tích năng lượng bão mang sắc tím và
  sân đấu tối hơn. Đề xuất `phase3_enter` rồi dùng lại bộ chiêu với biến thể
  vật liệu/attachment. Các cột sét trang trí quanh boss thuộc hiệu ứng riêng.
- Chiêu ở phase cuối có tầm ảnh hưởng lớn hơn. Artist không cần nhân bản cả rig
  chỉ để tăng bán kính; game sẽ chỉnh quy mô và thời lượng phù hợp.

## 2. Quy cách bàn giao Spine cho Blubberbeard

Các mục trong phần này là đề xuất kỹ thuật để artist và lập trình thống nhất
khi bàn giao, không phải cấu trúc rig bắt buộc đã tồn tại.

### Hướng nhìn và cấu trúc rig

- Cần tư thế nhìn trước, sau, ngang. Hệ hiện tại dùng ba bộ hướng này và lật
  ngang để thể hiện trái/phải. Kiểm tra riêng neo và tay cầm khi lật vì đạo cụ
  bất đối xứng; ghi rõ chỗ cần vẽ riêng.
- Tách đủ lớp để chỉnh bụng phồng, gai dựng/hạ, miệng phun, mắt/mặt, tay/chân,
  áo, mũ và đạo cụ. Giữ silhouette dễ đọc khi thu về kích thước gameplay.
- Gốc rig ở điểm chân tiếp đất; clip di chuyển và nhảy diễn tại chỗ. Điểm bóng,
  độ cao nhảy và vị trí boss trong world do game quản lý.
- Điểm gắn đề xuất: `barrel_release` ở tay ném, `venom_muzzle` ở miệng,
  `anchor_grip` ở tay cầm neo. Bàn giao cách xác định hướng của từng điểm gắn.
- Tách thứ tự lớp trước/sau của xích và neo khi quay vòng; tránh neo xuyên bụng
  hoặc mất đạo cụ khi đổi hướng.

### Clip và mốc đồng bộ

Artist đánh dấu các mốc rời tay, rời miệng, tiếp đất, neo chạm đất và phồng bung
trong bản preview/timeline. Nếu dùng Spine event, tên event sẽ thống nhất lúc
tích hợp. Sát thương, collider, đường bay và vòng cảnh báo vẫn do game điều khiển.

Các clip giữ tư thế phải loop mượt và có thể kết thúc theo lệnh game. Clip
chuẩn bị cần co giãn tốc độ được mà không mất silhouette báo chiêu. Bàn giao
preview cả chuỗi chuẩn bị → ra đòn → hồi phục, không chỉ từng clip rời.

### Gói file artist gửi lại

- File nguồn Spine có đủ ảnh nguồn và tên bone/slot/animation rõ nghĩa.
- Bản export skeleton và atlas/texture đúng phiên bản Spine runtime mà hai bên
  thống nhất trước khi export; ghi phiên bản và thiết lập export trong ghi chú.
- Preview các hướng nhìn, bộ phồng gai, toàn bộ chiêu và chuyển phase.
- Prop/VFX độc lập: thùng và nổ; neo và xích; độc bay, splash và vũng độc; hiệu
  ứng đập đất; xung phồng; sét và cảnh báo. Ghi rõ mục nào chỉ làm hình nguồn,
  mục nào có animation riêng.
- Bảng animation thực tế gồm tên, thời lượng, loop hay một lần và các mốc đồng
  bộ. Có ảnh pose đầu/cuối nếu clip cần nối với clip khác.

### Những phần cũ không đưa vào đợt sản xuất này

- Belly Charge lao ngang: đã được thay bằng Sky Dive trong bản đang chạy.
- Bắn gai rời thành nhiều hướng và xì hơi chạy trốn: không thuộc bộ chiêu hiện tại.
- Bản mô tả Blubberbeard chỉ có hai phase: là thiết kế cũ, không dùng làm
  checklist animation cho room 08 hiện tại.

## 3. Queen Seraphina the Venomous

**Trạng thái:** có thiết kế lore và tên ba kỹ năng; chưa có resource/AI boss
tương ứng trong bộ boss hiện tại. Có thể làm concept và thử rig, cần chốt động
tác/timing trước khi sản xuất animation chiến đấu hoàn chỉnh.

Boss Mộc của Misty Swamp, cựu nữ thuyền trưởng bị biến thành nửa người nửa rắn.
Thân trên nữ, đuôi dài vảy xanh, mắt rắn, nanh độc, tóc rắn kiểu Medusa; đồ thuyền
trưởng cũ rách, dây leo và rễ đước. Mưu mô, khó lường, thiên về phục kích và
kiểm soát không gian.

| Kỹ năng đã có trong thiết kế | Ý nghĩa cho artist và phần còn thiếu |
| --- | --- |
| Venomous Swamp / Venomous Mire | Chủ đề độc và đầm lầy; tên còn hai cách ghi, chưa chốt động tác, hình vùng độc hoặc số đợt |
| Serpent Ambush | Chủ đề phục kích kiểu rắn; chưa chốt cách ẩn/hiện, đường lao hay điểm đánh |
| Thorn Summoning | Triệu hồi dây leo độc; dây leo biến mất khi trạng thái choáng của boss kết thúc theo docs; cần asset triệu hồi độc lập |

Thiết kế có ba phase: phase 2 đường vân độc sáng xanh; phase 3 sáng đỏ và tha
hóa mạnh hơn. Ưu tiên rig đuôi linh hoạt, tóc rắn và dây leo tách lớp. Các pose
đe dọa, cuộn đuôi và triệu hồi là hướng nghiên cứu animation, chưa phải danh
sách clip gameplay đã duyệt.

## 4. Cinderclaw the Molten Tyrant

**Trạng thái:** có ngoại hình và định hướng chiến đấu; moveset cụ thể còn WIP.
Chưa có danh sách chiêu hoặc timing đủ để giao sản xuất clip chiến đấu cuối.

Boss Lửa vùng Smithy Mountain. Cua khổng lồ, mai Obsidian có khe nứt dung nham
đỏ cam, hai càng lớn không cân đối. Thiên về chống chịu, cận chiến, dung nham,
địa chấn và kiểm soát không gian.

Phase 2 khe nứt sáng mạnh và rò dung nham; phase 3 mai nứt lớn hơn, cuồng nộ.
Ưu tiên concept ba trạng thái mai, rig càng bất đối xứng và chân cua. Các tư thế
dồn trọng lượng, nâng càng và gồng thân là hướng thử rig; không tự coi thành
các kỹ năng đã chốt. Chưa chốt số đòn, cách phun dung nham hay nhịp địa chấn.

**Meteor Strike là Active Charm thưởng cho người chơi**, không tự đưa vào
checklist chiêu của Cinderclaw.

## 5. Borealis the Frostbound

**Trạng thái:** có ngoại hình và định hướng chiến đấu; moveset cụ thể còn WIP.
Chưa đủ thông tin để đặt số lượng clip tấn công hoặc thời lượng cuối.

Boss Gió vùng Frostwind Graveyard, thể hiện bằng băng và bão tuyết. Chim cổ đại
khổng lồ bằng băng vĩnh cửu, thân xanh dương, tinh thể trắng/xanh, cánh nhiều lớp
tinh thể nhọn, mào băng, mắt sáng và móng bám cột băng. Thiên về tầm xa, ngự
trên cột băng, gọi bão tuyết và kiểm soát địa hình.

Phase 2 tinh thể sáng mạnh, cánh thêm mảnh băng; phase 3 xuất hiện nứt sáng và
hàn khí. Ưu tiên concept silhouette cánh, cấu trúc lớp tinh thể và tư thế bám
cột. Chưa chốt boss có chu kỳ bay/đáp ra sao hoặc cụ thể tung đạn thế nào.

**Glacial Spikes là Active Charm thưởng cho người chơi**, không tự coi là
chiêu boss đã xác nhận. Giữ nguyên phân loại nguyên tố Gió dù hình ảnh dùng băng.

## 6. Kraken và phần thiết kế chưa chốt

Chưa có hồ sơ boss Kraken đầy đủ, moveset và kết cục trận chiến được chốt trong
nguồn thiết kế đã tổng hợp. Chưa đưa vào danh sách sản xuất Spine chiến đấu.
Không tự bổ sung bộ chiêu chỉ từ vai trò phản diện trong cốt truyện.

## 7. Nguồn đối chiếu trong dự án

File này có thể đọc độc lập khi gửi artist. Các liên kết dưới đây dành cho team
tra cứu trong repository, không phải tài nguyên bắt buộc phải gửi kèm.

- [Bộ chiêu và phase Blubberbeard hiện tại](../../data/bosses/blubberbeard_data.tres).
- [Thông số mặc định của skill](../../data/bosses/blubberbeard_skill_data.gd).
- [Logic boss và Anchor Slam, phản đòn](../../gameplay/bosses/blubberbeard/blubberbeard.gd).
- [Animation sprite và hướng nhìn hiện tại](../../gameplay/bosses/blubberbeard/blubberbeard_visual.gd).
- [Các đợt ném thùng](../../gameplay/bosses/blubberbeard/blubberbeard_barrage.gd).
- [Nhịp các vành sét](../../gameplay/bosses/blubberbeard/blubberbeard_thunder_rings.gd).
- [Scene room 08](../../world/biomes/coral_valley/map/room_08.tscn).
- [Tổng hợp encounter và VFX](../../gameplay/bosses/blubberbeard/README.md).
- [Lore boss và trạng thái thiết kế các boss khác](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT.md), mục 5.

Khi docs lore cũ và runtime khác nhau về chiêu Blubberbeard, phần checklist
sản xuất trong file này theo resource, script và scene room 08 hiện tại.
