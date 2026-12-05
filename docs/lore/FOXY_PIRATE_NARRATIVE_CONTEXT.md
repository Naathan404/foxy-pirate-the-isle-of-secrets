# FOXY PIRATE: THE ISLE OF SECRETS
## Narrative Context & Agent Instructions

- **Loại tài liệu:** Narrative Bible / World Lore / Agent Context.
- **Ngôn ngữ:** Tiếng Việt; giữ nguyên tên riêng, địa danh và thuật ngữ tiếng Anh.
- **Nguồn chính:** [GDD_Foxy-Pirate-TIOS.docx](https://docs.google.com/document/d/1U8JDE5cNlH_ArttjAJrjS8Cbq7Ep3A1m/edit), nội dung đã đọc ở lần tổng hợp ngày 04/12/2026; lịch sử sửa đổi trong GDD có bản 0.3 ngày 02/11/2026.
- **Cập nhật xác nhận từ người dùng (05/12/2026):** Smithy Mountain nằm phía Bắc; Frostwind Graveyard nằm phía Nam. Thông tin này ghi đè sơ đồ minh họa sai ở bản tổng hợp trước.
- **Cập nhật tiến trình Tortuga (người dùng):** Blubberbeard bắt Master Tortuga làm tù nhân, nhốt tại Coral Valley để ép rèn vũ khí. Người dùng nói giải cứu “Captain Blubberbeard” trên đường khám phá; theo ngữ cảnh, tài liệu tạm hiểu đối tượng giải cứu là Master Tortuga (chờ xác nhận tên). Giải cứu trong quá trình khám phá, không mặc định phải đánh bại Boss trước.
- **Phạm vi:** Tổng hợp nội dung cốt truyện, nhân vật, bối cảnh, vật phẩm, hệ sinh vật, tiến trình và các vấn đề chưa chốt trong GDD. Không bao gồm tài liệu hoặc Sheet thông số riêng chưa được cung cấp. Không phải bản GDD đã sửa trực tiếp.

---

# 0. Hướng dẫn bắt buộc cho Agent

Đọc toàn bộ tài liệu trước khi tạo nội dung, thiết kế nhiệm vụ, hội thoại, cutscene, mô tả vật phẩm, level, enemy, boss hoặc triển khai tính năng liên quan tới cốt truyện.

## 0.1. Quy ước trạng thái thông tin

| Nhãn | Ý nghĩa | Cách sử dụng |
|---|---|---|
| `CANON` | Thông tin được ghi rõ trong GDD hoặc người dùng trực tiếp xác nhận | Phải bảo toàn; không tự ý thay đổi |
| `INFERRED` | Suy luận hợp lý từ dữ liệu hiện có, chưa được xác nhận đầy đủ | Có thể dùng để phân tích, không trình bày như sự thật chính thức |
| `TBD` | Thông tin còn thiếu, chưa xác định | Không tự điền thành canon; có thể đề xuất phương án nếu được yêu cầu |
| `CONFLICT` | Thông tin không nhất quán hoặc chưa khớp giữa các phần GDD | Giữ lại các phiên bản, không âm thầm chọn một phiên bản |
| `PROPOSAL` | Hướng phát triển hoặc nội dung mới được đề xuất | Chỉ trở thành canon sau khi người dùng xác nhận |

## 0.2. Quy tắc xử lý

1. Ưu tiên quyết định mới nhất được người dùng trực tiếp xác nhận, sau đó là GDD gốc, sau đó mới đến suy luận hoặc đề xuất trong tài liệu này.
2. Không thay đổi tên, chủng loài, nguyên tố, vị trí vùng đất, boss, phần thưởng, thân phận hay quan hệ nhân vật đã xác nhận nếu không có yêu cầu.
3. Không tự xác định Pico là Captain Silverfur, Kraken là nguyên nhân trực tiếp của vụ đắm tàu, hoặc toàn bộ bốn Boss là cựu thuyền trưởng. Các giả thuyết đó chưa được chốt.
4. Không tự khẳng định trận chiến với Kraken đã diễn ra hoặc kết quả trận chiến đã được xác định. GDD đang mâu thuẫn về tiến trình cuối game.
5. Không ép thứ tự hoàn thành ba vùng đất sau Coral Valley. Hệ thống bản đồ là bán mở.
6. Khi sáng tác nội dung mới, ghi rõ phần nào là canon, phần nào là đề xuất; nêu giả định, vấn đề phụ thuộc và tác động đến hệ thống hiện có.
7. Khi chỉnh sửa tài liệu hoặc code, kiểm tra các tham chiếu đến vùng đất, nguyên tố, Ancient Key, NPC, Charm và cờ tiến trình; không sửa dữ liệu không liên quan.
8. Khi nhiệm vụ chỉ yêu cầu trích xuất thông tin, không bổ sung lore mới. Khi được yêu cầu sáng tác, có thể đưa ra phương án cho các mục TBD nhưng không tự tuyên bố chúng đã được duyệt.
9. Không coi ví dụ hội thoại, tên kỹ năng, cơ chế chiến đấu hay mô tả art là bằng chứng của lore ngoài những gì GDD đã nêu.
10. Nếu có dữ liệu mới từ người dùng hoặc tài liệu khác, đối chiếu và cập nhật các phần liên quan, ghi lại thay đổi và phân biệt rõ nguồn.

---

# 1. Tổng quan game

`CANON` — Nguồn: Chapter I, II, VI.

| Thuộc tính | Nội dung |
|---|---|
| Working title | Foxy Pirate: The Isle of Secrets |
| Genre trong GDD | 2.5D Top-down RPG |
| Nền tảng | Desktop / WebGL |
| Chủ đề | Hải tặc, phiêu lưu, nâng cấp sức mạnh |
| Cấu trúc thế giới | Semi-open world, Hub & Spoke |
| Nhân vật chính | Foxy, một chú cáo hải tặc trẻ |
| Bối cảnh chính | The Isle of Secrets – Đảo Bí Mật |
| Gameplay hook | Khám phá, giải đố môi trường và combat tùy biến |
| Mục tiêu dài hạn | Hành trình trở thành Vua Cướp biển |

Trụ cột thiết kế gồm khám phá tự do, chiến đấu thỏa mãn và tùy biến lối chơi. GDD mô tả nhân vật pixel art kết hợp môi trường 3D isometric, góc nhìn cố định. Đây là mô tả của bản GDD đã đọc, không phải xác nhận rằng art direction hoặc implementation hiện tại vẫn giữ nguyên.

---

# 2. World Lore – Bối cảnh và lịch sử thế giới

## 2.1. The Isle of Secrets – Đảo Bí Mật

`CANON` — GDD 2.2.1–2.2.3.

- Hòn đảo biệt lập nằm trong tam giác quỷ trên đại hải trình.
- Bị phong ấn bởi lời nguyền cổ xưa mang tên The Mist Curse do Tà thần Kraken giáng xuống từ nhiều thế kỷ trước.
- Theo truyền thuyết, đảo cất giấu kho báu vĩ đại của Captain Silverfur, Vua Cướp biển Râu Bạc.
- Được xem là một hòn đảo chết chóc, nơi người và tàu thuyền đặt chân đến được cho là không thể trở về.
- Các sinh vật bản địa dần bị biến đổi, trở nên kỳ dị, hung hăng, tấn công kẻ ngoại lai.
- Thủy thủ đoàn và hải tặc đến đảo bị tha hóa thành hài cốt ma quái lang thang.
- GDD tổng quan mô tả các thuyền trưởng vĩ đại biến thành những kẻ gác đền; tiểu sử từng Boss chưa đồng nhất hoàn toàn (xem C-02).
- Bốn chìa khóa cổ đại nằm rải rác trên đảo và do bốn Boss khu vực canh giữ.
- Ancient Stone Tablet nằm tại trung tâm đảo, trong Castaway Cove.

## 2.2. The Mist Curse – Lời nguyền sương mù

`CANON`:

- Nguồn gốc trực tiếp được biết: Kraken.
- Thời điểm: nhiều thế kỷ trước cuộc phiêu lưu của Foxy.
- Hậu quả: phong ấn đảo, tha hóa sinh vật và những hải tặc từng đến đảo; một số thuyền trưởng trở thành kẻ gác đền.
- Eye of the Ocean có khả năng đẩy lùi lời nguyền, và ở hồi kết lời nguyền tan biến.
- Một số nhân vật vẫn có ý thức hoặc tránh được sự tha hóa: Pico, Silas, Master Tortuga và Foxy; không có quy luật miễn nhiễm chung đã được xác nhận.

`TBD`: lý do Kraken giáng lời nguyền; cơ chế lây nhiễm, thời gian và điều kiện tha hóa; khả năng kháng/giải trừ; mức độ ảnh hưởng đến từng vùng và từng sinh vật; tại sao một số người vẫn giữ ý thức; số phận các nạn nhân sau giải trừ.

## 2.3. Captain Silverfur – Truyền thuyết Vua Cướp biển Râu Bạc

`CANON`: Vua Cướp biển huyền thoại; kho báu vĩ đại của ông được cho là cất giấu trên đảo. Thực chất kho báu là Eye of the Ocean, không phải vàng bạc.

`TBD`: chủng loài, ngoại hình, thời đại, tiểu sử, số phận, cách ông có được hoặc cất giấu Eye of the Ocean, quan hệ với Kraken, Pico và Foxy, người tạo mảnh hải đồ, thứ tự các sự kiện lịch sử.

Không xác nhận ông còn sống hay đã chết; không đồng nhất với Pico.

## 2.4. Kraken – Tà thần

`CANON`:

- Là tà thần, nguồn gốc của The Mist Curse và thế lực phản diện trung tâm.
- Đã giáng lời nguyền xuống đảo nhiều thế kỷ trước.
- Luôn tìm kiếm Eye of the Ocean.
- Hội thoại cuối của Pico hé lộ một lối đi bí mật dẫn đến Kraken khi đủ bốn chìa khóa được đặt vào Thạch bàn (GDD 9.4.3).

`INFERRED`: Kraken là Final Boss được ngụ ý bởi tiến trình Chapter VI kết hợp hội thoại Chapter IX. Chưa có hồ sơ Final Boss riêng đầy đủ.

`TBD`: nguồn gốc, ngoại hình, động cơ cụ thể, quan hệ với Silverfur và Pico, vị trí chính xác, hình thức cuộc đối đầu, kết cục, cách Kraken tạo lời nguyền. Không xác nhận Kraken trực tiếp tạo cơn bão mở màn.

## 2.5. Eye of the Ocean – Bí mật kho báu

`CANON`:

- Kho báu thật sự trong truyền thuyết về Captain Silverfur.
- Nguồn năng lượng duy trì sự sống của đại dương.
- Đối tượng Kraken tìm kiếm.
- Xuất hiện và đẩy lùi The Mist Curse trong hồi kết được mô tả tại Chapter II.

`TBD`: hình dạng, nguồn gốc, lịch sử, cơ chế hoạt động, giới hạn sức mạnh, lý do giải được lời nguyền, ai bảo vệ hoặc sở hữu sau hồi kết; thời điểm xuất hiện so với Final Boss.

---

# 3. Character Lore – Nhân vật chính và NPC

## 3.1. Foxy – Nhân vật chính

`CANON` — GDD 2.2.2–2.2.3, Chapter III.

| Thuộc tính | Nội dung |
|---|---|
| Chủng loài | Cáo |
| Thân phận | Hải tặc trẻ tuổi |
| Tính cách | Láu cá, nhanh nhẹn, tò mò, tinh quái, háo thắng |
| Thế mạnh | Mưu trí, phản xạ nhạy bén, biệt tài tìm kho báu và bí mật |
| Động cơ ban đầu | Tìm kho báu của Captain Silverfur |
| Mục tiêu hành trình | Tìm bốn Ancient Key, khám phá bí mật và giải cứu đảo |
| Ước mơ dài hạn | Trở thành Vua Cướp biển |
| Vật phẩm gia truyền | Mảnh hải đồ rách nát; dao găm |
| Trang bị còn lại sau đắm tàu | Mũ hải tặc, dao găm gia truyền |
| Hồi kết trong GDD | Trở thành người giám hộ đảo, tiếp tục ra khơi |

Foxy mang những trang bị quý giá nhất khi ra khơi. Khi tiến gần hòn đảo, một cơn bão bí ẩn và cột nước xoáy ma thuật khổng lồ từ lòng biển đánh gãy tàu. Foxy thoát được nhờ mưu trí, trôi dạt vào bờ cát và mất gần như toàn bộ trang bị. Gặp Pico khi tỉnh dậy.

`INFERRED`: sự nhanh nhẹn của Foxy phù hợp với Dash, di chuyển linh hoạt và tùy biến chiến đấu. `TBD`: gia đình, nguồn gốc hải đồ/dao găm, quá khứ hải tặc, động cơ chuyển từ tìm kho báu sang cứu đảo, cách thực hiện vai trò giám hộ khi tiếp tục ra khơi.

## 3.2. Pico – NPC hướng dẫn, dẫn đường

`CANON` — GDD 9.4.

- NPC đầu tiên Foxy gặp khi tỉnh dậy trên bờ biển.
- Hình dạng con vẹt; tự nhận từng là thuyền trưởng hải tặc nổi tiếng, bị lời nguyền khiến mắc kẹt trong hình hài hiện tại.
- Tinh tướng, hay càu nhàu, thường gọi Foxy là "tân binh ngốc nghếch" nhưng thực chất quan tâm đến Foxy.
- Trao Swift Tail, mở khóa Dash và hướng dẫn di chuyển/lướt.
- Dựa vào số Ancient Key và Charm người chơi sở hữu để gợi ý hướng đi; có thể bay về phía trước để dẫn đường trực quan.
- Xuất hiện tại Hub, các điểm an toàn trước Boss Room hoặc ngã rẽ quan trọng; liên quan checkpoint/save point.

Tiến trình hội thoại được ghi trong GDD:

| Điều kiện | Nội dung |
|---|---|
| Đầu game | Hướng dẫn Foxy và trao Swift Tail |
| Trước Coral Valley | Cảnh báo mùi cá ươn, thủy triều; chỉ hướng Đông để đánh Cá nóc bụng phệ |
| Có Tide Grapple | Chê bộ lông sạch sẽ của tân binh, thách Foxy dùng móc đu qua rễ cây đước để vào đầm lầy |
| Gợi ý Hỏa/Băng | Manh mối về núi lửa và nghĩa địa băng giá |
| Đặt đủ bốn chìa khóa | Chuyển từ cợt nhả sang hoảng loạn; hội thoại nghiêm túc hé lộ lối bí mật dẫn đến Kraken |

`TBD`: danh tính trước khi bị nguyền, độ xác thực của lời tự nhận, nguồn gốc Swift Tail, vì sao biết về Kraken và Thạch bàn, lý do hoảng loạn, số phận sau giải nguyền.

## 3.3. Silas – NPC thương nhân lang thang

`CANON` — GDD 9.5.

- Cư dân bản địa của Đảo Bí Mật; nhờ sự ranh mãnh mà tránh được sự tha hóa của lời nguyền.
- Ngoại hình ốc mượn hồn khổng lồ, mang một chiếc vỏ là rương kho báu chứa giấy da, chai lọ và Charm phát sáng.
- Thu nhặt vật phẩm, Charm từ những hải tặc đã bỏ mạng, bán lại cho người mới đến.
- Khôn lỏi, thực dụng, tôn thờ kim tiền; không quan tâm Foxy là hải tặc hay hải quân, không màng lời nguyền Kraken.
- Mặc dù có danh xưng thương nhân lang thang, xuất hiện tại các vị trí/căn phòng cố định an toàn, có nhạc nền riêng mang không khí chợ đen; không di chuyển trong gameplay được mô tả.
- Mua vật phẩm rơi từ enemy, bán Charm bị động (6 loại ngẫu nhiên mỗi lượt shop) và Potion; nâng cấp sức chứa Potion theo tiến trình được mô tả. Mục nâng cấp Charm Socket tại Silas có ghi chú "Bỏ", không coi là tính năng chốt.

`TBD`: cách cụ thể tránh lời nguyền; lịch sử sống trên đảo; quan hệ với NPC khác; nguồn gốc từng Charm được thu nhặt.

## 3.4. Master Tortuga – NPC thợ rèn

`CANON` — GDD 6.3.5, 9.6.

- Từng là thợ rèn vũ khí trứ danh của thế giới ngầm.
- Bị đắm tàu và trôi dạt vào đảo; bị Captain Blubberbeard bắt giam trong lúc tìm nhặt kim loại trên bãi biển.
- Bị Blubberbeard nhốt làm tù nhân tại Coral Valley và ép rèn vũ khí cho hắn (`CANON` – cập nhật người dùng).
- Foxy giải cứu Tortuga trên đường khám phá Coral Valley, không còn gắn sự kiện giải cứu với phần thưởng đánh bại Boss (`INFERRED` – người dùng ghi nhầm tên đối tượng giải cứu theo ngữ cảnh, chờ xác nhận).
- Sau khi được giải cứu, Tortuga trở về Castaway Cove theo GDD; thời điểm chuyển về Hub và mở shop so với trận Boss chưa được chốt.
- Rùa biển khổng lồ, da nhăn nheo/nứt nẻ, tay cơ bắp, mai nứt phát ánh đỏ như dung nham, cầm búa rèn đen lớn.
- Lầm lì, ít nói, cộc cằn, có vẻ chậm chạp; đam mê nghề rèn.
- Chế tạo vũ khí từ Blueprint và nguyên liệu; Forge/đổi thuộc tính vũ khí.

`TBD`: lý do giữ được ý thức, nguồn gốc mai phát sáng, lịch sử trong thế giới ngầm và các mối quan hệ khác.

## 3.5. Madame Croak – NPC phù thủy

`CANON` — GDD 6.4.4, 9.3.

- NPC ếch phù thủy, liên quan Misty Swamp.
- Sau khi đánh bại Boss Misty Swamp, Foxy gặp và đưa NPC phù thủy về Hub.
- Vai trò: nâng cấp khả năng sinh tồn của Foxy.

`TBD`: tiểu sử, tính cách, trang phục, sức mạnh, nguồn gốc, hoàn cảnh trước khi gặp Foxy, liệu có bị Seraphina giam giữ hay không, cơ chế nâng cấp cụ thể. Không tự khẳng định Seraphina trực tiếp bắt giam Madame Croak.

---

# 4. World Geography & Regional Lore – Địa lý và vùng đất

## 4.1. Bản đồ tổng quan

`CANON`:

- Castaway Cove là Hub trung tâm.
- Smithy Mountain **phía Bắc** (người dùng xác nhận 05/12/2026).
- Frostwind Graveyard **phía Nam** (người dùng xác nhận 05/12/2026).
- Coral Valley **phía Đông** (hội thoại chỉ hướng trong GDD 9.4.3).
- Misty Swamp **phía Tây là suy luận** từ bố cục Hub & Spoke bốn hướng, chưa được người dùng xác nhận rõ trong phần văn bản đã đọc. Không coi là vị trí địa lý chính thức cho tới khi đối chiếu bản đồ gốc hoặc xác nhận từ người dùng.

Sơ đồ định hướng (không phải bản đồ địa hình, không biểu thị đường đi vật lý):

```text
                     BẮC / NORTH
                    Smithy Mountain
                     Fire / Embers
                           |
TÂY / WEST (?)             |                   ĐÔNG / EAST
Misty Swamp  -------- Castaway Cove --------  Coral Valley
Wood / Flora          Ancient Stone Tablet   Water / Tides
                           |
                   Frostwind Graveyard
                       Wind / Gale
                     NAM / SOUTH
```

## 4.2. Ma trận vùng – Boss – Key – Charm

| Vùng | Vị trí | Nguyên tố | Boss | Ancient Key | Active Charm | NPC sau tiến trình |
|---|---|---|---|---|---|---|
| Castaway Cove | Trung tâm | Không quy định | Không có Boss khu vực | Không có | Swift Tail từ Pico | Hub NPC |
| Smithy Mountain | Bắc | Lửa | Cinderclaw | Ancient Key of Embers | Meteor Strike | Chưa xác định |
| Coral Valley | Đông | Nước | Captain Blubberbeard | Ancient Key of Tides | Tide Grapple | Master Tortuga (giải cứu trong lúc khám phá; xem 3.4) |
| Frostwind Graveyard | Nam | Gió | Borealis | Ancient Key of Gale | Glacial Spikes | Chưa xác định |
| Misty Swamp | Tây (INFERRED) | Mộc | Queen Seraphina | Ancient Key of Flora | Devil Contract | Madame Croak |

## 4.3. Castaway Cove

`CANON` — GDD 6.2.

- Khu vực đầu tiên Foxy đặt chân tới, Hub trung tâm, không có Enemy hoặc environmental hazard gây bất lợi trực tiếp.
- Chủ đề cỏ xanh, hoa và yên bình.
- Nơi nghỉ ngơi, chuẩn bị, thay Charm, nâng cấp, chế tạo, tập trung NPC và quay về sau mỗi Spoke.
- Chứa Ancient Stone Tablet.

`TBD`: lịch sử nơi này, lý do an toàn giữa đảo bị nguyền, nguồn gốc Thạch bàn.

## 4.4. Coral Valley

`CANON` — GDD 6.3.

- Vùng đầu tiên được mở khóa; đại diện nguyên tố Nước.
- Chủ đề bãi biển, cát, san hô, gió, cồn cát và khoảng nước.
- Tidal Shift: thủy triều rút làm lộ đường cát ngầm, khu vực ẩn và một số Enemy; thủy triều dâng làm ngập một số vùng, khiến một số Enemy biến mất và có thể hạ gục Foxy nếu còn đứng tại vùng ngập.
- Wooden Crates: đẩy thùng khi nước rút, dùng thùng nổi khi nước dâng để vượt địa hình; có cơ chế reset thùng.
- Level flow: Entrance → Bãi biển → Tidal Shift → Puzzle thùng gỗ → Combat Area → Checkpoint → Boss Approach → Boss Room.
- Trong quá trình khám phá, Foxy gặp nơi giam Master Tortuga và giải cứu ông (cách hiểu tạm thời từ cập nhật người dùng; xem 3.4). Không coi giải cứu là phần thưởng sau Boss. Vị trí phòng giam trong level flow chưa chốt.
- Đánh bại Blubberbeard: Tides + Tide Grapple + mở ba vùng còn lại.

`TBD`: lịch sử bãi biển, nguồn gốc thùng/rương, căn cứ hải tặc và nhà giam cụ thể.

## 4.5. Misty Swamp

`CANON` — GDD 6.4.

- Nguyên tố Mộc; đầm lầy, sương mù, cây đước, rễ cây, độc tố và không khí u ám.
- Mud: giảm tốc di chuyển, không thể Dash; Fog: hạn chế tầm nhìn, che khuất Enemy, lối đi và khu vực ẩn.
- Tide Grapple có thể dùng vượt rễ cây đước theo gợi ý của Pico.
- Level flow: Entrance → Fog Tutorial → Mud Area → Enemy Ambush → Exploration Area → Checkpoint → Dense Swamp → Boss Approach → Boss Room.
- Đánh bại Seraphina: Flora + Devil Contract + gặp/đưa Madame Croak về Hub.

`TBD`: lịch sử vùng đất, mối quan hệ giữa màn sương địa phương và The Mist Curse, nguồn gốc độc tố, quá khứ Madame Croak.

## 4.6. Smithy Mountain

`CANON` — GDD 6.5 + vị trí người dùng xác nhận.

- **Phía Bắc**, nguyên tố Lửa.
- Chủ đề núi lửa, dung nham, đá bazan, Obsidian, tàn tro, sàn magma, cột hơi nóng.
- Heatstroke: gây sát thương định kỳ ở một số nơi; Lava Shield được mô tả là cách kháng Heatstroke.
- Lava Pool: gây sát thương khi tiếp xúc, chia cắt đường đi, tạo rủi ro trong đấu trường; một số vùng chỉ lộ khói lava khi Foxy đến gần.
- Level flow: Entrance → Heatstroke Introduction → Lava Crossing → Obsidian Maze → Combat Arena → Checkpoint → Boss Approach → Boss Room.
- Đánh bại Cinderclaw: Embers + Meteor Strike.

`TBD`: lịch sử núi lửa, nguồn gốc tên Smithy Mountain, liên hệ với nghề rèn hoặc Tortuga nếu có, nguồn gốc Cinderclaw.

## 4.7. Frostwind Graveyard

`CANON` — GDD 6.6 + vị trí người dùng xác nhận.

- **Phía Nam**, nguyên tố Gió (không tự đổi thành Băng).
- Chủ đề tuyết trắng, núi băng, nghĩa địa cổ, băng trơn và bão tuyết.
- Blizzard: hạn chế tầm nhìn, giảm tốc di chuyển và hồi Stamina; một số Enemy chỉ xuất hiện trong bão tuyết rồi biến mất khi bão kết thúc.
- Ice Slide: trượt theo hướng di chuyển đến hết băng hoặc gặp vật cản; không thực hiện các hành động khác trong lúc trượt.
- Level flow: Entrance → Blizzard Tutorial → Ice Slide Tutorial → Combat Area → Challenge Area → Checkpoint → Boss Approach → Boss Room.
- Đánh bại Borealis: Gale + Glacial Spikes.

`TBD`: nghĩa địa chôn cất ai, nguyên nhân băng giá vĩnh cửu, lịch sử Borealis, cách liên kết nguyên tố Gió với băng và bão tuyết.

## 4.8. Khu vực bí mật cuối game

`CANON`: GDD 6.1.2 đề cập khu vực trung tâm mở sau tiến trình thu thập chìa khóa và Final Boss; 9.4.3 nói Pico hé lộ lối đi bí mật dẫn đến Kraken khi đủ bốn chìa khóa được đặt vào Thạch bàn.

`TBD`: tên, địa hình, bản đồ, thử thách, cấu trúc phong ấn, điều kiện vào và trình tự sự kiện chính xác. Xem C-01.

---
# 5. Boss Lore – Những kẻ gác đền

## 5.1. Quy tắc chung

`CANON` — GDD 7.1.

- Bốn Boss khu vực bị ảnh hưởng bởi The Mist Curse, canh giữ bốn Ancient Key; ngoại hình và sức mạnh mang đặc trưng vùng đất.
- Đánh bại mỗi Boss là cột mốc hoàn thành một vùng, nhận một Ancient Key và Active Charm tương ứng.
- Boss khu vực chỉ bị tiêu diệt một lần, không hồi sinh để farm.
- Trước Boss Room có Safe Room để save, chuẩn bị Charm và vật phẩm.
- Sau khi Boss bị đánh bại, một trụ đá xuất hiện giữa Boss Room để fast travel về Hub.
- Không tự diễn giải "tiêu diệt" thành linh hồn được giải thoát, hồi sinh hoặc chết vĩnh viễn trong lore; số phận sau giải nguyền chưa rõ.

## 5.2. Captain Blubberbeard

`CANON` — GDD 7.2, 9.6.

- Danh xưng: Thuyền trưởng Cá nóc bụng phệ.
- Vùng: Coral Valley (Nước).
- Thân phận trước tha hóa: thuyền trưởng hải tặc đến Đảo Bí Mật tìm kho báu huyền thoại.
- The Mist Curse biến hắn thành cá nóc khổng lồ, kẻ canh giữ Ancient Key of Tides.
- To lớn, vụng về nhưng hung hăng; mũ thuyền trưởng có biểu tượng đầu lâu, bụng phệ, gai nhọn, mỏ neo lớn và thùng rượu chứa thuốc súng.
- Bắt Master Tortuga làm tù nhân, nhốt ông tại Coral Valley để ép rèn vũ khí cho mình.
- Hai phase: ban đầu thiên về những đòn ném thùng thuốc súng và lao bằng bụng; khi nổi giận, phồng lớn và dựng/phóng gai.
- Kỹ năng: Powder Barrel (Phase 2 ghi Power Barrel), Belly Charge, Spiky Inflation.
- Phần thưởng: Ancient Key of Tides, Tide Grapple; mở ba vùng khác. Giải cứu Tortuga là sự kiện khám phá riêng, không mặc định là phần thưởng Boss (xem 3.4).

`TBD`: tên thật hoặc danh tính trước biến đổi, thủy thủ đoàn, thời điểm đến đảo, lý do trở thành kẻ gác đền, động cơ ngoài việc tìm kho báu, số phận sau thất bại.

## 5.3. Queen Seraphina – The Venomous

`CANON` — GDD 7.3.

- Vùng: Misty Swamp (Mộc).
- Trước tha hóa: nữ thuyền trưởng hải tặc đến đảo tìm kho báu huyền thoại.
- Bị The Mist Curse biến thành sinh vật nửa người, nửa rắn; điều khiển độc tố và thực vật đầm lầy.
- Mưu mô, xảo quyệt, khó lường; phục kích và kiểm soát không gian thay vì dựa vào sức mạnh thể chất.
- Ngoại hình: thân trên phụ nữ, thân dưới đuôi rắn dài phủ vảy xanh, mắt rắn, răng nanh tiết độc, trang phục nữ thuyền trưởng cũ rách, tóc rắn kiểu Medusa và dây leo/rễ cây đước.
- Ba phase: đường vân độc phát sáng xanh ở phase 2, đỏ và dấu hiệu tha hóa mạnh hơn ở phase 3.
- Kỹ năng: Venomous Swamp/Mire (cách viết và tên khác nhau trong GDD), Serpent Ambush, Thorn Summoning (triệu hồi dây leo độc, biến mất khi kết thúc trạng thái choáng của Boss).
- Phần thưởng: Ancient Key of Flora, Devil Contract; sau tiến trình này gặp và đưa Madame Croak về Hub.

`TBD`: tiểu sử trước khi đến đảo, thủy thủ đoàn, quan hệ với Madame Croak, nguyên nhân năng lực độc tố và thực vật, nguồn gốc Devil Contract, số phận sau thất bại. Không diễn giải từ tên Queen rằng cô từng trị vì vương quốc.

## 5.4. Cinderclaw – The Molten Tyrant

`CANON` — GDD 7.4.

- Vùng: Smithy Mountain (Bắc, Lửa).
- Cua khổng lồ bị tha hóa bởi The Mist Curse; mai Obsidian với vết nứt đỏ cam như dung nham, hai càng lớn không cân đối.
- Sức mạnh dung nham và địa chấn; thiên về chống chịu, cận chiến, kiểm soát không gian.
- Khi bước sang phase 2, vết nứt phát sáng mạnh và rò dung nham; phase 3 mai nứt lớn hơn, cuồng nộ.
- Canh giữ Ancient Key of Embers; phần thưởng Active Charm Meteor Strike.
- Thiết kế ba phase nhưng chi tiết moveset vẫn Work in progress trong bản GDD đã đọc.

`TBD`: thân phận ban đầu, có từng là thuyền trưởng không, nguồn gốc mai Obsidian, mối quan hệ với Kraken, lịch sử cai quản núi lửa, số phận sau thất bại. Không tự bổ sung tiểu sử cựu thuyền trưởng.

## 5.5. Borealis – The Frostbound

`CANON` — GDD 7.5.

- Vùng: Frostwind Graveyard (Nam, Gió).
- Loài chim cổ đại khổng lồ cấu thành từ băng vĩnh cửu, bị tha hóa bởi The Mist Curse.
- Thân xanh dương, tinh thể trắng/xanh lam, cánh nhiều lớp tinh thể nhọn, mào băng, mắt phát sáng; móng vuốt băng bám trên cột băng.
- Chiến đấu từ xa, thường ngự trên cột băng; triệu hồi bão tuyết và kiểm soát địa hình bằng băng.
- Phase 2 tinh thể phát sáng mạnh, cánh thêm mảnh băng; phase 3 xuất hiện vết nứt phát sáng và hàn khí.
- Canh giữ Ancient Key of Gale; phần thưởng Glacial Spikes.
- Thiết kế ba phase nhưng chi tiết moveset vẫn Work in progress trong bản GDD đã đọc.

`TBD`: nguồn gốc chính xác của loài chim cổ đại, có từng là thuyền trưởng không, quan hệ với nghĩa địa và Kraken, liên hệ Gió/Băng, số phận sau thất bại.

## 5.6. Final Boss

Xem mục 2.4 và C-01. Không có hồ sơ Boss Kraken đầy đủ, moveset, reward hoặc kết cục trận chiến được chốt trong phần GDD đã đọc.

---

# 6. Enemy Lore – Hệ sinh vật và kẻ địch

`CANON` — GDD 2.2.1, Chapter VIII.

Bối cảnh tổng thể giải thích sinh vật trên đảo bị lời nguyền làm tha hóa và hung hăng; thủy thủ đoàn/hải tặc bị biến thành hài cốt. Không có hồ sơ lore riêng cho hầu hết Enemy. Không tự xác định mọi sinh vật đặc biệt (Phantom, Fire Twins, Ice Golem, Barrel...) có nguồn gốc cụ thể giống nhau.

| Vùng | Enemy | Đặc trưng từ GDD |
|---|---|---|
| Coral Valley | Starfish | Sao biển lộ diện khi thủy triều rút; lao vào Foxy, gây sát thương khi tiếp xúc |
| Coral Valley | Crab | Cua biển tuần tra; có thể xuất hiện theo thủy triều; đổi trục di chuyển khi bị đánh |
| Coral Valley | Barrel | Ẩn trong thùng gỗ bình thường, trồi lên bắn đạn |
| Coral Valley | Coral Skeleton | Hài cốt canh gác, sử dụng súng bắn chùm |
| Misty Swamp | Mushroom | Nấm truy đuổi, tự phát nổ gây nhiễm độc |
| Misty Swamp | Venom Vine | Dây leo ẩn dưới đất, trồi lên bắn đạn độc; cũng được Seraphina triệu hồi |
| Misty Swamp | Fireflies | Đom đóm truy đuổi rồi phát nổ; GDD mô tả không thể tiêu diệt trực tiếp |
| Misty Swamp | Misty Skeleton | Hài cốt sử dụng đạn độc |
| Smithy Mountain | Fire Twins | Cặp đốm lửa đỏ cận chiến và vàng bắn xa; một con bị tiêu diệt thì con còn lại hồi đầy máu |
| Smithy Mountain | Lava Slime | Sinh vật dung nham dậm đất, phân tách thành slime nhỏ khi bị tiêu diệt |
| Smithy Mountain | Lava Skeleton | Hài cốt sử dụng rìu chiến, xoay rìu tấn công |
| Frostwind Graveyard | Snowman | Người tuyết đứng yên, bắn cầu tuyết gây chậm |
| Frostwind Graveyard | Ice Golem | Chỉ xuất hiện trong bão tuyết, có khả năng chống chịu và triệu hồi đá băng |
| Frostwind Graveyard | Phantom | Bóng ma tuyết lơ lửng, lao vào Foxy rồi dịch chuyển ra rìa phòng |
| Frostwind Graveyard | Frost Skeleton | Hài cốt xuất hiện trong bão tuyết, sử dụng trượng băng và sóng xung kích |

Tổng: 15 loại Enemy theo danh sách Chapter VIII (4 + 4 + 3 + 4).

## 6.1. Liên hệ cốt truyện quan trọng

- Skeleton là dấu tích trực tiếp của những đoàn thủy thủ và hải tặc từng đến đảo và bị tha hóa. Bốn biến thể mang đặc trưng chiến đấu của từng vùng.
- Các loài sinh vật hung hăng, môi trường nguy hiểm và ma quái thể hiện tình trạng bất thường của đảo.
- Seraphina có thể triệu hồi Venom Vine, phù hợp với năng lực điều khiển thực vật đã nêu trong tiểu sử.
- Các vật phẩm rơi từ Enemy có thể bán cho Silas hoặc dùng chế tạo/rèn vũ khí; cơ chế này hỗ trợ hành trình sinh tồn và tăng tiến sức mạnh.

`TBD`: nguồn gốc từng loài, mức độ tha hóa, danh tính thủy thủ đoàn của Skeleton, bản chất Phantom, lý do Ice Golem/Frost Skeleton gắn với bão tuyết, sự tồn tại của sinh vật sau giải nguyền.

`PROPOSAL`: có thể khai thác Enemy Note/Bestiary hoặc mô tả vật phẩm để kể nguồn gốc từng loài. Đây là hướng phát triển, không phải xác nhận một hệ thống nhật ký đã được mô tả đầy đủ trong GDD nguồn.

---

# 7. Item Lore – Vật phẩm, cổ vật và nguồn sức mạnh

## 7.1. Key Item và vật phẩm gắn trực tiếp với truyện

| Vật phẩm | Trạng thái | Vai trò |
|---|---|---|
| Mảnh hải đồ rách nát gia truyền | CANON | Dẫn Foxy đến Đảo Bí Mật |
| Dao găm gia truyền | CANON | Vũ khí cơ bản còn sót lại sau vụ đắm tàu |
| Mũ hải tặc | CANON | Trang bị còn lại sau vụ đắm tàu, gắn hình tượng nhân vật |
| Ancient Key of Tides | CANON | Chìa khóa Nước, Blubberbeard canh giữ |
| Ancient Key of Flora | CANON | Chìa khóa Mộc, Seraphina canh giữ |
| Ancient Key of Embers | CANON | Chìa khóa Lửa, Cinderclaw canh giữ |
| Ancient Key of Gale | CANON | Chìa khóa Gió, Borealis canh giữ |
| Eye of the Ocean | CANON | Kho báu thật sự và nguồn năng lượng của đại dương |

Mảnh hải đồ, dao găm và mũ là vật phẩm có ý nghĩa trong cốt truyện; GDD không nhất thiết phân loại chúng đều là Quest/Key Item trong dữ liệu Inventory. Eye of the Ocean cũng chưa được xác nhận là item có thể nhặt/trang bị.

## 7.2. Bốn Ancient Key

`CANON`: bốn chiếc chìa khóa đại diện cho Nước, Mộc, Lửa, Gió; thu được sau khi vượt qua Boss tương ứng; đặt đủ vào Ancient Stone Tablet để kích hoạt sự kiện cuối game. Theo GDD 9.7, Ancient Key/Key Item được lưu dưới dạng cờ tiến trình, không tiêu thụ hoặc bán như nguyên liệu thường.

`TBD`: ai tạo chìa khóa, hình dạng, tuổi đời, nguồn năng lượng, lý do có bốn nguyên tố, chức năng ban đầu của chúng, nguyên nhân Boss canh giữ và điều gì xảy ra với chìa khóa sau khi đặt vào Thạch bàn.

## 7.3. Charm gắn với tiến trình

| Charm | Nguồn | Khả năng / vai trò |
|---|---|---|
| Swift Tail | Pico | Mở Dash và hướng dẫn đầu game |
| Tide Grapple | Blubberbeard | Bắn móc neo, kéo Enemy nhỏ hoặc kéo Foxy về mục tiêu lớn/địa hình; mở đường tới khu vực ẩn |
| Devil Contract | Seraphina | Tiêu hao toàn bộ Stamina hiện có để tăng mạnh các chỉ số (trừ HP) trong thời gian ngắn; Stamina không hồi trong thời gian hiệu lực |
| Meteor Strike | Cinderclaw | Triệu hồi thiên thạch, sát thương diện rộng và vùng bleeding theo GDD |
| Glacial Spikes | Borealis | Triệu hồi chông băng gây sát thương và choáng |

`CANON` — GDD Chapter IV, IX: Charm chủ động cấp kỹ năng; Charm bị động thay đổi chỉ số hoặc kích hoạt theo điều kiện. Charm có thể nhận từ Boss hoặc mua NPC. Một số Charm Silas bán là vật phẩm của các hải tặc đã bỏ mạng. Người chơi thay Charm ở nơi an toàn.

`TBD`: ai tạo Charm, sức mạnh bắt nguồn từ đâu, liệu Charm Boss là sức mạnh bị tách ra khỏi Boss hay vật phẩm có sẵn, ý nghĩa của Devil Contract, Swift Tail và quan hệ giữa Charm với lời nguyền. Không suy diễn một giao kèo với quỷ từ tên Devil Contract.

## 7.4. Công trình và dấu tích

| Công trình / yếu tố | Nội dung |
|---|---|
| Ancient Stone Tablet | Thạch bàn trung tâm tại Hub, tiếp nhận bốn Ancient Key |
| Trụ đá dịch chuyển | Xuất hiện giữa Boss Room sau khi đánh bại Boss, dùng fast travel về Hub |
| Nghĩa địa cổ | Bối cảnh tại Frostwind Graveyard; chưa có lịch sử riêng |
| Rương kho báu | Phần thưởng khám phá; một số khu vực nhỏ/ẩn chứa rương hoặc Blueprint |
| Thùng gỗ | Vật thể giải đố môi trường Coral Valley |
| Hài cốt hải tặc | Dấu tích của những đoàn thủy thủ từng bị nguyền |
| Nơi giam Tortuga | CANON: nằm tại Coral Valley, nơi Blubberbeard nhốt Tortuga để ép rèn vũ khí; vị trí phòng và cấu trúc nhà giam cụ thể chưa chốt |

`PROPOSAL`: dùng các công trình và dấu tích cho Environmental Storytelling; bổ sung nhật ký hải tặc, bia đá, Enemy Note, mô tả cổ vật hoặc hội thoại để hé lộ lịch sử. Không mặc định chúng đã tồn tại trong bản GDD này.

## 7.5. Gameplay system liên quan gián tiếp tới lore

- Gold: phương tiện trao đổi với NPC; bán chiến lợi phẩm, thu từ Enemy/rương; Silas thực dụng và coi trọng Gold.
- Blueprint: mở khóa chế tạo vũ khí, có thể tìm ở vùng ẩn; Master Tortuga hiện thực hóa thông qua nghề rèn. Nguồn gốc của từng bản thiết kế chưa chốt.
- Forge: Master Tortuga thay đổi thuộc tính vũ khí. Không có xác nhận đây là phép thuật của lời nguyền.
- Chaos Point (CP): tích lũy qua gây sát thương bằng đòn thường và kích hoạt kỹ năng vũ khí khi đầy. Chưa có lore giải thích bản chất Chaos.
- Potion/HP/SP: hỗ trợ sinh tồn. Madame Croak là NPC định hướng nâng cấp sinh tồn; chi tiết quyền sở hữu các chức năng chưa hoàn chỉnh.
- Các nhóm Item trong GDD: Consumable, Ammunition, Material, Unlock/Equipment, Quest/Key Item; Gold hiển thị riêng. Ancient Key và vật phẩm nhiệm vụ không được bán/tiêu thụ như Material.

---

# 8. Story Progression – Diễn biến cốt truyện

## 8.1. Trước thời điểm bắt đầu game

- [CANON] Kraken giáng The Mist Curse xuống đảo nhiều thế kỷ trước; sinh vật bị tha hóa.
- [CANON] Truyền thuyết về kho báu của Captain Silverfur thu hút các nhà thám hiểm và hải tặc. Không có mốc xác định truyền thuyết/Silverfur xuất hiện trước hay sau lời nguyền.
- [CANON] Những đoàn hải tặc từng đến đảo bị biến thành hài cốt; Blubberbeard và Seraphina trở thành kẻ gác đền.
- [CANON] Pico bị mắc kẹt trong hình hài con vẹt; thời điểm và thân phận thực sự chưa xác định.
- [CANON] Tortuga đắm tàu, bị Blubberbeard bắt giam và ép rèn vũ khí trước khi Foxy giải cứu.
- [CANON] Silas thu nhặt tài sản của những người đã bỏ mạng trên đảo.

## 8.2. Opening – Khởi đầu

1. Foxy sở hữu mảnh hải đồ gia truyền hướng tới đảo chứa kho báu huyền thoại.
2. Với tính tò mò và háo thắng, Foxy ra khơi cùng trang bị quý giá.
3. Cơn bão bí ẩn và cột nước xoáy ma thuật phá hủy tàu.
4. Foxy thoát nạn, trôi dạt vào bờ biển với mũ hải tặc và dao găm gia truyền.
5. Foxy gặp Pico, nhận Swift Tail và bắt đầu hành trình tại Castaway Cove.

## 8.3. Chặng Coral Valley – Tiến trình bắt buộc

1. Pico chỉ hướng Đông và cảnh báo thủy triều.
2. Foxy khám phá Coral Valley, vượt qua thủy triều, puzzle thùng gỗ và các cuộc chiến.
3. Giải cứu Master Tortuga trong quá trình khám phá Coral Valley (cách hiểu tạm thời từ cập nhật người dùng; xem 3.4). Cơ chế giải cứu, vị trí phòng giam, thời điểm trở về Hub và mở shop chưa chốt.
4. Đánh bại Captain Blubberbeard.
5. Nhận Ancient Key of Tides và Tide Grapple.
6. Mở khóa Misty Swamp, Smithy Mountain và Frostwind Graveyard.

## 8.4. Chặng bán mở – Ba vùng còn lại

Người chơi tự lựa chọn thứ tự. Các nâng cấp hoặc Charm từ một vùng có thể khiến vùng khác thuận lợi hơn, nhưng không được tự biến thành yêu cầu hoàn thành tuyến tính.

- Misty Swamp: sử dụng khả năng vượt địa hình khi cần, vượt sương mù/bùn lầy/độc tố, đánh bại Seraphina, nhận Flora và Devil Contract, đưa Madame Croak về Hub.
- Smithy Mountain: vượt núi lửa, Heatstroke và Lava Pool, đánh bại Cinderclaw, nhận Embers và Meteor Strike.
- Frostwind Graveyard: vượt bão tuyết, Ice Slide và các Enemy băng giá, đánh bại Borealis, nhận Gale và Glacial Spikes.
- Sau mỗi Boss: có trụ đá fast travel về Hub; người chơi có thể nghỉ ngơi, mua bán, chế tạo và chuẩn bị vùng tiếp theo.

## 8.5. Endgame – Hai mô tả hiện có cần thống nhất

`CONFLICT` — xem C-01.

**Mô tả A (GDD 2.2.3):**

- Foxy thu đủ bốn Ancient Key và cắm vào Thạch bàn trung tâm.
- Cutscene xuất hiện và là hồi kết của game.
- Twist: kho báu của Silverfur không phải vàng bạc mà là Eye of the Ocean, nguồn năng lượng duy trì đại dương và thứ Kraken tìm kiếm.
- Eye of the Ocean xuất hiện, đẩy lùi The Mist Curse; lời nguyền tan biến.
- Foxy trở thành người giám hộ đảo và tiếp tục ra khơi trên hành trình trở thành Vua Cướp biển.

**Mô tả B (GDD 6.1.2 và 9.4.3):**

- Thu thập chìa khóa, quay về Hub, mở khóa khu vực trung tâm và tiến tới Final Boss.
- Khi cắm đủ bốn chìa khóa, Pico từ cợt nhả chuyển sang hoảng loạn.
- Hội thoại nghiêm túc hé lộ lối đi bí mật dẫn đến Kraken.

Không có xác nhận thứ tự giữa Final Boss, Eye of the Ocean và cutscene cuối, hoặc hình thức cuộc chiến. Không hợp nhất hai mô tả thành một kết thúc chính thức khi chưa được duyệt.

## 8.6. Sơ đồ tiến trình

```mermaid
flowchart TD
    A[Hải đồ gia truyền và truyền thuyết Silverfur] --> B[Ra khơi đến Đảo Bí Mật]
    B --> C[Bão bí ẩn và đắm tàu]
    C --> D[Castaway Cove: gặp Pico và nhận Swift Tail]
    D --> R[Coral Valley: khám phá và giải cứu Tortuga]
    R --> E[Đánh bại Blubberbeard]
    E --> F[Tides + Tide Grapple]
    F --> G[Ba vùng còn lại mở đồng thời]
    G --> H[Misty Swamp: Flora + Devil Contract + Madame Croak]
    G --> I[Smithy Mountain: Embers + Meteor Strike]
    G --> J[Frostwind Graveyard: Gale + Glacial Spikes]
    H --> K[Điều kiện: đủ cả 4 Ancient Key]
    I --> K
    J --> K
    F --> K
    K --> L[Đặt đủ chìa khóa vào Ancient Stone Tablet]
    L --> M[Chapter II: cutscene và Eye of the Ocean]
    L --> N[Chapter VI/IX: Pico hé lộ lối bí mật tới Kraken]
    N --> O[Final Boss được đề cập - chưa đặc tả]
    M --> P[Giải nguyền và Foxy tiếp tục ra khơi]
```

Ghi chú: các nhánh vùng biểu thị lựa chọn thứ tự, không phải có thể bỏ qua vùng. Node điều kiện phải kiểm tra đủ bốn key. Hai nhánh endgame là hai mô tả chưa thống nhất, không phải hai ending đã được thiết kế.

---

# 9. Relationship Map – Mối liên hệ giữa nhân vật và thực thể

| Thực thể A | Quan hệ đã biết | Thực thể B | Trạng thái |
|---|---|---|---|
| Kraken | Giáng xuống | The Mist Curse | CANON |
| Kraken | Tìm kiếm | Eye of the Ocean | CANON |
| The Mist Curse | Tha hóa | Sinh vật, thủy thủ, hải tặc, Boss | CANON (bối cảnh chung) |
| The Mist Curse | Khiến mắc kẹt trong hình hài vẹt | Pico | CANON (lời tự nhận trong tiểu sử) |
| Captain Silverfur | Kho báu huyền thoại được tiết lộ là | Eye of the Ocean | CANON |
| Mảnh hải đồ | Dẫn đến | The Isle of Secrets | CANON |
| Pico | Hướng dẫn và dẫn đường | Foxy | CANON |
| Pico | Trao | Swift Tail | CANON |
| Pico | Biết lối đi bí mật dẫn tới | Kraken | CANON |
| Blubberbeard | Giam giữ, ép rèn vũ khí | Master Tortuga | CANON |
| Foxy | Giải cứu trong lúc khám phá Coral Valley | Master Tortuga | INFERRED về tên đối tượng trong cập nhật mới; GDD xác nhận Foxy giải cứu Tortuga |
| Foxy | Gặp và đưa về Hub sau Boss đầm lầy | Madame Croak | CANON |
| Silas | Thu nhặt tài sản | Hải tặc đã bỏ mạng | CANON |
| Silas | Mua bán vật phẩm với | Foxy | CANON |
| Master Tortuga | Chế tạo và Forge | Vũ khí của Foxy | CANON |
| Seraphina | Điều khiển, triệu hồi | Thực vật / Venom Vine | CANON |
| Bốn Boss | Canh giữ | Bốn Ancient Key tương ứng | CANON |
| Bốn Ancient Key | Kích hoạt | Ancient Stone Tablet | CANON |
| Eye of the Ocean | Đẩy lùi | The Mist Curse | CANON |
| Foxy | Trở thành người giám hộ trong hồi kết | The Isle of Secrets | CANON theo GDD 2.2.3 |

```mermaid
flowchart LR
    Kraken -->|Giáng lời nguyền| Curse[The Mist Curse]
    Kraken -->|Tìm kiếm| Eye[Eye of the Ocean]
    Silverfur[Captain Silverfur] -->|Kho báu huyền thoại| Eye
    Curse -->|Tha hóa| Enemies[Sinh vật và hải tặc]
    Curse -->|Tha hóa| Guardians[Bốn kẻ gác đền]
    Guardians -->|Canh giữ| Keys[Bốn Ancient Key]
    Foxy -->|Thu thập| Keys
    Keys -->|Kích hoạt| Tablet[Ancient Stone Tablet]
    Pico -->|Dẫn đường| Foxy
    Pico -->|Biết lối bí mật| Kraken
    Blubberbeard -->|Giam giữ| Tortuga[Master Tortuga]
    Foxy -->|Giải cứu| Tortuga
    Eye -->|Đẩy lùi| Curse
```

Không có bằng chứng xác nhận quan hệ huyết thống Foxy–Silverfur, Pico–Silverfur, Seraphina–Madame Croak hoặc quan hệ chủ tớ giữa Kraken với các Boss ngoài tác động lời nguyền và chức năng canh giữ.

---
# 10. Conflict Register – Các điểm chưa nhất quán

| ID | Vấn đề | Nội dung và quy tắc xử lý |
|---|---|---|
| C-01 | Hồi kết và Final Boss | Chapter II: đặt đủ chìa khóa dẫn thẳng đến cutscene kết thúc; Chapter VI/IX: mở khu vực trung tâm và lối đi tới Kraken. Giữ cả hai mô tả, chờ chốt thứ tự. |
| C-02 | Nguồn gốc Boss | Chapter II nói thuyền trưởng bị biến thành kẻ gác đền; Chapter VII chỉ xác nhận tiểu sử cựu thuyền trưởng cho Blubberbeard và Seraphina. Cinderclaw/Borealis chưa xác nhận. |
| C-03 | Nguyên tố Gió và Băng | Frostwind Graveyard thuộc Gió, nhưng Boss và Charm thiên về Băng. Không đổi nguyên tố; cần lý giải kết nối. |
| C-04 | Quy luật lời nguyền | Truyền thuyết không ai trở về, nhiều người bị tha hóa, nhưng một số NPC và Foxy vẫn giữ ý thức. Đây là khoảng trống về điều kiện lời nguyền chứ không nhất thiết là mâu thuẫn logic. |
| C-05 | Tên gọi không nhất quán | GDD có The Mist Curse/Misty Curse, Eye/Eyes of the Ocean, Ancient Key of Gale/Ancient of Gale. Dùng tên chuẩn tại mục 12 trong tài liệu này; không tự đổi identifier trong code. |
| C-06 | Dash đầu game | Chapter III gọi Dash là kỹ năng nội tại nhận đầu game; Chapter IX nói Pico trao Swift Tail để mở Dash. Có thể tương thích nếu mở trong tutorial, nhưng cần xác nhận cách triển khai. |
| C-07 | NPC giải cứu và shop | GDD nói một số NPC sau giải cứu sẽ về Hub, Silas xuất hiện tại vị trí cố định rải rác trên đảo. Không mặc định Silas cần giải cứu hoặc chuyển về Hub. |
| C-08 | Sơ đồ địa lý cũ | ĐÃ SỬA theo người dùng 05/12/2026: Smithy Mountain phía Bắc, Frostwind Graveyard phía Nam. Coral Valley phía Đông theo hội thoại GDD. Misty Swamp phía Tây vẫn là INFERRED từ phần văn bản. |
| C-09 | Nâng cấp Charm Socket | GDD mô tả mở rộng socket, nhưng ghi chú tại shop Silas là "Bỏ". Không tự quy định NPC nào thực hiện chức năng này. |
| C-11 | Thời điểm giải cứu Tortuga | GDD cũ: sau khi đánh bại Blubberbeard. Cập nhật người dùng: giải cứu trên đường khám phá Coral Valley, nhưng câu ghi đối tượng là Captain Blubberbeard. Tạm hiểu là Tortuga vì ông là tù nhân; không mặc định Boss cần bị đánh bại trước. Chờ xác nhận tên đối tượng và thời điểm Tortuga về Hub. |
| C-10 | Tên kỹ năng Boss | Powder Barrel/Power Barrel; Venmous Swamp/Venomous Mire. Có thể là tên khác nhau giữa phase hoặc lỗi đánh máy. Cần kiểm tra trước khi sửa identifier. |

---

# 11. Open Questions – Các vấn đề cần phát triển cốt truyện

Tất cả các câu hỏi sau là `TBD`, không phải nội dung cốt truyện đã xác định.

| ID | Chủ đề | Câu hỏi cần giải quyết |
|---|---|---|
| Q-01 | Kraken | Kraken đến từ đâu? Tại sao được gọi là Tà thần? |
| Q-02 | The Mist Curse | Tại sao Kraken giáng lời nguyền xuống đảo? |
| Q-03 | Động cơ phản diện | Kraken muốn làm gì với Eye of the Ocean? |
| Q-04 | Captain Silverfur | Tiểu sử, thời đại, sức mạnh, số phận, lý do cất giấu kho báu? |
| Q-05 | Eye of the Ocean | Nguồn gốc, hình dạng, giới hạn, cách vận hành và lý do giải được lời nguyền? |
| Q-06 | Ancient Key | Ai tạo ra bốn chìa khóa? Tại sao chúng đại diện cho bốn nguyên tố? |
| Q-07 | Ancient Stone Tablet | Ai xây dựng? Là phong ấn, cơ chế mở khóa hay cả hai? |
| Q-08 | Hải đồ | Foxy thừa hưởng từ ai? Có liên hệ gì với Silverfur? |
| Q-09 | Dao găm | Có ý nghĩa gia truyền đặc biệt ngoài vai trò vũ khí khởi đầu không? |
| Q-10 | Pico | Danh tính thật trước lời nguyền? Vì sao biết lối tới Kraken? |
| Q-11 | Pico endgame | Vì sao hoảng loạn khi Thạch bàn được kích hoạt? |
| Q-12 | Silas | Làm thế nào tránh tha hóa? |
| Q-13 | Tortuga | Vì sao vẫn giữ ý thức? Nguồn gốc mai nứt đỏ? |
| Q-14 | Madame Croak | Tiểu sử, tính cách, phép thuật, vai trò cụ thể và hoàn cảnh ở đầm lầy? |
| Q-15 | Cinderclaw | Từng là thuyền trưởng hay sinh vật bản địa? |
| Q-16 | Borealis | Là loài chim cổ đại nguyên bản hay hình dạng biến đổi của một thuyền trưởng? |
| Q-17 | Guardians | Vì sao các Boss phải canh giữ Ancient Key? Tự nguyện hay bị ép buộc? |
| Q-18 | Castaway Cove | Vì sao an toàn giữa hòn đảo bị nguyền? |
| Q-19 | Charm | Ai tạo Charm, nguồn gốc sức mạnh và liên hệ với Boss? |
| Q-20 | Chaos Point | Có liên quan lời nguyền/Kraken hay chỉ là tài nguyên combat? |
| Q-21 | Frostwind Graveyard | Ai được chôn tại nghĩa địa, vì sao vùng đất bị băng giá? |
| Q-22 | Đắm tàu | Cơn bão do lời nguyền, hiện tượng tự nhiên hay Kraken trực tiếp tạo ra? |
| Q-23 | Character arc | Sự chuyển biến từ tìm kho báu sang giải cứu đảo của Foxy diễn ra thế nào? |
| Q-24 | Final Boss | Cuộc đối đầu với Kraken có diễn ra không, diễn ra thế nào và nằm ở đâu trong endgame? |
| Q-25 | Hậu quả giải nguyền | Sinh vật, Skeleton, Boss và Pico sẽ ra sao khi lời nguyền tan biến? |
| Q-26 | Hồi kết Foxy | Làm sao Foxy vừa là người giám hộ đảo vừa tiếp tục ra khơi? |
| Q-27 | Địa lý | Xác nhận chính thức hướng Tây của Misty Swamp và vị trí/lối vào từng vùng trên bản đồ gốc. |
| Q-28 | Wind/Ice | Giải thích vì sao nguyên tố Gió biểu hiện thông qua bão tuyết, băng giá và sức mạnh Borealis. |
| Q-29 | Vật phẩm kể chuyện | Có dùng Enemy Note, nhật ký Boss, bia đá hay cơ chế khác để truyền tải Lore không? |

## 11.1. Thứ tự ưu tiên đề xuất

`PROPOSAL`:

1. Chốt mối quan hệ giữa Kraken, Captain Silverfur, Eye of the Ocean và lời nguyền.
2. Chốt danh tính, động cơ, vai trò của Pico trong quá khứ và endgame.
3. Chốt nguồn gốc Ancient Key/Thạch bàn và lý do các Boss canh giữ.
4. Chốt trình tự cuối game và kết cục của lời nguyền.
5. Viết character arc của Foxy để kết nối mục tiêu cá nhân với giải cứu hòn đảo.
6. Hoàn thiện tiểu sử Boss, NPC và Regional Lore; sau đó phát triển Enemy/Item Lore và Environmental Storytelling.

Các ưu tiên này là gợi ý tổ chức công việc, không phải quyết định nội dung mới.

---

# 12. Glossary – Tên chuẩn và cách dùng

Sử dụng tên dưới đây trong văn bản mới để đảm bảo đồng nhất. Tên chuẩn được chọn theo cách viết chính trong hồ sơ GDD; không tự đổi tên asset, class, item ID hay enum trong dự án.

| Tên chuẩn | Nghĩa / ghi chú |
|---|---|
| Foxy Pirate: The Isle of Secrets | Tên game |
| The Isle of Secrets | Đảo Bí Mật |
| The Mist Curse | Lời nguyền sương mù; tránh biến thể Misty Curse |
| Kraken | Tà thần |
| Captain Silverfur | Vua Cướp biển Râu Bạc |
| Eye of the Ocean | Kho báu thật sự; không dùng Eyes of the Ocean |
| Castaway Cove | Hub trung tâm |
| Coral Valley | Vùng Nước, phía Đông |
| Misty Swamp | Vùng Mộc, hướng Tây chưa chốt |
| Smithy Mountain | Vùng Lửa, phía Bắc; không dùng Smithy Moutain |
| Frostwind Graveyard | Vùng Gió, phía Nam |
| Ancient Stone Tablet | Thạch bàn cổ đại |
| Captain Blubberbeard | Boss Nước |
| Queen Seraphina, the Venomous | Boss Mộc |
| Cinderclaw, the Molten Tyrant | Boss Lửa |
| Borealis, the Frostbound | Boss Gió |
| Ancient Key of Tides | Chìa khóa Nước |
| Ancient Key of Flora | Chìa khóa Mộc |
| Ancient Key of Embers | Chìa khóa Lửa; dùng Embers theo GDD nguồn |
| Ancient Key of Gale | Chìa khóa Gió; không dùng Ancient of Gale |
| Pico | NPC hướng dẫn |
| Silas | NPC thương nhân |
| Master Tortuga | NPC thợ rèn |
| Madame Croak | NPC phù thủy |
| Swift Tail | Mở khóa Dash |
| Tide Grapple | Charm móc neo |
| Devil Contract | Charm gia tăng sức mạnh |
| Meteor Strike | Charm thiên thạch |
| Glacial Spikes | Charm chông băng |
| Chaos Point (CP) | Tài nguyên combat, chưa có lore |

---

# 13. Agent Implementation Guide – Hướng dẫn triển khai

## 13.1. Các invariant cần giữ nguyên

- Bắc = Smithy Mountain = Lửa = Cinderclaw = Ancient Key of Embers = Meteor Strike.
- Nam = Frostwind Graveyard = Gió = Borealis = Ancient Key of Gale = Glacial Spikes.
- Đông = Coral Valley = Nước = Captain Blubberbeard = Ancient Key of Tides = Tide Grapple = Master Tortuga.
- Misty Swamp = Mộc = Queen Seraphina = Ancient Key of Flora = Devil Contract = Madame Croak. Hướng Tây chưa xác nhận trực tiếp.
- Trung tâm = Castaway Cove = Ancient Stone Tablet.
- Coral Valley đi trước; ba vùng còn lại mở đồng thời.
- Tortuga bị Blubberbeard giam tại Coral Valley; tách sự kiện giải cứu khỏi sự kiện đánh bại Boss. Không tự đặt điều kiện bắt buộc đánh bại Boss để giải cứu, hoặc tự chốt thời điểm mở shop (xem 3.4, C-11).
- Boss khu vực không hồi sinh để farm.
- Cần đủ bốn Ancient Key khác nhau để kích hoạt Thạch bàn, không chỉ kiểm tra tổng số lượng vật phẩm bất kỳ.
- Key Item không được bán như Material thông thường.
- Endgame chưa chốt: không cứng hóa lựa chọn C-01 nếu nhiệm vụ không cung cấp quyết định.

## 13.2. Dữ liệu tiến trình tham chiếu

`PROPOSAL` — Ví dụ cấu trúc dữ liệu trung lập engine; tên bên dưới là identifier minh họa, KHÔNG phải tên class/field đã tồn tại trong dự án. Nếu chỉnh sửa code, ưu tiên identifier và kiến trúc thực tế của repository.

```yaml
regions:
  castaway_cove:
    direction: center
    role: hub
    landmark: Ancient Stone Tablet
  coral_valley:
    direction: east
    element: water
    boss: Captain Blubberbeard
    ancient_key: Ancient Key of Tides
    reward_charm: Tide Grapple
    rescue_npc: Master Tortuga
    rescue_location: coral_valley
    rescue_timing: during_exploration
    rescue_target_status: inferred_pending_confirmation
    npc_hub_arrival_timing: tbd
    blacksmith_unlock_timing: tbd
    initially_available: true
  misty_swamp:
    direction: west
    direction_status: inferred
    element: wood
    boss: Queen Seraphina, the Venomous
    ancient_key: Ancient Key of Flora
    reward_charm: Devil Contract
    npc_after_completion: Madame Croak
    unlock_after: coral_valley
  smithy_mountain:
    direction: north
    direction_status: user_confirmed
    element: fire
    boss: Cinderclaw, the Molten Tyrant
    ancient_key: Ancient Key of Embers
    reward_charm: Meteor Strike
    unlock_after: coral_valley
  frostwind_graveyard:
    direction: south
    direction_status: user_confirmed
    element: wind
    boss: Borealis, the Frostbound
    ancient_key: Ancient Key of Gale
    reward_charm: Glacial Spikes
    unlock_after: coral_valley
endgame:
  trigger: all_four_unique_ancient_keys_placed
  sequence_status: unresolved_conflict
  final_boss_candidate: Kraken
```

Lưu ý: `unlock_after: coral_valley` biểu thị hoàn thành tiến trình Coral Valley, không khẳng định cụ thể event nào trong game code hiện tại kích hoạt điều kiện. Khi sử dụng YAML cho runtime thật, không biến `direction_status: inferred` hoặc `final_boss_candidate` thành dữ liệu canon mà không xử lý các trạng thái đó.

## 13.3. Khi viết nội dung

- Hội thoại: bảo toàn tính cách đã biết; Pico cợt nhả nhưng quan tâm, Silas thực dụng, Tortuga ít nói; không gán tính cách cụ thể cho Madame Croak khi chưa được chốt.
- Item description: ngắn gọn, đúng nguồn và chức năng; phân biệt nguồn gameplay với nguồn gốc lore.
- Quest: gắn mục tiêu với tiến trình vùng, Key, NPC và các điều kiện mở khóa đã xác nhận. Nhiệm vụ mới phải được đánh dấu là đề xuất.
- Boss/Enemy: không mâu thuẫn chủng loài, nguyên tố, bối cảnh và ngoại hình hiện có; không đổi Cinderclaw thành sinh vật khác, không đổi Borealis thành Boss Lửa.
- Level: tôn trọng hướng địa lý; không thêm điều kiện bắt buộc giữa ba vùng bán mở nếu chưa được yêu cầu.
- Cutscene: có thể phát triển phần mở màn từ dữ kiện đã có; phần endgame cần ghi rõ giả định vì GDD mâu thuẫn.
- Art/asset: dựa trên đặc trưng vùng và hồ sơ nhân vật. Kiểm tra tài liệu art direction hiện hành nếu nhiệm vụ yêu cầu phong cách đồ họa cụ thể; tài liệu Narrative này không thay thế art bible.

## 13.4. Kiểm tra trước khi trả kết quả

- [ ] Đọc và tôn trọng thông tin CANON.
- [ ] Không sử dụng sơ đồ địa lý đã bị sửa (Bắc/Nam).
- [ ] Tên vùng, Boss, Key, Charm khớp với ma trận mục 4.2.
- [ ] Không trình bày INFERRED/TBD/PROPOSAL thành dữ kiện chính thức.
- [ ] Không làm sai cấu trúc tiến trình bán mở sau Coral Valley.
- [ ] Không tự giải quyết C-01 hoặc C-02 mà không ghi rõ quyết định.
- [ ] Không tự đồng nhất Pico với Silverfur.
- [ ] Không thêm tên hoặc nguồn sức mạnh lore thiếu căn cứ.
- [ ] Kiểm tra các reference/identifier có sẵn nếu triển khai code.
- [ ] Báo cáo các thay đổi, giả định và phần còn chưa chốt có liên quan nhiệm vụ.

---

# 14. Narrative Development Checklist

Checklist dùng để theo dõi việc hoàn thiện một Narrative Design riêng; ô chưa đánh dấu không có nghĩa nội dung hoàn toàn chưa tồn tại. Một số mục đã có khung, cần bổ sung và duyệt.

## World Lore

- [ ] Lịch sử Đảo Bí Mật
- [ ] Nguồn gốc và mục tiêu Kraken
- [ ] Nguồn gốc The Mist Curse
- [ ] Quy luật tha hóa và kháng lời nguyền
- [ ] Truyền thuyết Captain Silverfur
- [ ] Nguồn gốc Eye of the Ocean
- [ ] Nguồn gốc Ancient Key và Thạch bàn

## Character Lore

- [ ] Foxy
- [ ] Pico
- [ ] Captain Silverfur
- [ ] Kraken
- [ ] Silas
- [ ] Master Tortuga
- [ ] Madame Croak
- [ ] Captain Blubberbeard
- [ ] Queen Seraphina
- [ ] Cinderclaw
- [ ] Borealis

## Regional Lore

- [ ] Castaway Cove
- [ ] Coral Valley
- [ ] Misty Swamp
- [ ] Smithy Mountain (Bắc)
- [ ] Frostwind Graveyard (Nam)
- [ ] Khu vực bí mật dẫn đến Kraken

## Item & Enemy Lore

- [ ] Vật phẩm gia truyền của Foxy
- [ ] Bốn Ancient Key
- [ ] Nguồn gốc các Charm
- [ ] Tiểu sử các nhóm Enemy
- [ ] Cổ vật và công trình trên đảo
- [ ] Vật phẩm chứa thông tin cốt truyện (nếu được duyệt)

## Story Progression

- [ ] Opening Cutscene
- [ ] Foxy gặp Pico
- [ ] Hành trình tại Coral Valley
- [ ] Giải cứu/đưa NPC về Hub
- [ ] Cốt truyện tại ba vùng còn lại
- [ ] Kích hoạt Ancient Stone Tablet
- [ ] Bí mật của Pico
- [ ] Cuộc đối đầu với Kraken (chờ xác nhận)
- [ ] Plot Twist – Eye of the Ocean
- [ ] Ending Cutscene

---

# 15. Source Map – Vị trí nội dung trong GDD

| Nguồn | Nội dung tham chiếu |
|---|---|
| Chapter I, 1.1–1.2 | Tổng quan game, theme, design pillars |
| Chapter II, 2.1–2.2 | World building, Foxy, lời nguyền, Captain Silverfur, Eye of the Ocean, hồi kết |
| Chapter III, 3.1–3.4 | Chỉ số, di chuyển, Dash, Chaos Point, vũ khí khởi đầu |
| Chapter IV, 4.1–4.3 | Charm, bốn Active Charm do Boss rơi |
| Chapter V | Blueprint và Forge |
| Chapter VI, 6.1–6.6 | Hub & Spoke, tiến trình, 5 vùng, environmental gimmick, phần thưởng |
| Chapter VII, 7.1–7.5 | Boss khu vực, ngoại hình, tiểu sử, kỹ năng và phần thưởng |
| Chapter VIII, 8.1–8.4 | 15 loại Enemy theo vùng |
| Chapter IX, 9.1–9.7 | Kinh tế, NPC, hội thoại Pico, Tortuga, Silas, Item/Inventory |
| Người dùng, 05/12/2026 | Smithy Mountain phía Bắc, Frostwind Graveyard phía Nam |
| Cập nhật người dùng về Tortuga | Bị giam tại Coral Valley để rèn vũ khí; giải cứu trong lúc khám phá (tên đối tượng giải cứu cần xác nhận; xem C-11) |

Ghi chú: mục lục Chapter IX trong GDD có thể đánh số 8.x, nhưng phần nội dung thực tế dùng 9.x; tài liệu này dẫn theo nội dung thực tế. Phần Chapter X UI/UX vẫn Work in progress và không bổ sung lore cụ thể trong bản đã đọc. Các sơ đồ, mã tham chiếu C/Q, YAML, checklist, quy ước nhãn và hướng dẫn Agent là cấu trúc tổng hợp thêm, không phải dữ liệu được nhóm xác nhận trong GDD.

**Kết thúc tài liệu.**
