# Brief soạn thoại: Pico ở trụ Ngọc Thủy Triều

Gửi cho Codex. Nhiệm vụ: **chỉ soạn lời thoại VI và EN**, trả về đúng định dạng ở mục 6.
Đừng sửa code, scene hay file `.tres`; người nhận sẽ tự chèn.

## 1. Bối cảnh và luồng game
Foxy (nhân vật chính, cậu bé cáo, thủy thủ tập sự) cùng Pico (con vẹt, cựu thuyền trưởng
hải tặc bị lời nguyền nhốt trong hình hài vẹt) đang ở **Coral Valley**, phòng `room_05`.
Ở đây có **trụ đá khắc chữ** (trụ Ngọc Thủy Triều) và **lửa trại** ngay trước trụ. Foxy cần
gom **5 viên Ngọc Thủy Triều** rải khắp vùng, rồi đặt đủ vào 5 ổ trên trụ để mở đường tới
boss Blubberbeard.

Luồng hai cảnh, **Pico đã đứng sẵn gần trụ** khi Foxy vào phòng:

1. Foxy bấm vào trụ, đọc dòng khắc (độc thoại có sẵn, **chỉ còn một dòng**): *"Trên trụ khắc:
   Dâng đủ năm giọt lệ thủy triều, đường đến thuyền trưởng sẽ mở."* Foxy **chưa nói thêm gì**.
2. **Cảnh 1:** Pico nói tiếp ngay, bảo Foxy nghỉ ngơi ở lửa trại trước và gài một điều khiến
   Foxy tò mò. Xong cảnh, game giao nhiệm vụ "nghỉ ở lửa trại" (khóa lối ra tới khi nghỉ).
3. Foxy nghỉ ở lửa trại.
4. **Cảnh 2:** nghỉ xong, Pico nói tiếp. Pico kể về quá khứ của ông, và giải thích 5 viên ngọc
   cùng cách dùng. Foxy tò mò hỏi. Có một đoạn nhánh theo việc Foxy có ngọc trong túi hay không.
   Hết cảnh, **Nhật ký Pico tự mở** (game hiện thông báo riêng) và Pico bay đi.
5. Người chơi tự đi tìm ngọc rồi đặt vào trụ. Lúc cổng mở, một cảnh khác đã có sẵn lo phần
   Pico (**không thuộc việc của bạn**).

## 2. Phải đọc trước khi viết
- `docs/lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md`: **nguồn canon duy nhất**.
  Đọc §5.1 (hồ sơ Pico), §11 (mức tiết lộ), §13 (glossary song ngữ), §14.1 đến §14.5
  (tiêu chuẩn hội thoại song ngữ). Các bản Narrative Context cũ chỉ để tham khảo lịch sử.
- `AGENTS.md`, mục "Nội dung cho người chơi: dễ hiểu và tự nhiên là bắt buộc".
- Lời thoại Pico hiện có (giọng, nhịp): `dialog/localization/dialogue_en.tres` và
  `dialogue_vi.tres`, các khóa `PICO_CORAL_P05*`, `P06*`, `P08*`, `P09*`, `P10*`.
- Nhật ký Pico (nội dung người chơi sắp nhận): khóa `NPC_NOTE_PICO_CAPTAIN_LOG_BODY` trong
  `ui/localization/gameplay_en.tres` (dòng 196) và `gameplay_vi.tres`. Đừng nhắc lại hay mâu
  thuẫn với nội dung nhật ký.
- Độc thoại Foxy ở trụ: `dialog/world/tide_gate/tide_gate_inspect.dtl` (nay chỉ còn dòng khắc).

## 3. Quy tắc viết
- **Pico (VI):** xưng "ta", gọi Foxy "ngươi". **Foxy (VI):** xưng "tôi". EN: nói tự nhiên,
  dùng viết tắt (I'm, don't) khi hợp giọng.
- Giọng Pico: tinh tướng, hoạt ngôn, hay khoe chuyện cũ, càu nhàu, trêu "tân binh". Quan tâm
  thật nhưng giấu dưới lời châm chọc. Hiếm khi nhận mình cô đơn.
- **Chỉ dùng điều lore đã có về Pico:** cựu thuyền trưởng, từng có thủy thủ đoàn, mất đồng đội
  khi lời nguyền bùng phát, mắc kẹt trong hình hài vẹt, hay khoe chuyện cũ, che giấu vì sợ bị
  bỏ lại. **Không** đặt tên, số lượng, tuổi hay số phận cụ thể cho thủy thủ.
- **Nguồn gốc Ngọc Thủy Triều chưa có canon. Chủ dự án chọn cách "gợi ý, không khẳng định":**
  khi nhắc tới ngọc, Pico thấy quen một cách khó hiểu (kiểu ánh sáng này ông từng thấy ở đâu
  đó), rồi **lảng đi hoặc chối**. **Tuyệt đối không nói ra** thủy thủ đoàn của ông hóa thành
  ngọc, và không để Foxy kết luận điều đó. Đáp án sẽ để dành cho cảnh Pico thú nhận về sau.
- **Không tiết lộ:** sự thật về Kraken, lời nguyền, vụ sụp đổ hay tàn sát trên đảo, thủy thủ đoàn
  giờ ở đâu (cảnh lửa trại cũ có lời nói dối "chắc đang lênh đênh vùng biển nào đó", đừng mâu
  thuẫn). Không thêm bí mật, tiểu sử hay quyền năng mới. Không tự giải quyết `TBD` / `CONFLICT`.
- **Đừng lặp lại dòng khắc.** Foxy vừa đọc nó rồi. Pico có thể nhắc "dòng khắc trên trụ".
- **Không nói số ngọc cụ thể** (không "ba viên", "năm viên"). Dùng "mấy viên", "vài viên",
  "đủ cả", "còn thiếu". **Cách dùng** nói đúng như game: cầm đủ ngọc rồi bấm vào trụ để đặt.
- **Không nhắc việc đưa hay mở nhật ký** trong lời thoại. Game tự hiện thông báo sau cảnh 2.
- VI và EN là **hai bản viết tự nhiên độc lập**, cùng ý và sắc thái. **Không dịch từng chữ**,
  không giữ cú pháp tiếng Anh trong câu Việt hay ngược lại.
- Dùng tên đúng glossary §13 (ví dụ Ngọc Thủy Triều / Tide Pearl). Không trộn tiếng Anh vào
  bản VI nếu đã có tên Việt.
- Không BBCode, không markdown, không `\n`, không tên người nói trong câu, không emoji.
  Mỗi dòng tối đa **hai câu ngắn, dưới 110 ký tự** mỗi ngôn ngữ (khung hội thoại hẹp).
- Câu ngắn, từ quen thuộc, nói rõ điều người chơi cần biết.
- Hai nhân vật thay phiên nhau; mỗi bên không nói quá 2 dòng liền. Tránh thuyết minh dài. Để
  **Foxy tự tò mò hỏi**, đừng để Pico tự giảng một mạch.

## 4. Các cảnh cần viết
Khóa dòng: `PICO_CORAL_<CẢNH>_NNN` hoặc `FOXY_CORAL_<CẢNH>_NNN`. Tiền tố quyết định người
nói. Đánh số `001`, `002`, ... liên tục theo thứ tự nói, không bỏ số, mỗi cảnh đánh số riêng.

### Cảnh 1: `P06A` (ngay sau dòng khắc)
- Pico **đã đứng gần trụ**, không có cảnh bay tới. Mở đầu như đang nhìn Foxy đọc dòng khắc.
- Nội dung: Pico bảo Foxy nghỉ ngơi ở lửa trại trước khi làm gì tiếp, và **gài một điều khiến
  Foxy tò mò** (ví dụ ông có chuyện muốn kể, hoặc ông biết gì đó về mấy viên ngọc) mà không nói
  hết. Foxy phản ứng ngắn, đồng ý nghỉ.
- **Kết thúc bằng việc Pico ở lại**, không chào tạm biệt, không bay đi. Foxy sắp nghỉ.
- Không có nhánh. Độ dài: 4 đến 6 dòng.

### Cảnh 2, gồm 4 đoạn phát nối tiếp: `P06B`, rồi `P06C` hoặc `P06D`, rồi `P06E`
Cảnh bắt đầu **ngay sau khi Foxy nghỉ xong** (Foxy vừa tỉnh lại ở lửa trại, Pico ở gần).

- **`P06B` (chung, quá khứ).** Foxy nhắc Pico nói sẽ kể chuyện. Pico kể về quá khứ thuyền trưởng
  và thủy thủ đoàn, thiên về chuyện vui, thân thiết thời lênh đênh (có thể tham khảo giọng cảnh
  cũ ở mục 5, nhưng viết chuyện mới, đừng lặp thùng cá hay chim biển). Foxy xen vào hỏi,
  rồi câu chuyện dẫn sang mấy viên ngọc. Độ dài: 8 đến 10 dòng.
- **`P06C` (nhánh: Foxy đang có ngọc trong túi).** Pico để ý Foxy đã mang ngọc, trêu hoặc khen
  kiểu cợt nhả. Không nói số. Đủ thì đặt, chưa đủ thì đi tìm thêm. Độ dài: 3 đến 4 dòng.
- **`P06D` (nhánh: Foxy chưa có viên nào).** Pico nói Foxy chưa có ngọc, gợi ý tìm ở **lối đi
  quanh vùng nước** và hỏi **Silas** (người bán hàng, rất rành đồ có giá). Độ dài: 3 đến 4 dòng.
- **`P06E` (chung, ngọc và cách dùng, kết cảnh).** Pico giải thích 5 viên ngọc là gì ở mức
  người chơi cần biết, nói cách dùng (cầm đủ rồi bấm vào trụ), **gợi ý theo cách B** (nhìn ngọc
  thấy quen, rồi lảng đi), và **kết cảnh bằng lời tạm biệt rồi bay đi**. Phải đọc tự nhiên sau cả
  `P06C` lẫn `P06D`, không phụ thuộc chi tiết nhánh trước. Độ dài: 6 đến 8 dòng.

Thứ tự phát: `P06B`, rồi `P06C` hoặc `P06D`, rồi `P06E`.

## 5. Cảnh lửa trại cũ (chỉ tham khảo giọng và nhịp, **không viết lại**, sẽ bị thay)

| Khóa | EN | VI |
|---|---|---|
| PICO_001 | Back when I sailed, we'd sit around a fire like this whenever we made landfall. | Hồi còn lênh đênh trên biển, ta cũng thường ngồi bên lửa trại thế này mỗi khi cập bến. |
| FOXY_002 | Another story from the old days? | Lại chuyện ngày xưa của ông à? |
| PICO_003 | Hear me out! One of my crew brought a whole barrel of fish aboard and forgot to put the lid on. | Nghe hết đã! Có lần, một tên trong thủy thủ đoàn của ta mang cả thùng cá lên tàu mà quên đậy nắp. |
| FOXY_004 | What happened? | Rồi sao? |
| PICO_005 | By morning the ship was covered in gulls! Took us half the day to chase them off. | Đến sáng hôm sau, cả con tàu đầy chim biển! Bọn ta mất cả buổi mới đuổi được chúng đi. |
| FOXY_006 | Ha! Did you make him pay for it? | Ha ha! Thế ông không phạt hắn à? |
| PICO_007 | Of course! Made him scrub the deck. Then the whole crew pitched in to help him. | Có chứ! Ta bắt hắn lau sạch boong tàu. Cuối cùng cả đám lại xúm vào giúp hắn. |
| FOXY_008 | Sounds like a fun crew. | Thủy thủ đoàn của ông có vẻ vui nhỉ? |
| PICO_009 | Yeah... A pack of fools, but they were good at what they did. | Ừ... Toàn một lũ ngốc, nhưng được việc lắm. |
| FOXY_010 | Where are they now? | Giờ họ đâu rồi? |
| PICO_011 | ... | ... |
| PICO_012 | Probably sailing some far-off sea. | Chắc đang lênh đênh ở vùng biển nào đó thôi. |
| FOXY_013 | Then why aren't you with them? | Vậy sao ông không đi cùng họ? |

## 6. Định dạng trả về
Trả về **một file markdown** theo đúng mẫu này, mỗi cảnh một bảng, **không thêm lời giải thích
trong bảng**:

```
## P06A
| Key | EN | VI |
|---|---|---|
| PICO_CORAL_P06A_001 | ... | ... |
| FOXY_CORAL_P06A_002 | ... | ... |
```

Làm đủ 5 bảng: `P06A`, `P06B`, `P06C`, `P06D`, `P06E`. Dùng dấu nháy thường (`'`, `"`) và
dấu ba chấm `...`; người nhận tự xử lý escape. Cuối file thêm mục **Ghi chú** (tối đa 6
dòng) nếu bạn gặp điều lore chưa chắc hoặc cần chủ dự án quyết định. Đừng tự quyết thay.

## 7. Tự kiểm tra trước khi gửi
- [ ] Mỗi cảnh có cả EN và VI, cùng số dòng, cùng người nói, cùng ý.
- [ ] Không có dòng nào quá 110 ký tự hoặc hơn hai câu.
- [ ] VI không còn dấu vết dịch từng chữ; EN nghe như người nói thật.
- [ ] Pico xưng "ta", Foxy xưng "tôi" nhất quán. Tên riêng và thuật ngữ đúng glossary §13.
- [ ] Không có số ngọc cụ thể; không lặp dòng khắc; không nhắc việc đưa nhật ký.
- [ ] Không khẳng định thủy thủ đoàn hóa thành ngọc; không tiết lộ Kraken, lời nguyền hay sự sụp đổ.
- [ ] `P06A` kết thúc với Pico ở lại; `P06E` kết thúc với Pico bay đi.
- [ ] `P06E` đọc tự nhiên sau cả `P06C` lẫn `P06D`.
- [ ] Mỗi cảnh đọc lên vẫn đúng khi người chơi chỉ nghe đúng cảnh đó.
