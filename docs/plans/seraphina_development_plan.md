# Kế hoạch Thiết kế & Triển khai Seraphina, the Venomous

> **Nhánh phát triển:** `feat/boss-seraphina` (rebased từ `dev`)  
> **Tên hiển thị chính thức:** **`Seraphina, the Venomous`** (EN) / **`Seraphina – Độc Xà`** (VI) *(bỏ hoàn toàn danh hiệu Queen / Nữ vương)*  
> **Đấu trường chính thức:** [room_05.tscn](../../world/biomes/misty_swamp/map/room_05.tscn) (*05 — Tâm Đầm Cổ Thụ*, nâng cấp lên `BaseLargeRoom`)  
> **Phương án dựng hình đã chốt:** **Phương án A** — Thân trên dùng Sprite theo trạng thái (tách interface sẵn sàng nâng cấp lên Spine 2D sau) + Thân rắn/đuôi procedural 10 đốt uốn chữ S tự do  
> **Nguồn lore chuẩn:** [FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md) (§6.2, §13, §14.1–14.5)

Tài liệu này là nguồn theo dõi và giám sát duy nhất cho toàn bộ quá trình thiết kế lại boss **Seraphina, the Venomous** — thay thế hoàn toàn hướng thiết kế cũ (*Queen Seraphina* ngồi cố định trên ngai rễ đước).

---

## Phần 1 — Danh tính, Lore, Hội thoại & Phần thưởng

| Hạng mục | Quy chuẩn đã chốt |
| --- | --- |
| **Tên hiển thị (EN / VI)** | **`Seraphina, the Venomous`** / **`Seraphina – Độc Xà`** |
| **Khu vực** | **Misty Swamp** (*Đầm lầy Sương Mù*) |
| **Nguyên tố & Chấp niệm** | **Mộc** — **Níu giữ** |
| **Vật phẩm canh giữ** | **Ancient Key of Flora** ([key_flora.tres](../../data/items/quest/key_flora.tres)) |
| **Phần thưởng rơi ra** | **Ancient Key of Flora**, Active Charm **Devil Contract** ([devil_contract.tres](../../data/items/charms/devil_contract.tres)), **Diary of Flora** 6 trang ([diary_flora.tres](../../data/notes/diary_flora.tres)) |

### Tóm tắt nhân vật & định hướng diễn xuất

- **Xuất thân & Động cơ:** Seraphina vốn là một người mẹ nghèo có con nhỏ mắc bệnh hiểm nghèo. Không đủ tiền chữa trị, nghe truyền thuyết về The Isle of Secrets có khả năng hiện thực hóa điều ước, bà giả làm nô lệ trà trộn lên tàu tới đảo với lời hứa sẽ mang phương thuốc trở về.
- **Tha hóa & Chấp niệm:** Khi đoàn hải tặc Blubberbeard gây ra thảm họa khiến The Mist Curse bùng phát, bà vẫn đặt chân lên đảo vì không thể quay về hai bàn tay trắng. Sâu trong Misty Swamp, bà tìm thấy **Ancient Key of Flora** và tin đó là cơ hội sống cuối cùng của con. Lời nguyền cộng hưởng với nỗi sợ mất con biến bà thành sinh vật nửa người nửa rắn, quên mất đường về và mục đích sử dụng chìa khóa, chỉ còn bản năng phòng vệ giữ chặt chiếc chìa khóa trước mọi kẻ tiến vào đầm lầy.
- **Tiêu chuẩn hội thoại & nhật ký (EN/VI):**
  - Tuân thủ tiêu chuẩn hội thoại song ngữ §14.1–14.5 trong [FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md) (viết EN và VI như hai bản tự nhiên độc lập, không dịch word-by-word).
  - Giọng điệu: phòng vệ, tuyệt vọng, cảnh giác, tình mẫu tử ẩn dưới sự tha hóa. Tuyệt đối **không** dùng giọng phản diện độc ác vô cớ và **không** gọi bà là nữ vương hay thuyền trưởng.
  - Cập nhật đủ 6 trang nhật ký trong [diary_flora.tres](../../data/notes/diary_flora.tres) cùng khóa localization trong [gameplay_en.tres](../../ui/localization/gameplay_en.tres) và [gameplay_vi.tres](../../ui/localization/gameplay_vi.tres), đồng bộ kịch bản hội thoại trước trận tại phòng boss.

---

## Phần 2 — Lộ trình Triển khai & Checklist Giám sát (M0 → M5)

```mermaid
flowchart LR
    M0["M0: Spec & Nhánh"] --> M1["M1: Đấu trường Large room_05"]
    M1 --> M2["M2: Greybox Rắn Bò Trườn + 4 Chiêu P1"]
    M2 --> M3["M3: Concept Art & Bộ Sprite Phương án A"]
    M3 --> M4["M4: Phase 2-3, Clinging Grasp & AI"]
    M4 --> M5["M5: Intro EN/VI, Nhật ký, Reward & Test"]
```

### M0 — Chuẩn hóa nhánh, tên gọi & tài liệu
- [x] Đổi nhánh `fea/boss-queen-seraphina` → `feat/boss-seraphina` và rebase lên `dev` (`de100eae`).
- [x] Xử lý sạch conflict [checkpoint.tscn](../../world/biomes/swamp/map/checkpoint.tscn) và kiểm tra lint [bounded_follow_camera_3d.gd](../../gameplay/player/bounded_follow_camera_3d.gd).
- [x] Đổi tên file kế hoạch thành `docs/plans/seraphina_development_plan.md`; bỏ `Queen` / `Nữ vương` trong [seraphina_data.tres](../../data/bosses/seraphina_data.tres), [gameplay_en.tres](../../ui/localization/gameplay_en.tres), [gameplay_vi.tres](../../ui/localization/gameplay_vi.tres) và các README liên quan.
- [x] Gộp đầy đủ đặc tả lộ trình, chiêu thức, hình ảnh và đấu trường vào một tài liệu duy nhất để theo dõi.
- [x] Commit M0 trên nhánh `feat/boss-seraphina`.

### M1 — Nâng cấp Đấu trường [room_05.tscn](../../world/biomes/misty_swamp/map/room_05.tscn) (`BaseLargeRoom`)
- [x] Đổi base scene của `room_05.tscn` từ `base_medium_room.tscn` sang [base_large_room.tscn](../../world/biomes/misty_swamp/base_scenes/base_large_room.tscn) (`38.325 × 43.661 m`), giữ nguyên `open_exits = 1` và kết nối cửa Bắc ↔ [room_03.tscn](../../world/biomes/misty_swamp/map/room_03.tscn).
- [x] Dọn sạch cây trong lòng sân mở bán kính ~13–14 m (`X ∈ [-13, 13], Z ∈ [-12, 12]`); dồn cây tràm + đước thành vành đai bìa rừng khép kín theo [misty_swamp_art_direction.md](../art/misty_swamp_art_direction.md).
- [x] Vẽ/cập nhật dải `ShallowWaterRegion` giữa và vòng ngoài sân để tạo vệt **gợn nước đỏ xuyên sương**.
- [x] Đặt 2–3 mảng `MudZone` vừa phải ở rìa Đông/Tây/Nam (chừa hoàn toàn cửa Bắc và tâm sân), cùng 2 `GaleBulb` và 2 `LuminousBloom` đối xứng ở rìa.
- [x] Gắn `BossEncounter` (`encounter_id = &"seraphina"`), `ActivationArea`, điểm spawn Seraphina, và tích hợp `BoundedFollowCamera3D` + `BossCutsceneStage`.
- **Tiêu chí nghiệm thu (DoD M1):** Chuyển cảnh từ `room_03` vào `room_05` không lỗi console/scene; cửa Bắc khóa khi vào lòng sân và mở lại khi hạ boss; Foxy đi bộ 360° quanh sân trên đất khô không kẹt cây hay bùn.

### M2 — Prototype Greybox Rắn Bò Trườn & 4 Chiêu nền
- [x] Tạo `gameplay/bosses/seraphina/seraphina_tail_chain.gd`: chuỗi **10 đốt đuôi** đi theo lịch sử quỹ đạo XZ + dao động sóng sin chữ S + kích hoạt gợn nước đỏ khi đi qua `ShallowWaterRegion`.
- [x] Tạo `gameplay/bosses/seraphina/seraphina_locomotion.gd`: chuyển động nền `Predator Slither` (trườn vòng cung giữ cự ly 5.5–8.5 m quanh Foxy, tránh biên `GroundBoundaries`).
- [x] Tạo `gameplay/bosses/seraphina/seraphina_visual_bridge.gd`: interface cầu nối thống nhất để đổi `SeraphinaUpperVisual` từ Sprite sang Spine sau này mà không sửa AI/Combat.
- [x] Dựng 4 chiêu cốt lõi Phase 1 bằng placeholder rõ hướng đọc + vệt/vòng cảnh báo:
  1. `Slither Lunge` (*Trườn Lao Cắn Độc*)
  2. `Coiling Whip` (*Quất Đuôi Rắn & Phản Đòn*)
  3. `Venom Glide` (*Trườn Rải Độc*, tái sử dụng [venom_acid_pool.gd](../../gameplay/enemies/venom_vine/venom_acid_pool.gd))
  4. `Mire Submerge` (*Lặn Đầm Phục Kích*)
- **Tiêu chí nghiệm thu (DoD M2):** Playtest trực tiếp trên `room_05.tscn` thấy rõ cảm giác **rắn bò trườn liên tục**; mọi chiêu đều đọc được hướng báo và né được bằng đi bộ thường + Dash.

### M3 — Concept Art Mới, Bộ Sprite Phương án A & Shader
- [x] Duyệt `seraphina_redesign_concept.png` *(đã duyệt hướng tạo hình; tăng kích thước & độ áp bức trước M4)* (1 dáng chính + 4 dáng hành động) đúng tạo hình người mẹ nghèo áo vải thô rách, ôm chìa khóa, thân rắn dài bò trườn (bỏ 100% mũ/áo thuyền trưởng).
- [x] Sinh & cắt bộ sprite `SeraphinaUpperVisual` (`upper_slither`, `upper_lunge`, `upper_whip`, `upper_spit`, `upper_stagger`) + atlas đốt thân/đuôi `SeraphinaTailChain` (`tail_segments_atlas.png`).
- [x] Viết shader `seraphina_venom_veins.gdshader` dùng chung cho thân trên + đốt đuôi: P1 tắt vân → P2 vân xanh lục phát sáng → P3 mắt & vân chuyển đỏ rực + sương tha hóa.
- [x] Gắn visual thật vào `SeraphinaVisualBridge` + giữ tham khảo cũ trong `assets/sprites/bosses/seraphina/`.
- **Tiêu chí nghiệm thu (DoD M3):** Khớp nối eo giữa thân trên và đốt đuôi số 0 mượt ở mọi góc di chuyển; nhìn thoáng qua phân biệt rõ Phase 1 / 2 / 3 ngay cả khi sương rìa sân dày lên.

### M4 — Hoàn thiện Phase 2–3, `Clinging Grasp`, AI Động & Cân bằng
- [x] Triển khai `Clinging Grasp` (trườn vòng vây + rễ đước gai có khe hở, tái sử dụng nền tảng [venom_thorn_segment.gd](../../gameplay/enemies/venom_vine/venom_thorn_segment.gd) + đạn độc từ tóc rắn).
- [x] Triển khai mở màn Phase 3 (`Desperate Embrace`) kết hợp `BossCutsceneStage.show_banner()` và biến thể nâng cấp P2/P3 cho cả 5 chiêu.
- [x] Xây `gameplay/bosses/seraphina/seraphina_ai.gd`: chọn chiêu theo trọng số cự ly, cooldown riêng từng kỹ năng, giảm lặp chiêu, kiểm tra an toàn bùn + độc.
- [x] Cập nhật [seraphina_data.tres](../../data/bosses/seraphina_data.tres) + `seraphina_skill_data.gd` (`BossSkillData` mở rộng), chỉnh HP/Stagger tương thích `DifficultyProfile` và prewarm shader.
- **Tiêu chí nghiệm thu (DoD M4):** Đánh trọn 3 phase mượt, không khựng FPS lúc chuyển phase, không bị khóa chết trong tổ hợp bùn + độc, phá Stagger có cửa sổ xả sát thương rõ ràng.

### M5 — Cutscene Intro, Nhật ký 6 Trang EN/VI, Reward, Audio & Kiểm thử
- [ ] Dựng cutscene mở trận (`BossCutsceneStage` + hội thoại trước trận EN/VI theo §7.3.2 & tiêu chuẩn §14.1–14.5).
- [ ] Cập nhật đủ 6 trang nhật ký trong [diary_flora.tres](../../data/notes/diary_flora.tres) + [gameplay_en.tres](../../ui/localization/gameplay_en.tres) / [gameplay_vi.tres](../../ui/localization/gameplay_vi.tres).
- [ ] Cấu hình `BossRewardChest` rơi đủ 3 vật phẩm: [key_flora.tres](../../data/items/quest/key_flora.tres), [devil_contract.tres](../../data/items/charms/devil_contract.tres), [diary_flora.tres](../../data/notes/diary_flora.tres), và dọn scene cũ `world/biomes/swamp/map/seraphina_boss_room.tscn`.
- [ ] Tích hợp SFX (rít rắn, trườn nước, lao cắn, quất đuôi, phun nọc, lặn/trồi, rễ trồi, gào đổi phase) và hook Boss BGM.
- [ ] Viết & chạy test headless `test/seraphina_boss_test.gd` + chạy `gdtoolkit.linter` & `gdtoolkit.formatter --check`.
- **Tiêu chí nghiệm thu (DoD M5):** Toàn bộ test pass, không còn warning/error Godot, kiểm tra UI tên boss/hội thoại/nhật ký ở cả EN & VI không tràn chữ hay `...`.

---

## Phần 3 — Chi tiết Bộ Chiêu thức, Thông số & AI

### 3.1. Chỉ số nền tảng khởi điểm (cân chỉnh lại khi playtest)

| Tham số | Giá trị khởi điểm | Ghi chú |
| --- | --- | --- |
| `max_hp` (Normal) | **165.0** | Cao hơn Blubberbeard (`138.0`), nhân theo `DifficultyProfile.enemy_health_multiplier` |
| `stagger_threshold` | **240.0** | Đầy thanh Stagger choáng `3.0 s`, mở rộng vòng tay ôm chìa khóa |
| Ngưỡng Phase | **P1:** `100% → >60%` · **P2:** `60% → >30%` · **P3:** `≤30% → 0%` | Đủ 3 phase chiến đấu |
| Tốc độ trườn nền (`Predator Slither`) | **P1:** `5.4 m/s` · **P2:** `6.2 m/s` · **P3:** `7.0 m/s` | Luôn trườn vòng cung giữ cự ly `5.5–8.5 m` quanh Foxy, không đứng yên |
| `skill_interval` (nhịp nghỉ giữa chiêu) | **P1:** `1.60 s` · **P2:** `1.25 s` · **P3:** `0.95 s` | Trong khoảng nghỉ boss vẫn trườn lượn |
| Chống spam cận chiến (Counter) | **5 hit liên tiếp** trong `2.2 s` (CD `6.5 s`) | Kích hoạt `Coiling Whip` có Super Armor để hất Foxy ra |
| Chuỗi thân rắn (`SeraphinaTailChain`) | **10 đốt**, tổng chiều dài thân ~`7.5–8.5 m` | Đầu/ngực nhận 100% sát thương; 4 đốt thân trước nhận `85%` sát thương |

### 3.2. Luật công bằng bắt buộc trên Misty Swamp

- Theo code hiện tại trên `dev`, `MudZone` giảm tốc còn `0.30×` + khóa Dash, còn trạng thái `poison` giảm tốc còn `0.45×` + chóng mặt ([player.gd](../../gameplay/player/player.gd)). Nếu chồng cả hai, Foxy chỉ còn `~0.135×` tốc độ. Vì vậy:
  - **Không dùng** cơ chế phủ độc 30%–70% diện tích sân như GDD cũ.
  - Vũng độc có giới hạn đồng thời (**tối đa 3–4 vũng**), tự lọc để không đè lên vùng bùn hay bịt kín mọi tuyến đất khô.
  - Mọi chiêu đều **né được bằng di chuyển thường / Dash trên đất khô**; `GaleBulb` và `LuminousBloom` ở rìa sân mang lại lợi thế chủ động, không bắt buộc.
  - **Giới hạn sát thương:** Không có đòn đơn nào gây sát thương `>= 8.0 HP` (mục tiêu `1.5 – 3.0 HP` mỗi đòn, tương đương chuẩn [blubberbeard_data.tres](../../data/bosses/blubberbeard_data.tres)).

### 3.3. Đặc tả chi tiết 5 Chiêu thức Mới

#### Chiêu 1: `Slither Lunge` — *Trườn Lao Cắn Độc* (P1, P2, P3)
| Hạng mục | Chi tiết |
| --- | --- |
| **Cự ly ưu tiên** | Trung – Xa (`4.5 – 12.0 m`) |
| **Cơ chế** | Seraphina hạ thấp đầu, thu cổ hình chữ S, khóa hướng về Foxy rồi **trườn phóng theo quỹ đạo cong hình chữ S** dài `9–12 m`, kết thúc bằng cú đớp nanh độc phía trước. |
| **Thông số (P1 / P2 / P3)** | • **Windup:** `0.68 s` / `0.58 s` / `0.50 s`<br>• **Số nhịp lao:** `1` / `2` (ngoặt zíc-zắc) / `3` (dồn dập)<br>• **Tốc độ lao:** `15.5` / `17.5` / `19.5 m/s`<br>• **Damage:** `2.0` / `2.5` / `2.5 HP` (trúng nanh kèm `poison` nhẹ)<br>• **Recovery:** `0.85 s` / `0.75 s` / `0.65 s` · **CD:** `5.5 s` |
| **Telegraph & VFX** | Tiếng rít ngắn, đầu co sát đất, mặt sàn hiện **dải vệt cong chữ S màu xanh độc (P3 đỏ)** chỉ rõ đường thân sẽ quét qua. Ở P2–P3, đuôi để lại vệt nhầy độc hẹp tan nhanh sau `3.5 s`. |
| **Cách Foxy né & phản công** | Bước ngang vuông góc với vệt cong (không cần Dash nếu phản ứng sớm). Sau cú lao cuối, Seraphina trượt đà mở sườn/đuôi cho combo 2–3 đòn. |

#### Chiêu 2: `Coiling Whip` — *Quất Đuôi Rắn & Phản Đòn* (P1, P2, P3)
| Hạng mục | Chi tiết |
| --- | --- |
| **Cự ly ưu tiên** | Cận chiến (`≤ 4.8 m`) hoặc kích hoạt **Counter** khi bị đánh dồn |
| **Cơ chế** | Seraphina ghì chặt chìa khóa vào ngực, xoắn nửa thân dưới rồi **vung chuỗi 10 đốt đuôi quét rộng vòng cung** hất văng Foxy ra ngoài; kết thúc bằng cú **trườn lùi trượt ngang `4.5 m`** để lấy lại khoảng trống. |
| **Thông số (P1 / P2 / P3)** | • **Windup:** `0.65 s` / `0.58 s` / `0.52 s` (Counter: `0.55 s`)<br>• **Góc quét & bán kính:** `210° / 4.8 m` (P1) → `240° / 5.3 m` (P2) → `270° / 5.6 m` (P3)<br>• **Damage:** `2.0` / `2.5` / `3.0 HP` + đẩy lùi (`knockback`)<br>• **Recovery:** `0.75 s` · **CD:** `5.0 s` |
| **Telegraph & VFX** | Đuôi kéo gọn sang 1 bên, cung cảnh báo hình quạt quét trên sàn, bụi bùn/nước bắn theo đường đuôi. **P2–P3:** chóp đuôi văng thêm **3 tia nọc ngắn** (`6 m`) hình quạt ở cuối cú quất. |
| **Cách Foxy né & phản công** | Lùi khỏi bán kính quạt hoặc Dash qua khe sau lưng lúc vừa kết thúc quét để đuổi kịp nhịp trượt ngang. |

#### Chiêu 3: `Venom Glide` — *Trườn Rải Độc* (P1, P2, P3)
| Hạng mục | Chi tiết |
| --- | --- |
| **Cự ly ưu tiên** | Trung – Xa (`5.5 – 14.0 m`) |
| **Cơ chế** | Seraphina **vừa trườn vòng cung rộng 90°–130° quanh Foxy vừa phun liên tiếp các giọt nọc** đón đầu hướng chạy. Giọt chạm đất tạo vũng `VenomAcidPool` (`radius 1.75 m`, tồn tại `5.5 s`, gây `tag = &"poison"`). |
| **Thông số (P1 / P2 / P3)** | • **Windup đầu loạt:** `0.60 s`<br>• **Số giọt mỗi lượt:** `3` / `4` / `5` (cách nhau `0.34 s`)<br>• **Giới hạn vũng trên sân:** Tối đa **3 vũng (P1–P2)** / **4 vũng (P3)** — vũng mới nhất tự thay vũng cũ nhất<br>• **Damage chạm trực tiếp:** `1.5 HP` · **Tick vũng độc:** `0.5 HP / 0.9 s`<br>• **Recovery:** `0.80 s` · **CD:** `7.0 s` |
| **Telegraph & VFX** | Cổ phồng nhẹ, đầu ngẩng rít trong khi thân vẫn lượn; vòng tròn điểm rơi hiện trên đất trước khi giọt chạm `0.55 s`. **Luật lọc:** điểm rơi tự né `MudZone` và chừa hành lang khô tối thiểu `3.0 m`. |
| **Cách Foxy né & phản công** | Thay vì chạy lùi theo vòng ngoài (dễ dính đạn đón đầu), Foxy **cắt chéo vào trong lòng vòng cung** để áp sát thân trên lúc Seraphina đang phun. |

#### Chiêu 4: `Mire Submerge` — *Lặn Đầm Phục Kích* (P1, P2, P3)
| Hạng mục | Chi tiết |
| --- | --- |
| **Cự ly ưu tiên** | Xa (`> 8.5 m`) hoặc tái định vị khi bị ép góc |
| **Cơ chế** | Seraphina **chúi đầu lặn thẳng xuống mặt nước/bùn ngay trong đấu trường** (các đốt đuôi lần lượt chìm theo trong `0.45 s`), trườn ngầm tốc độ cao dưới mặt sân (`11–14 m/s`) rồi phóng trồi lên đớp mạnh tại vị trí khóa của Foxy. |
| **Thông số (P1 / P2 / P3)** | • **Thời gian lặn ngầm:** `1.40 s` (P1) · `1.15 s` (P2) · `0.95 s` (P3)<br>• **Số lần trồi:** `1` (P1) · `2` lần liên tiếp hoặc `1 lần trồi → Coiling Whip` (P2–P3)<br>• **Cảnh báo điểm trồi:** `0.78 s` (P1) / `0.70 s` (P2) / `0.62 s` (P3), bán kính `2.4 m`<br>• **Damage:** `2.5` / `2.5` / `3.0 HP`<br>• **Recovery sau trồi cuối:** `0.95 s` / `0.80 s` / `0.70 s` · **CD:** `9.0 s` |
| **Telegraph & VFX** | Khi trườn ngầm tạo **vệt sóng gợn đỏ liên tục + bọt bùn sủi vẽ trên lớp sương** (`ShallowWaterRegion` / trail shader). Điểm trồi hiện vòng xoáy bọt bùn + tiếng nước rẽ lớn. Dùng `LuminousBloom` giúp nhìn rõ toàn bộ quỹ đạo ngầm từ xa. |
| **Cách Foxy né & phản công** | Lần theo vệt sóng đỏ để giữ thế chủ động; bước khỏi vòng xoáy trồi `2.4 m` rồi quay lại đánh thẳng thân trên khi Seraphina vừa trồi lên tiếp đất. |

#### Chiêu 5: `Clinging Grasp` — *Vòng Vây Níu Giữ* (P2, P3) & Biến thể mở màn P3 `Desperate Embrace`
| Hạng mục | Chi tiết |
| --- | --- |
| **Cự ly ưu tiên** | Trung bình (`5.0 – 10.5 m`), mở từ **Phase 2** |
| **Cơ chế** | Thể hiện trực diện chấp niệm **"Níu giữ"**: Seraphina rít vang rồi **trườn nhanh 1 vòng cung lớn bao quanh Foxy** (`r ≈ 6.5 m`). Dọc quỹ đạo đuôi đi qua, các đoạn **rễ đước gai** (`VenomThornSegment` mở rộng) trồi lên tạo vòng rào có **2–3 khe hở rộng `2.8 m`** (hoặc đoạn rễ đánh vỡ được sau 2 hit). Ngay khi khép vòng, tóc rắn Medusa phóng `3` (P2) / `5` (P3) đạn độc có tia báo hướng vào trong vòng. |
| **Thông số (P2 / P3)** | • **Thời gian trườn vẽ vòng:** `1.15 s` / `0.95 s`<br>• **Thời gian tồn tại rễ vây:** `4.5 s` / `5.5 s` (tự thu lại khi Seraphina bị Stagger hoặc hết giờ)<br>• **Damage rễ trồi:** `1.5 HP` · **Damage đạn tóc rắn:** `1.5` / `2.0 HP`<br>• **Cửa sổ hở khi khép vòng:** `1.10 s` (Seraphina ôm chặt chìa khóa thở gấp, nhận **+35% Stagger**)<br>• **CD:** `14.0 s` |
| **Mở màn Phase 3 (`Desperate Embrace`)** | Kích hoạt **1 lần duy nhất** ngay sau banner chuyển Phase 3: mắt & vân chuyển đỏ rực, Seraphina trườn tạo 2 đợt cung rễ gai nối tiếp có khe né luân phiên, kèm sương đỏ bùng ở rìa sân trước khi vào vòng lặp AI Phase 3. |
| **Cách Foxy né & phản công** | Hai lựa chọn chiến thuật: **(1) An toàn** — lách qua khe hở / chém gãy 1 đoạn rễ để thoát vòng; **(2) Mạo hiểm thưởng lớn** — lao thẳng vào Seraphina lúc vừa khép vòng để dồn sát thương và phá Stagger, cắt luôn rễ vây. |

### 3.4. Ma trận AI chọn chiêu

| Tình huống của Foxy | Nhóm chiêu ưu tiên (trọng số cao → thấp) | Luật chặn (Fairness Guard) |
| --- | --- | --- |
| **Cận (`≤ 4.8 m`)** | `Coiling Whip` (55%) · `Slither Lunge` lùi cắt góc (30%) · `Mire Submerge` đổi vị trí (15%) | Không dùng `Venom Glide` ở cự ly quá sát |
| **Trung (`4.8 – 9.0 m`)** | `Slither Lunge` (35%) · `Clinging Grasp` P2+ (25%) · `Venom Glide` (25%) · `Mire Submerge` (15%) | Giảm 60% trọng số chiêu vừa dùng ở lượt ngay trước |
| **Xa (`> 9.0 m`)** | `Mire Submerge` (45%) · `Venom Glide` (35%) · `Slither Lunge` (20%) | Khóa `Coiling Whip` (`0%`) |
| **Foxy đang `is_in_mud()` + `is_poisoned()`** | Ưu tiên `Predator Slither` giữ cự ly hoặc `Slither Lunge` 1 nhịp có đường né rõ | **Cấm** tung `Venom Glide` hoặc `Clinging Grasp` phủ kín hướng thoát về đất khô |

---

## Phần 4 — Chi tiết Hình ảnh, Animation & VFX (Phương án A)

### 4.1. Hồ sơ khóa nhận diện tạo hình (Identity Lock)

- **Tỷ lệ nhân vật:** Khi ngẩng thân trên, chiều cao tổng đạt **~2.6 – 3.0× chiều cao Foxy** (đồng bộ độ đọc trên camera 45°), nhưng phần thân rắn kéo dài sát sàn giúp dáng rộng và uyển chuyển hơn Blubberbeard.
- **Chi tiết bắt buộc có trong MỌI sprite:**
  1. Khuôn mặt người phụ nữ gầy hốc hác, da xanh xám tái, mắt rắn đồng tử dọc, 2 nanh độc.
  2. Tóc gồm các con rắn đầm lầy mảnh màu lục đậm xen rễ đước nhỏ (xù lên theo trạng thái hoảng loạn/phòng vệ).
  3. **Áo vải thô xám bùn / nâu đất cũ rách tả tơi** (của người mẹ nghèo/nô lệ trốn tàu), cổ tay có vòng dây thừng đứt hoặc cùm lỏng hòa cùng dây leo.
  4. **Ancient Key of Flora** phát sáng xanh ngọc dịu đeo/buộc trước ngực bằng rễ cây.
  5. Mối nối eo chuyển mượt sang vảy rắn lục đậm + bụng vảy kem sáng (không có chân người, không nhiều đuôi).
- **Chi tiết TUYỆT ĐỐI CẤM:** ❌ Mũ hải tặc / tricorne · ❌ Vương miện · ❌ Áo khoác thuyền trưởng đỏ/viền đồng · ❌ Kiếm/đao · ❌ Ngồi cố định trên ngai rễ.

### 4.2. Danh sách Asset Hình ảnh cần tạo (`assets/sprites/bosses/seraphina_v2/` hoặc thay thế `seraphina/`)

#### A. Concept & Tham chiếu (duyệt trước khi sản xuất sprite)
| # | File dự kiến | Nội dung | Mục đích |
| --- | --- | --- | --- |
| 1 | `seraphina_redesign_concept.png` | 1 dáng chính (trườn chữ S tay ôm chìa khóa) + 4 dáng nhỏ (lao cắn, phun nọc lúc trườn, quất đuôi, ôm chìa khóa lúc stagger) + bảng màu vân độc P1/P2/P3 | Chốt bản sắc nhân vật với Lead trước khi sinh sprite |

#### B. Bộ Sprite Thân trên — `SeraphinaUpperVisual`
*Canvas thống nhất (`512×512` mỗi ô trên nền trong suốt), neo gốc tại **điểm khớp eo** để ghép khít với đốt đuôi số 0 của `SeraphinaTailChain`; hỗ trợ lật trái/phải + biến thể nhìn trước/sau cho 4 hướng cơ bản.*

| # | Trạng thái (`VisualState`) | Sheet dự kiến | Số frame | Diễn xuất chính |
| --- | --- | --- | ---: | --- |
| 1 | `SLITHER_MOVE` | `upper_slither_sheet.png` | 4–6 frame (loop) | Thân trên hơi đổ về trước theo đà trườn, 1 tay ghì chìa khóa trước ngực, tóc rắn uốn nhấp nhô |
| 2 | `LUNGE_PREPARE` & `LUNGE_BITE` | `upper_lunge_sheet.png` | 4 frame | Thu cổ nén vai → há miệng lộ nanh vươn đầu lao tới đớp → kéo đầu hồi thế |
| 3 | `WHIP_SWEEP` | `upper_whip_sheet.png` | 4 frame | Vặn eo mạnh lấy đà, 2 tay ôm sát chìa khóa che ngực khi đuôi quất vòng |
| 4 | `VENOM_SPIT` | `upper_spit_sheet.png` | 4 frame | Ngẩng đầu căng cổ, nanh rỉ nọc, giật đầu phun từng đợt trong lúc thân di chuyển |
| 5 | `SUBMERGE` & `EMERGE` | `upper_submerge_sheet.png` | 4 frame | Chúi đầu rẽ nước lặn xuống / phóng thẳng từ dưới nước lên, nước & rễ rủ xuống |
| 6 | `CLINGING_ROAR` / `PHASE_SHIFT` | `upper_roar_sheet.png` | 4 frame | Ngửa đầu rít gào tuyệt vọng, tóc rắn xù bung ra xung quanh, vân độc sáng bùng lên |
| 7 | `STAGGER` | `upper_stagger_sheet.png` | 2–3 frame (loop) | Khuỵu thân trên, tay ôm đầu/buông lỏng phần ngực lộ rõ chìa khóa, tóc rắn rũ xuống |
| 8 | `DEATH` | `upper_death_sheet.png` | 4 frame (giữ frame cuối) | Vân độc tắt dần, gục người xuống mặt bùn, bàn tay vươn nhẹ về phía chìa khóa rồi buông |

#### C. Bộ Sprite Đốt thân & Đuôi — `SeraphinaTailChain` (Procedural 10 đốt)
| # | File dự kiến | Nội dung | Cách dùng |
| --- | --- | --- | --- |
| 1 | `tail_segments_atlas.png` | 4 module khớp nhau: **(1) Đốt hông nối eo**, **(2) Đốt thân giữa có vảy lưng & bụng + dây leo**, **(3) Đốt thân sau thuôn dần**, **(4) Chóp đuôi nhọn có gai rễ** | Render 10 đốt dọc đường cong XZ, scale giảm dần (`1.0 → 0.35`), tự xoay theo tiếp tuyến đường trườn và uốn sóng sin chữ S |
| 2 | `tail_vein_mask.png` | Mask kênh trắng-đen chỉ vùng **đường vân độc** trên thân trên & đốt đuôi | Đưa vào `seraphina_venom_veins.gdshader` để đổi phát sáng **Tắt (P1) → Xanh lục (P2) → Đỏ rực (P3)** mà không cần nhân bản 3 bộ sprite |

#### D. VFX & Shader (tận dụng asset có sẵn trên `dev`)
| Hiệu ứng | Tái sử dụng sẵn trên `dev` | Cần tạo mới |
| --- | --- | --- |
| Vũng độc `Venom Glide` | [venom_acid_pool.gd](../../gameplay/enemies/venom_vine/venom_acid_pool.gd) + `venom_glob_and_pool.png` | Tinh chỉnh tham số kích thước & giới hạn 3–4 vũng |
| Rễ gai `Clinging Grasp` | [venom_thorn_segment.gd](../../gameplay/enemies/venom_vine/venom_thorn_segment.gd) + `venom_vine_elite_roots.png` | Bọc lớp vòng vây có khe hở + chế độ đánh vỡ 2 hit |
| Vệt gợn nước đỏ xuyên sương | [shallow_water_region.gd](../../world/gimmick/shallow_water/shallow_water_region.gd) | Vệt bọt sủi & vòng xoáy cảnh báo điểm trồi `Mire Submerge` |
| Banner chuyển Phase 3 | `BossCutsceneStage` + [boss_phase_banner.tscn](../../gameplay/bosses/boss_phase_banner.tscn) | `seraphina_venom_veins.gdshader` + vệt cong telegraph `Slither Lunge` |

### 4.3. Hợp đồng `SeraphinaVisualBridge` (sẵn sàng lên Spine sau này)

Toàn bộ code AI/Combat chỉ giao tiếp với lớp hiển thị thông qua một hợp đồng gọn:
- `play_state(state: VisualState, facing_dir: Vector3)`
- `set_phase_visual(phase_index: int)` *(điều khiển shader vân độc P1/P2/P3)*
- `update_tail_path(head_pos: Vector3, velocity: Vector3, submerge_ratio: float)`
- `get_mouth_world_position() -> Vector3` *(điểm xuất phát giọt nọc)*

Khi nâng cấp sang **Spine 2D** về sau, chỉ cần thay lớp render bên trong `SeraphinaUpperVisual` bằng `SpineSprite` mà giữ nguyên 100% logic boss, hitbox, chuỗi đuôi và test.

---

## Phần 5 — Bố cục Đấu trường (`room_05.tscn` — `BaseLargeRoom`)

```text
                    [ Cửa Bắc -> room_03.tscn ]
                     (Khóa rễ đước khi vào trận)
              ╔═════════════════════════════════════╗
              ║   🌲🌲  Vành đai Tràm + Đước  🌲🌲   ║
              ║  [LuminousBloom]       [GaleBulb]   ║
              ║                                     ║
              ║   (Bùn rìa)  ≈≈ Nước nông ≈≈  (Bùn) ║
              ║                                     ║
              ║           LÒNG SÂN MỞ ~26m          ║
              ║         (Rắn trườn tự do 360°)      ║
              ║          [ Vị trí Seraphina ]       ║
              ║                                     ║
              ║  [GaleBulb]         [LuminousBloom] ║
              ║   🌲🌲  Cổ thụ Đầm Lầy (nền)  🌲🌲   ║
              ╚═════════════════════════════════════╝
                   Kích thước sàn: 38.3 × 43.7 m
```

- **Lối vào & Khóa phòng:** Foxy đi từ hướng Bắc ([room_03.tscn](../../world/biomes/misty_swamp/map/room_03.tscn)), bước qua `ActivationArea` sẽ khóa cửa Bắc bằng rễ đước, chạy Intro Cutscene rồi vào trận; hạ boss xong cửa tự mở lại và lưu trạng thái qua `BossEncounter`.
- **Vùng di chuyển đất khô:** Toàn bộ lối từ cửa Bắc xuống tâm sân và vành tròn quanh tâm là **đất khô + nước nông**; `MudZone` chỉ đặt thành 2–3 mảng nhỏ ở rìa sân để tạo áp lực chọn góc, không bẫy người chơi ngay cửa vào.

---

## Phần 6 — Quản lý Tài sản Kế thừa trên nhánh `feat/boss-seraphina`

Các file kế thừa từ nhánh cũ `fea/boss-queen-seraphina` hiện vẫn giữ lại tạm trên nhánh để đối chiếu trong quá trình chuyển đổi:

| Nhóm file | Trạng thái hiện tại | Hướng xử lý |
| --- | --- | --- |
| [seraphina_data.tres](../../data/bosses/seraphina_data.tres) | Đã đổi `display_name = "Seraphina, the Venomous"`; thông số/phase cũ | Tinh chỉnh lại chỉ số (`165 HP`, `240 Stagger`) và mảng `BossSkillData` ở **M4** |
| `assets/sprites/bosses/seraphina/*` | Bộ concept & sprite *Queen Seraphina* ngồi ngai cố định | Giữ tạm làm đối chiếu quy mô; thay bằng bộ sprite áo vải thô rách & đốt đuôi mới ở **M3** |
| `gameplay/bosses/seraphina/*` | Prototype phase 1 đứng yên (`Root Mantle`, `Fang Feint`, `Queen's Garden`) | Tái cấu trúc/thay bằng AI bò trườn, `SeraphinaTailChain`, `SeraphinaUpperVisual` và 5 chiêu mới ở **M2–M4** |
| `world/biomes/swamp/map/seraphina_boss_room.tscn` | Phòng thử nghiệm cũ tách rời Misty Swamp V2 | Ngừng sử dụng; chuyển hẳn sang [room_05.tscn](../../world/biomes/misty_swamp/map/room_05.tscn) (`BaseLargeRoom`) ở **M1** và dọn bỏ ở **M5** |
