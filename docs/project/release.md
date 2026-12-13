# Build và phát hành lên itch.io

Workflow [`release-itch.yml`](../../.github/workflows/release-itch.yml) export bản
Windows, macOS và Web bằng Godot 4.7.2, rồi đẩy lên itch.io bằng
[butler](https://itch.io/docs/butler/).

## Cách hoạt động

| Job | Runner | Việc làm |
| --- | --- | --- |
| `web-template` | `ubuntu-24.04` | Build template Web của Godot 4.7.2 kèm bản vá trong `tools/web/godot_patches` (xem bên dưới). Kết quả được cache theo phiên bản Godot, Emscripten, bản vá và script, nên chỉ lần đầu (hoặc khi đổi bản vá) mới biên dịch, khoảng 30–60 phút. |
| `build` | `windows-latest` | Import project hai lượt, export preset `Windows Desktop` và `macOS`; giảm texture cho Web, trỏ preset `Web` tới template đã vá, import lại, export preset `Web` và nén thành `foxy_pirate_web.zip`. Lưu artifact `windows-build`, `macos-build`, `web-build`, `web-zip` trong 14 ngày. |
| `publish-itch` | `ubuntu-latest` | Tải artifact, cài butler, đẩy bản Windows vào channel `windows`, bản macOS vào channel `mac` và bản Web vào channel `html5`. |

Spine chạy bằng GDExtension spine-godot (`bin/`), có thư viện cho mọi nền tảng.
Đặt `BUILD_WEB: "false"` trong workflow để bỏ bản Web.

Preset `Web` bật **Extensions Support** để nạp spine-godot. Bản Web dùng renderer
Compatibility và tắt thread, nên không cần bật SharedArrayBuffer trên itch.io.

### Bản macOS

Preset `macOS` export ngay trên runner Windows ra `foxy_pirate_tios_macos.zip` chứa
`.app` universal (Intel và Apple Silicon). Godot tự ký **ad-hoc**, nên không cần máy Mac,
certificate hay secret nào. `project.godot` bật
`rendering/textures/vram_compression/import_etc2_astc` vì bản Apple Silicon bắt buộc có
texture ETC2/ASTC.

Bản này **chưa notarize**. Nếu người chơi tải bằng trình duyệt, macOS sẽ chặn lần mở đầu:

- macOS 15 trở lên: mở game một lần, rồi vào System Settings → Privacy & Security →
  **Open Anyway**.
- macOS cũ hơn: Control-click vào app → **Open**.
- Nếu máy báo app "is damaged", chạy
  `xattr -dr com.apple.quarantine <đường dẫn tới file .app>`.

Muốn mở bình thường không cảnh báo thì cần tài khoản Apple Developer (trả phí hằng năm),
ký bằng Developer ID và notarize.

### Template Web đã vá

Godot 4.7.2 gắn index buffer vào `GL_ARRAY_BUFFER` trong
`MeshStorage::mesh_surface_update_index_region()` (renderer GLES3). WebGL2 từ chối thao
tác này nên index không bao giờ được cập nhật: khi Foxy đổi attachment (chớp mắt, dash,
chém), hình Spine vỡ tam giác. Bản Windows không bị. Lỗi đã sửa trên master (4.8) nhưng
chưa có trong 4.7.2: [godot#124726](https://github.com/godotengine/godot/issues/124726).

Vì vậy bản Web dùng template tự build, không dùng template chính thức:

- [`tools/web/godot_patches/0001-gles3-index-buffer-target.patch`](../../tools/web/godot_patches/0001-gles3-index-buffer-target.patch):
  bind `GL_ELEMENT_ARRAY_BUFFER` (và bỏ VAO trước khi bind). Chỉ áp dụng cho 4.7.2.
- [`tools/web/build_web_template.sh`](../../tools/web/build_web_template.sh): clone Godot
  theo tag, áp dụng mọi `*.patch`, build `template_release` với `dlink_enabled=yes
  threads=no arch=wasm32` (tương đương `web_dlink_nothreads_release.zip`). Cần Emscripten
  4.0.11, Python và SCons; chạy trên Linux/WSL.
- Workflow ghi đường dẫn template vào `custom_template/release` của preset Web ngay trong
  checkout CI; `export_presets.cfg` trong repo giữ nguyên để export trong editor vẫn dùng
  template chính thức.

Khi nâng `GODOT_VERSION`, kiểm tra bản vá đã có trong bản mới chưa. Nếu có rồi thì xóa
bản vá, job `web-template` và bước ghi `custom_template/release` trong workflow, để Web
quay lại template chính thức.

### Màn loading của bản Web

Trong lúc trình duyệt tải engine, preset `Web` hiển thị
[`loading_shell.html`](../../tools/web/loading_shell.html) thay cho trang mặc định của Godot.
Trang này dựng lại màn hải trình của `ui/loading/`. Art, font và chữ được đóng gói sẵn trong
một file vì lúc đó game chưa đọc được `.pck`.

Không sửa tay file đã sinh. Sửa
[`loading_shell.template.html`](../../tools/web/loading_shell.template.html) hoặc
[`build_loading_shell.py`](../../tools/web/build_loading_shell.py), rồi chạy lại:

~~~powershell
pip install pillow fonttools
python tools/web/build_loading_shell.py
~~~

Cũng chạy lại khi đổi art loading hoặc các câu dịch mà script trích từ `gameplay_*.tres`.
Trang chọn ngôn ngữ người chơi đã lưu trong game (`GameSettings` ghi vào `localStorage`), mặc
định là Tiếng Việt như game.

### Giảm dung lượng bản Web

Sau khi export Windows, workflow chạy
[`tools/web/prepare_web_textures.py`](../../tools/web/prepare_web_textures.py) trên bản
checkout của runner rồi import lại:

- Ảnh lossless đổi sang WebP lossy (chất lượng 0,85), trừ distance field `*_shore.png`.
- Ảnh Basis Universal bật RDO.
- Icon lớn (item, vũ khí, bản vẽ, kỹ năng, một số charm) giới hạn cạnh dài 512 px để giảm
  bộ nhớ GPU. Danh sách nằm trong `SIZE_LIMITED_PATHS`; chỉ thêm ảnh mà kích thước trên màn
  hình không phụ thuộc số pixel của ảnh.

Trên Web, WebGL mất 11–15 giây để biên dịch shader hạt có turbulence ở lần dùng đầu. Hạt
dùng script [`WebTurbulenceParticles`](../../world/effects/web_turbulence_particles.gd)
(hoặc gọi `use_cheap_motion_on_web()` khi tạo bằng code) sẽ thay turbulence bằng gia tốc
tiếp tuyến ngẫu nhiên khi chạy trên Web; nền tảng khác giữ turbulence. Không dùng cho hiệu
ứng mà turbulence giữ hình dạng có ý nghĩa gameplay, ví dụ luồng bào tử Mushroom.

Khi vào phòng thuộc `world/biomes/`, `GameManager` vẽ sẵn các particle đang chờ trên Foxy và
hiệu ứng của những quái mà
scene phòng tham chiếu tới, sau màn loading, bằng
[`enemy_effect_warmup.gd`](../../gameplay/enemies/enemy_effect_warmup.gd). Mỗi nhóm hiệu ứng
chỉ vẽ một lần mỗi phiên chơi. Khi thêm quái có particle hoặc material mới, đăng ký scene
quái trong `ENEMY_EFFECTS` và hiệu ứng của nó trong file này, nếu không lần đầu giao chiến
trên Web sẽ khựng. Warmup gỡ script của hiệu ứng trước khi đưa vào phòng.

Với vật phá được (`DestructibleProp`), warmup còn vẽ sẵn khói, mảnh vỡ và hiệu ứng nháy
trắng, và đọc trước alpha của sprite để lần phá đầu không phải giải nén ảnh (kết quả được
nhớ trong `DestructibleFragments`). Prop mới cần có `fragment_source` là Sprite3D; prop dùng
scene khói hoặc shader riêng thì đăng ký thêm trong `Effect.DESTRUCTIBLES`.

Hiệu ứng vũ khí dạng particle của Foxy (`Effect.PLAYER_WEAPONS`), vụ nổ đất của phòng Raid
(`Effect.RAID_BURST`) và hạt nước của gimmick thủy triều (`Effect.FLAT_TIDE`) cũng được vẽ sẵn.
Đo trên cache shader trống: lần đầu dùng mỗi hiệu ứng này khựng 60-80 ms trên Forward+ và tới
0,7-1,6 s trên Compatibility (nền Web); sau warmup không còn khung nào quá 6 ms trên Forward+.

Phản hồi elite (`EliteFeedback`: hào quang, vòng báo đòn, khói di chuyển) dựng hình bằng code
nên lần đầu tốn ~37 ms. Phần cố định (mesh, gradient, shader) nằm trong biến `static` dùng chung;
code chỉ đặt tham số cho từng con. `Effect.ELITE_FEEDBACK` gọi `build_warmup_visuals()` để dựng
trước khi vào phòng có elite. Quy tắc cho hiệu ứng dựng bằng code mới: tài nguyên bất biến thì
dùng chung, và phải có `build_warmup_visuals()` rồi đăng ký trong `enemy_effect_warmup.gd`.

Đòn cận chiến cũng được vẽ sẵn trong `Effect.PLAYER_WEAPONS` (vệt chém, tia lửa, số sát thương,
chớp trắng) và `Effect.PLAYER` (shader vệt chém Spine, dùng chung cho mọi Foxy). Mỗi phòng,
`Effect.SCENERY` dựng sẵn mặt nạ alpha và vật liệu làm mờ cho cảnh vật che Foxy (đo được thêm
~130-240 ms vào màn loading ở lần đầu của màn hướng dẫn). Lưu ý: shader chỉ được coi là đã
chuẩn bị khi vẽ đúng loại lưới của nó; vẽ lên một tấm phẳng không thay được lưới dựng bằng
code, và không tạo `Shader.new()` riêng cho từng node.
Hiệu ứng particle mới đặt dưới `gameplay/weapons` hay `world/gimmick` cần được thêm vào danh
sách này. Mỗi vật phẩm rơi ra (`ItemPickup`) đo khung icon bằng ảnh thu nhỏ 8 lần, thay cho
việc dò viền ảnh gốc từng tốn 100-200 ms ở lần rơi đầu của mỗi loại vật phẩm.

Ba preset `Windows Desktop`, `macOS` và `Web` dùng chung một `exclude_filter` để loại khỏi bản
export `test/`, `scripts/`, `world/tests/`, asset không còn được tham chiếu và nội dung
legacy từ bản prototype không nằm trong luồng chơi chính (phòng mẫu cũ và ảnh bàn
đá hub chưa dùng). Gimmick bùn và cây đang dùng trong Misty Swamp được export
cùng các phòng. Giữ ba preset
cùng danh sách. Khi bắt đầu dùng một file trong danh sách đó, hãy bỏ nó khỏi filter, nếu
không bản build sẽ thiếu resource.

Repo và bản Windows, macOS giữ thiết lập gốc. Muốn tự build Web ở máy, chạy script trên một
bản sao project, không chạy trên repo đang làm việc. File `foxy_pirate_web.zip` trong
artifact `web-zip` tải thẳng lên itch.io được (giải nén artifact của GitHub trước).

| Cách kích hoạt | Build | Upload itch.io | Phiên bản hiển thị |
| --- | --- | --- | --- |
| Push tag `v*`, ví dụ `v0.2.0` | Có | Có | `0.2.0` |
| Merge PR (hoặc push) vào nhánh `release` | Có | Có | `release-<sha 7 ký tự>` |
| Actions → Release to itch.io → Run workflow | Có | Chỉ khi tick `publish` | `dev-<sha 7 ký tự>` |

## Cấu hình một lần

1. Tạo trang game trên itch.io (Kind of project: Downloadable). Ghi lại
   `<itch-user>/<game-slug>` từ URL `https://<itch-user>.itch.io/<game-slug>`.
2. Lấy API key tại itch.io → Settings → API keys → Generate new API key.
3. Trên GitHub repo: Settings → Environments → tạo environment `itch`
   (có thể bật Required reviewers để duyệt trước mỗi lần upload).
4. Trong environment `itch`:
   - Secret `BUTLER_API_KEY` = API key ở bước 2.
   - Variable `ITCH_GAME` = `<itch-user>/<game-slug>`.

Không commit API key vào repo.

## Phát hành

~~~powershell
git switch main
git pull origin main
git tag v0.2.0
git push origin v0.2.0
~~~

Sau lần push đầu tiên, vào trang Edit game trên itch.io:

1. Kind of project: chọn **HTML**.
2. File channel `html5`: tick **This file will be played in the browser**.
3. File channel `windows`: đánh dấu nền tảng **Windows**.
4. File channel `mac`: đánh dấu nền tảng **macOS**.
5. Embed options: đặt kích thước khung, nên bật nút Fullscreen.

Các lần sau butler chỉ tải phần thay đổi; cấu hình trên itch.io được giữ nguyên.

## Lưu ý

- Workflow dùng đường dẫn export riêng (`build/windows/foxy_pirate_tios.exe`);
  `export_path` trong `export_presets.cfg` chỉ áp dụng khi export trong editor.
- itch.io giới hạn mỗi file của game HTML5 khoảng 200 MB. Workflow báo lỗi khi
  file trong bản Web vượt mức này.
- Ảnh dùng cho 3D (Sprite3D, material) import với **Compress Mode: Basis Universal**,
  không dùng **VRAM Compressed**. BC3 luôn tốn khoảng 1 byte/pixel trên đĩa (ảnh
  1254×1254 ≈ 2.1 MB), còn Basis thường nhỏ hơn 2–10 lần và vẫn được nén trên GPU.
  Các file `.import` đặt `detect_3d/compress_to=2` để ảnh mới dùng trong 3D tự
  chuyển sang Basis.
- `docs/` bị loại khỏi mọi bản export; không đặt resource game trong thư mục này.
- Khi thêm preset mới (Linux…), cần thêm bước export và channel butler
  tương ứng.
- Godot editor tự đổi `buses/default_bus_layout` trong `project.godot` thành `uid://…`;
  checkout sạch chưa phân giải được uid đó nên in `ERROR:`. Cả `ci.yml` và workflow này đặt lại
  đường dẫn `res://` trước mỗi lần chạy Godot, không cần sửa tay trong `project.godot`.
- Build lỗi khi Godot trả mã khác 0, log có `ERROR:`/`SCRIPT ERROR:` hoặc không
  tạo ra file `.exe` hoặc `.zip`, giống quy tắc của job CI.
