# FOXY PIRATE: THE ISLE OF SECRETS — Narrative Bible & Agent Context

> Đồng bộ cốt truyện, Foxy và NPC theo bản GDD chủ dự án gửi ngày 08/12/2026 (Chapter II, §9.4–9.7). Thay thế Narrative Context cũ về mặt cốt truyện; không phải bản đặc tả toàn bộ gameplay.

- Nguồn cập nhật ưu tiên: bản GDD dán trong chat ngày 08/12/2026, attachment `7891415b-7e5b-4ce2-b0c1-88fbd2f34e6e`, các mục §2.2 và §9.4–9.7. Tên file hiện tại được giữ để bảo toàn liên kết trong repository.
- Nguồn tổng hợp trước đó: [GDD_Foxy-Pirate-TIOS.docx](https://docs.google.com/document/d/1U8JDE5cNlH_ArttjAJrjS8Cbq7Ep3A1m/edit), lần sửa ghi nhận 2026-12-07 20:58:44 (UTC+7).
- Phạm vi: Chapter I, II, IV (chỉ mối liên hệ với lore đã đọc), VI, VII, VIII, IX; ưu tiên Chapter II và các hồ sơ nhân vật mới ở VII, IX.
- Nguồn bổ sung được phân biệt rõ: xác nhận trước đó của chủ dự án về địa lý và giải cứu Tortuga. Không sử dụng chúng để giả định mọi chi tiết gameplay đã đồng bộ với GDD.
- Ngôn ngữ tài liệu: tiếng Việt; tên thực thể giữ tiếng Anh làm khóa tham chiếu. Tên hiển thị tiếng Việt của địa danh, NPC, Boss, Enemy, vật phẩm, Charm, vũ khí và thuật ngữ theo glossary song ngữ tại §13.
- Nguồn chi tiết cho Misty Swamp (`OWNER`, duyệt ngày 26/12/2026): [`FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md`](FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md). Tài liệu này đã sửa theo bản đó ở §5.2, §5.4, §6.2, §8.3 và §12.
- Bản bổ sung: glossary Việt hóa mở rộng cho tất cả nhóm tên trong phạm vi nguồn đã đọc và tiêu chuẩn hội thoại tự nhiên VI/EN dành cho Codex; không thay đổi canon cốt truyện.

## 0. Quy tắc sử dụng dành cho Agent

- `CANON`: thông tin được bản GDD mới xác lập.
- `OWNER`: thông tin chủ dự án đã xác nhận ngoài GDD trong cuộc trò chuyện.
- `DESIGN`: đặc tả gameplay/ngoại hình hiện còn ghi trong GDD; không tự động coi cơ chế là sự kiện lịch sử.
- `CONFLICT`: các đoạn chưa nhất quán; giữ nguyên vấn đề để người phụ trách quyết định. Với việc viết lore, ưu tiên Chapter II và hồ sơ nhân vật mới thay vì câu mô tả cũ.
- `TBD`: chưa được xác định. Không biến giả thuyết thành sự thật.
- `GUIDANCE`: diễn giải phục vụ sáng tác, không phải lore mới được xác nhận.
- Không dùng lore cũ về Kraken là Tà thần có thật đã tạo ra lời nguyền; không tự đưa Captain Silverfur trở lại tuyến truyện chính (không xuất hiện trong phần cốt truyện mới đã đọc).
- Không tự đặt tên, giới tính, tuổi, quan hệ huyết thống, chủng loài trước tha hóa, ngày tháng, số phận riêng khi nguồn chưa xác nhận.
- Không tiết lộ twist cuối game trong lời giới thiệu, mô tả trang game, hội thoại đầu game hoặc item người chơi nhận quá sớm. Phân biệt kiến thức tác giả/Agent và kiến thức nhân vật.
- Coral Valley bắt buộc đi đầu; ba vùng còn lại không có thứ tự cố định. Không viết hội thoại giả định Foxy đã gặp một Boss cụ thể nếu chưa kiểm tra tiến trình.
- Khi tạo hội thoại, giữ đúng tính cách, động cơ, chấp niệm, mức hiểu biết và thời điểm trong hành trình. Không biến thông điệp thành bài giảng đạo đức dài dòng.
- Không áp đặt thông số combat hoặc quest flag mới từ tài liệu này. Các ID YAML cuối file là gợi ý tham chiếu, không phải ID code có sẵn.

- Khi viết hoặc sửa lời thoại trong game, Codex BẮT BUỘC đọc và thực hiện tiêu chuẩn hội thoại song ngữ tại §14.1–14.5; áp dụng cho cả tiếng Việt lẫn tiếng Anh, kể cả thoại ngắn, tutorial, cutscene, quest, shop và lời thoại ngẫu nhiên.
- Dùng đúng tên hiển thị theo locale tại §13. Không đổi tên kỹ thuật, ID, đường dẫn asset hoặc khóa localization chỉ để Việt hóa.

## 1. Tổng quan game và chủ đề

`CANON` Tên: Foxy Pirate: The Isle of Secret. Thể loại 2.5D Top-down RPG; hải tặc, phiêu lưu, khám phá, nâng cấp sức mạnh. Thế giới bán mở Hub & Spoke; mỗi vùng có bản sắc, thử thách, Boss riêng. GDD mô tả nhân vật pixel art trên môi trường isometric 3D; đây là định hướng visual trong tài liệu, không phải xác nhận asset thực tế.

### 1.1. Logline

Một chú cáo hải tặc tìm đến hòn đảo huyền thoại với khát vọng ghi tên mình vào lịch sử, nhưng dần khám phá rằng màn sương giam cầm vô số linh hồn là kết quả của những khát vọng bị biến thành chấp niệm. Để giải thoát hòn đảo, cậu phải lựa chọn giữa danh vọng mà mình luôn theo đuổi và tự do của những người đã mất.

### 1.2. Thông điệp cốt lõi (GDD §2.2.3)

> Khát vọng đưa ta đến những chân trời mới. Chấp niệm khiến ta mãi mãi mắc kẹt tại một nơi.

- Khát vọng không xấu; vấn đề là đánh mất khả năng làm chủ khát vọng.
- Chấp niệm có thể bắt đầu từ những điều tốt đẹp như tình yêu, tình bạn, trách nhiệm, đam mê và tò mò.
- Đừng quên mục đích ban đầu; phương tiện không nên trở thành mục đích duy nhất.
- Biết đủ không đồng nghĩa ngừng phát triển; trân trọng hiện tại không phủ nhận tương lai.
- Con quái vật đáng sợ có thể đến từ bên trong; đổ lỗi cho một thế lực bên ngoài không xóa được trách nhiệm.
- Tự do đi cùng trách nhiệm đối với lựa chọn và hậu quả.
- Buông bỏ không đồng nghĩa từ bỏ điều mình yêu quý; đó là chấp nhận giới hạn, mất mát và điều nằm ngoài khả năng kiểm soát.
- Giá trị hành trình không chỉ nằm ở đích đến mà còn ở ký ức, quan hệ, trải nghiệm và trưởng thành.
- Giá trị của hành động không phụ thuộc vào người chứng kiến hay sự công nhận.
- Trưởng thành không phải từ bỏ ước mơ; Foxy học cách theo đuổi nó mà không đánh mất mình.
- Tự do thực sự là làm chủ mong muốn, không phải sở hữu mọi thứ mình muốn.

## 2. World Lore — lịch sử Đảo Bí Mật

### 2.1. Thời kỳ thánh địa

`CANON` The Isle of Secret là thánh địa nằm ẩn mình trên đại hải trình, được ca tụng là vùng đất của giấc mơ, danh vọng và khát vọng. Tương truyền người đến đây có thể tìm được phép màu giúp hiện thực hóa điều mong ước. Sâu dưới đảo là Eye of the Ocean, nguồn năng lượng nguyên thủy mang sức sống và sự thanh khiết của đại dương. Những người đến thuở đầu mong chữa bệnh, hạnh phúc, bảo vệ người thân hoặc hoàn thành giấc mơ dang dở.

### 2.2. Sự ô nhiễm

Danh tiếng lan rộng khiến ước nguyện dần nhường chỗ cho dục vọng. Những người đến đảo không thỏa mãn, muốn độc chiếm quyền năng; đố kỵ, phản bội và tranh giành làm ô nhiễm năng lượng linh thiêng qua nhiều thế hệ. Đảo trở thành nạn nhân của những khát vọng vượt giới hạn.

### 2.3. Biến cố The Mist Curse

Captain Blubberbeard dẫn đoàn hải tặc tới nhằm chiếm cả nguồn ban điều ước, không chỉ cầu xin một điều ước. Hắn ra lệnh cướp bóc và tàn sát người cản đường. Cuộc tàn sát là ngòi nổ cuối cùng khiến nguồn năng lượng tiêu cực vượt ngưỡng. Sương chết chóc bùng phát từ sâu trong đảo, lan ra các vùng đất và vùng biển, nuốt chửng các sinh linh không kịp thoát. Thảm họa được gọi là The Mist Curse.

### 2.4. Huyền thoại Kraken — lời nói dối lịch sử

Một số thủy thủ Blubberbeard bỏ chạy về tàu, bỏ mặc thuyền trưởng và đồng đội. Khi trở về, chúng sợ tội ác bị phát giác nên bịa chuyện một Tà thần tên Kraken trỗi dậy từ vực sâu, nguyền rủa đảo vì không chiếm được kho báu. Chúng tự nhận là nạn nhân may mắn sống sót. Qua nhiều thế hệ, lời nói dối trở thành truyền thuyết; thủ phạm thật bị lãng quên. **Trước hồi kết, Kraken chưa từng tồn tại như một Tà thần có thật.**

### 2.5. Đảo bị lãng quên

Đảo dần biến mất khỏi hải đồ, trở thành vùng đất chết chóc trong truyền thuyết. Những linh hồn và khát vọng dang dở bị giam cầm, không thể siêu thoát.

`OWNER` Mốc năm nội bộ (năm 37 tàu bên ngoài tới đảo, năm 42 lễ hội Misty, năm 44–46 suy tàn, năm 46 tàn sát và The Mist Curse) theo dòng thời gian trong [`FOXY_PIRATE_STORY_2026-12-14.md`](FOXY_PIRATE_STORY_2026-12-14.md). Mốc năm dùng cho đội làm game và Journal; cutscene mở đầu không hiện năm lên màn hình.

## 3. Quy luật siêu nhiên và các thực thể

| Thực thể | Bản chất | Ràng buộc/ý nghĩa |
|---|---|---|
| Eye of the Ocean | Nguồn năng lượng nguyên thủy dưới đảo, sức sống và thanh khiết của đại dương | Không phải kho vàng; không thuộc về Foxy; cần trả lại cho đảo ở hồi kết. |
| The Mist Curse | Năng lượng tiêu cực tích tụ và bùng phát thành sương | Bám vào ký ức, cảm xúc, tâm nguyện chưa buông bỏ; khuếch đại khát vọng đã có, không tạo khát vọng mới. |
| Quái vật vô tri | Phần lớn linh hồn bị cảm xúc tiêu cực nuốt chửng | Mất dần ký ức, lý trí, lang thang dưới hình hài kỳ dị. |
| Charm | Kết tinh ký ức đẹp, tài năng, tâm niệm trong sáng còn sót lại | Phần tinh túy không bị vấy bẩn; lưu giữ mảnh ký ức đảo; cộng hưởng với Eye of the Ocean cuối game. |
| Kẻ gác đền | Bốn cá thể có chấp niệm đặc biệt mạnh, cộng hưởng với bốn nguồn năng lượng Eye bị ô nhiễm | Bị trói buộc với vùng đất và Ancient Key tương ứng. Không phải tất cả đều là thuyền trưởng. |
| NPC | Những linh hồn hiếm hoi giữ được lý trí, ký ức và phần lớn nhân cách | Không rời đảo, không thực sự thỏa mãn; công việc lặp lại là biểu hiện của chấp niệm. |
| Kraken (huyền thoại) | Nhân vật hư cấu do thủy thủ sống sót dựng lên | Vật tế thần nhằm che giấu tội ác. |
| Kraken (hồi kết) | Hình hài quái vật do toàn bộ sương lời nguyền tụ lại | Hiện thân oán hận, tham vọng, chấp niệm; không phải nguồn gốc lời nguyền. |

`TBD`: cách Eye biến ước nguyện thành hiện thực, cơ chế vật lý của năng lượng, người tạo Ancient Key/Thạch bàn, thời điểm phong ấn, quy luật phân loại linh hồn và lý do Foxy chưa bị tha hóa. Không mặc định mỗi Charm là linh hồn hoàn chỉnh, cũng không gán chủ nhân cụ thể cho từng Charm nếu nguồn chưa chỉ rõ.

## 4. Foxy — nhân vật chính

| Thuộc tính | Nội dung |
|---|---|
| Thân phận | Cáo hải tặc trẻ tuổi |
| Tính cách | Láu cá, nhanh nhẹn, hiếu kỳ, tinh quái; khao khát phiêu lưu, có tham vọng danh tiếng |
| Thế mạnh | Mưu trí, phản xạ, bản năng sinh tồn, khám phá bí mật |
| Khát vọng | Trở thành hải tặc huyền thoại, được lịch sử ghi nhớ |
| Điểm yếu nội tâm | Ban đầu coi chiến công và sự công nhận là thước đo giá trị chuyến đi; dễ tiến gần chấp niệm danh vọng |
| Động cơ đầu game | Khám phá bí mật hòn đảo để thực hiện ước mơ cá nhân, không phải cứu người |
| Vật phẩm đầu hành trình | Mảnh hải đồ cũ rách, tìm thấy trong một chiếc rương cũ vô chủ (cutscene mở đầu); GDD mới nhấn mạnh chỉ còn dao găm gia truyền sau đắm tàu; mũ vẫn là tạo hình trong game |
| Quan hệ trọng tâm | Pico, từ đồng hành vì mục tiêu khác nhau đến bạn bè chân thành |
| Lựa chọn cuối | Trả Eye về đảo, chấp nhận không mang quyền năng hay bằng chứng; giải phóng các linh hồn |
| Kết thúc | Tiếp tục ra khơi, vẫn hiếu kỳ và mơ thành huyền thoại, nhưng không còn xem danh vọng là thước đo duy nhất |

### 4.1. Tiểu sử và biến cố

Từ nhỏ Foxy say mê chuyện hải tặc huyền thoại, khám phá vùng biển lạ, kho báu thất lạc và tên tuổi lưu danh. Mảnh hải đồ được truyền lại cùng lời đồn về phép màu, kho báu chưa tìm thấy và Tà thần canh giữ khiến cậu lên đường bất chấp cảnh báo. Một cơn bão bí ẩn và cột nước xoáy ma thuật phá hủy tàu gần đảo. Foxy thoát tàu chìm nhưng ngất giữa biển; tỉnh dậy trên bờ gần như trắng tay, chỉ còn dao găm gia truyền theo bản GDD mới. Trong tutorial hiện tại, Pico trao lại dao sau bài uống thuốc. Cậu không từ bỏ; ban đầu còn xem nghịch cảnh là điều khiến chiến công tương lai vĩ đại hơn.

### 4.2. Character arc

1. **Danh vọng**: muốn chứng minh bản thân và giải mã truyền thuyết.
2. **Hợp tác**: Foxy cần manh mối, Pico cần người đồng hành và hy vọng được giải thoát. Foxy ban đầu thấy chuyện khoe khoang của Pico phiền phức, thường ngắt lời và không muốn bị xem là thủy thủ dưới quyền.
3. **Hoài nghi**: Blubberbeard chỉ ra điểm tương đồng giữa danh vọng của Foxy và lòng tham của hắn.
4. **Đồng cảm và tự soi chiếu**: Seraphina cho thấy tình yêu cũng có thể thành xiềng xích; Cinderclaw là trách nhiệm hóa chấp niệm; Borealis là tự do thiếu trách nhiệm. Ba vùng này có thể được đi theo bất kỳ thứ tự nào.
5. **Nhận ra sự thật**: ký ức, Charm, lời NPC và dấu vết Boss không chứng minh Kraken có thật trước thảm họa; những lựa chọn của các sinh linh mới là gốc rễ.
6. **Tin tưởng và chuyển mục đích**: Foxy dần chủ động nghe chuyện Pico, muốn đưa ông cùng ra khơi. Sau ba Ancient Key, Pico thú nhận đã che giấu sự thật vì sợ bị bỏ rơi. Foxy hiểu nỗi cô độc ấy, vẫn chọn đồng hành và muốn giải thoát Pico cùng các linh hồn; không chỉ chứng minh bản thân.
7. **Thử thách cuối**: Eye có thể đem lại bằng chứng và danh tiếng nhưng chiếm hữu nó sẽ lặp lại vòng lặp cũ.
8. **Trưởng thành**: buông nhu cầu đạt danh vọng bằng mọi giá, không buông ước mơ phiêu lưu.

`GUIDANCE` Hội thoại Foxy nên nhanh, tò mò, có chút thách thức và dí dỏm. Đầu game tự tin, có phần bồng bột; sau Coral bắt đầu tự vấn; cuối game hành động dứt khoát, giàu đồng cảm mà không mất cá tính. Không viết Foxy thành vị cứu thế biết hết sự thật ngay đầu game.

### 4.3. Foxy và Pico phát triển song song

| Mốc | Foxy | Pico |
| --- | --- | --- |
| Gặp nhau | Tìm người chỉ đường, dễ mất kiên nhẫn khi nghe kể dài; muốn có chiến công | Vui vì hết cô độc, xem Foxy là thủy thủ mới; giấu điều đáng sợ để giữ cậu ở lại |
| Sau Coral, một chìa | Chưa trả lời được câu hỏi của Blubberbeard về danh vọng và lòng tham | Dần quan tâm thật sự tới an toàn của Foxy nhưng còn né tránh |
| Khám phá các vùng tiếp | Chủ động nghe chuyện cư dân, nhật ký và Pico; muốn đưa ông cùng ra khơi | Hiểu Foxy coi trọng mình, cảm thấy có lỗi vì những điều đã giấu |
| Sau ba Ancient Key | Nghe lời thú nhận, hiểu nỗi cô độc và vẫn chọn đồng hành | Chủ động nói sự thật mình biết, thừa nhận đã nói dối vì sợ bị bỏ rơi |
| Đủ bốn chìa, đối diện Eye | Muốn giải thoát các linh hồn; chọn trả lại quyền năng dù mất bằng chứng và danh vọng | Không giữ Foxy bằng sự phụ thuộc, tôn trọng quyền lựa chọn của cậu |
| Kết thúc | Chấp nhận chia tay, tiếp tục mơ ước và ra khơi | Buông chấp niệm, từ biệt rồi siêu thoát; chuyến đi cùng Foxy là hải trình cuối |

Mốc ba chìa là `CANON` mới. Nhịp diễn biến giữa các mốc là `GUIDANCE` cho biên kịch;
không khóa thứ tự ba vùng sau Coral hoặc tự thêm một cảnh đã triển khai trong code.

## 5. NPC — hồ sơ nhân vật

### 5.1. Pico — người dẫn đường, chấp niệm tình bạn

- `CANON` Tiểu sử: cựu thuyền trưởng hải tặc từng rong ruổi cùng thủy thủ đoàn. Coi trọng khoảnh khắc đồng hành hơn kho báu. Khi lời nguyền bùng phát, mất đồng đội và mắc kẹt trong hình hài con vẹt; giữ lý trí, nhân cách nhưng cô độc suốt nhiều năm.
- Chấp niệm: khao khát sự bầu bạn, sợ bị bỏ lại. Vẻ khoe khoang và càu nhàu che giấu cô đơn. Cần Foxy không kém Foxy cần mình. Ban đầu giúp một phần vì muốn thoát cô độc; tình bạn dần chân thành.
- Tính cách: tinh tướng, hoạt ngôn, thích khoe chuyện cũ, châm chọc, hay càu nhàu, quan tâm thật lòng; hiếm khi thừa nhận cô đơn; tìm lý do tiếp tục đồng hành.
- Ngoại hình: con vẹt; thân phận trước đó là thuyền trưởng; chủng loài nguyên thủy chưa rõ.
- Vai trò: NPC đầu tiên giúp Foxy trên bờ biển; giải thích lời nguyền và bốn Kẻ gác đền, hướng dẫn, kiểm tra Ancient Key/Charm để gợi ý; có thể bay trước chờ Foxy; xuất hiện tại Hub/checkpoint/safe room.
- `DESIGN` Tiến trình hội thoại cũ còn trong GDD §9.4.3, không thay thế mốc thú nhận sau ba chìa ở §9.4.1: gợi ý đi Đông vì thủy triều và mùi cá; sau Tide Grapple gợi ý đu qua rễ đước vào đầm lầy; gợi ý núi lửa và nghĩa địa; khi đặt đủ key, đổi từ cợt nhả sang hoảng loạn. Cụ thể lời thoại endgame cần đồng bộ twist mới.
- `CANON` Che giấu: Pico là nhân chứng, cố tình né ký ức về sự sụp đổ của đảo, giải thích lảng hoặc nói dối để Foxy không hoảng sợ bỏ đi. Ông thường gọi Foxy là thủy thủ của mình. Đây là tác động của chấp niệm, không phải bằng chứng ông là người biết mọi bí mật.
- `CANON` Sau ba Ancient Key: khi tình bạn và mong muốn đưa ông ra khơi của Foxy khiến ông cảm thấy có lỗi, Pico chủ động kể những gì mình biết về quá khứ đảo, các cư dân và sự mất mát thủy thủ đoàn; nhận đã nói dối vì sợ bị bỏ rơi. Ông đặt sự an toàn và quyền lựa chọn của Foxy lên trước nhu cầu của mình. Foxy vẫn ở lại; từ đây cả hai đồng hành bằng lòng tin.
- `CANON` Pico có thể chủ động vượt qua chấp niệm trước khi lời nguyền được hóa giải; cuối game ông không níu giữ Foxy, mong cậu tiếp tục sống và phiêu lưu.
- `DESIGN` GDD §9.4.2 còn ghi trao Swift Tail mở Dash; code hiện có Dash sẵn, không trao Swift Tail. Không đưa chi tiết này vào lời thoại như một cơ chế đã triển khai.
- Mâu thuẫn nội tâm: muốn hóa giải lời nguyền nhưng sợ phải chia tay người bạn mới. Khi kết thúc, nói lời từ biệt rồi cùng linh hồn khác hóa thành đốm sáng bay lên trời.
- `GUIDANCE` Giọng nói khoe khoang, trêu “tân binh ngốc nghếch”, quan tâm bằng hành động; ở cao trào có thể bộc lộ nỗi sợ mất bạn, không tự đặt một bí mật khác cho Pico.

### 5.2. Silas — thương nhân lang thang, chấp niệm tiền bạc

- Tiểu sử: cư dân bản địa đảo; trước thảm họa kiếm lời từ hải tặc và nhà thám hiểm đến cầu phép màu. Lời nguyền không xóa lý trí, nhưng khuếch đại khát vọng làm giàu. Nhiều năm nhặt đồ và Charm của người bỏ mạng để bán lại.
- Chấp niệm: tích lũy của cải vô hạn dù không thể rời đảo và hầu như không có nơi tiêu tiền. Quên mục đích làm giàu, xem kiếm tiền là mục đích tồn tại; Foxy là cơ hội kinh doanh.
- Tính cách: khôn lỏi, ranh mãnh, thực dụng, tôn thờ kim tiền; niềm nở với khách có vàng, mất hứng khi không có lợi nhuận; không quan tâm Foxy thuộc phe nào hay lời nguyền.
- Ngoại hình: ốc mượn hồn khổng lồ, vỏ là rương kho báu lớn nhồi giấy da, chai lọ và Charm phát sáng treo trên mép. Đứng tại vị trí cố định; tên “lang thang” không có nghĩa luôn di chuyển trong gameplay.
- `OWNER` Tại Misty Swamp: có nhiều sạp, có chỗ treo đèn tím làm dấu; bán lại đồ các gia đình bỏ lại khi ra đi và không hỏi món đồ từng thuộc về ai.
- Vai trò: cửa hàng tại phòng an toàn rải trên bản đồ, nhạc kiểu chợ đen; mua drop/material từ Foxy, bán Charm bị động (6 lựa chọn ngẫu nhiên trong mô tả GDD), Potion và nâng cấp giới hạn mang Potion theo tiến trình. GDD đánh dấu bỏ việc mua thêm Charm Socket ở đây.
- `GUIDANCE` Giọng láu cá, mặc cả, chuyển đề tài về giá cả; không biến hắn thành NPC miễn nhiễm lời nguyền. Kết cục riêng ngoài sự giải thoát chung chưa có cảnh xác định.

### 5.3. Master Tortuga — thợ rèn, chấp niệm sự hoàn hảo

- Tiểu sử: thợ rèn trứ danh của thế giới ngầm; vũ khí được nhiều hải tặc săn đón. Dù danh tiếng lớn, luôn muốn chế tạo vũ khí tuyệt vời nhất thế giới. Đắm tàu, trôi dạt đảo; khi tìm kim loại trên bãi biển, bị Blubberbeard bắt giam và ép rèn vũ khí. Khi lời nguyền bùng phát vẫn giữ lý trí, nhân cách, tay nghề; tiếp tục rèn trong nhiều năm kể cả khi kẻ ép buộc đã tha hóa.
- Chấp niệm: không ngừng tìm nguyên liệu quý, cải tiến kỹ thuật, sửa khuyết điểm; không tác phẩm nào đủ hoàn hảo; lời khen không đem lại tự hào, mỗi tác phẩm chỉ dẫn đến tác phẩm tiếp theo. Foxy giúp ông có cơ hội tiếp tục rèn.
- Tính cách: lầm lì, ít nói, cộc cằn, chậm chạp, khó gần; chỉ chú tâm công việc, hiếm khen người khác hoặc hài lòng với bản thân; nghiêm túc, không rèn qua loa.
- Ngoại hình: lão rùa biển khổng lồ, da nhăn nứt có vệt đỏ như lava, hai tay lực lưỡng, mai nứt ánh dung nham đỏ, búa rèn đen tuyền lớn.
- Vai trò: khi về Castaway Cove mở chế tạo vũ khí từ Blueprint, nguyên liệu và Gold; Forge/Enchant thay đổi chỉ số vũ khí. Công việc là biểu hiện chấp niệm chứ không chỉ dịch vụ.
- `OWNER` Chủ dự án trước đây nêu bị giam ở Coral Valley và sự kiện giải cứu diễn ra trên đường khám phá vùng này. Trong câu cuối chủ dự án nhắc nhầm tên Blubberbeard; trợ lý hiểu người được giải cứu là Tortuga. `CONFLICT`: GDD mới §9.6.1 và §6.3.5 vẫn ghi giải cứu sau khi đánh bại Boss. Không tự chốt điều kiện trigger trước/sau Boss; xem §12. Chắc chắn người bị bắt và cần được giải cứu là Tortuga, Blubberbeard là kẻ bắt.
- `GUIDANCE` Giọng ngắn, khô, thẳng, thiên về chất lượng kim loại và tay nghề; đừng mặc định ông dễ hài lòng sau một lần nâng cấp.

### 5.3.1. Đối chiếu GDD với gameplay đang có (08/12/2026)

GDD mới vẫn ghi giải cứu Tortuga sau Blubberbeard. Chủ dự án trước đó đã yêu cầu
luồng giải cứu trên đường khám phá, hiện được triển khai tại `room_33`; P08a phát sau
cuộc gặp đầu, P08b sau giải cứu và lời cảm ơn trong cùng phòng. Tài liệu gameplay
mô tả code này, không tự chuyển trigger sang sau boss khi chỉ cập nhật lore.
Tương tự, Tide Grapple là thưởng Raid `room_13` trước boss, Dash có sẵn và không cần Swift Tail.
Đây là chênh lệch đặc tả với triển khai, không thay đổi nguồn gốc hay chấp niệm của nhân vật.

### 5.4. Madame Croak — phù thủy, chấp niệm dược thuật

- Tiểu sử: phù thủy đam mê dược thuật, dành đời nghiên cứu thảo dược, nguyên liệu, công thức. Đến đảo vì nguồn năng lượng linh thiêng và hệ sinh vật kỳ lạ, mong mở rộng tri thức. Sau thảm họa giữ lý trí, nhân cách và kiến thức, nhưng đam mê biến thành chấp niệm. Sự biến đổi hệ sinh thái càng kích thích tò mò, tiếp tục nghiên cứu nguyên liệu tha hóa.
- Chấp niệm: chế tạo mọi phương thuốc có thể tồn tại, từ chữa trị thường đến hiệu ứng kỳ diệu. Mỗi công thức mở ra nhiều công thức khác; dần quên công dụng, chỉ thích khám phá mới. Không bao giờ thấy kiến thức là đủ. Foxy giúp tiếp cận nguyên liệu vùng nguy hiểm; bà hỗ trợ bằng kiến thức và phương thuốc.
- Tính cách: lập dị, hoạt ngôn, hiếu kỳ, dễ phấn khích trước nguyên liệu lạ; quá tập trung thí nghiệm đến quên xung quanh. Không có nguyên liệu vô dụng, chỉ có công thức chưa khám phá.
- Ngoại hình: GDD §6.4.4 gọi là NPC ếch phù thủy; hồ sơ mới không có đặc tả ngoại hình chi tiết.
- `OWNER` Sống trong căn lều ở rừng nấm, ngoài khu phố Misty. Năm 46 có nhóm thủy thủ xin thuốc cho người bị thương sắp rời đảo; bà đưa số thuốc có sẵn rồi hẹn hôm sau vì đang dở công thức mới, và màn sương ập tới sau đó.
- Vai trò: Foxy gặp bà từ sớm, khi vừa vào Misty Swamp; bà về Hub sau khi Foxy hạ Seraphina; NPC phù thủy hỗ trợ sinh tồn/dược thuật. Không tự chốt danh sách nâng cấp hoặc giá từ lore.
- `GUIDANCE` Giọng nói nhiều, nhảy ý khi có phát hiện; thường đặt câu hỏi về nguyên liệu, thí nghiệm. Không đồng nhất Croak với một nhân vật ác độc chỉ vì dùng nguyên liệu bị nguyền.

### 5.5. Ma trận NPC

| NPC | Khát vọng ban đầu | Chấp niệm | Biểu hiện lặp lại | Quan hệ Foxy |
|---|---|---|---|---|
| Pico | Đồng hành, phiêu lưu | Sợ cô độc | Khoe chuyện, dẫn đường, tìm cớ bầu bạn | Bạn đồng hành |
| Silas | Làm giàu | Tiền bạc | Mua bán dù không thể tận hưởng tài sản | Khách hàng |
| Tortuga | Rèn vũ khí tuyệt vời | Hoàn hảo | Rèn mãi, luôn thấy thiếu sót | Người được cứu, thợ rèn |
| Madame Croak | Khám phá dược thuật | Tri thức/công thức | Nghiên cứu vô hạn, quên mục đích sử dụng | Cộng tác thu thập nguyên liệu |

Tất cả vẫn bị lời nguyền, dù giữ nhân cách. Chỉ Pico có cảnh chia tay riêng được mô tả; không tự tạo kết cục riêng cho ba NPC còn lại như canon.

## 6. Bốn Kẻ gác đền — Boss Lore

### 6.1. Captain Blubberbeard — chiếm hữu

- Khu vực: Coral Valley; Nước; Ancient Key of Tides; Active Charm Tide Grapple.
- Thân phận: thuyền trưởng hải tặc khét tiếng, tàn bạo, tham lam, coi của cải và quyền lực là thước đo vĩ đại. Không bao giờ thỏa mãn; đoàn thủy thủ cướp bóc và chà đạp sinh mạng để kiếm chiến lợi phẩm.
- Mục đích lên đảo: độc chiếm chính nguồn quyền năng ban điều ước. Ra lệnh tàn sát người cản đường; là ngòi nổ The Mist Curse, không phải nguồn duy nhất của mọi cảm xúc tiêu cực trước đó.
- Tha hóa: bị thủy thủ bỏ lại trong sương; lòng tham cộng hưởng với nguồn năng lượng ô nhiễm, hóa thành sinh vật cá nóc khổng lồ.
- Chấp niệm: coi chìa khóa là kho báu cuối cùng, tin nó sẽ giúp độc chiếm quyền năng. Mất đoàn tàu, của cải và danh tiếng nhưng không chấp nhận buông tay. Tính cách tàn bạo, ngạo mạn, chiếm hữu, hung hăng, giễu cợt; nhìn thấy bản thân quá khứ trong Foxy.
- Mối quan hệ: chủ mưu đoàn thủy thủ dựng huyền thoại không phải chính hắn — lời nói dối do những người sống sót tạo ra; là kẻ bắt Tortuga làm tù nhân.
- Vai trò narrative: Boss đầu tiên; chất vấn Foxy rằng cả hai cùng vượt biển để thỏa mãn khát vọng, chỉ khác vật muốn sở hữu. Foxy phản đối nhưng chưa trả lời thuyết phục. Đặt nền cho tự vấn và manh mối Kraken.
- Ngoại hình: cá nóc bụng phệ, mũ thuyền trưởng biểu tượng đầu lâu, một tay mỏ neo, tay kia thùng rượu chứa thuốc súng, gai dựng khi phồng; phase 2 hung hăng hơn.
- `DESIGN` Hai phase; Powder Barrel, Belly Charge, Spiky Inflation. Boss không hồi sinh để farm.

#### Nhật ký Blubberbeard (GDD §7.2.1, tóm tắt từng trang)

Cuốn sổ cũ thấm nước biển, ám thuốc súng, nhiều trang hư hại, rơi sau trận chiến.

1. Khinh thường người chỉ cầu điều ước nhỏ, tuyên bố muốn sở hữu thứ ban điều ước và để cả đại dương nhớ tên mình.
2. Người trên đảo phản đối độc chiếm quyền năng; hắn ra lệnh dọn sạch người cản đường, thủy thủ hài lòng với chiến lợi phẩm; định tiến sâu hơn ngày sau.
3. Đất rung, sương tràn ra từ bên trong đảo; thủy thủ bỏ chạy; hắn tìm được một chìa khóa và tin nó dẫn tới điều mình muốn.
4. Không còn cảm nhận được đôi tay, vẫn giữ chìa khóa và lặp lại ý nghĩ nó thuộc về mình.

Manh mối: nhật ký mô tả sương trào lên, tàn sát và bỏ chạy, không ghi nhận Tà thần xuất hiện. Không tự thêm một đoạn thú nhận thủy thủ bịa Kraken vào nhật ký của hắn.

#### Hội thoại trước trận (tóm tắt kịch bản có sẵn)

Blubberbeard gọi Foxy là kẻ nhòm ngó kho báu. Foxy muốn chìa khóa và nói mình muốn thành hải tặc huyền thoại. Hắn so sánh danh vọng với kho báu, hỏi Foxy định xin hay dùng vũ lực. Foxy cho rằng hắn bóp méo lời mình, nói đã đi quá xa không thể quay đầu; hắn thừa nhận từng nghĩ giống thế rồi thách Foxy chứng minh giấc mơ. Giữ tính đối đầu và kết thúc bằng lời thách đấu, không hé lộ hết twist.

### 6.2. Queen Seraphina, the Venomous — níu giữ

- Khu vực: Misty Swamp; Mộc; Ancient Key of Flora; Active Charm Devil Contract.
- Thân phận: một người mẹ nghèo có con nhỏ mắc bệnh hiểm nghèo. Không đủ tiền chữa trị, thuốc thông thường không còn hy vọng. Không phải nữ thuyền trưởng trong tiểu sử mới; danh hiệu Queen chưa được giải thích.
- Mục đích: nghe truyền thuyết đảo ban điều ước, giả làm nô lệ để trà trộn lên một con tàu do không có tiền. Hứa sớm về với phương thuốc. `OWNER` Năm 45, trước thảm họa, bà lên bờ ở Coral Valley rồi tìm đường đến Misty; đầu năm 46 được một gia đình ở khu phố cho ở nhờ, người mẹ có đứa con trạc tuổi con bà. Các phương thuốc không hiệu nghiệm; gia đình ấy rủ bà cùng rời đảo, bà ở lại vì không thể trở về tay không.
- Tha hóa: đi sâu Misty Swamp, tìm Ancient Key of Flora còn dấu năng lượng linh thiêng. Sợ con mất trước khi về, tuyệt vọng và lời hứa dang dở cộng hưởng nguồn ô nhiễm, làm mất dần hình hài và lý trí.
- Chấp niệm: xem chìa khóa là cơ hội sống cuối cùng của con. Quên đường về, thời gian, nhiều ký ức; chỉ nhớ có đứa trẻ chờ. Bảo vệ chìa khóa thay vì sử dụng nó; mọi người đến gần đều là mối đe dọa.
- Tính cách: khi còn là mẹ giàu tình thương, quyết tâm và hy sinh; sau tha hóa tuyệt vọng, cảnh giác, phòng vệ, dễ hoảng loạn và giận dữ khi nhắc đến con/chìa khóa. Không mô tả bà như kẻ tham quyền hoặc phản diện thuần ác.
- `OWNER` Đối chiếu với Đèn Sao Dẫn Lối (§8.3): đèn đưa người đi xa về nhà, còn bà là người đi xa không tìm được đường về. Không nhân vật nào nói ra điều này.
- Vai trò Foxy: buộc cậu nhìn chìa khóa từ góc nhìn người sở hữu; danh vọng của Foxy có cứu được con bà không? Cậu hiểu sinh vật tha hóa có quá khứ và lời hứa, đánh Boss có thể là cơ hội giải thoát.
- Ngoại hình: nửa người nửa rắn, đuôi vảy xanh đậm, mắt rắn, nanh độc, tóc rắn kiểu Medusa, dây leo/rễ đước; vân độc xanh rồi đỏ ở phase sau. GDD visual còn gọi trang phục nữ thuyền trưởng rách cũ; đây là mô tả visual chưa đồng bộ tiểu sử mới.
- `DESIGN` Ba phase; vùng độc (Venomous Swamp/Mire), Serpent Ambush, Thorn Summoning; tăng mức độ tha hóa, kiểm soát không gian.
- `TBD` Tên, giới tính, bệnh cụ thể, số phận con; chủ sở hữu con tàu. Không khẳng định con bà đã chết hoặc con tàu của Borealis, dù có thể suy luận.

#### Nhật ký Seraphina (theo bản đang có trong game, tóm tắt)

Cuốn sổ nhỏ sờn mép, vương bùn, chữ ngày càng nguệch ngoạc. Bản này thay tóm tắt sáu trang của GDD §7.3.1.

1. Năm 44, ngoài đảo: con sốt, thuốc đắt; bà bán chiếc vòng cuối cùng và giấu con lý do.
2. Năm 45: nghe về đảo ban điều ước, không đủ tiền tàu; giả làm nô lệ để lên tàu, được một người phụ nữ dưới khoang chia bánh.
3. Năm 45: lên bờ ở Coral Valley đang suy tàn, dốc gần hết tiền tìm đường đến Misty.
4. Năm 46: ở nhờ nhà một người mẹ, kể chuyện cho đứa trẻ trong nhà; thuốc không hiệu quả, từ chối rời đảo cùng họ.
5. Năm 46: tìm được chìa khóa, sợ quyền năng không đủ cho tất cả nên mang nó vào sâu trong đầm; sương tới, bà lạc đường và đánh rơi túi thuốc.
6. Không rõ ngày tháng: đuổi những người đến gần, quên đường về, quên khuôn mặt con; vẫn giữ chìa khóa và xin con đợi thêm.

#### Hội thoại trước trận (tóm tắt kịch bản có sẵn)

Bà ngăn Foxy tiến gần, nói cần chìa khóa để cứu con và đã hứa trở về. Khi Foxy hỏi đã ở đảo bao lâu, bà không nhớ. Foxy giải thích muốn thành huyền thoại, bà chất vấn danh vọng có cứu được con không. Foxy cố nói chìa khóa có thể chấm dứt lời nguyền; bà không tin, xem cậu là kẻ cướp hy vọng và lao vào đối đầu. Giữ sắc thái bi kịch và phòng vệ.

### 6.3. Cinderclaw, the Molten Tyrant — chuộc lỗi

- Khu vực: Smithy Mountain; Lửa; Ancient Key of Embers; Active Charm Meteor Strike.
- Thân phận: sinh vật thủ hộ cổ xưa gắn với Smithy Mountain và lõi lửa đảo, không phải con người. Không có danh tính thuyền trưởng.
- Quá khứ: chứng kiến tranh giành, giết chóc; cho rằng lòng tham là bản chất cố hữu, ngăn người này vẫn có người khác, nên chọn làm ngơ.
- Biến cố: khi sương bùng phát, có thể rút lui nhưng ở lại vì nhận ra hậu quả của thờ ơ; muốn gánh vác và bảo vệ phần còn lại.
- Tha hóa: trụ lại trong dị biến, lời nguyền xâm thực; sự hối hận và bản năng thủ hộ hòa với sức mạnh ô nhiễm, biến thành bạo chúa dung nham.
- Chấp niệm: giữ Ancient Key of Embers, ngăn mọi người tiếp cận quyền năng để không ai phá hoại đảo nữa; xem bảo vệ tuyệt đối là cách chuộc lỗi duy nhất.
- Tính cách (từ hành vi GDD): cứng rắn, lì lợm, bi quan về bản chất con người, mang mặc cảm tội lỗi, bảo vệ cực đoan. Không có đặc tả giọng nói riêng.
- Vai trò Foxy: sửa sai không đồng nghĩa sống mãi trong sai lầm; bảo vệ mù quáng có thể ngăn cản cơ hội cứu rỗi.
- Ngoại hình: cua khổng lồ, mai Obsidian đen nứt ánh dung nham cam đỏ, hai càng bất đối xứng; một càng lớn để thủ và đập; phase sau nứt mạnh, dung nham rò rỉ, cuồng nộ.
- `DESIGN` Ba phase dự kiến; chi tiết skill work in progress. Không tự chốt nhật ký hoặc hội thoại: chưa có trong hồ sơ đọc được.

### 6.4. Borealis, the Frostbound — trốn thoát

- Khu vực: Frostwind Graveyard; Gió; Ancient Key of Gale; Active Charm Glacial Spikes.
- Thân phận: kẻ buôn bán nô lệ tàn nhẫn, xem sinh mạng là món hàng, vô cảm trước khổ đau; không phải loài chim cổ đại vốn sinh từ băng như lore cũ.
- Mục đích đến đảo: tìm và bắt thêm nô lệ, nhắm vào người lạc lối, kiệt quệ hoặc sinh linh đặc biệt; không phải săn kho báu.
- Biến cố: khi lời nguyền bùng phát, những người bị hắn nô dịch nổi dậy, giam cầm và kéo hắn cùng chết tại nghĩa địa gió tuyết.
- Tha hóa: cái chết oán hận và sự lạnh lẽo cộng hưởng với lời nguyền, kết tinh thành chim băng vĩnh cửu.
- Chấp niệm: muốn chạy trốn, vứt bỏ key chứ không muốn sở hữu; key gắn chặt như gông cùm phản chiếu xiềng xích hắn từng áp lên người khác. Không thể tự giải thoát cho đến khi bị Foxy đánh bại.
- Tính cách (từ hồ sơ): tàn nhẫn, vô cảm, thực dụng, trốn tránh trách nhiệm, oán hận; không tự thêm sự hối lỗi nếu chưa có nguồn.
- Vai trò Foxy: tự do không phải quyền chạy trốn hậu quả; lựa chọn luôn để lại dấu vết.
- Ngoại hình: chim khổng lồ bằng tinh thể băng, màu xanh lam/trắng, cánh sắc nhọn, mào băng, mắt phát sáng, móng bám cột băng; thường chiến đấu từ trên cao; phase sau nứt sáng, tỏa hàn khí.
- `DESIGN` Ba phase dự kiến, chi tiết skill work in progress; chưa có nhật ký/hội thoại trong hồ sơ đọc được.

### 6.5. Ma trận Boss

| Boss | Nguồn gốc | Chấp niệm | Quan hệ với key | Bài học Foxy |
|---|---|---|---|---|
| Blubberbeard | Hải tặc tàn bạo | Chiếm hữu | Muốn độc chiếm | Danh vọng có thể thành tham vọng mù quáng |
| Seraphina | Người mẹ nghèo | Níu giữ | Xem là hy vọng cứu con | Điều tốt cũng có thể thành xiềng xích |
| Cinderclaw | Thủ hộ cổ xưa | Chuộc lỗi | Bảo vệ cực đoan | Sửa sai không phải giam mình trong quá khứ |
| Borealis | Kẻ buôn nô lệ | Trốn thoát | Muốn bỏ nhưng không thể | Tự do cần trách nhiệm |

## 7. Kraken và hồi kết

### 7.1. Hai trạng thái Kraken

- Trước hồi kết: chỉ là huyền thoại hư cấu. Không có ký ức ghi nhận nó xuất hiện trước thảm họa.
- Khi bốn key mở phong ấn: năng lượng thanh khiết Eye thức tỉnh; toàn bộ sương cảm thấy bị đe dọa, cuộn trào về trung tâm, hợp thành hình hài Kraken như trong truyền thuyết. Chính những cảm xúc từng bị chối bỏ tạo ra hiện thân đó.
- Kraken không phải nhân vật cổ xưa có tiểu sử độc lập; không tự gán âm mưu, lý do truy tìm Eye từ nhiều thế kỷ trước, quân đoàn hoặc lời thoại riêng.
- `DESIGN` Chapter VI có Final Boss. Chapter II mô tả hiện hình và tan rã, chưa xác định cụ thể trận đánh, phase, khả năng hay thứ tự combat so với lựa chọn Foxy.

### 7.2. Diễn biến kết thúc (CANON)

1. Foxy và Pico đến Ancient Stone Tablet ở trung tâm, đặt đủ bốn Ancient Key đúng vị trí, tháo phong ấn.
2. Lộ ra Eye of the Ocean, không phải kho vàng hoặc nơi giam Tà thần.
3. Foxy đứng trước quyền năng có thể làm bằng chứng để lưu danh; sương tập trung và hiện hình Kraken.
4. Ký ức về bốn Boss và các linh hồn khiến Foxy nhận ra chiếm hữu Eye sẽ lặp lại thảm họa.
5. Chọn trả nguồn năng lượng về đảo, dù không có quyền năng hay bằng chứng để người khác công nhận. Không từ bỏ ước mơ thành hải tặc vĩ đại, chỉ buông suy nghĩ phải đạt bằng mọi giá.
6. Eye cộng hưởng với tinh túy thuần khiết trong Charm Foxy mang theo; ánh sáng xuyên màn sương, hình hài Kraken tan rã; The Mist Curse hóa giải.
7. Ánh mặt trời trở lại. Linh hồn được giải thoát khỏi chấp niệm. Pico từ biệt Foxy rồi cùng các linh hồn khác hóa thành đốm sáng bay lên bầu trời.
8. Đảo trở về bình yên. Foxy rời đảo, tiếp tục phiêu lưu, không cần lịch sử ghi nhận để chuyến đi có giá trị.

Không viết hồi kết theo phiên bản cũ Foxy trở thành người giám hộ đảo; bản mới nhấn mạnh rời đảo và trưởng thành. Cách có lại tàu để ra khơi chưa xác định.

## 8. Địa lý và Regional Lore

| Vị trí | Khu vực (EN / VI) | Nguyên tố | Boss | Key | Active Charm |
|---|---|---|---|---|---|
| Trung tâm | Castaway Cove / Vịnh Lưu Lạc | Hub | Không | Thạch bàn | — |
| Đông (GDD §9.4.3) | Coral Valley / Thung lũng San Hô | Nước | Blubberbeard | Ancient Key of Tides | Tide Grapple |
| Tây (INFERRED, chưa xác nhận) | Misty Swamp / Đầm lầy Sương Mù | Mộc | Seraphina | Ancient Key of Flora | Devil Contract |
| Bắc (OWNER) | Smithy Mountain / Núi Lò Rèn | Lửa | Cinderclaw | Ancient Key of Embers | Meteor Strike |
| Nam (OWNER) | Frostwind Graveyard / Nghĩa địa Gió Lạnh | Gió | Borealis | Ancient Key of Gale | Glacial Spikes |
| Dưới Thạch bàn trung tâm | Khu vực Eye of the Ocean | Chưa xác định tên | Kraken hiện hình | 4 key mở phong ấn | — |

```text
                    NORTH
               Smithy Mountain
                      |
 Misty Swamp (?) -- Castaway Cove -- Coral Valley (EAST)
                      |
              Frostwind Graveyard
                    SOUTH
```

`GUIDANCE` Bộ tên địa danh tiếng Việt ở bảng trên là quy ước localization đề xuất để dùng thống nhất, không bổ sung lịch sử hay thay đổi bản đồ. Khu vực bên dưới Thạch bàn chưa có tên chính thức; không tự đặt tên riêng.

### 8.1. Castaway Cove — Vịnh Lưu Lạc

Điểm bắt đầu, an toàn, cỏ hoa xanh và yên bình, không Enemy/hazard trực tiếp; nghỉ, chuẩn bị, đổi Charm, tập trung NPC và nâng cấp; chứa Thạch bàn; quay về sau từng vùng. Vì sao vùng này an toàn giữa lời nguyền: TBD.

### 8.2. Coral Valley — Thung lũng San Hô

Cát, san hô, biển, gió, cồn cát và các mảng đất chia cắt bởi nước. Thủy triều đổi theo chu kỳ, bãi cát lộ rồi ngập; thùng gỗ được đẩy lúc triều rút, nổi khi triều lên tạo lối đi. Vùng bắt đầu bắt buộc. Gắn với cuộc tàn sát và chấp niệm chiếm hữu của Blubberbeard, nơi Tortuga bị giam (`OWNER`). Nhận key Tides, Tide Grapple; mở ba vùng khác. Không tự quy định vị trí nhà giam, cách mở khóa hay thời điểm cứu khi còn mâu thuẫn.

### 8.3. Misty Swamp — Đầm lầy Sương Mù

Đầm lầy, sương, rễ đước, bùn và độc tố. Tầm nhìn hạn chế, bùn cản di chuyển/Dash; lối ẩn và phục kích. Vùng Seraphina tìm thấy key Flora, giam trong nỗi sợ mất con. Có Madame Croak, đưa về Hub sau Boss theo §6.4.4. Không mặc định Croak bị Seraphina bắt giam; nguồn chỉ nói gặp và đưa về.

`OWNER` Chi tiết theo [`FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md`](FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md):

- Vùng đầm có từ trước lời nguyền; dân Misty sống ven đầm. Sau năm 46, đầm mới tràn vào ruộng, làng và khu phố.
- Vùng chia hai phần: ngoại ô (rừng nấm, ruộng bỏ hoang, công viên, làng nhà sàn, nghĩa địa thủy thủ) và bên trong (phố lễ hội, xóm phai màu, rừng cây khổng lồ, hồ máu, thánh địa ngập, tâm đầm).
- **Đèn Sao Dẫn Lối** đứng ở lối vào phố. Trước đây sương xuống thì cả phố thắp đèn cho người ngoài đầm thấy đường về; tục này bị bỏ dần từ năm 44. Đèn vỡ, bốn cánh thất lạc ở ngoại ô, cánh đỏ còn sáng; chưa rõ vì sao vỡ. Đèn chỉ xua bớt sương ở Misty, không hóa giải lời nguyền.
- Nghĩa địa thủy thủ: nơi chôn người chết khi chờ tàu sơ tán năm 46. Hồ máu: nơi các nhóm giết nhau để giành đường vào sâu trong đảo.
- Thánh địa ngập chỉ là đền nhỏ của dân Misty, không phải nơi ban điều ước.

### 8.4. Smithy Mountain — Núi Lò Rèn

Phía Bắc; núi lửa, dung nham, Obsidian, đá bazan, tàn tro và hơi nóng. Heatstroke, hồ lava, đường đi bị chia cắt. Lõi lửa của đảo gắn với thủ hộ Cinderclaw, nơi hắn ở lại sau dị biến và bị tha hóa. Lava Shield là Charm kháng Heatstroke trong GDD. Key Embers và Meteor Strike.

### 8.5. Frostwind Graveyard — Nghĩa địa Gió Lạnh

Phía Nam; nghĩa địa cổ, núi băng, tuyết trắng, bão tuyết và mặt băng trượt. Một số Enemy xuất hiện khi bão. Nơi những nô lệ vùng lên, kéo Borealis cùng chết; không tự đồng nhất toàn bộ các mộ hay Phantom với đoàn nô lệ đó. Gió là nguyên tố key; băng và bão tuyết là motif visual/gameplay. Key Gale và Glacial Spikes.

### 8.6. Tiến trình khám phá và storytelling

Mỗi spoke: Entrance → Exploration Area → Challenge Area → Checkpoint → Boss Approach → Boss Room → Reward → trụ đá fast travel về Hub. Khu vực ẩn có blueprint/rương; Tide Grapple giúp vượt địa hình và tới lối ẩn. Safe room để lưu, chuẩn bị. Boss khu vực chỉ đánh bại một lần. Những công trình, di vật, vật phẩm, ký ức và lời NPC là phương tiện kể chuyện. Không mặc định mỗi rương có lore độc nhất.

## 9. Enemy Lore

`CANON` Theo Chapter II, phần lớn quái vật là linh hồn mất ký ức/lý trí bởi sương. Chapter VIII mô tả 15 nhóm Enemy chủ yếu bằng hành vi; chưa gán tiểu sử riêng, quan hệ huyết thống hoặc linh hồn cụ thể cho từng loài.

| Vùng | Enemy | Đặc điểm theo GDD |
|---|---|---|
| Coral Valley | Starfish | Lộ khi triều rút, biến mất khi bị ngập, lao tới Foxy |
| Coral Valley | Crab | Cua biển tuần tra, có thể phụ thuộc thủy triều, đổi hướng khi bị đánh |
| Coral Valley | Barrel | Ẩn trong thùng gỗ, bắn đạn khi mục tiêu gần |
| Coral Valley | Coral Skeleton | Hài cốt canh gác, bắn đạn chùm |
| Misty Swamp | Mushroom | Đuổi và tự nổ gây độc; có thể bị tiêu diệt trước khi nổ |
| Misty Swamp | Venom Vine | Ẩn dưới đất, trồi lên bắn độc; Seraphina có thể triệu hồi dạng dây leo minion |
| Misty Swamp | Fireflies | Đuổi tới gần rồi nổ, không thể tiêu diệt trực tiếp theo mô tả |
| Misty Swamp | Misty Skeleton | Hài cốt bắn đạn độc; hành vi/biến thể elite có ghi chú đang đề xuất |
| Smithy Mountain | Fire Twins | Cặp đốm lửa đỏ cận chiến/vàng tầm xa, liên kết; một chết, con kia hồi đầy |
| Smithy Mountain | Lava Slime | Sinh vật dung nham dậm sóng, tách thành slime nhỏ khi bị hạ |
| Smithy Mountain | Lava Skeleton | Hài cốt dùng rìu chiến, xoay rìu |
| Frostwind Graveyard | Snowman | Bắn cầu tuyết làm chậm |
| Frostwind Graveyard | Ice Golem | Chỉ xuất hiện trong Blizzard, chậm, triệu hồi vòng băng |
| Frostwind Graveyard | Phantom | Bóng ma tuyết bay và lao về Foxy |
| Frostwind Graveyard | Frost Skeleton | Xuất hiện trong Blizzard, trượng băng, sóng xung kích |

`GUIDANCE` Hình hài có thể phản chiếu môi trường, ký ức, chấp niệm, nhưng không sáng tác nguồn gốc riêng thành canon. GDD hiện có ghi chú thử nghiệm elite; không tự coi chúng là lore đã chốt. Thiết kế thực tế/Sheet có thể có tên hoặc biến thể cập nhật khác Chapter VIII.

## 10. Vật phẩm, cổ vật và phương tiện kể chuyện

| Tên | Vai trò trong lore / gameplay liên quan |
|---|---|
| Mảnh hải đồ cũ | Dẫn Foxy tới đảo; cutscene mở đầu (`OWNER`, 18/12/2026) cho Foxy tìm thấy trong một chiếc rương cũ vô chủ, không phải đồ gia đình; người để lại và xuất xứ TBD |
| Mũ hải tặc | Còn sót sau đắm tàu, nhận diện Foxy |
| Dao găm gia truyền | Vũ khí còn lại sau đắm tàu; không có quyền năng đặc biệt được xác nhận |
| Ancient Key of Tides | Nước; Blubberbeard; một trong bốn key mở Thạch bàn |
| Ancient Key of Flora | Mộc; Seraphina; hy vọng cứu con trong tâm trí bà |
| Ancient Key of Embers | Lửa; Cinderclaw; đối tượng bảo vệ để chuộc lỗi |
| Ancient Key of Gale | Gió; Borealis; gông cùm trói hắn với quá khứ |
| Ancient Stone Tablet | Công trình ở Hub, tháo phong ấn khi đặt đủ bốn key |
| Eye of the Ocean | Nguồn năng lượng thật sự; không phải tiền, không mang đi ở kết thúc |
| Charm | Ký ức/tài năng/tâm niệm thuần khiết, có thể dùng làm manh mối và sức mạnh gameplay |
| Swift Tail | Đặc tả GDD: Pico trao để mở Dash; code hiện tại không dùng cơ chế này |
| Tide Grapple | GDD gắn với vùng/Boss Coral; code thưởng Raid `room_13` trước boss; móc neo kéo mục tiêu nhỏ/kéo Foxy đến mục tiêu lớn hoặc địa hình; mở đường khám phá |
| Devil Contract | Boss Misty; sức mạnh đổi bằng Stamina theo mô tả kỹ năng trước đó; không mặc định là khế ước với Kraken hay quỷ có thật |
| Meteor Strike | Boss Smithy; thiên thạch |
| Glacial Spikes | Boss Frostwind; chông băng |
| Nhật ký Blubberbeard | Bốn phần ký ức về tham vọng, tàn sát, sương và key; rơi sau trận |
| Nhật ký Seraphina | Sáu phần ký ức về con, chuyến đi, chìa khóa và tuyệt vọng |
| Gold | Tài nguyên kinh tế, liên quan trực tiếp chấp niệm Silas |
| Blueprint / Material / Forge | Phương tiện để Tortuga tiếp tục theo đuổi hoàn hảo |
| Potion / nguyên liệu dược | Liên quan nghề và chấp niệm nghiên cứu của Croak |
| Trụ đá fast travel | Xuất hiện sau Boss, về Hub; lịch sử và tác giả chưa rõ |

Key Item không được bán/tiêu thụ như material thông thường theo hệ thống inventory. Tên, hiệu ứng và thông số từng Passive Charm thuộc Sheet/gameplay; việc tất cả Charm có nguồn gốc tinh túy không xác lập tiểu sử riêng cho chúng. Không tự coi Cursed Stone, Tide Pearl, Prison Key, Enemy Note hoặc các asset cũ ngoài phần nguồn đã đọc là chi tiết bắt buộc của cốt truyện mới. Chúng có thể tồn tại trong game, cần nguồn đặc tả riêng.

## 11. Story Progression và kiểm soát tiết lộ

```mermaid
flowchart TD
  A[Thánh địa và Eye of the Ocean] --> B[Khát vọng biến thành dục vọng]
  B --> C[Blubberbeard gây tàn sát]
  C --> D[The Mist Curse bùng phát]
  D --> E[Thủy thủ thoát và bịa Kraken]
  D --> F[Linh hồn bị giam: NPC, Enemy, Boss, Charm]
  E --> G[Foxy nghe truyền thuyết và lên đường]
  G --> H[Đắm tàu - gặp Pico tại Castaway Cove]
  H --> I[Coral Valley - Blubberbeard - Tides]
  I --> J[Ba vùng còn lại mở khóa]
  J --> K[Misty Swamp - Flora]
  J --> L[Smithy Mountain - Embers]
  J --> M[Frostwind Graveyard - Gale]
  K --> N[Đủ bốn key]
  L --> N
  M --> N
  N --> O[Mở Thạch bàn - Eye thức tỉnh]
  O --> P[Sương hợp thành Kraken]
  P --> Q[Foxy chọn trả lại Eye]
  Q --> R[Eye cộng hưởng Charm - lời nguyền tan]
  R --> S[Pico và linh hồn siêu thoát - Foxy ra khơi]
```

Sơ đồ biểu diễn điều kiện hội tụ: phải có cả ba key còn lại, không phải chỉ một nhánh. Không mô tả cụ thể trigger giải cứu Tortuga vì đang mâu thuẫn.

| Giai đoạn | Người chơi biết/được phép hé lộ | Không tự tiết lộ sớm |
|---|---|---|
| Opening | Truyền thuyết đảo, kho báu, Kraken, ước mơ Foxy, đắm tàu | Kraken bịa đặt, lựa chọn cuối |
| Gặp Pico | Lời nguyền, linh hồn, bốn key, mục tiêu mở phong ấn; có dấu hiệu né tránh | Động cơ nói dối vì sợ bị bỏ lại, sự thật đầy đủ về tàn sát, hiện hình cuối |
| Coral | Tham vọng Blubberbeard, tàn sát và sương qua nhật ký; Foxy bắt đầu nghi ngờ | Toàn bộ đáp án twist |
| Ba vùng mở | Các câu chuyện riêng và bài học; manh mối từ Charm, NPC, Boss | Không bắt buộc thứ tự phát hiện cụ thể giữa ba vùng |
| Sau ba Ancient Key | Pico chủ động thú nhận việc che giấu; kể điều mình biết về đảo, cư dân và thủy thủ đoàn; Foxy chọn tiếp tục đồng hành | Không tự suy ra Pico biết mọi bí mật hoặc tiết lộ hình hài Kraken cuối game |
| Đủ key / Endgame | Sự thật về truyền thuyết; Eye; Kraken hiện hình từ sương; lựa chọn Foxy | — |
| Ending | Giải thoát linh hồn, chia tay Pico, tiếp tục hành trình | Không hồi sinh Pico theo lore cũ |

`GUIDANCE` Có thể dùng trạng thái tiến trình để kiểm soát hội thoại; nội dung chính xác của từng trigger/manh mối và ngưỡng tiết lộ vẫn do narrative/quest design quyết định.

## 12. Mâu thuẫn và việc cần chốt

| Vấn đề | GDD/nguồn ghi gì | Hướng dùng trong Agent Context |
|---|---|---|
| Nguồn gốc lời nguyền | §7.1 còn gọi lời nguyền của Kraken | Ưu tiên §2.2: năng lượng ô nhiễm, Blubberbeard châm ngòi; Kraken là lời bịa rồi hiện thân cuối game |
| Pico endgame | §9.4.3 còn ghi lối đi bí mật dẫn đến Tà thần Kraken | Ưu tiên §2.2 và §9.4.1 mới: Pico thú nhận sau ba Ancient Key; không còn coi đoạn bốn chìa là hội thoại nghiêm túc duy nhất. Lối đi/phản ứng ở Thạch bàn là DESIGN chưa đồng bộ; không có nơi giam Tà thần cổ xưa |
| Tortuga | §9.6.1 và §6.3.5 ghi cứu sau Boss; chủ dự án từng nói cứu trên đường khám phá Coral | Tortuga là tù nhân, Blubberbeard là kẻ bắt; thời điểm giải cứu/mở shop cần xác nhận, không tự chốt cờ nhiệm vụ |
| Seraphina | Tiểu sử mới là mẹ nghèo, giả nô lệ lên tàu; §7.3.3 còn gọi nữ thuyền trưởng và trang phục thuyền trưởng | Giữ tiểu sử mới; visual còn cần đồng bộ, chưa giải thích tước hiệu Queen |
| Thời điểm Seraphina tới đảo | GDD ghi bà tới khi thảm họa bùng phát; nhật ký trong game ghi năm 45 | Đã chốt năm 45 (chủ dự án duyệt 26/12/2026) |
| Borealis | Tiểu sử mới là kẻ buôn nô lệ, hình thái chim băng do tha hóa | Không sử dụng nguồn gốc chim cổ đại trong bản cũ |
| Cinderclaw | Thủ hộ cổ xưa, không phải hải tặc | Không viết cả bốn Boss là thuyền trưởng |
| Final Boss | §6.1.2 ghi Final Boss, §2.2.3 mô tả hiện hình và hóa giải | Có Kraken cuối game; hình thức trận đánh và thứ tự combat TBD |
| Frostwind | Key Gió, motif băng và Blizzard | Giữ nguyên nguyên tố Gió, không đổi key thành Băng |
| Địa lý | Chủ dự án xác nhận Bắc/Nam, Pico gợi ý Đông, Tây chưa xác nhận trực tiếp | Không đảo Smithy và Frostwind; đánh dấu Tây suy luận |
| Tên vật phẩm | §6.6.4 có Ancient of Gale | Chuẩn hóa văn bản tham chiếu theo §7.5.4: Ancient Key of Gale; Embers theo GDD mới |
| Captain Silverfur | Có trong lore cũ, không xuất hiện trong Chapter II mới đã đọc | Không đưa vào canon mới; nếu còn cần nhân vật, hỏi chủ dự án |
| Hồi kết | Bản cũ Foxy là giám hộ đảo; bản mới Foxy rời đảo | Ưu tiên bản mới; không khẳng định danh hiệu giám hộ |
| Charm Socket | Silas từng bán nâng cấp nhưng §9.5.2 đánh dấu bỏ | Không tạo hội thoại mua nâng cấp slot tại Silas nếu chưa xác nhận |

### 12.1. Các câu hỏi mở (TBD, không phải đề xuất canon)

- Eye có nguồn gốc gì, ban điều ước theo cơ chế nào? Ai tạo phong ấn, Thạch bàn, bốn key? Vì sao bốn nguồn năng lượng bị ô nhiễm liên kết bốn cá thể?
- Quy luật sương phân loại NPC, Enemy, Charm, Boss như thế nào? Pico đã được xác nhận có thể vượt qua chấp niệm trước hồi kết; chưa suy rộng cho mọi linh hồn. Vì sao Foxy không bị tha hóa?
- Nguyên nhân bão và cột nước xoáy đầu game là gì? Ai để lại hải đồ trong chiếc rương vô chủ, và ai truyền dao găm cho Foxy? Kịch bản cutscene: [`FOXY_PIRATE_OPENING_CUTSCENE_2026-12-18.md`](FOXY_PIRATE_OPENING_CUTSCENE_2026-12-18.md).
- Pico thú nhận sau ba Ancient Key đã được chốt. Danh sách chi tiết ông thực sự biết, nội dung lời thú nhận và phản ứng cụ thể tại Thạch bàn còn cần kịch bản; không dời lời thú nhận tới bốn chìa theo mô tả §9.4.3 cũ.
- Thời điểm Tortuga được cứu, điều kiện mở nhà giam, thời điểm về Hub và mở Forge? Croak về Hub sau khi hạ Seraphina đã chốt; cách đưa bà về cụ thể còn cần kịch bản.
- Danh hiệu Queen, trang phục của Seraphina, số phận con và nguồn gốc tàu chở bà? Không mặc định liên quan Borealis khi chưa có chứng cứ.
- Nhật ký, lời thoại, manh mối và kết cục riêng của Cinderclaw/Borealis? Vị trí và phương thức thu từng ký ức?
- Vì sao Castaway Cove là vùng an toàn? Lịch sử nghĩa địa, trụ fast travel và các công trình khác? Vị trí chính thức Misty Swamp?
- Boss bị đánh bại có siêu thoát ngay hay chờ hồi kết? Các NPC ngoài Pico có cảnh kết riêng không?
- Trận Kraken, lựa chọn Foxy, cutscene, các điều kiện hoàn thành thực tế, cách Foxy có phương tiện rời đảo?
- Chủ sở hữu trước đây của từng Charm, Blueprint, vật phẩm lore phụ và cơ chế đọc nhật ký? Các chi tiết trong Sheet hiện tại có thay đổi danh sách Enemy không?

## 13. Glossary song ngữ đầy đủ và dữ liệu tham chiếu cho Agent

`GUIDANCE / OWNER REQUEST`: Việt hóa toàn bộ tên hiển thị có nghĩa, danh hiệu, quái, vật phẩm, kỹ năng và thuật ngữ trong phạm vi nguồn đã kiểm tra; không Việt hóa tên riêng. Các bản dịch dưới đây là quy ước đề xuất để sử dụng nhất quán, không thay đổi canon, hiệu ứng gameplay hay ID. Không xem chúng là danh sách đầy đủ mọi asset trong repository.

### 13.1. Quy tắc localization bắt buộc

- VI: dùng tên Việt trong hội thoại, tên hiển thị, mô tả, nhật ký, nhiệm vụ, thông báo và UI; không chèn tiếng Anh vô cớ. EN: giữ tên gốc tiếng Anh hoặc cách viết chuẩn đã thống nhất. Tên riêng giữ nguyên ở cả hai locale; dịch danh hiệu và biệt hiệu đi kèm.
- Không thay thế hàng loạt chuỗi tiếng Anh trong code, scene, asset, key localization, ID, schema, placeholder hoặc save data. Đọc bảng localization có sẵn trước khi triển khai. Nếu khác quy ước, báo xung đột thay vì đổi ngầm.
- Dùng tên đầy đủ trong tiêu đề Boss hoặc lần giới thiệu cần thiết, gọi ngắn tự nhiên trong thoại. Không ép nhân vật nói đầy đủ tên vật phẩm mỗi lượt; giữ tham chiếu rõ ràng.
- Dùng danh mục dưới đây làm bộ từ vựng mặc định; không tự dịch lại theo nhiều biến thể. Không tạo tên chính thức cho thực thể TBD. Nếu gặp tên chưa có, đề xuất bản dịch tự nhiên, giữ nguyên tên riêng, ghi bổ sung riêng để chủ dự án kiểm tra.
- Bản dịch danh hiệu, vật phẩm và kỹ năng không tự tạo sự kiện lore; kiểm soát spoiler và giọng nhân vật theo §11 và §14.

### 13.2. Thế giới, địa danh và thuật ngữ lore

Giữ tên Kraken; không gọi Kraken là nguồn tạo lời nguyền trong lời kể khách quan. Phân biệt Kẻ gác đền (vai trò Boss) với thủ hộ cổ xưa (nguồn gốc Cinderclaw).

| English (EN) | Tiếng Việt (VI) |
|---|---|
| The Isle of Secret | Đảo Bí Mật |
| Castaway Cove | Vịnh Lưu Lạc |
| Coral Valley | Thung lũng San Hô |
| Misty Swamp | Đầm lầy Sương Mù |
| Smithy Mountain | Núi Lò Rèn |
| Frostwind Graveyard | Nghĩa địa Gió Lạnh |
| The Homeward Star | Đèn Sao Dẫn Lối |
| The Mist Curse | Lời nguyền Sương Mù |
| Eye of the Ocean | Mắt Đại Dương |
| Ancient Stone Tablet | Thạch bàn cổ đại |
| Guardian | Kẻ gác đền |
| Ancient Guardian | Thủ hộ cổ xưa |
| Aspiration | Khát vọng |
| Obsession | Chấp niệm |
| Soul | Linh hồn |
| Corruption | Tha hóa |
| Seal | Phong ấn |
| Legend | Truyền thuyết |
| Kraken | Kraken |
| Evil God | Tà thần |

### 13.3. Nhân vật, NPC và Boss

Giữ nguyên tên riêng Foxy, Pico, Silas, Tortuga, Croak, Blubberbeard, Seraphina, Cinderclaw và Borealis. Dịch tước hiệu, biệt hiệu, nghề nghiệp; không dịch nghĩa đen tên riêng. Trong thoại, có thể gọi ngắn Tortuga, bà Croak, thuyền trưởng hoặc tên riêng tùy quan hệ. “Nữ vương” là tước hiệu có sẵn, không xác nhận Seraphina từng cai trị. Tựa game Foxy Pirate: The Isle of Secret giữ nguyên khi làm thương hiệu.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Foxy | Foxy |
| Pico | Pico |
| Silas | Silas |
| Master Tortuga | Bậc thầy thợ rèn Tortuga |
| Madame Croak | Bà Croak |
| Captain Blubberbeard | Thuyền trưởng Blubberbeard |
| Queen Seraphina, the Venomous | Nữ vương Seraphina – Độc Xà |
| Cinderclaw, the Molten Tyrant | Cinderclaw – Bạo chúa Dung Nham |
| Borealis, the Frostbound | Borealis – Kẻ mang Xiềng Băng |
| Wandering Merchant | Thương nhân lang thang |
| Blacksmith | Thợ rèn |
| Witch | Phù thủy |
| Pirate Captain | Thuyền trưởng hải tặc |
| Legendary Pirate | Hải tặc huyền thoại |

### 13.4. Quái vật theo GDD, Chapter VIII

Danh sách 15 loại chính trong GDD. Không đồng nhất Crab với Hermit Crab nếu chưa có xác nhận từ dữ liệu game. Barrel là tên theo GDD, không khẳng định thùng là sinh vật có nguồn gốc riêng. “Nhầy dung nham” là cách Việt hóa Slime; không tự đổi loại Enemy.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Starfish | Sao biển |
| Crab | Cua biển |
| Barrel | Thùng thuốc súng |
| Coral Skeleton | Hài cốt San Hô |
| Mushroom | Nấm độc |
| Venom Vine | Dây leo độc |
| Fireflies | Đom đóm |
| Misty Skeleton | Hài cốt Sương Mù |
| Fire Twins | Cặp lửa song sinh |
| Lava Slime | Nhầy dung nham |
| Lava Skeleton | Hài cốt Dung Nham |
| Snowman | Người tuyết |
| Ice Golem | Khổng nhân băng |
| Phantom | Bóng ma tuyết |
| Frost Skeleton | Hài cốt Băng Giá |

### 13.5. Cổ vật, vật phẩm và tiền tệ

Ancient Key of Embers giữ nguyên dạng số nhiều Embers trong tiếng Anh; Ancient of Gale là lỗi thiếu Key trong GDD. Các tên mô tả như Old Sea Chart, Heirloom Dagger, Journal là bản dịch tham chiếu, không xác nhận Item ID. Small/Large đặt sau tên loại thuốc trong VI nếu phù hợp.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Ancient Key | Chìa khóa cổ đại |
| Ancient Key of Tides | Chìa khóa cổ đại Thủy Triều |
| Ancient Key of Flora | Chìa khóa cổ đại Thảo Mộc |
| Ancient Key of Embers | Chìa khóa cổ đại Tàn Lửa |
| Ancient Key of Gale | Chìa khóa cổ đại Cuồng Phong |
| Swift Tail | Đuôi Nhanh Nhẹn |
| Pirate Hat | Mũ hải tặc |
| Heirloom Dagger | Dao găm gia truyền |
| Old Sea Chart | Hải đồ cũ |
| Gold | Vàng |
| Blueprint | Bản thiết kế |
| Material | Nguyên liệu |
| Key Item | Vật phẩm then chốt |
| Quest Item | Vật phẩm nhiệm vụ |
| Consumable | Vật phẩm tiêu hao |
| Ammunition | Đạn dược |
| Healing Potion | Thuốc hồi máu |
| Stamina Potion | Thuốc hồi thể lực |
| Dual Essence Potion | Thuốc hồi phục kép |
| Small | Nhỏ |
| Large | Lớn |
| Arrow | Mũi tên |
| Bullet | Đạn |
| Hellfire Shell | Đạn Hỏa Ngục |
| Treasure Chest | Rương kho báu |
| Journal | Nhật ký |
| Blubberbeard’s Journal | Nhật ký của Blubberbeard |
| Seraphina’s Journal | Nhật ký của Seraphina |

### 13.6. Bùa chủ động (GDD §4.2)

Chỉ dịch tên hiển thị; không thay đổi hiệu ứng, phần thưởng hay cơ chế. Devil Contract không chứng minh có quỷ thật trong lore.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Arrow Rain | Mưa Tên |
| Crescent Cleave | Trảm Nguyệt |
| Shadow Lunge | Ảnh Kích |
| Buckshot Salvo | Loạt Đạn Chùm |
| Glacial Spikes | Chông Băng |
| Meteor Strike | Thiên Thạch Giáng |
| Tide Grapple | Móc Neo Thủy Triều |
| Devil Contract | Khế Ước Quỷ |

### 13.7. Bùa bị động (GDD §4.3 và tên bổ sung đã trao đổi)

20 tên không trùng trong GDD §4.3 (Lava Shield được ghi hai lần); Death Bloom, Shadow Remnant, Chaos Collector và Frostbite Shatter là tên từng trao đổi, cần kiểm tra Sheet/repository trước khi sử dụng. Shadow Remnent là biến thể lỗi chính tả đã gặp; không tự đổi ID. Tên Hawk’s Eyes/Pirate’s Greed có thể dùng dấu nháy thẳng trong dữ liệu kỹ thuật. Không dùng glossary để xác nhận hiệu ứng hay sự tồn tại của Charm.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Crimson Band | Vòng Huyết Sắc |
| Skull Cracker | Toái Cốt |
| Life Steal | Hút Sinh Lực |
| Double Strike | Song Kích |
| Adrenaline Surge | Hưng Phấn Chiến Đấu |
| Backstabber | Đâm Lén |
| Second Wind | Hồi Sức |
| Momentum Strike | Đòn Quán Tính |
| Fortune Leaf | Lá May Mắn |
| Gale Pace | Bước Chân Cuồng Phong |
| Turtle Shell | Mai Rùa |
| Endurance Vessel | Bình Sức Bền |
| Hawk’s Eyes | Mắt Diều Hâu |
| Pirate’s Greed | Lòng Tham Hải Tặc |
| Lava Shield | Khiên Dung Nham |
| Berserker | Cuồng Chiến |
| Colossus Titan | Sức Mạnh Khổng Nhân |
| Phantom Stride | Bước Chân U Linh |
| Flawless Prowess | Tuyệt Kỹ Hoàn Mỹ |
| Midas Hand | Bàn Tay Hoàng Kim |
| Death Bloom | Hoa Tử Vong |
| Shadow Remnant | Tàn Ảnh |
| Chaos Collector | Tụ Hỗn Mang |
| Frostbite Shatter | Băng Vỡ |

### 13.8. Vũ khí và chế tạo (GDD Chapter III, V)

GDD ghi Dragger; Dagger là cách viết tiếng Anh đề xuất cho dao găm, không sửa key nếu code đang dùng Dragger. Forge và Enchant chỉ là quy ước nhãn hiển thị; giữ cách gọi kỹ thuật và phân biệt với Craft.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Dagger | Dao găm |
| Thunderpike | Lôi Thương |
| Greatsword | Đại kiếm |
| Bow | Cung |
| Hellfire Blunderbuss | Súng Hỏa Ngục |
| Meteor Staff | Trượng Thiên Thạch |
| Frost Staff | Trượng Băng Giá |
| Blood Staff | Trượng Huyết |
| Weapon | Vũ khí |
| Weapon Base | Vũ khí cơ sở |
| Forge | Cường hóa |
| Enchant | Phù phép |
| Craft | Chế tạo |
| Forge Attribute | Thuộc tính cường hóa |
| Inventory | Túi đồ |
| Equipment | Trang bị |

### 13.9. Kỹ năng Boss, môi trường và giao diện gameplay

Power Barrel là biến thể ghi trong Phase 2 của Powder Barrel; Venmous Swamp là lỗi chính tả trong GDD, đề xuất Venomous Swamp cho nhãn EN. Boss/NPC có thể giữ trong UI kỹ thuật quen thuộc, nhưng trong thoại dùng tên, Kẻ gác đền, đối thủ, thương nhân… tùy ngữ cảnh; không gọi nhân vật là NPC. HP/SP/CP được giữ dưới dạng viết tắt trên HUD khi cần.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Powder Barrel | Thùng Thuốc Súng |
| Belly Charge | Bụng Phệ Xung Phong |
| Spiky Inflation | Phồng Gai |
| Venomous Swamp | Đầm Lầy Độc |
| Venomous Mire | Vũng Lầy Độc |
| Serpent Ambush | Rắn Phục Kích |
| Thorn Summoning | Triệu Hồi Dây Gai |
| Tidal Shift | Thủy triều lên xuống |
| Wooden Crates | Thùng gỗ |
| Mud | Bùn lầy |
| Fog | Sương mù |
| Heatstroke | Sốc nhiệt |
| Lava Pool | Hồ dung nham |
| Blizzard | Bão tuyết |
| Ice Slide | Trượt băng |
| Obsidian | Đá hắc diện |
| Charm | Bùa |
| Active Charm | Bùa chủ động |
| Passive Charm | Bùa bị động |
| Charm Socket | Ô trang bị bùa |
| Dash | Lướt |
| Chaos Skill | Kỹ năng Hỗn Mang |
| Health Point | Máu |
| Stamina Point | Thể lực |
| Chaos Point | Điểm Hỗn Mang |
| Damage | Sát thương |
| Base Damage | Sát thương cơ bản |
| Attack Speed | Tốc độ đánh |
| Movement Speed | Tốc độ di chuyển |
| Critical Hit | Đòn chí mạng |
| Cooldown | Hồi chiêu |
| Bleed | Chảy máu |
| Poison | Nhiễm độc |
| Stun | Choáng |
| Slow | Làm chậm |
| Knockback | Đẩy lùi |
| Rage | Cuồng nộ |
| Checkpoint | Điểm lưu |
| Save Point | Điểm lưu |
| Safe Room | Phòng an toàn |
| Hub | Khu trung tâm |
| Entrance | Lối vào |
| Exploration Area | Khu khám phá |
| Challenge Area | Khu thử thách |
| Combat Arena | Đấu trường |
| Boss Room | Phòng Boss |
| Boss Approach | Lối dẫn đến Boss |
| Fast Travel | Dịch chuyển nhanh |
| Fast Travel Stone | Trụ đá dịch chuyển |
| Reward | Phần thưởng |
| Enemy | Kẻ địch |
| Elite Enemy | Kẻ địch tinh anh |
| Boss | Boss |
| Final Boss | Boss cuối |
| NPC | NPC |

### 13.10. Tên đã nhắc trong trao đổi về asset — chưa xác nhận trong GDD hiện tại

Chỉ là glossary tham chiếu cho tên đã trao đổi hoặc cách gọi mô tả, không phải xác nhận danh sách Item/Enemy, tên tiếng Anh chính thức, phần thưởng hoặc quan hệ cốt truyện. Nếu Sheet/locale thực tế khác thì dùng định danh thực tế, đối chiếu nhãn hiển thị.

| English (EN) | Tiếng Việt (VI) |
|---|---|
| Hermit Crab | Ốc mượn hồn |
| Hermit Shell | Vỏ ốc mượn hồn |
| Crab Egg | Trứng cua |
| Tide Pearl | Ngọc Thủy Triều |
| Prison Key | Chìa khóa nhà giam |
| Cursed Stone | Đá nguyền rủa |
| Enemy Note | Ghi chép về quái vật |
| Pirate Boss Journal | Nhật ký thuyền trưởng hải tặc |
| Hellfire Shells | Bó Đạn Hỏa Ngục |
| Fiber | Sợi thực vật |
| Pebble | Đá cuội |
| Coral | San hô |
| Coconut | Dừa |
| Bone | Xương |
| Swamp Weed | Cỏ đầm lầy |
| Wood Log | Khúc gỗ |
| Flame | Ngọn lửa |
| Fire Slime | Nhầy lửa |
| Cannonball | Đạn đại bác |
| Red Soil | Đất đỏ |
| Black Soil | Đất đen |
| Snowball | Quả cầu tuyết |
| Hard Stone | Đá cứng |
| Ghost Cloak | Áo choàng ma |
| Eternal Ice | Băng vĩnh cửu |
| Snow Flower | Hoa tuyết |

### 13.11. Dữ liệu YAML dành cho Agent

Các khóa bên dưới là tên tham chiếu, không phải localization key thật. `pending_assets` là nhóm chưa được xác nhận trong GDD.

```yaml
project: 'Foxy Pirate: The Isle of Secret'
source_version: '2026-12-07'
reference_ids_only: true
localization:
  status: proposed_display_names
  preserve_proper_names: true
  preserve_technical_ids: true
  world_display_names_vi:
    "The Isle of Secret": "Đảo Bí Mật"
    "Castaway Cove": "Vịnh Lưu Lạc"
    "Coral Valley": "Thung lũng San Hô"
    "Misty Swamp": "Đầm lầy Sương Mù"
    "Smithy Mountain": "Núi Lò Rèn"
    "Frostwind Graveyard": "Nghĩa địa Gió Lạnh"
    "The Mist Curse": "Lời nguyền Sương Mù"
    "Eye of the Ocean": "Mắt Đại Dương"
    "Ancient Stone Tablet": "Thạch bàn cổ đại"
    "Guardian": "Kẻ gác đền"
    "Ancient Guardian": "Thủ hộ cổ xưa"
    "Aspiration": "Khát vọng"
    "Obsession": "Chấp niệm"
    "Soul": "Linh hồn"
    "Corruption": "Tha hóa"
    "Seal": "Phong ấn"
    "Legend": "Truyền thuyết"
    "Kraken": "Kraken"
    "Evil God": "Tà thần"
  characters_display_names_vi:
    "Foxy": "Foxy"
    "Pico": "Pico"
    "Silas": "Silas"
    "Master Tortuga": "Bậc thầy thợ rèn Tortuga"
    "Madame Croak": "Bà Croak"
    "Captain Blubberbeard": "Thuyền trưởng Blubberbeard"
    "Queen Seraphina, the Venomous": "Nữ vương Seraphina – Độc Xà"
    "Cinderclaw, the Molten Tyrant": "Cinderclaw – Bạo chúa Dung Nham"
    "Borealis, the Frostbound": "Borealis – Kẻ mang Xiềng Băng"
    "Wandering Merchant": "Thương nhân lang thang"
    "Blacksmith": "Thợ rèn"
    "Witch": "Phù thủy"
    "Pirate Captain": "Thuyền trưởng hải tặc"
    "Legendary Pirate": "Hải tặc huyền thoại"
  enemies_display_names_vi:
    "Starfish": "Sao biển"
    "Crab": "Cua biển"
    "Barrel": "Thùng thuốc súng"
    "Coral Skeleton": "Hài cốt San Hô"
    "Mushroom": "Nấm độc"
    "Venom Vine": "Dây leo độc"
    "Fireflies": "Đom đóm"
    "Misty Skeleton": "Hài cốt Sương Mù"
    "Fire Twins": "Cặp lửa song sinh"
    "Lava Slime": "Nhầy dung nham"
    "Lava Skeleton": "Hài cốt Dung Nham"
    "Snowman": "Người tuyết"
    "Ice Golem": "Khổng nhân băng"
    "Phantom": "Bóng ma tuyết"
    "Frost Skeleton": "Hài cốt Băng Giá"
  key_items_display_names_vi:
    "Ancient Key": "Chìa khóa cổ đại"
    "Ancient Key of Tides": "Chìa khóa cổ đại Thủy Triều"
    "Ancient Key of Flora": "Chìa khóa cổ đại Thảo Mộc"
    "Ancient Key of Embers": "Chìa khóa cổ đại Tàn Lửa"
    "Ancient Key of Gale": "Chìa khóa cổ đại Cuồng Phong"
    "Swift Tail": "Đuôi Nhanh Nhẹn"
    "Pirate Hat": "Mũ hải tặc"
    "Heirloom Dagger": "Dao găm gia truyền"
    "Old Sea Chart": "Hải đồ cũ"
    "Gold": "Vàng"
    "Blueprint": "Bản thiết kế"
    "Material": "Nguyên liệu"
    "Key Item": "Vật phẩm then chốt"
    "Quest Item": "Vật phẩm nhiệm vụ"
    "Consumable": "Vật phẩm tiêu hao"
    "Ammunition": "Đạn dược"
    "Healing Potion": "Thuốc hồi máu"
    "Stamina Potion": "Thuốc hồi thể lực"
    "Dual Essence Potion": "Thuốc hồi phục kép"
    "Small": "Nhỏ"
    "Large": "Lớn"
    "Arrow": "Mũi tên"
    "Bullet": "Đạn"
    "Hellfire Shell": "Đạn Hỏa Ngục"
    "Treasure Chest": "Rương kho báu"
    "Journal": "Nhật ký"
    "Blubberbeard’s Journal": "Nhật ký của Blubberbeard"
    "Seraphina’s Journal": "Nhật ký của Seraphina"
  active_charms_display_names_vi:
    "Arrow Rain": "Mưa Tên"
    "Crescent Cleave": "Trảm Nguyệt"
    "Shadow Lunge": "Ảnh Kích"
    "Buckshot Salvo": "Loạt Đạn Chùm"
    "Glacial Spikes": "Chông Băng"
    "Meteor Strike": "Thiên Thạch Giáng"
    "Tide Grapple": "Móc Neo Thủy Triều"
    "Devil Contract": "Khế Ước Quỷ"
  passive_charms_display_names_vi:
    "Crimson Band": "Vòng Huyết Sắc"
    "Skull Cracker": "Toái Cốt"
    "Life Steal": "Hút Sinh Lực"
    "Double Strike": "Song Kích"
    "Adrenaline Surge": "Hưng Phấn Chiến Đấu"
    "Backstabber": "Đâm Lén"
    "Second Wind": "Hồi Sức"
    "Momentum Strike": "Đòn Quán Tính"
    "Fortune Leaf": "Lá May Mắn"
    "Gale Pace": "Bước Chân Cuồng Phong"
    "Turtle Shell": "Mai Rùa"
    "Endurance Vessel": "Bình Sức Bền"
    "Hawk’s Eyes": "Mắt Diều Hâu"
    "Pirate’s Greed": "Lòng Tham Hải Tặc"
    "Lava Shield": "Khiên Dung Nham"
    "Berserker": "Cuồng Chiến"
    "Colossus Titan": "Sức Mạnh Khổng Nhân"
    "Phantom Stride": "Bước Chân U Linh"
    "Flawless Prowess": "Tuyệt Kỹ Hoàn Mỹ"
    "Midas Hand": "Bàn Tay Hoàng Kim"
    "Death Bloom": "Hoa Tử Vong"
    "Shadow Remnant": "Tàn Ảnh"
    "Chaos Collector": "Tụ Hỗn Mang"
    "Frostbite Shatter": "Băng Vỡ"
  weapons_display_names_vi:
    "Dagger": "Dao găm"
    "Thunderpike": "Lôi Thương"
    "Greatsword": "Đại kiếm"
    "Bow": "Cung"
    "Hellfire Blunderbuss": "Súng Hỏa Ngục"
    "Meteor Staff": "Trượng Thiên Thạch"
    "Frost Staff": "Trượng Băng Giá"
    "Blood Staff": "Trượng Huyết"
    "Weapon": "Vũ khí"
    "Weapon Base": "Vũ khí cơ sở"
    "Forge": "Cường hóa"
    "Enchant": "Phù phép"
    "Craft": "Chế tạo"
    "Forge Attribute": "Thuộc tính cường hóa"
    "Inventory": "Túi đồ"
    "Equipment": "Trang bị"
  combat_display_names_vi:
    "Powder Barrel": "Thùng Thuốc Súng"
    "Belly Charge": "Bụng Phệ Xung Phong"
    "Spiky Inflation": "Phồng Gai"
    "Venomous Swamp": "Đầm Lầy Độc"
    "Venomous Mire": "Vũng Lầy Độc"
    "Serpent Ambush": "Rắn Phục Kích"
    "Thorn Summoning": "Triệu Hồi Dây Gai"
    "Tidal Shift": "Thủy triều lên xuống"
    "Wooden Crates": "Thùng gỗ"
    "Mud": "Bùn lầy"
    "Fog": "Sương mù"
    "Heatstroke": "Sốc nhiệt"
    "Lava Pool": "Hồ dung nham"
    "Blizzard": "Bão tuyết"
    "Ice Slide": "Trượt băng"
    "Obsidian": "Đá hắc diện"
    "Charm": "Bùa"
    "Active Charm": "Bùa chủ động"
    "Passive Charm": "Bùa bị động"
    "Charm Socket": "Ô trang bị bùa"
    "Dash": "Lướt"
    "Chaos Skill": "Kỹ năng Hỗn Mang"
    "Health Point": "Máu"
    "Stamina Point": "Thể lực"
    "Chaos Point": "Điểm Hỗn Mang"
    "Damage": "Sát thương"
    "Base Damage": "Sát thương cơ bản"
    "Attack Speed": "Tốc độ đánh"
    "Movement Speed": "Tốc độ di chuyển"
    "Critical Hit": "Đòn chí mạng"
    "Cooldown": "Hồi chiêu"
    "Bleed": "Chảy máu"
    "Poison": "Nhiễm độc"
    "Stun": "Choáng"
    "Slow": "Làm chậm"
    "Knockback": "Đẩy lùi"
    "Rage": "Cuồng nộ"
    "Checkpoint": "Điểm lưu"
    "Save Point": "Điểm lưu"
    "Safe Room": "Phòng an toàn"
    "Hub": "Khu trung tâm"
    "Entrance": "Lối vào"
    "Exploration Area": "Khu khám phá"
    "Challenge Area": "Khu thử thách"
    "Combat Arena": "Đấu trường"
    "Boss Room": "Phòng Boss"
    "Boss Approach": "Lối dẫn đến Boss"
    "Fast Travel": "Dịch chuyển nhanh"
    "Fast Travel Stone": "Trụ đá dịch chuyển"
    "Reward": "Phần thưởng"
    "Enemy": "Kẻ địch"
    "Elite Enemy": "Kẻ địch tinh anh"
    "Boss": "Boss"
    "Final Boss": "Boss cuối"
    "NPC": "NPC"
  pending_assets_display_names_vi:
    "Hermit Crab": "Ốc mượn hồn"
    "Hermit Shell": "Vỏ ốc mượn hồn"
    "Crab Egg": "Trứng cua"
    "Tide Pearl": "Ngọc Thủy Triều"
    "Prison Key": "Chìa khóa nhà giam"
    "Cursed Stone": "Đá nguyền rủa"
    "Enemy Note": "Ghi chép về quái vật"
    "Pirate Boss Journal": "Nhật ký thuyền trưởng hải tặc"
    "Hellfire Shells": "Bó Đạn Hỏa Ngục"
    "Fiber": "Sợi thực vật"
    "Pebble": "Đá cuội"
    "Coral": "San hô"
    "Coconut": "Dừa"
    "Bone": "Xương"
    "Swamp Weed": "Cỏ đầm lầy"
    "Wood Log": "Khúc gỗ"
    "Flame": "Ngọn lửa"
    "Fire Slime": "Nhầy lửa"
    "Cannonball": "Đạn đại bác"
    "Red Soil": "Đất đỏ"
    "Black Soil": "Đất đen"
    "Snowball": "Quả cầu tuyết"
    "Hard Stone": "Đá cứng"
    "Ghost Cloak": "Áo choàng ma"
    "Eternal Ice": "Băng vĩnh cửu"
    "Snow Flower": "Hoa tuyết"
canon:
  curse: The Mist Curse
  curse_origin: accumulated_negative_emotions_and_obsessions
  catalyst: Captain Blubberbeard
  kraken_before_finale: fabricated_legend
  kraken_at_finale: manifestation_of_the_curse
  sacred_energy: Eye of the Ocean
  charm_origin: pure_memories_talents_and_intentions
  hub: Castaway Cove
  first_region: Coral Valley
  subsequent_regions_any_order: [Misty Swamp, Smithy Mountain, Frostwind Graveyard]
  guardians:
    - name: Captain Blubberbeard
      region: Coral Valley
      element: water
      obsession: possession
      key: Ancient Key of Tides
      charm: Tide Grapple
    - name: Queen Seraphina
      region: Misty Swamp
      element: wood
      obsession: clinging
      key: Ancient Key of Flora
      charm: Devil Contract
    - name: Cinderclaw
      region: Smithy Mountain
      element: fire
      obsession: atonement
      key: Ancient Key of Embers
      charm: Meteor Strike
    - name: Borealis
      region: Frostwind Graveyard
      element: wind
      obsession: escape
      key: Ancient Key of Gale
      charm: Glacial Spikes
  pico_arc:
    hides_truth_from_fear_of_abandonment: true
    voluntary_confession_after_ancient_keys: 3
    foxy_chooses_to_stay: true
    can_overcome_obsession_before_curse_ends: true
  npcs:
    Pico: companionship
    Silas: wealth
    Master Tortuga: perfection
    Madame Croak: pharmacology
  finale:
    required_key_count: 4
    foxys_choice: return_eye_to_island
    curse_resolved: true
    pico_farewell: true
    foxy_continues_voyage: true
geography:
  center: Castaway Cove
  north: Smithy Mountain # OWNER
  south: Frostwind Graveyard # OWNER
  east: Coral Valley # GDD 9.4.3
  west: null # Misty Swamp inferred, not confirmed
unresolved:
  tortuga_rescue_trigger: gdd_after_boss_vs_current_code_during_exploration
  final_boss_combat: TBD
  seraphina_captain_visual: conflict_with_new_biography
  cinderclaw_diary_and_dialogue: TBD
  borealis_diary_and_dialogue: TBD
```

## 14. Hướng dẫn viết nội dung tiếp theo

`GUIDANCE` Khi viết một quest, hội thoại, mô tả item hoặc đoạn cutscene, xác định: vùng và thời điểm, người kể, điều người đó biết, chấp niệm liên quan, thông tin được phép lộ, mục đích gameplay, và dữ kiện chưa được chốt. Nếu nội dung mới đòi hỏi thay đổi canon, ghi đề xuất riêng thay vì thay đổi tài liệu nguồn. Tránh dùng từ “Kraken” như lời giải thích khách quan trước endgame; nhân vật có thể tin truyền thuyết, nhưng narration toàn tri phải giữ đúng bản chất. Giữ phong cách phiêu lưu hải tặc có hài hước và bi kịch, không giản lược mọi nhân vật thành ác hoặc thiện tuyệt đối.

### 14.1. Tiêu chuẩn hội thoại song ngữ dành cho Codex (BẮT BUỘC)

Phạm vi: mọi lời thoại nhân vật, cutscene, hội thoại trước/sau Boss, tương tác NPC, hướng dẫn, nhiệm vụ, lời thoại ngẫu nhiên và câu thoại phản hồi gameplay. Áp dụng khi viết mới, dịch, chỉnh sửa hoặc triển khai dữ liệu thoại. Đây là yêu cầu chất lượng của chủ dự án, không phải phần canon mới.

- Viết lời thoại như lời nói thực sự của nhân vật trong hoàn cảnh đó, không như văn bản thuyết minh, bài nghị luận, văn bản hành chính hay lời kể của tác giả. Đọc thành tiếng để kiểm tra độ tự nhiên.
- Hai bản VI và EN phải đều tự nhiên như được viết trực tiếp bằng ngôn ngữ tương ứng. Ưu tiên chuyển tải ý định, sắc thái, cảm xúc, nhịp điệu, hàm ý và tính cách; không dịch từng chữ hoặc giữ nguyên trật tự câu khi gây gượng ép.
- Hai bản phải tương đương về thông tin cốt truyện, quan hệ, thái độ, độ mạnh của cảm xúc, chỉ dẫn gameplay và mức độ tiết lộ. Có thể thay đổi thành ngữ, cấu trúc câu, cách đùa và số từ để phù hợp từng ngôn ngữ; không tự thêm/bớt dữ kiện canon hoặc tạo lời hứa gameplay mới.
- Mỗi lượt thoại cần có mục đích: phản ứng, hỏi, trả lời, thúc đẩy hành động, bộc lộ tính cách, tạo mâu thuẫn hoặc hé lộ thông tin đúng lúc. Để nhân vật thực sự nghe và phản hồi nhau thay vì luân phiên đọc exposition.
- Ưu tiên câu ngắn, nhịp hội thoại linh hoạt, có khoảng lặng hoặc ngắt ý khi phù hợp. Chia lời thoại dài thành các lượt dễ đọc trong UI. Không áp đặt giới hạn ký tự khi dự án chưa quy định; kiểm tra kích thước ô thoại thực tế và quy tắc xuống dòng của game.
- Thể hiện cảm xúc qua cách nói, cách né tránh, lời trêu chọc, phản ứng và sự thay đổi hành vi. Tránh giải thích trực tiếp mọi cảm xúc, chấp niệm hoặc bài học; không để nhân vật đồng loạt nói những câu triết lý sáo rỗng.
- Giữ chất phiêu lưu hải tặc, dí dỏm khi phù hợp và chân thành ở những đoạn bi kịch. Không lạm dụng từ cổ, tiếng lóng mạng, giọng hải tặc rập khuôn, dấu chấm lửng, dấu chấm than hay lời ví von hoa mỹ. Không ép mọi đoạn đều hài hước hoặc u ám.

### 14.2. Yêu cầu riêng theo ngôn ngữ

**Tiếng Việt (VI)**

- Sử dụng tiếng Việt hội thoại tự nhiên, dễ hiểu; không sao chép cú pháp tiếng Anh. Tránh các câu kiểu “Ta ở đây để…”, “Điều đó không có ý nghĩa gì” nếu trong hoàn cảnh cụ thể có cách nói tự nhiên hơn.
- `OWNER` Quy ước ngôi thứ nhất: **NPC xưng “ta”; Foxy xưng “tôi” khi nói với nhân vật khác và xưng “mình” khi tự thoại với bản thân**. Áp dụng nhất quán trong tiếng Việt, phân biệt lời đối đáp với độc thoại theo ngữ cảnh. Cách gọi người đối diện vẫn theo vai vế, tính cách và giai đoạn quan hệ; với Foxy–Pico, giữ sự thân mật, trêu chọc và có thể mềm đi theo tiến trình. Không thay máy móc các cụm “người ta”, “ông ta” hoặc cách dùng phản thân như “thứ mình muốn”. Bản tiếng Anh giữ cách xưng hô tự nhiên theo ngữ cảnh.
- Dùng từ ngữ giàu sắc thái nhưng không sến súa. Cho phép lược chủ ngữ, dùng thán từ hoặc từ tình thái khi tự nhiên; không lạm dụng. Dùng toàn bộ tên hiển thị tiếng Việt theo §13, bao gồm địa danh, danh hiệu NPC/Boss, quái, vật phẩm, bùa, vũ khí và thuật ngữ. Giữ nguyên tên riêng; ưu tiên cách gọi ngắn tự nhiên trong thoại.

**English (EN)**

- Write idiomatic, conversational English that sounds natural when spoken aloud. Use contractions (e.g. “I'm”, “don't”, “you'll”) where appropriate to the character and situation; avoid overly formal, textbook-like or word-for-word Vietnamese phrasing.
- Preserve each character's voice through word choice, sentence length, rhythm, humor and subtext. Do not force archaic English, exaggerated pirate dialect, modern internet slang or literal translations of Vietnamese pronouns and idioms.
- Use the established English names for regions, titles, enemies, items, charms, weapons and terminology in §13. Preserve proper names and technical identifiers. Keep objective instructions and quest information precise while allowing emotional dialogue to breathe. Check grammar, punctuation and idiomatic usage separately from the Vietnamese version.

### 14.3. Giọng thoại riêng của nhân vật

| Nhân vật | Định hướng giọng thoại (GUIDANCE) | Tránh |
|---|---|---|
| Foxy | Nhanh, tò mò, tinh nghịch, tự tin; đôi lúc bướng bỉnh. Dần biết lắng nghe, đồng cảm nhưng vẫn là chính mình. | Đạo mạo, biết trước twist, thay đổi tính cách đột ngột. |
| Pico | Hoạt ngôn, khoe kinh nghiệm, càu nhàu, trêu tân binh; sự quan tâm thường nằm dưới lời châm chọc. Cuối game chân thành hơn. | Giảng giải liên tục, thú nhận chấp niệm ngay lần đầu gặp. |
| Silas | Niềm nở có tính toán, mặc cả, liên tưởng tới lợi nhuận, sắc sảo. | Mọi câu đều nhắc vàng hoặc trở thành biếm họa một chiều. |
| Master Tortuga | Ít lời, khô, cộc nhưng nghiêm túc; chú trọng kỹ thuật, chất lượng và vật liệu. | Độc thoại dài, khen ngợi dễ dãi. |
| Madame Croak | Hiếu kỳ, nói nhanh khi phấn khích, hay hỏi về nguyên liệu và công thức. | Nói khó hiểu vô cớ, mặc định ác độc hoặc điên loạn. |
| Blubberbeard | Ngạo mạn, áp đặt, chế giễu; thách thức động cơ của Foxy. | Tự kể toàn bộ lịch sử lời nguyền trước trận. |
| Seraphina | Phòng thủ, tuyệt vọng, quyết liệt khi nói về con và chìa khóa; tình mẫu tử ẩn dưới sự tha hóa. | Giọng phản diện độc ác vô cớ, gọi bà là nữ thuyền trưởng trong tiểu sử mới. |
| Cinderclaw | Cứng rắn, nặng trách nhiệm, cảnh giác với người ngoài; mang sự hối hận. | Tự sáng tác ký ức hoặc lời thú tội thành canon. |
| Borealis | Lạnh lùng, oán hận, muốn thoát thân, có xu hướng trốn tránh hậu quả. | Biến hắn thành người vô tội hoặc tự xác lập sự chuộc lỗi. |

Các định hướng trên dựa trên hồ sơ nhân vật §4–6; không phải kịch bản cố định. Tùy ngữ cảnh và tiến trình, điều chỉnh nhịp nói mà không làm sai tính cách.

### 14.4. Ví dụ minh họa VI/EN (GUIDANCE, không phải thoại canon)

Bối cảnh minh họa: Foxy và Pico trò chuyện sau khi Foxy tỉnh lại trên bờ biển. Ví dụ chỉ minh họa cách chuyển ngữ tự nhiên, không xác lập cutscene hoặc lời thoại chính thức.

| Nhân vật | VI | EN |
|---|---|---|
| Pico | Tỉnh rồi đấy à? Ta cứ tưởng phải ngồi canh ngươi tới tối cơ. | Finally awake, huh? Thought I'd be stuck here till sundown. |
| Foxy | Khoan đã… ông là ai? Tàu của tôi đâu? | Hold on… Who are you? Where's my ship? |
| Pico | Tàu à? Lo đứng vững trước đi, tân binh. | Your ship? Try standing up first, rookie. |

Ví dụ không dịch máy móc từng từ: “Finally awake, huh?” truyền cùng sắc thái trêu chọc với “Tỉnh rồi đấy à?”; “rookie” tương ứng “tân binh”. Đại từ trong ví dụ chỉ minh họa, không thay thế quy ước xưng hô thực tế của dự án.

### 14.5. Quy trình triển khai và checklist trước khi hoàn thành

1. Đọc hồ sơ nhân vật, Story Progression §11, các mâu thuẫn §12, glossary §13 và dữ liệu thoại/localization hiện có trong repository. Xác định người nói, người nghe, tình huống, quan hệ, điều nhân vật biết và mục đích của đoạn thoại.
2. Xác định nội dung cần truyền đạt và giới hạn tiết lộ. Viết cả VI và EN theo ý định chung; nếu dự án dùng bản gốc làm nguồn, chuyển ngữ tự nhiên từ bản gốc nhưng không làm sai thông tin.
3. Duy trì cấu trúc dữ liệu hiện hành, key/ID, tên trường, biến thay thế, tag định dạng, điều kiện quest, thứ tự node và nhánh thoại. Không dịch placeholder hoặc định danh kỹ thuật; không tự đổi schema, thêm event hay tạo flag gameplay. Nếu chưa có schema, đề xuất riêng thay vì giả định.
4. Soát từng locale như một bản thoại độc lập, đọc thành tiếng, rồi so sánh từng cặp VI/EN về ý nghĩa, hàm ý, cảm xúc, chỉ dẫn và mức tiết lộ. Kiểm tra thuật ngữ và cách xưng hô nhất quán trong toàn cảnh.
5. Khi chỉnh thoại đã tồn tại, ưu tiên sửa có phạm vi, bảo toàn nội dung được duyệt. Không thay đổi plot, nhiệm vụ, phần thưởng hoặc điều kiện gameplay chỉ để câu thoại nghe hay hơn.

Checklist bắt buộc trước khi báo hoàn thành:

- [ ] Cả tiếng Việt và tiếng Anh đều tự nhiên, đúng ngữ pháp, không mang dấu vết dịch từng chữ.
- [ ] Hai bản cùng ý định, sắc thái, thông tin và mức độ tiết lộ; không lệch canon.
- [ ] Người chơi có thể nhận ra tính cách người nói mà không cần đọc tên nhân vật.
- [ ] Lời thoại có nhịp tương tác thật, không dài dòng, không giảng đạo, không nhồi lore.
- [ ] Tên địa danh, danh hiệu, quái, vật phẩm, bùa, vũ khí và thuật ngữ đúng locale theo §13; tên riêng và xưng hô nhất quán.
- [ ] Không giả định thứ tự ba vùng sau Coral Valley; không tiết lộ bản chất Kraken quá sớm.
- [ ] Không tự giải quyết TBD/CONFLICT hoặc biến ví dụ thành canon.
- [ ] Key/ID, placeholder, tag, nhánh thoại và điều kiện gameplay được giữ nguyên; kiểm tra hiển thị hai locale nếu có thể.

Nếu chưa kiểm tra được UI, dữ liệu localization hoặc hành vi trong game, ghi rõ giới hạn kiểm chứng khi báo cáo. Không tuyên bố đã test nếu chưa thực hiện.

## 15. Nguồn và giới hạn

- Chapter II §2.2.1–2.2.3: lịch sử, Foxy, bốn Boss, sự thật, kết thúc, thông điệp. Đây là ưu tiên canon chính.
- Chapter VI §6.1–6.6: cấu trúc và tiến trình, môi trường, phần thưởng, Hub.
- Chapter VII §7.1–7.5: hồ sơ, ngoại hình, nhật ký và hội thoại Blubberbeard/Seraphina, Cinderclaw/Borealis; có câu tổng quan và visual cũ cần đối chiếu.
- Chapter VIII §8.1–8.4: danh sách Enemy và hành vi; không phải tiểu sử từng quái.
- Chapter IX §9.3–9.7: nguồn gốc, chấp niệm, tính cách và vai trò NPC; hệ thống item liên quan.
- Chapter III, IV, V và IX: tổng hợp liên hệ lore/gameplay; bổ sung tên vũ khí, Charm và thuật ngữ từ GDD để Việt hóa. Không sao chép toàn bộ Forge Pool/Charm stats. Những thông số và tên asset thực tế cần kiểm tra Sheet/repository.
- Nội dung nhật ký và kịch bản trước trận được tóm tắt từng phần, không phải bản thoại nguyên văn. Muốn dùng nguyên văn trong game, xem chính xác §7.2–7.3 của GDD.
- Tài liệu tổng hợp từ văn bản truy xuất được, không xác minh hình ảnh nhúng, asset thực tế, Sheet hay repository. Không chỉnh sửa Google Docs gốc. Các chi tiết còn thiếu và xung đột được giữ nhãn riêng.
