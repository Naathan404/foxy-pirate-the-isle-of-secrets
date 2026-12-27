# Chỉ dẫn gimmick (`GimmickCue`)

Gimmick **không có chữ nổi** trên đầu. Người chơi đọc nó qua hai thứ, đều do
[`gimmick_cue.gd`](../../world/gimmick/cue/gimmick_cue.gd) vẽ:

1. **Vòng cọ vẽ dưới chân gimmick.** Đồ trang trí không bao giờ có vòng, nên thấy vòng là biết
   vật đó phản ứng với Foxy.
2. **Thẻ giấy nhỏ có phím cần bấm.** Mỗi lúc chỉ một thẻ, của gimmick gần nhất, khi Foxy đứng
   cạnh (`card_range_meters`). Dùng lại khung `interaction_prompt.tscn`. Khi Foxy đứng phía sau
   gimmick, thẻ tự nhích lên trên đầu Foxy để không che mặt
   ([`PlayerCardLift`](../../ui/shared/player_card_lift.gd), dùng chung với prompt nói chuyện).

| Vòng (`Ring`) | Màu | Nghĩa |
| --- | --- | --- |
| `STRIKE` | Vàng, mũi tên quanh vòng | Đánh vào đây |
| `STEP` | Xanh bạc hà, dấu chân | Bước vào hoặc bấm tương tác |
| `DIAL` | Theo script | Đang đếm giờ hoặc đang đầy dần (12 nấc) |
| `BLOCKED` | Xanh xám, gạch chéo | Chưa dùng được; thẻ nói phải làm gì trước |
| `HIDDEN` | – | Xong việc hoặc không còn gì để làm |

Đỏ chỉ dành cho **chỗ nguy hiểm**: `MistyRhythmZone`, cành khô (08), khe máu còn chảy (18). Không
dùng đỏ cho vòng của thứ người chơi nên đánh hoặc bước vào.

`aim` vẽ thêm mũi tên chỉ hướng gimmick sẽ văng khi bị đánh: `FREE` theo hướng ngắm của Foxy
(thùng pháo, quan tài, đá máu, bầu nổ), `SIDEWAYS` chỉ đông hoặc tây (cây khô). Script đọc
`aimed_direction` để biết đòn sắp tới sẽ đẩy gimmick về đâu (khe máu phòng 18 sáng vàng khi hướng
đẩy đưa đá về phía nó).

## Dùng trong gimmick mới

- Thêm instance `gimmick_cue.tscn` tên `Cue` vào scene, đặt ở chân gimmick. Chọn `ring`, `prompt`
  (khóa dịch, có đủ EN và VI), `key`, cỡ vòng và chiều cao thẻ trong Inspector.
- Script gọi `_cue`: `reset()` về trạng thái mời, `finish()` khi xong, `block(khóa)` khi bị chặn,
  `dial(phần, màu)` khi đếm, `recover(phần, khóa)` khi hồi lại, `announce(khóa)` cho một thông
  báo ngắn ở giữa màn hình, `count_use()` sau mỗi lần dùng.
- Thẻ tự ẩn khi Foxy bị giữ yên (hội thoại, đang làm việc khác) hoặc khi có nút tương tác đang
  hiện. Gimmick vẫn cần thẻ trong lúc đó thì bật `shows_while_busy` (câu cá phòng 43, vỏ ốc
  phòng 23).
- **Một nhát chém, một lần tính:** hitbox đánh lại mỗi khung vật lý vào vật trả về 0 sát thương.
  Gimmick đếm số đòn phải hỏi [`GimmickBlow.is_new(damage)`](../../world/gimmick/misty_mechanisms/gimmick_blow.gd)
  trước khi cộng.
- **Quay lại phòng đã giải xong:** gimmick giải một lần phải hiện đúng trạng thái đã xong (trụ
  sáng, gương dẫn tia tới tượng) và gọi `finish()`, kể cả khi xong từ lần vào trước. Chỉ thứ còn
  dùng được (thùng nổ, bù nhìn, chuông choáng, trò chơi ở chợ) mới tiếp tục mời.
- `learn_key`: **mọi gimmick mời Foxy thao tác đều phải có**, cùng loại thì chung khóa. Script gọi
  `count_use()` một lần cho mỗi lần dùng được; sau 3 lần (`USES_TO_LEARN`) thẻ thôi hiện ở mọi
  phòng, vòng vẫn còn. Thẻ báo trạng thái (đếm ngược, "Trụ đang ngập nước", tiến độ) vẫn hiện:
  đó là thẻ không có phím và khác thẻ mời. Trụ cần Cung Bão Tố (41) luôn nhắc tên vũ khí.
- Hiệu ứng "việc này làm chỗ kia đổi" (nước chim phun, điện chạy tới cầu, bào tử lan) dùng
  [`GimmickSignal.send`](../../world/gimmick/cue/gimmick_signal.gd): một chuỗi giọt sáng bay
  theo vòng cung.
- Vòng đích đáp và vòng vang dùng `GimmickCue.make_ring(đường_kính)`.
- Câu trên thẻ: một gợi ý ngắn về việc cần làm, không số liệu, không giải thích cơ chế, không ghi
  lại tên phím.

Không đặt đồ trang trí cùng hình với gimmick trong cùng một phòng (đụn rơm, bù nhìn, cửa cống,
bụi cây cắt tỉa, ghế đá, thùng hàng). Nếu cần lấp chỗ, chọn món khác hình.

Ảnh: `assets/sprites/effects/gimmick/gimmick_cue_ring.png` (640 px, 16 khung),
`gimmick_cue_arrow.png` (128×256).
