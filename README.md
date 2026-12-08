<div align="center">

# Foxy Pirate — TIOS

![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-355570?style=for-the-badge&logo=godotengine&logoColor=white)
![gdtoolkit](https://img.shields.io/badge/gdtoolkit-4.5.0-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Development status](https://img.shields.io/badge/Status-In_Development-E9A23B?style=for-the-badge)

**Hình ảnh 2D vẽ tay · Không gian 3D · Hành động phiêu lưu**

</div>

Theo chân Foxy khám phá quần đảo, chiến đấu, thu thập vật liệu và khôi phục công trình.
Game kết hợp sprite/billboard và animation Spine trong thế giới 3D, với nét viền mực,
chất liệu tranh vẽ tay và chủ đề hải tặc.

## Cốt truyện và nhân vật

Nguồn hiện hành là [Narrative Context](docs/lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đồng bộ cốt truyện, Foxy và NPC từ GDD chủ dự án gửi ngày 08/12/2026. Foxy khởi hành
vì danh vọng, dần hiểu các linh hồn và chọn giải thoát đảo mà vẫn giữ ước mơ phiêu lưu.
Pico sợ bị bỏ lại, che giấu sự thật rồi chủ động thú nhận sau ba Ancient Key; Silas
mắc kẹt trong việc tích vàng, Tortuga trong việc tìm sự hoàn hảo. Đây là thông tin
cho người phát triển; không đưa twist hoặc lời thú nhận vào nội dung đầu game.
Tài liệu hệ thống ghi rõ gameplay đã có và những điểm còn khác GDD.


## Trạng thái phát triển

Dự án đang phát triển, với tuyến mở đầu **Wreckwake Shore**, Hub **Castaway Cove** và
vùng khám phá **Coral Valley**. Nội dung, hình ảnh và cân bằng gameplay tiếp tục được chỉnh sửa.
Tài liệu trong `docs/plans/` là kế hoạch, không phải danh sách tính năng đã hoàn tất.

Các hệ thống hiện có:

- **Chiến đấu:** di chuyển, dash, HP/SP/Chaos, đòn thường và kỹ năng riêng cho Dagger,
  Storm Bow, Harpoon, Shotgun và Meteor Staff; enemy, elite và boss.
- **Trang bị:** Inventory, blueprint, chế tạo/nâng cấp vũ khí, đạn và bình thuốc;
  Charm chủ động/bị động trên ba ô Q/E/Space.
- **NPC:** Pico hướng dẫn mở đầu, Silas bán/mua hàng, Master Tortuga Craft/Forge;
  hội thoại dùng Dialogic và nhân vật có animation Spine.
- **Nhiệm vụ:** mục tiêu cốt truyện, tab Journey và bảng nhiệm vụ lặp; giấy trên bảng hiện
  khi đang nhận nhiệm vụ và được gỡ sau khi nhận thưởng.
- **Công trình:** sửa trụ nguyên tố, lều Silas, lò rèn, bảng nhiệm vụ và Waystone;
  camera zoom, mảnh ghép và VFX khi xây dựng; Waystone mở mạng dịch chuyển giữa các điểm đã sửa.
- **Tiến trình:** ba slot save, nghỉ/lưu tại lửa trại an toàn, hồi sinh và thu hồi vàng khi chết;
  bản đồ thế giới, menu chính, pause và tùy chỉnh phím.

## Mở và chạy game

1. Cài **Godot 4.7.2 Standard**. Code GDScript của dự án không yêu cầu bản .NET.
2. Import [project.godot](project.godot) trong Godot.
3. Với checkout mới trên Windows, đợi import xong rồi đóng/mở lại project để
   SpineBridge đăng ký importer và nạp `.atlas`/`.skel` ở lượt tiếp theo.
4. Nhấn **F5** để chạy [menu chính](ui/main_menu/main_menu.tscn).
5. Chọn **New Game** và slot để bắt đầu ở Wreckwake Shore; **Continue** khôi phục slot đã lưu.

Chỉ vào safe room không tự lưu. Đến lửa trại an toàn và chọn **Rest and save** để ghi tiến trình.
Xem [Save/Load](docs/systems/save_system.md).

Repo có preset export **Windows Desktop** và **Web** trong [export_presets.cfg](export_presets.cfg).
Godot AI là công cụ cục bộ, không bắt buộc để chạy game; không commit autoload
`_mcp_game_helper` hoặc mục bật `addons/godot_ai/plugin.cfg` do plugin tự thêm.

## Điều khiển mặc định

Các phím có thể đổi trong **Settings → Controls**. HUD dùng binding thực tế.

| Phím / thao tác | Hành động |
| --- | --- |
| **W A S D** | Di chuyển |
| **Shift** | Dash |
| **Chuột** | Ngắm hướng hoặc vị trí mục tiêu |
| **Chuột trái** | Đánh thường bằng vũ khí đang trang bị |
| **Chuột phải** | Kỹ năng vũ khí khi đủ Chaos (CP) |
| **Q / E / Space** | Dùng Charm chủ động ở ô tương ứng |
| **Space** khi có lời nhắc tương tác | Nói chuyện, dùng lửa trại, công trình hoặc đối tượng gần đó |
| **F** | Dùng bình Main |
| **Nhấn R / Giữ R** | Đổi hai bình / mở vòng chọn bình |
| **Tab** | Mở/đóng Inventory; đóng shop hoặc forge đang mở |
| **M** | Mở/đóng bản đồ |
| **Esc** | Pause hoặc quay lại/đóng menu |
| **F1** | Ẩn/hiện HUD |
| **F2** | Debug Editor khi chạy bằng Godot editor binary ở debug build |

HUD chỉ hiện nhãn Q/E/Space ở ô gắn **Charm chủ động**; ô trống hoặc Charm bị động không hiện phím.
Xem [điều khiển đầy đủ](docs/gameplay/controls.md) cho thao tác từng vũ khí, Charm và menu.

## Cấu trúc repository

```text
foxy-pirate-the-isle-of-secret/
├── assets/                 # Sprite, Spine, UI, material và âm thanh
├── addons/                 # Addon, Dialogic và tích hợp engine
├── bin/                    # Thư viện native SpineBridge theo nền tảng
├── core/
│   ├── autoload/           # GameManager, Settings, Audio và dịch vụ dùng chung
│   ├── components/         # Health, Stamina, Hitbox, Hurtbox...
│   ├── debug/              # Bridge tới công cụ phát triển
│   └── state_machine/      # FSM dùng chung
├── data/                   # Resource nhân vật, vũ khí, item, quest và công trình
├── gameplay/
│   ├── player/             # Foxy, state, camera, HUD và hiệu ứng
│   ├── combat/             # Sát thương và thành phần chiến đấu
│   ├── weapons/            # Điều khiển vũ khí và các đòn đánh
│   ├── charms/             # Registry, socket, active/passive và tiến trình Charm
│   ├── enemies/            # Enemy thường và elite
│   ├── bosses/             # Boss và cơ chế chiến đấu riêng
│   ├── inventory/          # Túi đồ và giao diện trang bị
│   ├── economy/            # Vàng, pickup và thu hồi vàng khi chết
│   ├── merchant/           # Catalog và giao dịch của Silas
│   ├── forge/              # Craft/Forge của Tortuga
│   ├── npcs/               # NPC, tương tác và trình diễn hội thoại
│   ├── quests/             # Mục tiêu cốt truyện và bảng nhiệm vụ
│   ├── buildings/          # Công trình, Waystone và hiệu ứng xây dựng
│   └── save/               # Dữ liệu, kiểm tra và khôi phục save
├── ui/                     # Menu chính, pause, bản đồ và tài nguyên UI dùng chung
├── world/                  # Biome, phòng, prop, ánh sáng và gimmick
├── tools/debug/            # Debug Editor; bị loại khỏi bản export
├── test/                   # Test thủ công và fixture
├── docs/                   # Thiết kế, hướng dẫn và tài liệu hệ thống
├── .github/                # Workflow CI và danh sách test CI
├── export_presets.cfg
└── project.godot
```

## Phát triển và kiểm tra

Đọc [quy tắc code](docs/project/conventions.md) trước khi sửa code.
Tạo nhánh công việc từ `dev`, dùng Conventional Commits và mở PR về `dev` theo
[Git workflow](docs/project/git_workflow.md). Giữ nguyên thay đổi không liên quan của người khác.

Debug Editor (**F2**) gom công cụ cấp item, Charm/vũ khí, **+1000 Gold** và các thao tác theo
ngữ cảnh vào một panel. Công cụ chỉ dùng khi chạy bằng editor ở debug build, không đi vào
bản export. Xem [Player và Debug Editor](docs/gameplay/player/player_business_logic.md).

Cài công cụ bằng Python 3.12 để đồng nhất CI, rồi chạy từ thư mục gốc:

```sh
python -m pip install "gdtoolkit==4.5.0"
python -m gdtoolkit.linter core data gameplay test tools ui world
python -m gdtoolkit.formatter --check --line-length 100 core data gameplay test tools ui world
```

Chỉ bỏ `--check` trên file/thư mục thuộc task khi muốn formatter tự sửa.
Nếu `godot` có trong `PATH`, có thể import hai lượt rồi chạy game bằng dòng lệnh:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --editor --import --quit
godot --path .
```

CI chạy lint trên script được Git theo dõi (ngoài `addons/`) và import Godot khi push/PR
vào `dev` hoặc `main`. Danh sách [test CI](.github/godot-tests.txt) hiện trống; các test gameplay
và Save/Load chạy thủ công theo [hướng dẫn kiểm thử](docs/project/testing.md).
Formatter và kiểm tra hình ảnh/gameplay cần thực hiện ở máy phát triển.

Không commit `.godot/`, cache cục bộ hoặc file build. Giữ các file `.uid` và `.import`
đi kèm tài nguyên được theo dõi trong repo.

## Tài liệu theo chủ đề

| Chủ đề | Tài liệu |
| --- | --- |
| Tổng mục lục | [docs/README.md](docs/README.md) |
| Điều khiển | [Bảng phím và thao tác](docs/gameplay/controls.md) |
| Trang bị và Charm | [Inventory](docs/gameplay/economy/equipment_inventory.md) · [Charm](docs/gameplay/economy/charm_system.md) |
| NPC | [Pico](docs/gameplay/npcs/pico.md) · [Silas](docs/gameplay/npcs/silas_merchant.md) · [Master Tortuga](docs/gameplay/npcs/master_tortuga.md) |
| Công trình và art | [Xây dựng, Waystone và atlas công trình](docs/systems/base_building.md) |
| Nhiệm vụ | [Cốt truyện và HUD mục tiêu](docs/systems/story_quests.md) |
| Thế giới | [Hub](docs/world/hub_layout.md) · [Coral Valley](docs/world/coral_valley_layout.md) · [Các vòng mở rộng](docs/world/coral_valley_expansion.md) |
| Tiến trình | [Save/Load](docs/systems/save_system.md) · [Trạng thái phòng](docs/systems/room_state.md) |
| Quy trình | [Conventions](docs/project/conventions.md) · [Testing](docs/project/testing.md) · [Git workflow](docs/project/git_workflow.md) |
