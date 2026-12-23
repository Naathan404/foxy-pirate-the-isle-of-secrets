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
| `max_hp` (Normal) | **145.0** | Ngang tầm Blubberbeard (`138.0`), nhân theo `DifficultyProfile.enemy_health_multiplier` |
| `stagger_threshold` | **190.0** | Đầy thanh Stagger choáng `3.0 s`, mở rộng vòng tay ôm chìa khóa |
| Ngưỡng Phase | **P1:** `100% → >60%` · **P2:** `60% → >30%` · **P3:** `≤30% → 0%` | Đủ 3 phase chiến đấu |
| Tốc độ tuần tra nền (`Perimeter Slither`) | **P1:** `2.4 m/s` · **P2:** `2.8 m/s` · **P3:** `3.2 m/s` | Tuần tra vòng tròn bán kính `R ≈ 9.4 m` quanh sân, đầu đánh võng chữ Z/S; không còn lao ngang chữ S |
| `skill_interval` (nhịp nghỉ giữa chiêu) | **P1:** `2.00 s` · **P2:** `1.55 s` · **P3:** `1.20 s` | Nhịp thở rõ để Foxy tiếp cận và xả combo |
| Chống spam cận chiến (Counter) | **5 hit liên tiếp** trong `2.2 s` (CD `8.0 s`, windup `0.72 s`) | Kích hoạt `Coiling Whip` có Super Armor để hất Foxy ra |
| Chuỗi thân rắn (`SeraphinaTailChain`) | **72 đốt** (~`51.1 m` vật lý, phủ `~2/3` chu vi `~59 m` khi uốn Z/S) | Collider cách nhịp mỗi 3 đốt tạo tường sống cản đường không gây sát thương chạm; tự tắt khi bật nhảy trên không |

### 3.2. Luật công bằng bắt buộc trên Misty Swamp

- Theo code hiện tại trên `dev`, `MudZone` giảm tốc còn `0.30×` + khóa Dash, còn trạng thái `poison` giảm tốc còn `0.45×` + chóng mặt ([player.gd](../../gameplay/player/player.gd)). Vì vậy:
  - **Không dùng** cơ chế phủ độc 30%–70% diện tích sân như GDD cũ.
  - Vũng độc có giới hạn đồng thời (**tối đa 3–4 vũng**), tự lọc để không đè lên vùng bùn hay bịt kín mọi tuyến đất khô.
  - **Sương độc xanh từ Lột Xác** áp làm chậm + choáng màu xanh nhưng sát thương rất nhẹ (`0.25 HP / 0.9 s`), chừa hook để gắn hệ thống bị mù.
  - **Giới hạn sát thương:** Không có đòn đơn nào gây sát thương `>= 8.0 HP` (mục tiêu `1.5 – 2.5 HP` mỗi đòn).

### 3.3. Đặc tả chi tiết Bộ Chiêu thức & Hành vi Mới

#### 1. `Cobra Overhead Slam` — *Bổ Đầu Hổ Mang* (P1, P2, P3)
- **Charge:** Seraphina dừng lại, từ từ nhấc cả thân trên + `14` đốt cổ dựng đứng lên cao (`+4.8 m`) trong khi phần đuôi vẫn uốn cong trên đất.
- **Cảnh báo & Thực thi:** kết thúc charge hiện dải đập + **vệt sáng lõi** báo điểm rơi trên đất, rồi **quét vòng cung đứng cả thân trên và đoạn cổ bổ thẳng xuống đập mạnh mặt đất**. P2–P3 đánh 2 nhịp và để lại vũng độc.

#### 2. `Coiling Tail Sweep` — *Quét Đuôi Rắn & Phản Đòn* (P1, P2, P3)
- **Charge:** ngóc thân trên lên cao, **cuộn chặt phần thân gốc (`0..22`) làm trụ dưới thân**, phần đuôi dài còn lại vung lệch sang bên sườn lấy đà (không vắt qua mũi).
- **Thực thi:** quét quạt rộng từ bên sườn qua mặt trước (`200°–250°`, tầm `7.0–8.0 m`). P2–P3 phóng thêm quạt 3 tia nọc ngắn từ tóc rắn.

#### 3. `Venom Spit` — *Ngóc Cổ Phun Nọc* (P1, P2, P3)
- **Charge:** dừng trườn, **ngóc cao đầu + `10` đốt cổ (`+2.8 m`)** lấy hơi trước khi phun `3`–`4` cầu nọc rơi vào khoảng `2.2–8.5 m` (tránh bùn, không quá xa).

#### 4. `Serpent Spring Leap` — *Lò Xo Nhảy Đập* (P1, P2, P3 — bỏ chui đất)
- **Charge:** từ từ cuộn nén thân rắn thành lò xo dưới thân → bật nhảy vọt lên cao khỏi màn hình/phòng (`+26 m`, tắt collider & hurtbox khi trên không).
- **Cảnh báo & Đáp:** dự đoán điểm đáp bằng **cộng vector vận tốc hiện tại của Foxy** (`pos + vel * lead`), hiện **vòng tròn cảnh báo** rồi lao xuống đập mạnh kèm **Screen Shake + sóng xung kích (`SeraphinaShockwave`)**. P3 nhảy 2 nhịp liên hoàn.

#### 5. `Clinging Ring` — *Vòng Vây Gai* (Hành vi giới hạn không gian — P2, P3)
- Mở rộng từ Patrol vòng tròn: Seraphina chạy nhanh 1 vòng quanh Foxy làm rễ/gai độc (`damage = 0.0`) mọc tuần tự theo đường đuôi vừa trườn qua tạo rào chắn vật lý có `>= 2` khe thoát (phá được sau 2 nhát chém), rồi **nối tiếp ngay** bằng 1 đòn tấn công (`Cobra Slam` hoặc `Venom Spit`).

#### 6. `Shed Skin Decoy` — *Lột Xác Độc* (P2, P3 — kích hoạt cả khi nhảy & nhịp riêng trong AI)
- Seraphina để lại lớp vỏ rắn cũ cuộn mờ tại chỗ (tự kích hoạt khi bật nhảy `Spring Leap` từ P2 trở đi hoặc qua nhịp né lột xác độc lập của AI). Sau `1.2 s`, vỏ vỡ tan thành đám **sương mù độc màu xanh** (`3.6 m`, tồn tại `5.0 s`) gây làm chậm, choáng màn hình màu xanh (`apply_snare` + `apply_dizzy` + `apply_dizzy_wave`), mất rất ít máu (`0.25 HP / 0.9 s`) và chừa sẵn hook cho hệ thống bị mù.

#### 7. `Venomous Gaze` — *Ánh Nhìn Đỏ Rực* (P3) & Mở màn Phase 3
- **Mở màn P3 (`Desperate Open`):** phát banner + dựng `Vòng Vây Gai` rồi nhảy 2 cú *Lò Xo Nhảy Đập* liên tiếp trước khi mở cửa sổ thở dốc (`1.35× Stagger`).
- **`Venomous Gaze`:** ngóc cổ cao (`+3.4 m`), mắt đỏ rực và hiện hình nón cảnh báo (`72°`, `10.5 m`). Nếu Foxy đứng trong nón và quay mặt hướng về boss khi phát xung sẽ bị làm chậm & choáng ngắn; lách khỏi nón hoặc quay lưng là hóa giải hoàn toàn.

### 3.4. Ma trận AI chọn chiêu

| Tình huống của Foxy | Nhóm chiêu ưu tiên | Luật chặn (Fairness Guard) |
| --- | --- | --- |
| **Cận (`≤ 4.8 m`)** | `Coiling Whip` · `Cobra Slam` · `Shed Decoy` (P2+) · `Spring Leap` | Giảm 60% trọng số chiêu vừa dùng ngay trước |
| **Trung (`4.8 – 9.5 m`)** | `Cobra Slam` · `Venom Spit` · `Clinging Ring` (P2+) · `Venomous Gaze` (P3) | Cân bằng giữa dồn ép và mở khe né |
| **Xa (`> 9.5 m`)** | `Spring Leap` · `Cobra Slam` · `Clinging Ring` (P2+) | Khóa `Coiling Whip` và hạn chế `Venom Spit` ngoài tầm |
| **Foxy đang `is_in_mud()` + `is_poisoned()`** | `Cobra Slam` / `Coiling Whip` / `Spring Leap` | **Cấm** `Venom Spit`, `Clinging Ring`, `Shed Decoy` |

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
                     (Cổng đá chặn khi vào trận)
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

- **Lối vào & Khóa phòng:** Foxy đi từ hướng Bắc ([room_03.tscn](../../world/biomes/misty_swamp/map/room_03.tscn)), bước qua `ActivationArea` sẽ khóa cửa Bắc bằng cổng đá (`BossGateNorth`), chạy Intro Cutscene rồi vào trận; hạ boss xong cửa tự mở lại, rương rơi ở `RewardSpot` và trạng thái lưu qua `BossEncounter`.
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

---

## Phần 7 — Thoại qua lại khi vào phase 3

Khi Seraphina vào phase 3, trận đấu dừng và Foxy nói chuyện với bà trước khi banner "Vòng tay tuyệt vọng" hiện ra. Code đã nối sẵn ([seraphina_phase_three_talk.gd](../../gameplay/bosses/seraphina/seraphina_phase_three_talk.gd)); chỉ cần thêm nội dung.

- **Thêm thoại:** tạo [phase_three.dtl](../../dialog/bosses/seraphina/phase_three.dtl) với các dòng `seraphina: ... #id:dialogue_bosses_seraphina_phase_three_01` và `foxy: ...`, đánh số tăng dần. Chưa có file này thì game bỏ qua cảnh thoại và vào thẳng phase 3.
- **Bản dịch:** thêm khóa `Text/dialogue_bosses_seraphina_phase_three_NN/text` vào `dialogue_en.tres` và `dialogue_vi.tres`, cùng số dòng ở cả hai file.
- **Nhân vật:** `seraphina` (hiển thị "Queen Seraphina" / "Nữ vương Seraphina") và `foxy` đã đăng ký trong `project.godot`.
- **Trong lúc thoại:** Seraphina đứng yên và không nhận sát thương, Foxy bị giữ, camera đóng khung hai bên; hết thoại camera trả lại và trận đấu tiếp tục từ chiêu Vòng gai.
- **Phòng cần có node `BossCutsceneStage`** (đã có ở `room_05.tscn` của Misty Swamp). Thiếu node thì cảnh thoại bị bỏ qua.
