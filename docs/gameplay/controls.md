# Foxy Pirate — Tổng hợp điều khiển

Đối chiếu với cấu hình và code hiện tại ngày **06/12/2026**. Các phím bên dưới là
**mặc định cho bàn phím và chuột**; nếu đã đổi trong Settings → Controls, hãy dùng
phím đang hiển thị trong game.

**Settings → General → Show FPS** / **Cài đặt → Chung → Hiển thị FPS** bật/tắt bộ
đếm FPS ở góc trên bên phải, kể cả trong menu và khi tạm dừng. Mặc định tắt; lựa
chọn được lưu theo thiết bị trong `game_settings.cfg`, độc lập với slot tiến trình.
Khôi phục mặc định ở mục Chung cũng tắt bộ đếm. Bộ đếm làm mới mỗi 0,5 giây và
không chặn chuột hay bàn phím.

## 1. Bảng phím tra nhanh

| Phím / thao tác | Chức năng |
| --- | --- |
| **W / A / S / D** | Di chuyển lên / trái / xuống / phải. |
| **Di chuyển chuột** | Chọn hướng đánh hoặc vị trí mục tiêu của đòn đánh/kỹ năng. |
| **Shift** | Dash / lướt né. |
| **Chuột trái** | Đòn đánh thường của vũ khí đang cầm. |
| **Chuột phải** | Kỹ năng vũ khí; cần đầy thanh Chaos (CP). |
| **Space** | Tương tác khi ở gần đối tượng có lời nhắc. Cũng là phím kích hoạt charm ô 3 theo ngữ cảnh. |
| **Q** | Kích hoạt charm ô 1. |
| **E** | Kích hoạt charm ô 2. |
| **F** | Uống bình đang nằm ở ô Main. |
| **Nhấn nhanh R** | Đổi bình Main và Secondary cho nhau. |
| **Giữ R** | Mở vòng chọn bình nhanh. |
| **Tab** | Mở / đóng Inventory; đóng shop hoặc forge nếu đang ở các màn hình đó. |
| **M** | Mở / đóng bản đồ. |
| **Esc** | Tạm dừng trong gameplay; đóng hoặc quay lại trong menu đang mở. |
| **F1** | Ẩn / hiện HUD của nhân vật. |
| **Giữ F3** | Mở vòng biểu cảm, đưa chuột chọn điệu nhảy rồi thả F3 để Foxy nhảy. Di chuyển hoặc tấn công để dừng. Không mở được khi có quái gần đó. |

## 2. Di chuyển và chiến đấu

- Giữ **W/A/S/D** để di chuyển; có thể kết hợp hai phím để đi chéo.
- Dùng **Shift** để dash. Việc dash hoặc dùng kỹ năng còn phụ thuộc trạng thái nhân vật,
  tài nguyên và thời gian hồi.
- Đưa chuột về phía muốn đánh. Với phép đánh theo vị trí, đặt chuột vào khu vực muốn tấn công.
- **Chuột trái** và **chuột phải** có cách nhấn/giữ khác nhau tùy vũ khí.
- Kỹ năng vũ khí dùng **chuột phải** cần **đầy CP**, đồng thời có thể yêu cầu thêm tài nguyên
  theo vũ khí. Đây là thao tác riêng với các kỹ năng charm ở Q/E/Space.

| Vũ khí | Chuột trái — đánh thường | Chuột phải — kỹ năng |
| --- | --- | --- |
| **Dagger** | Nhấn từng lần để nối combo; giữ chuột không tự nối combo. | **Returning Dagger:** giữ để ngắm, thả để ném dao quay về. |
| **Storm Bow** | Nhấn để bắn; giữ để tiếp tục bắn khi đòn sẵn sàng và còn tên. | **Stormstring:** giữ để tụ lực, thả để bắn chùm tên. Thả sớm cho chùm nhỏ hơn. |
| **Thunderpike** | Nhấn liên tiếp theo hướng ngắm: đâm, vung lên, đâm, vung lên, rồi nhảy bổ xuống đất. | **Thunder Star:** nhấn để thi triển chuỗi lướt tấn công hình sao. |
| **Hellfire Blunderbuss** | Nhấn để bắn; giữ để bắn tiếp khi sẵn sàng. Súng tự nạp lại theo cơ chế băng đạn. | **Broadside Blast:** nhấn để tung phát bắn hình nón mạnh. |
| **Meteor Staff** | Đặt chuột chọn vị trí rồi nhấn để gọi thiên thạch. | **Meteor Rain:** đặt chuột chọn vị trí rồi nhấn để gọi mưa thiên thạch. |

**Lưu ý:** R dùng cho bình thuốc, không phải phím nạp đạn Hellfire Blunderbuss.

## 3. Charm

| Thao tác | Chức năng |
| --- | --- |
| **Q / E / Space** | Dùng active charm được trang bị ở ô tương ứng: 1 / 2 / 3. |
| **Di chuyển chuột trước khi kích hoạt** | Chọn hướng hoặc điểm đích cho charm có ngắm mục tiêu. |
| **Giữ phím charm của Dead Man's Salute** | Tụ lực; tiêu hao SP trong lúc giữ. |
| **Thả phím charm của Dead Man's Salute** | Kích nổ. Kỹ năng cũng tự kích nổ khi hết SP. |
| **Nhấn phím charm của Dead Man's Anchor lần đầu** | Đặt mốc quay về. |
| **Nhấn lại cùng phím trong thời hạn quay về** | Trở lại vị trí đã đặt mốc nếu đường về hợp lệ. |

- Ô charm cần được mở khóa và gắn charm trước khi sử dụng.
- **Passive charm** hoạt động theo hiệu ứng của nó, không cần nhấn phím kích hoạt.
- Active charm phụ thuộc SP, cooldown và điều kiện riêng ghi trong mô tả.
- **Space dùng chung cho tương tác và charm ô 3** theo cấu hình mặc định. Khi tiếp cận NPC
  hoặc điểm tương tác, hãy nhìn lời nhắc trên màn hình; có thể đổi hai phím này riêng trong Controls.
- Đổi trang bị charm trong tab **Charms**, tại địa điểm an toàn theo điều kiện của game.

## 4. Bình thuốc và vòng chọn nhanh

| Thao tác | Chức năng |
| --- | --- |
| **F** | Uống bình Main nếu còn bình và có thể sử dụng. |
| **Nhấn rồi thả nhanh R** | Hoán đổi bình Main và Secondary. |
| **Giữ R** | Mở vòng chọn bình; mặc định sau khoảng 0,22 giây. Thời gian trong game chậm lại khi vòng đang mở. |
| **Giữ R + đưa chuột đến loại bình + thả R** | Gán loại bình đang trỏ vào ô Main. |
| **Giữ R + đưa chuột đến loại bình + nhấn chuột phải** | Gán loại bình đang trỏ vào ô Secondary rồi đóng vòng chọn. |
| **Esc khi đang chọn bình** | Hủy lựa chọn và đóng vòng chọn. |

Chọn bình trên vòng là **trang bị bình**, không tự uống. Nhấn F để sử dụng bình Main.

## 5. Tương tác, hội thoại và thông báo mở khóa

| Ngữ cảnh | Điều khiển |
| --- | --- |
| NPC / điểm tương tác có lời nhắc | Đến gần rồi nhấn **Space** để thực hiện hành động được hiển thị. |
| Hội thoại NPC dùng Dialogic | **Chuột trái / Enter / Space / X** để hiện nhanh chữ hoặc tiếp tục câu thoại khi được phép. |
| Chọn câu trả lời | Nhấn **chuột trái** vào lựa chọn; dùng **phím mũi tên** để chuyển focus và **Enter / Space** để xác nhận nút đang chọn. |
| Hội thoại hướng dẫn của Pico | **Chuột trái / Enter / Space** để hiện hết chữ đang chạy, sau đó nhấn tiếp để sang câu sau. |
| Màn hình nhận blueprint mới | Nhấn **Space** khi lời nhắc xác nhận xuất hiện. |
| Màn hình nhận charm mới | Nhấn **Space** khi lời nhắc hấp thụ charm xuất hiện. |

Space xác nhận màn hình nhận blueprint/charm là phím cố định trong code hiện tại.
Không suy ra rằng X có thể dùng cho mọi menu: X được gán cho hành động hội thoại Dialogic.

## 6. Inventory, trang bị và nhật ký

| Thao tác | Chức năng |
| --- | --- |
| **Tab** | Mở hoặc đóng Inventory. |
| **Esc** hoặc nút **Back** | Đóng Inventory. |
| **Page Up / Page Down** | Chuyển sang tab trước / sau. |
| **Chuột trái vào tên tab** | Chọn trực tiếp Inventory, Weapon, Charms, Journey hoặc Voyage Log. |
| **Chuột trái vào ô vật phẩm / vũ khí / charm** | Chọn để xem thông tin và các thao tác khả dụng. |
| **Rê chuột lên thành phần có tooltip** | Xem thông tin bổ sung. |
| **Cuộn chuột trong danh sách** | Cuộn nội dung nếu danh sách dài hơn vùng hiển thị. |

### Inventory — túi đồ và bình thuốc

- **Kéo thả bằng chuột trái** giữa các ô túi để sắp xếp vật phẩm.
- Nhấn các nút lọc để xem nhóm vật phẩm tương ứng.
- Chọn bình rồi nhấn **Set Main / Set 2nd** để gán vào loadout.
- Dùng nút **Remove Main / Remove 2nd** khi muốn gỡ bình ở ô tương ứng.
- Nhấn ô bình trong loadout để chọn và xem loại bình đó.

### Weapon — đổi vũ khí

- Chọn vũ khí đã sở hữu rồi nhấn **Equip**.
- Việc đổi vũ khí có thể bị chặn khi nhân vật đang đánh, dash hoặc ở trạng thái không cho phép.

### Charms — trang bị charm

- **Kéo thả bằng chuột trái** charm vào ô để gắn. Ô đã có charm thì charm cũ được thay ra;
  kéo từ ô này sang ô khác để chuyển hoặc đổi chỗ; kéo ra danh sách để gỡ.
- Trỏ chuột vào charm rồi nhấn **Q / E / Space** để gắn vào đúng ô đó.
- **Nhấp đúp** vào charm trong danh sách để gắn, vào ô để gỡ.
- Hoặc chọn charm rồi nhấn nút dưới bảng chi tiết; tên nút ghi rõ sẽ gắn, thay, chuyển,
  đổi chỗ hay gỡ. Nhấn một ô trước nếu muốn tự chọn ô đích.

### Journey / Voyage Log

- Chọn mục trong danh sách để xem chi tiết.
- Trong **Voyage Log**, dùng nút theo dõi / bỏ theo dõi để quản lý nhiệm vụ được ghim.
- Chọn tin trong mục **Quests** để xem tiến độ của nhiệm vụ đã nhận tại bảng Castaway Cove.
- Dùng nút xem trên bản đồ của mục có hỗ trợ để chuyển tới bản đồ liên quan.

## 7. Bản đồ

| Thao tác | Chức năng |
| --- | --- |
| **M** | Mở bản đồ; khi đang mở, nhấn M để đóng trực tiếp. |
| **Phím mũi tên** ở bản đồ thế giới | Di chuyển lựa chọn giữa các vùng. |
| **Chuột trái vào vùng** hoặc **Enter / Space** khi vùng đang được chọn | Mở bản đồ phòng của vùng đã có thể khám phá. |
| **Lăn chuột lên / xuống** trong bản đồ phòng | Phóng to / thu nhỏ quanh vị trí con trỏ. |
| **Giữ chuột trái hoặc chuột giữa rồi kéo** trong bản đồ phòng | Di chuyển khung nhìn bản đồ. |
| **Rê chuột lên phòng** | Xem thông tin phòng được cung cấp trên bản đồ. |
| **Chuột phải / Esc** | Lùi một cấp: bản đồ phòng → bản đồ thế giới → đóng bản đồ. |

Các nút chọn vùng dùng để xem bản đồ, không phải lệnh dịch chuyển nhân vật.

## 8. Chợ đen của Silas

- Đến gần Silas và dùng **Space**, sau đó chọn giao dịch trong hội thoại khi có lựa chọn.
- Nhấn tab **Buy / Sell** để chọn mua hoặc bán; **Page Up / Page Down** chuyển giữa hai tab.
- Nhấn vật phẩm để chọn, dùng nút **− / +** hoặc các mức số lượng có sẵn trên giao diện.
- Nhấn **Buy / Sell** để xác nhận giao dịch theo số lượng đang chọn.
- Nhấn **Esc / Tab** hoặc nút quay lại để đóng shop.

## 9. Forge của Master Tortuga

- Tương tác bằng **Space**, rồi chọn dịch vụ rèn khi NPC và tiến trình cho phép.
- Nhấn tab **Craft / Forge** hoặc dùng **Page Up / Page Down** để chuyển tab.
- Chọn blueprint/vũ khí và nhấn nút hành động tương ứng để chế tạo hoặc rèn.
- Sau khi trả phí rèn, **bấm chọn hai trong tám lá bài úp**; bấm lại lá đã chọn để bỏ chọn.
- Hai lá được chọn lật ra hai kết quả: nhấn **Chọn thẻ này**, hoặc **Giữ lại** ở thẻ thuộc tính cũ (trả thêm nửa phí vàng).
- Bàn phím: bấm phím mũi tên để vào hàng bài, **Enter / Space** để chọn.
- **Esc / Tab** hoặc nút quay lại đóng forge khi không còn lượt rèn đang chờ quyết định.
- Khi lượt rèn chưa quyết định xong, không thể đóng hoặc chuyển tab.

## 10. Lửa trại, công trình và bảng nhiệm vụ

| Màn hình | Thao tác |
| --- | --- |
| Lửa trại | Tương tác theo lời nhắc; nhấn nút nghỉ hoặc nghỉ và lưu. **Esc** để rời menu khi không đang chạy hiệu ứng nghỉ. |
| Công trình | Chọn nút sửa chữa khi đủ tài nguyên; với công trình hỗ trợ di chuyển, chọn đích rồi nhấn nút di chuyển. **Esc** để quay lại. |
| Bảng nhiệm vụ | Chọn tin để xem mục tiêu và phần thưởng, rồi nhấn **Accept quest**. Khi đủ tiến độ, trở về bảng và nhấn **Claim reward**. Nếu bảng hỏng, chọn **Repair** khi đủ tài nguyên. **Esc / Tab** hoặc nút quay lại để đóng. |

## 11. Menu chính, tạm dừng và Settings

- Dùng **chuột trái** để chọn nút, tab, thanh trượt và lựa chọn trên giao diện.
- Với nút đang có focus, dùng **phím mũi tên** để điều hướng và **Enter / Space** để xác nhận.
  Trong các menu có xử lý riêng, ưu tiên bảng thao tác ở từng phần phía trên.
- **Esc** mở menu tạm dừng trong gameplay; trong menu con, Esc quay lại hoặc đóng màn hình đó.
- Để đổi phím: mở **Settings → Controls**, nhấn dòng điều khiển rồi nhấn phím mới.
- Hai hành động đánh thường / kỹ năng vũ khí còn cho phép gán nút chuột.
- Nhấn **Esc** trong lúc chờ gán phím để hủy; khi không chờ gán phím, Esc đóng Settings.
- Nút khôi phục mặc định áp dụng cho trang Settings đang chọn.
- Các phím **Esc, Enter, Enter bàn phím số, mũi tên và F1** được dành riêng,
  không thể dùng làm phím gán lại qua Controls hiện tại.

## 12. Ẩn HUD để chụp ảnh

- Nhấn **F1** để ẩn HUD nhân vật; nhấn lại để khôi phục trạng thái hiển thị trước đó.
- Gameplay tiếp tục chạy khi HUD bị ẩn.
- F1 xử lý PlayerHUD và các CanvasLayer con của nó. Hội thoại, lời nhắc NPC và những
  giao diện nằm ngoài PlayerHUD vẫn có thể hiển thị; hãy đóng menu/kết thúc hội thoại
  hoặc rời vùng tương tác nếu cần ảnh phong cảnh sạch.

## 13. Phím phát triển — không đưa vào hướng dẫn người chơi trên itch

| Phím | Chức năng | Điều kiện |
| --- | --- | --- |
| **F2** | Bật / tắt Debug Editor; thao tác công cụ bằng các nút trên panel. | Chạy bằng Godot editor binary ở debug build; công cụ bị loại khỏi bản export. |

Các phím riêng của scene thử nghiệm không thuộc bộ điều khiển gameplay trong tài liệu này.

## 14. Phạm vi hỗ trợ thiết bị

Tài liệu này mô tả bàn phím và chuột. Input Map hiện có nút gamepad 0 cho tiếp tục
hội thoại Dialogic, nhưng chưa có bộ gán gamepad đầy đủ cho gameplay; không nên dùng
chi tiết này để công bố hỗ trợ tay cầm hoàn chỉnh.

## Nguồn đối chiếu trong repository

- [Input Map mặc định](../../project.godot) và [cấu hình đổi phím](../../core/autoload/game_settings.gd).
- [Điều khiển nhân vật](../../gameplay/player/player.gd), [dữ liệu vũ khí](../../data/weapon/)
  và [điều khiển charm](../../gameplay/charms/socket/charm_socket_manager.gd).
- [Vòng chọn bình](../../gameplay/inventory/potion_quick_select.gd)
  và [Inventory](../../gameplay/inventory/inventory_ui.gd).
- [Bản đồ](../../ui/world_map/world_map.gd)
  và [zoom / kéo bản đồ](../../ui/world_map/world_map_canvas.gd).
- [Shop Silas](../../gameplay/merchant/silas_shop_panel.gd)
  và [forge Tortuga](../../gameplay/forge/tortuga_panel.gd).
- [HUD / F1](../../gameplay/player/hud/player_hud.gd),
  [Settings](../../ui/settings/settings_menu.gd)
  và [Debug Editor](../../tools/debug/debug_editor.gd).
