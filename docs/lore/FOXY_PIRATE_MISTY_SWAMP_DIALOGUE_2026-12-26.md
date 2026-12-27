# Misty Swamp: thoại của Pico và Seraphina (V4.1)

Chủ dự án duyệt ngày 26/12/2026. Đây là kịch bản đầy đủ, gồm cả các bản **chưa có trong game**.
Lời thoại đang chạy nằm trong `dialog/localization/dialogue_{en,vi}.tres`; cách kích hoạt và code ở
[tài liệu Pico](../gameplay/npcs/pico.md).

| Đã có trong game | Chưa nối, chờ cảnh thú nhận (K03) và các vùng sau |
| --- | --- |
| M02–M10 bản thường, `M08_NEW`, `M10_KEYS2`, `M10_RETURN_FOR_KEY`, thoại trước trận Seraphina | `M04_AFTER`, `M05_AFTER`, `M07_AFTER`, `M08_AFTER`, `M10_AFTER`, `M10_KEYS3`, `M10_KEYS4`, cảnh K03 |

Chưa có lời kết cho trường hợp Flora là chìa đầu tiên: khi đó M10 dừng ở câu cuối của bản thường.

## M02 – Ngã Ba Đom Đóm

**Phòng:** 35 (trước 26/12/2026 là 00). Hai người đang đứng cạnh đèn lớn nên câu 004 và 005 bỏ phần
hỏi và chỉ chỗ đèn.

**Trigger:** Sau khi Foxy đọc xong bia Đèn Sao.

**Điều kiện:** Bắt buộc, dùng chung mọi tiến trình.

**Kiểu thoại:** Tám chuyện.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M02_001 | Pico | Ồ! Đèn Sao! Không ngờ vẫn còn một cái sáng được. | Oh! A Star Lantern! I didn't think any of these still worked. |
| FOXY_MISTY_M02_002 | Foxy | Ông biết thứ này mà để tôi đứng đọc cả tấm bia nãy giờ à? | You knew what this was and still made me read that whole thing? |
| PICO_MISTY_M02_003 | Pico | Thuyền trưởng giỏi phải biết đọc, tân binh ạ! | A good captain needs to know how to read, rookie! |
| FOXY_MISTY_M02_004 | Foxy | Rồi, thưa thuyền trưởng. | Yes, Captain. |
| PICO_MISTY_M02_005 | Pico | Hồi trước đứng tận ngoài đầm cũng thấy nó sáng. | You used to see it from across the swamp. |
| FOXY_MISTY_M02_006 | Foxy | Thế ông không đi cùng à? | Aren't you coming with me? |
| PICO_MISTY_M02_007 | Pico | Ta bay trước xem đường! Thuyền trưởng ai lại lội bùn. | I'll fly ahead and scout the way! Captains don't wade through mud. |

**Diễn xuất:** Sau câu 005, Pico dang cánh chuẩn bị bay rồi Foxy mới hỏi câu 006. Pico bay đi sau câu 007. Foxy nhìn theo.

---

## M03 – Lều Bà Croak

**Phòng:** 06.

**Trigger:** Sau lần đầu Foxy gặp Madame Croak.

**Điều kiện:** Bắt buộc, dùng chung mọi tiến trình.

**Kiểu thoại:** Tám chuyện, hài ngắn.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| CROAK_MISTY_M03_001 | Croak | À, cháu bảo con vẹt kia cho ta xin một cọng lông nhé. | Oh, could you ask your parrot friend for a feather? |
| PICO_MISTY_M03_002 | Pico | Một cọng?! Lần trước bà cũng nói thế đấy! | Just one?! That's what you said last time! |
| FOXY_MISTY_M03_003 | Foxy | Ông đứng yên đi. Để tôi chọn cho bà ấy một cọng đẹp. | Hold still. I'll pick a nice one for her. |
| CROAK_MISTY_M03_004 | Croak | Lông đuôi ấy cháu. | A tail feather, dear. |
| PICO_MISTY_M03_005 | Pico | Tân binh! Ngươi đứng về phe nào thế hả?! | Rookie! Whose side are you on?! |

**Diễn xuất:** Foxy giả vờ tiến lại gần. Pico vội bay ra xa.

**Chi tiết cần duyệt:** Pico từng bị Madame Croak lấy lông để điều chế thuốc.

---

## M04 – Trại Đước Già

**Phòng:** 01.

**Trigger:** Nghỉ tại lửa trại lần đầu.

**Điều kiện:** Có thể bỏ qua.

**Kiểu thoại:** Cãi vặt, mở đầu trò đùa chim gõ kiến.

### M04 – Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M04_001 | Foxy | Này ông, ai khắc mấy vạch này lên cái cọc thế? | Hey, who carved these marks into the post? |
| PICO_MISTY_M04_002 | Pico | Chim gõ kiến chứ ai. | A woodpecker, obviously. |
| FOXY_MISTY_M04_003 | Foxy | Chim gõ kiến ở đây biết đếm cơ à? | Woodpeckers around here can count? |
| PICO_MISTY_M04_004 | Pico | Ngươi đã gặp hết chim gõ kiến trên đời chưa? | Have you met every woodpecker in the world? |
| FOXY_MISTY_M04_005 | Foxy | Chưa. Ông giới thiệu cho tôi một con đi. | Nope. Why don't you introduce me to one? |
| PICO_MISTY_M04_006 | Pico | Ta là thuyền trưởng, không phải người dẫn ngươi đi ngắm chim! | I'm a captain, not your birdwatching guide! |

### M04_AFTER – Pico đã thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M04_AFTER_001 | Foxy | Mấy vết khắc này là của ông à? | Are these your marks? |
| PICO_MISTY_M04_AFTER_002 | Pico | Ừ. Ta từng tìm quanh đây. | Yeah. I searched around here once. |
| FOXY_MISTY_M04_AFTER_003 | Foxy | Vậy mà tôi cứ tưởng chim gõ kiến làm. | And here I thought it was a woodpecker. |
| PICO_MISTY_M04_AFTER_004 | Pico | Chim gõ kiến nào khắc đẹp được như ta? | What woodpecker could carve that neatly? |
| FOXY_MISTY_M04_AFTER_005 | Foxy | Cái vạch cuối hơi lệch kìa. | That last one's a bit crooked. |
| PICO_MISTY_M04_AFTER_006 | Pico | Tại cái cọc! | That's the post's fault! |

**Diễn xuất:** Foxy quan sát những dấu khắc. Pico chống chế trong bản thường và tự hào về chúng trong bản AFTER.

---

## M05 – Nghĩa địa thủy thủ

**Phòng:** 24.

**Trigger:** Sau khi nhận mảnh Đèn Sao tại nghĩa địa.

**Điều kiện:** Bắt buộc.

**Kiểu thoại:** Lặng, chỉ vài câu.

### M05 – Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M05_001 | Foxy | Nhà cửa ngoài kia nhiều thế, mà mộ chỉ có ngần này thôi à? | There are so many houses out there. How come there are so few graves? |
| FOXY_MISTY_M05_002 | Foxy | Ông tìm ai à? | Looking for someone? |
| PICO_MISTY_M05_003 | Pico | Không có ai quen cả. | No one I know. |
| PICO_MISTY_M05_004 | Pico | Đi thôi, tân binh. | Let's go, rookie. |

**Diễn xuất:** Giữa câu 001 và 002, Pico không trả lời mà tiếp tục xem các ngôi mộ.

### M05_AFTER – Pico đã thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M05_AFTER_001 | Foxy | Ông cũng từng tìm họ ở đây à? | You looked for them here, too? |
| PICO_MISTY_M05_AFTER_002 | Pico | Ừ. Không có tên ai trong số họ cả. | Yeah. None of their names are here. |
| FOXY_MISTY_M05_AFTER_003 | Foxy | Tôi đợi ông ở lối ra nhé. | I'll wait for you by the exit. |
| PICO_MISTY_M05_AFTER_004 | Pico | Ừ. Ta ra ngay. | Yeah. I'll be right there. |

**Yêu cầu môi trường:**

Phòng 24 hiện chỉ có những cây thập giá. Cần bổ sung bia mộ hoặc bảng tên trên thập giá để hành động tìm kiếm của Pico có ý nghĩa.

Không xác nhận số phận bất kỳ thành viên nào trong thủy thủ đoàn.

---

## M06 – Đèn Sao sáng trở lại

**Phòng:** 35, cổng thành phố.

**Trigger:** Sau khi lắp đủ bốn mảnh Đèn Sao và Foxy đã nói xong hai câu star_lit.

**Điều kiện:** Bắt buộc, dùng chung mọi tiến trình.

**Kiểu thoại:** Tâm sự 1 – nảy ra giữa lúc đang cười đùa.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M06_001 | Pico | Đúng rồi! Hồi lễ hội, cả con phố sáng như thế này đấy! | That's it! The whole street used to light up like this during the festival! |
| FOXY_MISTY_M06_002 | Foxy | Chắc thủy thủ đoàn của ông chẳng bỏ qua dịp nào để ăn chơi nhỉ? | I bet your crew never missed a good party. |
| PICO_MISTY_M06_003 | Pico | Nhắc mới nhớ, tên đầu bếp của ta từng để một đàn chim biển chén sạch cả thùng cá. | That reminds me. My cook once let a flock of gulls eat an entire barrel of fish. |
| FOXY_MISTY_M06_004 | Foxy | Thế mà ông vẫn cho hắn làm đầu bếp à? | And you still let him cook? |
| PICO_MISTY_M06_005 | Pico | Lần nào hắn kể, đàn chim cũng đông thêm. Lần cuối ta nghe thì đủ che kín mặt trời rồi! | The flock got bigger every time he told that story. By the last telling, there were enough gulls to blot out the sun! |
| FOXY_MISTY_M06_006 | Foxy | Hahaha! | Ha ha ha! |
| PICO_MISTY_M06_007 | Pico | ...Ngươi thấy buồn cười thật à? | ...You really think that's funny? |
| FOXY_MISTY_M06_008 | Foxy | Chứ sao! Thế lỡ tôi lạc trong sương thì ai thắp đèn cho tôi? | Of course! So if I get lost in the mist, who's going to light a lantern for me? |
| PICO_MISTY_M06_009 | Pico | Ta chứ ai! Không thắp được thì ta gọi. Gọi đến khi nào ngươi nghe thấy thì thôi. | Me, obviously! If I can't light one, I'll call for you until you hear me. |
| FOXY_MISTY_M06_010 | Foxy | Với cái giọng của ông thì chắc cả hòn đảo nghe thấy mất! | With that voice of yours, the whole island's going to hear you! |

**Diễn xuất:**

- Pico hào hứng khi Đèn Sao sáng trở lại.
- Foxy thực sự bật cười trước câu chuyện thùng cá.
- Pico khựng lại ở câu 007.
- Foxy không nhận ra nguyên nhân khiến Pico bất ngờ.
- Câu hỏi về việc lạc trong sương được nói bằng giọng nửa đùa nửa thật.
- Kết cảnh bằng việc Foxy cười rồi bước tiếp, Pico bay theo.

**Liên kết Journal:**

Tên đầu bếp thường xuyên kể lại chuyện thùng cá cho cả thủy thủ đoàn nghe.

Trong quyển nhật ký thứ ba, Pico từng kể lại câu chuyện ấy nhưng không có ai cười.

Lời hứa gọi Foxy nếu cậu bị lạc cũng gợi lại việc Pico từng đi khắp đảo, gọi tên từng thủy thủ mà không nhận được câu trả lời.

Không giải thích trực tiếp các liên kết này trong thoại.

**Chi tiết mở rộng cần duyệt:** Đàn chim trong câu chuyện ngày càng đông sau mỗi lần tên đầu bếp kể lại.

---

## M07 – Xóm phai màu

**Phòng:** 37.

**Trigger:** Nghỉ tại lửa trại lần đầu.

**Điều kiện:** Có thể bỏ qua.

**Kiểu thoại:** Tám hụt.

### M07 – Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M07_001 | Foxy | Nhà cửa còn nguyên thế này, hay tôi chọn một căn cho ông làm nhà thuyền trưởng nhé? | These houses look fine. Want me to pick one out for you, Captain? |
| PICO_MISTY_M07_002 | Pico | Không cần. | No. |
| FOXY_MISTY_M07_003 | Foxy | Mà người ở đây đi đâu hết rồi nhỉ? | Where did everyone go, anyway? |
| PICO_MISTY_M07_004 | Pico | Chắc dọn đi hết rồi. | Probably moved away. |
| FOXY_MISTY_M07_005 | Foxy | Dọn đi mà bỏ lại cả nồi niêu à? | And left all their pots behind? |
| FOXY_MISTY_M07_006 | Foxy | Này ông, đêm màn sương xuất hiện ông ở đâu thế? | Hey, where were you the night the mist came? |
| PICO_MISTY_M07_007 | Pico | Trên tàu. Cùng thủy thủ đoàn của ta. | On my ship. With my crew. |

**Diễn xuất:**

Pico không hùa theo câu đùa đầu tiên của Foxy.

Sau câu 005, Foxy nhìn vào căn nhà thêm một lát rồi mới hỏi về đêm màn sương xuất hiện.

Pico trả lời câu cuối ngắn gọn, dứt khoát. Không ngập ngừng quá rõ.

Foxy không hỏi thêm.

### M07_AFTER – Pico đã thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M07_AFTER_001 | Foxy | Nhà cửa còn nguyên thế này, hay tôi chọn một căn cho ông làm nhà thuyền trưởng nhé? | These houses look fine. Want me to pick one out for you, Captain? |
| PICO_MISTY_M07_AFTER_002 | Pico | Không cần. | No. |
| FOXY_MISTY_M07_AFTER_003 | Foxy | Ông từng tìm họ ở khu này chưa? | Did you ever look for them around here? |
| PICO_MISTY_M07_AFTER_004 | Pico | Rồi. Từng căn một. | Yeah. Every single house. |

**Diễn xuất:** Foxy nhìn những căn nhà. Hai người nghỉ ngơi mà không nói thêm.

**Liên kết Journal:** Lời nói dối trong bản thường mâu thuẫn với quyển nhật ký thứ ba, nơi Pico ghi lại việc quay về tàu nhưng không tìm thấy thủy thủ đoàn.

Bản AFTER không kể lại những chuyện Foxy đã biết sau lời thú nhận.

---

## M08 – Trại Rễ Cuối

**Phòng:** 02.

**Trigger:** Nghỉ tại lửa trại lần đầu.

**Điều kiện:** Có thể bỏ qua.

**Kiểu thoại:** Cãi vặt, kéo không khí lên trước trận Boss.

### M08 – Đã xem M04, Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M08_001 | Foxy | A! Bắt được chim gõ kiến rồi nhé! | Aha! Caught the woodpecker! |
| PICO_MISTY_M08_002 | Pico | Á! Ngươi làm gì thế?! | Gah! What are you doing?! |
| FOXY_MISTY_M08_003 | Foxy | Hóa ra ông quen con chim gõ kiến đó thật! | So you really did know that woodpecker! |
| PICO_MISTY_M08_004 | Pico | Ta đang mài mỏ! Vẹt cũng phải mài mỏ chứ! | I'm sharpening my beak! Parrots need to do that, too! |
| FOXY_MISTY_M08_005 | Foxy | Thế ông mài bên kia đi. Bên này sắp hết chỗ rồi kìa. | Try the other side, then. You're running out of room on this one. |
| PICO_MISTY_M08_006 | Pico | Ngươi có định nghỉ ngơi không hả?! | Are you going to get some rest or not?! |
| FOXY_MISTY_M08_007 | Foxy | Rồi rồi. Chúc ông mài mỏ vui vẻ! | All right, all right. Happy sharpening! |

### M08_NEW – Chưa xem M04, Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M08_NEW_001 | Foxy | Ông đang khắc gì lên cái cọc thế? | What are you carving into that post? |
| PICO_MISTY_M08_NEW_002 | Pico | Khắc gì đâu! Ta đang mài mỏ. | Carving? I'm sharpening my beak! |
| FOXY_MISTY_M08_NEW_003 | Foxy | Mài mỏ mà cũng phải khắc từng vạch à? | You make tally marks when you sharpen it? |
| PICO_MISTY_M08_NEW_004 | Pico | Ngươi là vẹt hay ta là vẹt? | Which one of us is the parrot here? |
| FOXY_MISTY_M08_NEW_005 | Foxy | Ông là vẹt. Còn cái cọc chắc sắp thành củi rồi. | You're the parrot. That post's about to become firewood, though. |
| PICO_MISTY_M08_NEW_006 | Pico | Đi nghỉ đi, tân binh! | Go get some rest, rookie! |

### M08_AFTER – Pico đã thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M08_AFTER_001 | Foxy | Lại đánh dấu nữa à, thuyền trưởng? | More tally marks, Captain? |
| PICO_MISTY_M08_AFTER_002 | Pico | Quen tay rồi. À không, quen mỏ rồi. | Force of habit. Or force of beak, I suppose. |
| FOXY_MISTY_M08_AFTER_003 | Foxy | Cho tôi khắc một vạch với. Lần này có hai người đến đây mà. | Let me add one. There are two of us here this time. |
| PICO_MISTY_M08_AFTER_004 | Pico | Khắc cho thẳng vào đấy! | Make sure it's straight! |
| FOXY_MISTY_M08_AFTER_005 | Foxy | Xong! Đẹp hơn của ông luôn. | Done! Looks better than yours. |
| PICO_MISTY_M08_AFTER_006 | Pico | Ngươi dùng dao! Ta dùng mỏ! | You've got a knife! I've only got a beak! |
| FOXY_MISTY_M08_AFTER_007 | Foxy | Thua thì nhận đi, thuyền trưởng! | Just admit defeat, Captain! |

**Diễn xuất:**

- Pico đang khắc dấu khi Foxy tiến lại gần.
- Trong bản thường, Pico giật mình và chống chế.
- Trong bản AFTER, Foxy khắc thêm một vạch bên cạnh dấu của Pico.
- Hai người kết thúc bằng một cuộc cãi vặt vui vẻ.

**Yêu cầu môi trường:** Bổ sung cọc gỗ có dấu khắc tại phòng 02. Trong nhánh AFTER, cần thể hiện thêm dấu khắc mới của Foxy nếu điều kiện triển khai cho phép.

---

## M09 – Trước trận chiến Seraphina

**Phòng:** 03.

**Trigger:** Lần đầu tiến vào phòng trước Boss.

**Điều kiện:** Bắt buộc, dùng chung mọi tiến trình.

**Kiểu thoại:** Pico cằn nhằn để giấu nỗi lo.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M09_001 | Pico | Khoan đã, tân binh! Chìa khóa ở trong kia. Thứ canh giữ nó chẳng để ai đến gần đâu. | Hold up, rookie! The key's in there, and whatever's guarding it doesn't let anyone get close. |
| FOXY_MISTY_M09_002 | Foxy | Vậy tôi vào xin nó một cách lịch sự nhé? | So I'll go in and ask nicely? |
| PICO_MISTY_M09_003 | Pico | Ngươi nghiêm túc được một lát không hả?! | Could you take something seriously for once?! |
| FOXY_MISTY_M09_004 | Foxy | Biết rồi. Ông cứ đợi tôi ở đây. | I know, I know. Wait here for me. |
| PICO_MISTY_M09_005 | Pico | Nhớ về nhanh đấy! Ta ghét nhất là phải chờ. | Don't take too long! I hate waiting. |
| FOXY_MISTY_M09_006 | Foxy | Ông đếm đến một trăm đi. | Count to a hundred. |
| PICO_MISTY_M09_007 | Pico | Một! Hai! Ba! Nhanh chân lên! | One! Two! Three! Get moving! |

**Diễn xuất:** Foxy tiến vào phòng Boss. Pico tiếp tục đếm trong lúc chờ.

Không cần phát tiếng đếm liên tục trong trận chiến.

Câu đùa này sẽ được nhắc lại ngay đầu M10.

---

## Thoại trước trận Seraphina

**Phòng:** 05. **Trigger:** lần đầu Foxy tới gần Seraphina. Chỉ phát một lần; thử lại hoặc đấu lại thì
vào trận ngay. Trận bắt đầu sau câu cuối. Thoại giai đoạn 3 giữ nguyên.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| dialogue_bosses_seraphina_intro_01 | Seraphina | Đứng lại! Đừng bước thêm nữa. | Stop! Not one step closer. |
| dialogue_bosses_seraphina_intro_02 | Foxy | Bà cần chiếc chìa khóa đó để làm gì? | What do you need that key for? |
| dialogue_bosses_seraphina_intro_03 | Seraphina | Con ta đang bệnh nặng. Đây là cơ hội cuối cùng của con ta. | My child is very sick. This is my child's last chance. |
| dialogue_bosses_seraphina_intro_04 | Foxy | Bà ở đây bao lâu rồi? | How long have you been here? |
| dialogue_bosses_seraphina_intro_05 | Seraphina | Ta... không nhớ. Nhưng ta đã hứa sẽ về! | I... don't remember. But I promised I'd come home! |
| dialogue_bosses_seraphina_intro_06 | Seraphina | Ngươi cũng đến để cướp nó, như tất cả bọn chúng! | You've come to take it, just like all the others! |

Không khẳng định chìa khóa chữa được bệnh và không nói số phận đứa trẻ; đó chỉ là niềm tin của bà.

---

## M10 – Sau trận chiến Seraphina

**Phòng:** 03.

**Trigger:** Sau khi đánh bại Seraphina, nhận chìa Flora và quay ra gặp Pico.

**Điều kiện:** Bắt buộc.

**Kiểu thoại:** Tâm sự 2.

**Mục đích:**

Foxy nhận ra Seraphina từng là một người mẹ. Cậu hiểu những quái vật trên đảo từng có cuộc sống và mong muốn riêng, đồng thời nhận ra không chỉ những kẻ tham lam mới bị mắc kẹt.

Foxy bắt đầu nghi ngờ Pico và nhìn lại mục đích của chính mình.

### M10 – Pico chưa thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M10_001 | Pico | Foxy! Ta đếm tới tám trăm rồi đấy! ...Ngươi có bị thương ở đâu không? | Foxy! I counted all the way to eight hundred! ...Are you hurt? |
| FOXY_MISTY_M10_002 | Foxy | Tôi không sao. | I'm fine. |
| PICO_MISTY_M10_003 | Pico | Sao thế? Có chuyện gì trong đó à? | What's wrong? Did something happen in there? |
| FOXY_MISTY_M10_004 | Foxy | Bà ấy nói con mình đang chờ ở nhà. Bà ấy đã hứa sẽ trở về. | She said her child was waiting at home. She'd promised to come back. |
| PICO_MISTY_M10_005 | Pico | Người ở lại cứ nghĩ ngày mai người mình chờ sẽ trở về. | When you're the one waiting, you keep thinking they'll come home tomorrow. |
| FOXY_MISTY_M10_006 | Foxy | Sao ông biết? | How would you know? |
| PICO_MISTY_M10_007 | Pico | Ta đoán thôi. | Just a guess. |
| FOXY_MISTY_M10_008 | Foxy | Bà ấy cần chìa khóa để cứu con. Còn tôi chỉ muốn được nổi danh. | She needed that key to save her child. I just wanted to make a name for myself. |
| FOXY_MISTY_M10_009 | Foxy | Bà ấy đâu phải kẻ như Blubberbeard. | She wasn't like Blubberbeard. |
| FOXY_MISTY_M10_010 | Foxy | Khoan đã... Bà ấy từng là người. Vậy những con quái vật tôi đã đánh cũng từng là người sao? | Wait... She was a person once. Were all those monsters I've fought people, too? |
| PICO_MISTY_M10_011 | Pico | ...Chắc vậy. | ...Probably. |
| FOXY_MISTY_M10_012 | Foxy | Ông biết chuyện này từ trước rồi, đúng không? | You already knew, didn't you? |
| PICO_MISTY_M10_013 | Pico | Về thôi, Foxy. Trời lạnh rồi. | Come on, Foxy. It's getting cold. |
| FOXY_MISTY_M10_014 | Foxy | Ông vẫn chưa trả lời tôi. | You still haven't answered me. |

**Diễn xuất bắt buộc:**

- Câu 001 bắt đầu bằng giọng trách móc vui vẻ. Khi nhận thấy vẻ mặt Foxy, Pico chuyển sang lo lắng.
- Sau câu 008, Pico định nói gì đó nhưng lại thôi. Chèn một khoảng lặng trước khi Foxy tiếp tục câu 009.
- Sau câu 009, Foxy nhìn lại phía phòng Boss rồi mới nhận ra chân tướng ở câu 010.
- Pico tránh ánh mắt Foxy khi trả lời câu 011.
- Foxy không nổi giận ở câu cuối. Cậu chỉ nhận ra Pico đang cố tình né tránh.

Khoảng lặng sau câu 008 là một nhịp diễn xuất riêng, không cần thêm hộp thoại chứa dấu ba chấm.

### M10_AFTER – Pico đã thú nhận

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M10_AFTER_001 | Pico | Foxy! Ta đếm tới tám trăm rồi đấy! ...Ngươi có bị thương ở đâu không? | Foxy! I counted all the way to eight hundred! ...Are you hurt? |
| FOXY_MISTY_M10_AFTER_002 | Foxy | Tôi không sao. | I'm fine. |
| PICO_MISTY_M10_AFTER_003 | Pico | Sao thế? | What's wrong? |
| FOXY_MISTY_M10_AFTER_004 | Foxy | Bà ấy nói con mình đang chờ ở nhà. Bà ấy đã hứa sẽ trở về. | She said her child was waiting at home. She'd promised to come back. |
| PICO_MISTY_M10_AFTER_005 | Pico | Ta hiểu cảm giác ấy. Cứ nghĩ ngày mai người mình chờ sẽ trở về. | I know that feeling. Thinking tomorrow might be the day they come home. |
| FOXY_MISTY_M10_AFTER_006 | Foxy | Ông nghĩ đứa trẻ ấy vẫn còn đợi không? | Do you think her child's still waiting? |
| PICO_MISTY_M10_AFTER_007 | Pico | Ta không biết, Foxy. | I don't know, Foxy. |
| FOXY_MISTY_M10_AFTER_008 | Foxy | Bà ấy cần chìa khóa để cứu con. Còn tôi chỉ muốn được nổi danh. | She needed that key to save her child. I just wanted to make a name for myself. |
| FOXY_MISTY_M10_AFTER_009 | Foxy | Bà ấy đâu phải kẻ như Blubberbeard. Vậy mà cuối cùng vẫn mắc kẹt ở đây. | She wasn't like Blubberbeard. But she still ended up trapped here. |
| PICO_MISTY_M10_AFTER_010 | Pico | Ừ. Bà ấy chỉ muốn trở về với con mình. | Yeah. She just wanted to get back to her child. |
| FOXY_MISTY_M10_AFTER_011 | Foxy | Này ông, liệu chúng ta có thể làm gì đó cho những người trên đảo này không? | Hey, do you think there's anything we can do for the people here? |
| PICO_MISTY_M10_AFTER_012 | Pico | Ta cũng muốn biết điều đó. | I'd like to find out, too. |

**Diễn xuất:** Chèn khoảng lặng sau câu 008 tương tự bản thường.

Ở nhánh này, Foxy không khám phá lại việc quái vật từng là người. Điều mới cậu nhận ra là những người có mong muốn tốt đẹp cũng có thể trở thành nạn nhân của lời nguyền.

---

## M10 – Đoạn kết theo số chìa khóa

### M10_KEYS2 – Tổng cộng hai chìa khóa

**Điều kiện:** Misty là khu vực thứ hai được hoàn thành. Pico chưa thú nhận.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M10_KEYS2_001 | Pico | ...Để khi khác đi, Foxy. | ...Not now, Foxy. |
| FOXY_MISTY_M10_KEYS2_002 | Foxy | Được rồi. Nhưng tôi muốn tìm hiểu xem có cách nào giúp họ không. | All right. But I want to find out if there's a way to help them. |
| PICO_MISTY_M10_KEYS2_003 | Pico | Ngươi vẫn muốn tiếp tục chuyến đi chứ? | You still want to keep going, don't you? |
| FOXY_MISTY_M10_KEYS2_004 | Foxy | Tất nhiên. Tôi còn chưa trở thành hải tặc huyền thoại mà. | Of course. I'm not a legendary pirate yet. |
| FOXY_MISTY_M10_KEYS2_005 | Foxy | Khi xong chuyện ở đây, ông có muốn cùng tôi ra khơi không? | When we're done here, would you like to sail with me? |
| PICO_MISTY_M10_KEYS2_006 | Pico | Cùng ngươi á? | With you? |
| FOXY_MISTY_M10_KEYS2_007 | Foxy | Ừ. Nhưng lần này tôi làm thuyền trưởng nhé. | Yeah. But I'm the captain this time. |
| PICO_MISTY_M10_KEYS2_008 | Pico | Cứ tìm hết chìa khóa trước đi, tân binh. | Let's find those keys first, rookie. |

**Diễn xuất:** Pico bất ngờ và vui trước lời mời, nhưng không nhận lời hẳn.

**Quy tắc:** Nếu lời mời đã xuất hiện ở đây, không phát lại cảnh mời Pico ra khơi tại Vịnh Lưu Lạc hoặc bất kỳ khu vực nào khác.

---

### M10_KEYS3 – Tổng cộng ba chìa khóa

**Điều kiện:** Misty là khu vực thứ ba được hoàn thành. Pico chưa thú nhận.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M10_KEYS3_001 | Pico | Foxy, khi về Vịnh Lưu Lạc, ta có chuyện muốn nói với ngươi. | Foxy, when we get back to Castaway Cove, there's something I need to tell you. |
| FOXY_MISTY_M10_KEYS3_002 | Foxy | Được. Tôi sẽ nghe. | All right. I'll listen. |
| FOXY_MISTY_M10_KEYS3_003 | Foxy | Tôi muốn biết chuyện gì đã xảy ra với những người ở đây. | I want to know what happened to the people here. |
| PICO_MISTY_M10_KEYS3_004 | Pico | Ừ. Về thôi. | Yeah. Let's head back. |

**Quy tắc:**

Không thực hiện cảnh thú nhận tại đây.

Cảnh thú nhận sẽ tự động kích hoạt khi Foxy quay về Vịnh Lưu Lạc với ba chìa khóa.

Không nhắc lại lời mời cùng ra khơi.

---

### M10_KEYS4 – Tổng cộng bốn chìa khóa

**Điều kiện:** Misty là khu vực cuối cùng được hoàn thành và Pico đã thú nhận.

**Sử dụng sau M10_AFTER.**

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| PICO_MISTY_M10_KEYS4_001 | Pico | Đủ bốn chìa rồi. Có lẽ nơi chúng dẫn tới sẽ cho chúng ta câu trả lời. | That's all four keys. Maybe we'll find some answers wherever they lead. |
| FOXY_MISTY_M10_KEYS4_002 | Foxy | Hy vọng vậy. Tôi không muốn rời đảo mà bỏ mặc mọi chuyện thế này. | I hope so. I don't want to leave this island with things the way they are. |
| PICO_MISTY_M10_KEYS4_003 | Pico | Vậy thì chúng ta đi nốt chặng cuối nào. | Then let's finish this journey. |
| FOXY_MISTY_M10_KEYS4_004 | Foxy | Ừ. Đi thôi, thuyền trưởng. | Yeah. Let's go, Captain. |

---

### M10_RETURN_FOR_KEY – Chưa nhặt chìa khóa Flora

**Điều kiện:** Foxy đã đánh bại Seraphina nhưng chưa nhận Ancient Key of Flora.

| Khóa | Người nói | Tiếng Việt | English |
|---|---|---|---|
| FOXY_MISTY_M10_RETURN_FOR_KEY | Foxy | Khoan, chiếc chìa khóa vẫn còn trong kia. Ông đợi tôi một lát nhé. | Wait, the key's still in there. Give me a moment. |

**Quy tắc kích hoạt:**

- Nếu Foxy chưa nhặt chìa Flora, chỉ phát câu thoại trên.
- Không phát M10 hoặc M10_AFTER.
- Không phát đoạn kết theo số chìa khóa.
- Không đánh dấu M10 đã hoàn thành.
- Sau khi Foxy nhặt chìa và quay lại gặp Pico, phát toàn bộ M10 hoặc M10_AFTER, sau đó phát đoạn kết tương ứng.
- Không phát lại M10 sau khi cảnh đã hoàn thành.

---

# TỔNG THỂ NHỊP THOẠI MISTY SWAMP

| Cảnh | Nhịp thoại | Vai trò Narrative |
|---|---|---|
| M02 | Tám chuyện | Giới thiệu Đèn Sao và khu phố |
| M03 | Trêu chọc | Thể hiện sự thân thiết |
| M04 | Cãi vặt | Mở trò đùa chim gõ kiến |
| M05 | Lặng | Gợi mở số phận cư dân |
| M06 | Tâm sự 1 | Câu chuyện thùng cá và lời hứa tìm Foxy |
| M07 | Tám hụt | Pico nói dối về đêm màn sương xuất hiện |
| M08 | Cãi vặt | Nhắc lại trò đùa chim gõ kiến |
| M09 | Cằn nhằn | Pico bắt đầu đếm trong lúc chờ Foxy |
| M10 | Tâm sự 2 | Kết thúc trò đếm, nhận ra chân tướng và nghi ngờ Pico |

---

# QUY TẮC TRIỂN KHAI CHUNG

## 1. Trạng thái thú nhận

Sử dụng trạng thái xác nhận người chơi đã thực sự xem cảnh Pico thú nhận.

Không chỉ dựa vào số lượng chìa khóa.

Các cảnh có bản thay thế:

- M04_AFTER.
- M05_AFTER.
- M07_AFTER.
- M08_AFTER.
- M10_AFTER.

Các cảnh dùng chung:

- M02.
- M03.
- M06.
- M09.

## 2. Cảnh tùy chọn

M04, M07 và M08 có thể bị bỏ qua.

M08 chỉ nhắc lại trò đùa chim gõ kiến nếu người chơi đã xem M04.

M10 phải truyền tải đầy đủ chân tướng của Misty ngay cả khi người chơi bỏ qua toàn bộ cảnh tùy chọn và không đọc Journal.

## 3. Lời mời cùng ra khơi – Mốc hai chìa khóa

Lời mời cùng ra khơi là sự kiện phát triển mối quan hệ chung của Foxy và Pico, không phải sự kiện độc quyền của Misty.

Nếu Misty được hoàn thành thứ hai, lời mời xuất hiện trong M10_KEYS2.

Nếu một khu vực khác được hoàn thành thứ hai, lời mời cần xuất hiện tại khu vực đó hoặc trong một cảnh chung tại Vịnh Lưu Lạc.

Cần có trạng thái ghi nhận lời mời đã xuất hiện để tránh lặp thoại.

Không mặc định rằng cảnh K02 đã tồn tại trong repo.

## 4. Lời thú nhận – Mốc ba chìa khóa

Khi Foxy quay về Vịnh Lưu Lạc với ba chìa khóa, tự động kích hoạt cảnh Pico thú nhận nếu chưa xem.

Cảnh thú nhận cần hoàn thành trước khi Foxy tiếp tục sang khu vực cuối cùng.

Sau cảnh này:

- Foxy biết thủy thủ đoàn Pico đã mất tích.
- Foxy biết Pico từng đi tìm họ khắp đảo.
- Foxy hiểu ý nghĩa của các dấu khắc.
- Foxy biết Pico đã che giấu chuyện quái vật từng là người.
- Foxy nhận quyển nhật ký thứ ba của Pico.
- Các cảnh AFTER được mở.

Không mặc định rằng cảnh K03 đã tồn tại trong repo.

Cần xử lý dự phòng đối với save cũ hoặc trường hợp người chơi có đủ bốn chìa nhưng chưa xem lời thú nhận.

## 5. Giới hạn tiết lộ

Không tiết lộ:

- Nguồn gốc thực sự của màn sương.
- Cơ chế khiến cư dân biến thành quái vật.
- Sự thật về Kraken.
- Số phận thủy thủ đoàn Pico.
- Số phận đứa con Seraphina.
- Linh hồn Seraphina đã được giải thoát hay chưa.
- Người làm vỡ Đèn Sao.
- Kết cục cuối cùng của hành trình.

Không sử dụng human trong bản tiếng Anh để chỉ cư dân trước khi biến đổi.

Không xác nhận Pico từng quen Seraphina.

Không nhắc đến sự kiện tại vùng lửa và vùng gió.

---

# YÊU CẦU MÔI TRƯỜNG

## Phòng 01 – Trại Đước Già

Cần có cọc gỗ với những dấu khắc thẳng hàng để phục vụ M04.

## Phòng 24 – Nghĩa địa thủy thủ

Bổ sung bia mộ hoặc bảng tên trên các cây thập giá hiện có.

Cần thể hiện được hành động Pico xem từng ngôi mộ.

Không cần tạo tên riêng hoặc tiểu sử cho những người được chôn tại đây.

## Phòng 02 – Trại Rễ Cuối

Bổ sung cọc gỗ có dấu khắc để phục vụ M08.

Trong nhánh AFTER, Foxy có thể khắc thêm một vạch bên cạnh dấu của Pico.

## Phòng 03 – Trước và sau Boss

Pico bắt đầu đếm ở M09.

Không cần chạy bộ đếm thực tế hoặc phát âm thanh đếm liên tục.

Con số tám trăm trong M10 là lời cằn nhằn mang tính phóng đại của Pico, không phải thời gian chiến đấu thực tế.

---

# ĐÈN ĐỢI KHÁCH (nhiệm vụ phụ của thành phố, duyệt 28/12/2026)

Người khách luôn mang tên "???". Không ai gọi tên, Foxy và Pico không đoán hộ.

## Sau chiếc đèn đầu tiên

| Người nói | VI | EN |
| --- | --- | --- |
| Foxy | Ông thấy không? Vừa có người ở đây mà! | Did you see that? There were people here! |
| Pico | Thấy. Chuyện cũ thôi, đèn tắt là hết. | I saw. Just an old memory. It goes when the light does. |
| Foxy | Họ treo đèn đợi ai thế nhỉ? | Who were they leaving a light on for? |
| Pico | Ta chịu. Mà đợi người thì chẳng ai treo mỗi một chiếc đâu. | Beats me. But nobody waits up with just one lantern. |

## Phòng 37: bữa cơm

| Người nói | VI | EN |
| --- | --- | --- |
| Người mẹ | Chị ngồi xuống đây. Nhà thêm cái bát chứ mấy. | Come, sit down. It's only one more bowl. |
| ??? | Tôi không có gì để trả đâu. | I have nothing to pay you with. |
| Người mẹ | Ai đòi chị trả? | Who asked you to? |

## Phòng 08: kể chuyện

| Người nói | VI | EN |
| --- | --- | --- |
| Đứa bé | Rồi sao nữa hả cô? | And then what happened? |
| ??? | ...Rồi người mẹ về tới nhà. | ...Then the mother came home. |
| Đứa bé | Cô khóc à? | Are you crying? |

## Phòng 21: chia tay

| Người nói | VI | EN |
| --- | --- | --- |
| Người mẹ | Đi cùng nhà tôi đi chị. Ở đây hết yên rồi. | Come with us. It isn't safe here anymore. |
| ??? | Tôi chưa về được. Tôi hứa với con tôi rồi. | I can't go back yet. I made my child a promise. |

## Phòng 44: chờ thuyền

| Người nói | VI | EN |
| --- | --- | --- |
| Người cha | Xuồng sắp đi rồi. Mình không đợi được nữa đâu. | The boat's leaving. We can't wait any longer. |
| Người mẹ | Một đêm nữa thôi. | Just one more night. |

## Phòng 10: treo đèn (hai câu ??? vọng tới sau khi mẹ con đã tan)

| Người nói | VI | EN |
| --- | --- | --- |
| Đứa bé | Treo xa thế này cô ấy có thấy không mẹ? | Will she see it all the way out here? |
| Người mẹ | Thấy chứ. Nên mình mới treo nhiều. | She will. That's why we hung so many. |
| ??? | Đèn nhà ai còn sáng thế kia... | Someone's left a light on... |
| ??? | Không. Chưa về được. | No. I can't go back yet. |

## Phòng 02: chưa đủ năm đèn

| Người nói | VI | EN |
| --- | --- | --- |
| Foxy | Hình như trong phố còn đèn chưa thắp. | I think there are still lanterns out there to light. |

## Phòng 02: cảnh kết (câu ??? sau khi cả nhà đã tan)

| Người nói | VI | EN |
| --- | --- | --- |
| Đứa bé | Cô ấy về chưa mẹ? | Is she back yet? |
| Người mẹ | Chưa. Con ngủ đi, đèn vẫn sáng mà. | Not yet. Go to sleep. The light's still on. |
| ??? | Đợi thêm một chút nữa thôi. | Just a little longer. |
