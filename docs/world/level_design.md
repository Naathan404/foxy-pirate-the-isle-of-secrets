  # LEVEL DESIGN

## Cốt truyện theo tiến trình

Cốt truyện theo [Narrative Context](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đồng bộ GDD gửi ngày 08/12/2026. Coral đi đầu: Blubberbeard khiến Foxy bắt đầu tự vấn,
chưa chuyển ngay thành người biết hết sự thật. Ba vùng sau cho phép thứ tự tùy ý;
nhịp tâm lý chung và lời thú nhận của Pico dựa trên số Ancient Key. Sau ba chìa,
Pico chủ động nhận đã giấu sự thật vì sợ bị bỏ lại, Foxy vẫn chọn tiếp tục cùng ông.
Cảnh này thuộc tuyến toàn game, chưa có trigger trong Coral hiện tại.
Không dùng một khu vực cụ thể làm điều kiện bắt buộc cho lời thú nhận nếu nó phá thứ tự tự do.

## 1. Luồng tổng & Quy tắc chung

- **Cấu trúc:** Hub & Spoke (1 Hub + 4 Map nguyên tố).
- **Tiến trình mở map:** `Castaway Cove (Hub)` ➔ **Bắt buộc qua `Coral Valley` trước** ➔ Mở khóa đồng thời 3 vùng còn lại (đi tự do) ➔ Gom đủ 4 `Ancient Keys` ➔ Mở khu trung tâm tại Hub (`Ancient Stone Tablet`)
- **Khu vực ẩn (Secret):** Rải rác các map, chứa `Blueprint` hoặc `Rương` (**100 – 200 Gold**).
- **Chức năng Checkpoint:** Lưu tiến trình + Đổi Charm.
- **Flow chuẩn 1 vùng:**
  `Entrance` (Gimmick intro) ➔ `Exploration` (Loot/Combat) ➔ `Challenge` (Gimmick + Combat) ➔ `Checkpoint` ➔ `Boss Approach` ➔ `Boss Room` ➔ `Reward & Fast Travel về Hub`.

## 2. Bảng tra nhanh 5 khu vực

| Khu vực | Nguyên tố | Gimmick & Thông số kỹ thuật | Phần thưởng / Mở khóa |
| :--- | :--- | :--- | :--- |
| **Castaway Cove** | Hub | Khu an toàn (không quái/bẫy). Chứa NPC, chỗ đổi Charm, Forge/Upgrade, `Ancient Stone Tablet`. | - |
| **Coral Valley** | Nước | • **Thủy triều:** Vùng nước lan và rút trên nền phẳng.<br>• **Wooden Crates:** Thùng đẩy có nút Reset. | • `Ancient Key of Tides`<br>• Charm: `Tide Grapple`<br>• NPC: Thợ rèn<br>• Mở 3 map còn lại |
| **Misty Swamp** | Mộc | • **Mud:** Làm chậm, **Cấm Dash**.<br>• **Fog:** Che tầm nhìn. Cấu hình dùng chung [Fog, Mud & Swamp Flora](fog.md). | • `Ancient Key of Flora`<br>• Charm: `Devil Contract`<br>• NPC: Ếch phù thủy |
| **Smithy Mountain** | Lửa | • **Heatstroke:** Mỗi **30s = -0.5 Tim** (Kháng bằng Charm `Lava Shield`).<br>• **Lava Pool:** **-1 HP/s** khi chạm. Có lava ẩn (lại gần mới bốc khói). | • `Ancient Key of Embers`<br>• Charm: `Meteor Strike` |
| **Frostwind Graveyard** | Gió | • **Blizzard:** Chu kỳ **20–30s**. Giảm tầm nhìn, **-30% Speed**, **-30% hồi Stamina**, spawn quái riêng.<br>• **Ice Slide:** Trượt thẳng tới khi hết băng/chạm vật cản. **Khóa mọi input** khi trượt. | • `Ancient Key of Gale`<br>• Charm: `Glacial Spikes` |

## 3. Chi tiết cơ chế & Level Flow từng vùng

### 3.1. Castaway Cove (Hub)

- **Theme:** Xanh lá, cỏ, hoa, yên bình.
- **Chức năng:** Điểm đầu game, tập trung NPC, thay Charm, nâng cấp/chế tạo, đặt `Ancient Stone Tablet`, điểm nhận Fast Travel từ các Spoke về.

### 3.2. Coral Valley (Nước) - *[Map mở đầu]*

- **Theme & Địa hình:** Cát, san hô, biển. Địa hình chia cắt thành nhiều đảo nhỏ, cồn cát, khoảng nước.
- **Boss:** Thuyền trưởng Cá nóc bụng phệ.

**Bố cục bãi đất trống và floor path (chuẩn stage 1):**

- **Mẫu tham chiếu:** Cách vẽ nền và `floor_path` trong `world/coral_valley/scenes/stages/stage1.tscn` cùng các scene đảo được instance tại đó.
- **Bãi đất trống:** Chia bố cục mỗi đảo thành 4 phần liền nhau, giữ địa hình đảo liền mạch. Ở mỗi phần, vẽ một ít bãi đất trống sát rìa đảo để cả 4 phần đều có khoảng thoáng và tổng thể cân bằng. Điều chỉnh hình dáng, diện tích theo bờ đảo; giữ các mảng vừa đủ, phân bố quanh đảo.
- **Đường là xương sống:** Dùng `floor_path` vừa đủ để dẫn tuyến chính giữa các lối kết nối sang đảo khác, bám đầu cầu và điểm vào/ra của đảo. Xác định các điểm kết nối trước rồi mới vẽ tuyến đường.
- **Tiết chế đường:** Chỉ thêm đoạn đường phục vụ tuyến kết nối liên đảo. Hạn chế nhánh cụt, vòng đường và các nhánh chia nhỏ mặt đảo; giữ diện tích nền thoáng cho bố cục chung.
- **Kiểm tra bố cục:** Xem toàn đảo từ trên xuống để kiểm tra bãi đất trống ở đủ 4 phần, độ cân bằng quanh rìa và khả năng đọc rõ tuyến đường nối đảo.

- **Cơ chế cần code:**

 1. **Thủy triều trên nền phẳng:**

	 - *Nước rút:* Enemy có thể xuất hiện khi từng vị trí lộ khỏi nước.
	 - *Nước dâng:* Vùng ngập làm giảm tốc độ di chuyển và quãng dash. Cấu hình hiện tại ở [thủy triều cho nền phẳng](flat_tide.md).
  
 2. **Wooden Crates (Thùng gỗ):**

	 - Có thể đẩy khi nằm trên nền; hành vi thùng nổi cũ đã được gỡ.
	 - Có **Nút bấm (Button)** để reset vị trí thùng về mặc định.

- **Flow:** `Entrance` ➔ `Bãi biển` (dạy thủy triều, cần gạt) ➔ `Checkpoint 2` ➔ ba thử thách tự chọn thứ tự (Raid, câu đố bệ, Tide Grapple), mỗi thử thách cho một Ngọc Triều ➔ `Cổng Ngọc Triều` ➔ `Boss Approach` ➔ `Trại Cuối Bờ` (lửa trại + Silas) ➔ `Boss Room`. Chi tiết ở [bố cục Coral Valley](coral_valley_layout.md) và [tiến trình](../systems/coral_valley_progression.md).

### 3.3. Misty Swamp (Mộc)

- **Bố cục phòng:** Dự tính 35 phòng; phân bổ loại phòng và quy tắc kết nối ở
  [bố cục Misty Swamp](misty_swamp_layout.md).
- **Theme & Địa hình:** Đầm lầy, sương mù, cây đước, u ám. Nhiều vùng đất nhỏ, rễ cây, vũng lầy.
- **Cơ chế cần code:**

  1. **Mud (Vũng lầy):** Dùng `MudZone` để làm chậm và **khóa Dash**; thông số và
     tương tác thực vật theo [Fog, Mud & Swamp Flora](fog.md).

  2. **Fog (Sương mù):** Lớp Overlay trước camera che quái, đường đi và khu vực ẩn.

- **Flow:** `Entrance` ➔ `Fog Tutorial` ➔ `Mud Area` ➔ `Enemy Ambush` ➔ `Exploration Area` ➔ `Checkpoint` ➔ `Dense Swamp (Fog + Mud)` ➔ `Boss Approach` ➔ `Boss Room`.

### 3.4. Smithy Mountain (Lửa)

- **Theme & Địa hình:** Núi lửa, dung nham, đá bazan/obsidian, cột hơi nóng. Nhịp độ cao.

- **Cơ chế cần code:**

  1. **Heatstroke (Sốc nhiệt):** Cứ mỗi **30s** đứng trong vùng nóng bị trừ **0.5 Tim**. Chỉ miễn nhiễm khi lắp Charm `Lava Shield`.

  2. **Lava Pool (Hồ dung nham):** Đứng lên nhận sát thương đốt **1 HP/s** liên tục. Một số ô lava ẩn dưới đất, khi Player tới gần mới hiện khói cảnh báo rồi lộ ra.

- **Flow:** `Entrance` ➔ `Heatstroke Intro` ➔ `Lava Crossing` ➔ `Obsidian Maze` ➔ `Combat Arena` ➔ `Checkpoint` ➔ `Boss Approach` ➔ `Boss Room`.

### 3.5. Frostwind Graveyard (Gió)

- **Theme & Địa hình:** Tuyết trắng, núi băng, nghĩa địa cổ, particle tuyết rơi/bão tuyết.

- **Cơ chế cần code:**

  1. **Blizzard (Bão tuyết - Chu kỳ 20–30s):**

	 - *Khi bão nổi:* Giảm tầm nhìn, **-30% tốc độ di chuyển**, **-30% tốc độ hồi Stamina**, spawn quái đặc thù.
	 - *Khi hết bão:* Mọi chỉ số về bình thường, quái đặc thù biến mất.
	
  2. **Ice Slide (Băng trơn):** Bước vào sẽ trượt theo hướng đang đi cho tới khi hết băng hoặc đâm tường. **Trong lúc trượt: Khóa toàn bộ hành động (di chuyển, dash, skill...)**.

- **Flow:** `Entrance` ➔ `Blizzard Tutorial` ➔ `Ice Slide Tutorial` ➔ `Combat Area` ➔ `Challenge Area` ➔ `Checkpoint` ➔ `Boss Approach` ➔ `Boss Room`.
