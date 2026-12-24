# Chỉ dẫn gimmick (`GimmickCue`)

Gimmick **không có chữ nổi** trên đầu. Người chơi đọc nó qua hai thứ, đều do
[`gimmick_cue.gd`](../../world/gimmick/cue/gimmick_cue.gd) vẽ:

1. **Vòng cọ vẽ dưới chân gimmick.** Đồ trang trí không bao giờ có vòng, nên thấy vòng là biết
   vật đó phản ứng với Foxy.
2. **Thẻ giấy nhỏ có phím cần bấm.** Mỗi lúc chỉ một thẻ, của gimmick gần nhất, khi Foxy đứng
   cạnh (`card_range_meters`). Dùng lại khung `interaction_prompt.tscn`.

| Vòng (`Ring`) | Màu | Nghĩa |
| --- | --- | --- |
| `STRIKE` | Vàng, mũi tên quanh vòng | Đánh vào đây |
| `STEP` | Xanh bạc hà, dấu chân | Bước vào hoặc bấm tương tác |
| `DIAL` | Theo script | Đang đếm giờ hoặc đang đầy dần (12 nấc) |
| `BLOCKED` | Xanh xám, gạch chéo | Chưa dùng được; thẻ nói phải làm gì trước |
| `HIDDEN` | – | Xong việc hoặc không còn gì để làm |

Đỏ chỉ dành cho **vùng nguy hiểm** (`MistyRhythmZone`), không dùng cho vòng.

`aim` vẽ thêm mũi tên chỉ hướng gimmick sẽ văng khi bị đánh: `FREE` theo hướng ngắm của Foxy
(thùng pháo, quan tài, đá máu, bầu nổ), `SIDEWAYS` chỉ đông hoặc tây (cây khô).

## Dùng trong gimmick mới

- Thêm instance `gimmick_cue.tscn` tên `Cue` vào scene, đặt ở chân gimmick. Chọn `ring`, `prompt`
  (khóa dịch, có đủ EN và VI), `key`, cỡ vòng và chiều cao thẻ trong Inspector.
- Script gọi `_cue`: `reset()` về trạng thái mời, `finish()` khi xong, `block(khóa)` khi bị chặn,
  `dial(phần, màu)` khi đếm, `recover(phần, khóa)` khi hồi lại, `announce(khóa)` cho một thông
  báo ngắn ở giữa màn hình, `count_use()` sau mỗi lần dùng.
- `learn_key`: gimmick gặp ở nhiều phòng dùng chung khóa này. Sau 3 lần dùng (`USES_TO_LEARN`)
  thẻ thôi hiện, vòng vẫn còn.
- Hiệu ứng "việc này làm chỗ kia đổi" (nước chim phun, điện chạy tới cầu, bào tử lan) dùng
  [`GimmickSignal.send`](../../world/gimmick/cue/gimmick_signal.gd): một chuỗi giọt sáng bay
  theo vòng cung.
- Vòng đích đáp và vòng vang dùng `GimmickCue.make_ring(đường_kính)`.
- Câu trên thẻ: việc cần làm · kết quả, dưới khoảng 45 ký tự, không ghi lại tên phím.

Không đặt đồ trang trí cùng hình với gimmick trong cùng một phòng (đụn rơm, bù nhìn, cửa cống,
bụi cây cắt tỉa, ghế đá, thùng hàng). Nếu cần lấp chỗ, chọn món khác hình.

Ảnh: `assets/sprites/effects/gimmick/gimmick_cue_ring.png` (640 px, 16 khung),
`gimmick_cue_arrow.png` (128×256).
