# Seraphina, the Venomous — Redesign Art & Option A Sprites (`seraphina_v2`)

> **Trạng thái:** Đã tạo bản Concept Sheet và bộ Sprite Phương án A đầu tiên để kiểm duyệt ngoại hình mới (người mẹ nghèo áo vải thô rách, vòng cùm lỏng ở cổ tay, ôm **Ancient Key of Flora** trước ngực, tóc rắn Medusa, thân rắn dài trườn chữ S tự do — **không mũ, không vương miện, không áo thuyền trưởng**).

## 1. Concept Sheet (Chờ duyệt)

| File | Nội dung |
| --- | --- |
| `seraphina_redesign_concept.png` | 1 dáng chính trườn chữ S + 4 dáng hành động (lao cắn, vừa trườn vừa phun độc, ôm chặt chìa khóa quất đuôi, stagger ôm đầu lộ chìa khóa) + bảng màu vân độc P2 (xanh lục) và mắt/vân P3 (đỏ rực). |

## 2. Bộ Sprite Phương án A (`512×512` RGBA, neo eo tại đáy giữa)

| File | Trạng thái (`VisualState`) | Kích thước |
| --- | --- | --- |
| `upper_slither.png` | `SLITHER_MOVE`, `SUBMERGE` | `512×512` |
| `upper_lunge.png` | `LUNGE_PREPARE`, `LUNGE_BITE`, `EMERGE` | `512×512` |
| `upper_whip.png` | `WHIP_SWEEP` | `512×512` |
| `upper_spit.png` | `VENOM_SPIT`, `CLINGING_ROAR` | `512×512` |
| `upper_stagger.png` | `STAGGER`, `DEATH` | `512×512` |
| `tail_segments_atlas.png` | 4 module đuôi (`256×256` mỗi ô) cho `SeraphinaTailChain` | `1024×256` |
