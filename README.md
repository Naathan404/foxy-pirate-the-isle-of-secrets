<div align="center">

<img src="assets/spine/main_menu/TitleTextGame_1.png" alt="Foxy Pirate" width="560">

<img src="assets/spine/main_menu/TitleTextGame_2.png" alt="The Isle of Secret" width="420">

**Game hành động phiêu lưu hải tặc: nhân vật 2D vẽ tay trong thế giới 3D**

[![Godot CI](https://github.com/Naathan404/foxy-pirate-the-isle-of-secrets/actions/workflows/ci.yml/badge.svg)](https://github.com/Naathan404/foxy-pirate-the-isle-of-secrets/actions/workflows/ci.yml)
![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)
![Nền tảng](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Web-555555)
![Ngôn ngữ](https://img.shields.io/badge/Language-English%20%7C%20Ti%E1%BA%BFng%20Vi%E1%BB%87t-2E7D32)
![Trạng thái](https://img.shields.io/badge/Status-In%20Development-E9A23B)

[Giới thiệu](#giới-thiệu) · [Tính năng](#tính-năng) · [Bắt đầu](#bắt-đầu) · [Điều khiển](#điều-khiển) · [Phát triển](#phát-triển) · [Tài liệu](#tài-liệu)

</div>

---

## Giới thiệu

Foxy ra khơi để trở thành một hải tặc huyền thoại và dạt vào một hòn đảo bị Lời Nguyền Sương
Mù bao phủ. Để đi tiếp, bạn phải khám phá từng vùng đất, đánh bại những kẻ đang canh giữ chìa
khóa cổ và dựng lại nơi trú chân cho những người còn sống sót.

| Khu vực | Vai trò |
| --- | --- |
| **Wreckwake Shore** | Màn mở đầu, làm quen với di chuyển và chiến đấu |
| **Castaway Cove** (Vịnh Lưu Lạc) | Căn cứ: sửa công trình, mua bán, rèn vũ khí, nhận nhiệm vụ |
| **Coral Valley** (Thung lũng San Hô) | Vùng khám phá ven biển |
| **Misty Swamp** (Đầm lầy Sương Mù) | Vùng khám phá với bùn lầy và sương mù |

> [!NOTE]
> Game đang trong quá trình phát triển. Nội dung, hình ảnh và cân bằng gameplay còn thay đổi.

## Tính năng

- **Chiến đấu:** né đòn bằng dash, quản lý HP, SP và Chaos; đánh quái thường, quái tinh anh và boss.
- **Năm loại vũ khí:** Dagger, Storm Bow, Thunderpike, Hellfire Blunderbuss và Meteor Staff, mỗi loại có đòn
  thường và kỹ năng riêng.
- **Trang bị:** chế tạo và cường hóa vũ khí từ bản vẽ và nguyên liệu; gắn Charm chủ động hoặc
  bị động vào ba ô.
- **Căn cứ:** sửa trụ nguyên tố, lều của Silas, lò rèn, bảng nhiệm vụ và Waystone để dịch chuyển.
- **Nhân vật:** Pico, Silas và Master Tortuga, có hội thoại và animation Spine.
- **Tiến trình:** ba ô lưu, ba mức độ khó, lửa trại để nghỉ và lưu, bản đồ thế giới.
- **Tùy chỉnh:** tiếng Anh hoặc tiếng Việt, đổi phím điều khiển.

## Bắt đầu

### Yêu cầu

- [Godot **4.7.2 Standard**](https://godotengine.org/download/) (không cần bản .NET)
- Git
- Python 3.12 và `gdtoolkit` 4.5.0, chỉ khi bạn sửa code

### Chạy từ mã nguồn

```sh
git clone https://github.com/Naathan404/foxy-pirate-the-isle-of-secrets.git
```

1. Mở Godot, chọn **Import** và trỏ tới [project.godot](project.godot).
2. Với bản clone mới, đợi import xong rồi **đóng và mở lại project**. Lượt đầu Godot nhận diện
   thư viện Spine, lượt sau mới nạp được các file `.atlas` và `.skel`.
3. Nhấn **F5** để chạy game.

Nếu `godot` đã có trong `PATH`, bạn có thể làm tương tự bằng dòng lệnh:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --editor --import --quit
godot --path .
```

Game không tự lưu khi bạn vào phòng an toàn. Hãy đến lửa trại và chọn **Rest and save**
(xem [Save/Load](docs/systems/save_system.md)).

## Điều khiển

| Phím | Hành động |
| --- | --- |
| **W A S D** | Di chuyển |
| **Shift** | Dash |
| **Chuột** | Ngắm |
| **Chuột trái / phải** | Đánh thường / kỹ năng vũ khí (cần đủ Chaos) |
| **Q / E / Space** | Dùng Charm chủ động ở ô tương ứng |
| **Space** | Tương tác khi có lời nhắc |
| **F** | Uống bình Main |
| **R** (nhấn / giữ) | Đổi bình / mở vòng chọn bình |
| **Tab** | Túi đồ |
| **M** | Bản đồ |
| **Esc** | Tạm dừng hoặc quay lại |
| **F1** | Ẩn/hiện HUD |

Có thể đổi phím trong **Settings → Controls**.
Xem [bảng điều khiển đầy đủ](docs/gameplay/controls.md).

## Phát triển

### Cấu trúc dự án

```text
├── addons/       # Dialogic và các addon
├── assets/       # Sprite, Spine, UI, material, âm thanh
├── bin/          # Thư viện native spine-godot cho từng nền tảng
├── core/         # Autoload, component, state machine dùng chung
├── data/         # Resource: nhân vật, vũ khí, vật phẩm, nhiệm vụ, công trình
├── dialog/       # Hội thoại Dialogic và bản dịch
├── gameplay/     # Player, combat, quái, boss, NPC, kinh tế, lưu game
├── ui/           # Menu, HUD, bản đồ, localization
├── world/        # Biome, phòng, prop, ánh sáng, gimmick
├── test/         # Test và fixture
├── tools/        # Công cụ debug và build (không nằm trong bản export)
└── docs/         # Tài liệu thiết kế và kỹ thuật
```

### Quy trình đóng góp

1. Đọc [quy tắc code](docs/project/conventions.md) trước khi sửa.
2. Tạo nhánh từ `dev`, đặt commit theo Conventional Commits và mở Pull Request về `dev`
   ([Git workflow](docs/project/git_workflow.md)).
3. Chữ hiển thị cho người chơi phải có đủ tiếng Anh và tiếng Việt.
4. Không commit `.godot/`, cache hay file build; giữ các file `.uid` và `.import` đi kèm tài nguyên.
5. Addon Godot AI là công cụ cá nhân: không commit autoload hay mục bật plugin do nó thêm vào.

### Kiểm tra code

```sh
python -m pip install "gdtoolkit==4.5.0"
python -m gdtoolkit.linter core data gameplay test tools ui world
python -m gdtoolkit.formatter --check --line-length 100 core data gameplay test tools ui world
```

CI chạy lint và import project khi push hoặc mở PR vào `dev` và `main`. Test gameplay hiện chạy
thủ công theo [hướng dẫn kiểm thử](docs/project/testing.md).

Khi chạy từ Godot editor ở chế độ debug, **F2** mở Debug Editor để cấp vật phẩm, vũ khí,
Charm và vàng.

### Build và phát hành

Push tag `v*` hoặc merge vào nhánh `release` để GitHub Actions export bản Windows, macOS và Web
rồi đăng lên itch.io. Bản macOS chưa được Apple notarize nên máy sẽ cảnh báo ở lần mở đầu.
Xem [hướng dẫn phát hành](docs/project/release.md).

## Tài liệu

| Chủ đề | Liên kết |
| --- | --- |
| Mục lục đầy đủ | [docs/README.md](docs/README.md) |
| Kiến trúc | [Kiến trúc](docs/project/architecture.md) · [Hướng dẫn phát triển](docs/project/development_guideline.md) |
| Gameplay | [Inventory](docs/gameplay/economy/equipment_inventory.md) · [Charm](docs/gameplay/economy/charm_system.md) · [Vũ khí](docs/gameplay/weapons/weapon_business_logic.md) |
| Thế giới | [Hub](docs/world/hub_layout.md) · [Coral Valley](docs/world/coral_valley_layout.md) · [Misty Swamp](docs/world/misty_swamp_layout.md) |
| Cốt truyện (**có tiết lộ nội dung**) | [Narrative Context](docs/lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md) |

## Công nghệ sử dụng

- [Godot Engine](https://godotengine.org/) 4.7.2, renderer Compatibility, GDScript
- [Spine](https://esotericsoftware.com/) qua runtime spine-godot
- [Dialogic 2](https://github.com/dialogic-godot/dialogic) cho hội thoại
- [GDScript Toolkit](https://github.com/Scony/godot-gdscript-toolkit) để lint và kiểm tra định dạng
