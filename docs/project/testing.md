# Lint, định dạng và kiểm thử

Dự án dùng **`gdtoolkit==4.5.0`**, cùng phiên bản với job `lint` trong [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml). Cấu hình lint nằm trong [`gdlintrc`](../../gdlintrc); các rule không khai báo dùng giá trị mặc định của phiên bản này.

- `max-line-length: 100`: dòng dài tối đa 100 ký tự.
- `max-file-lines: 1000` (mặc định của gdtoolkit): mỗi script tối đa 1.000 dòng.
  Khi file gần giới hạn, tách trách nhiệm rõ ràng; không nâng giới hạn hoặc xóa dòng
  trống để né lint. Sau merge cũng phải lint toàn bộ script tracked như CI.
- `max-returns: 12`: mỗi hàm tối đa 12 câu `return`. Cho phép thoát sớm khi kiểm tra điều kiện độc lập; không cần lồng nhiều `if` chỉ để giảm số `return`.

Chạy tại thư mục gốc với Python đang dùng:

~~~powershell
python -m pip install "gdtoolkit==4.5.0"
python -m gdtoolkit.linter core data gameplay test ui world
python -m gdtoolkit.formatter --check core data gameplay test ui world
~~~

CI bắt buộc lint và import Godot; formatter là công cụ kiểm tra định dạng ở máy cá nhân.
Khi gọi formatter, dùng thêm `--line-length 100` để đồng nhất với giới hạn lint.
Lint áp dụng cho code của dự án, không áp dụng cho thư viện trong `addons/`.

Trên Windows, nếu dùng Python launcher với Python 3.15 đã cài, thay `python` bằng `py -3.15` trong các lệnh trên. CI dùng Python 3.12 qua `actions/setup-python`; không cần đổi CI sang phiên bản Python trên máy cá nhân.

Để sửa định dạng, bỏ `--check` và chỉ chạy trên file hoặc thư mục thuộc task:

~~~powershell
python -m gdtoolkit.formatter gameplay/player/player.gd
git diff
~~~

`gdlint` kiểm tra các rule được công cụ hỗ trợ. `gdformat --check` chỉ kiểm tra định dạng, không sửa file. Lint phải đạt trước khi merge; không dùng `continue-on-error` để bỏ qua lỗi. Tham khảo [GDScript Toolkit](https://github.com/Scony/godot-gdscript-toolkit) khi cần tra rule.

Lint và formatter không thay thế kiểm tra Godot hoặc review. Ý nghĩa tên biến, signal dùng quá khứ, kiểu dữ liệu API, giao tiếp giữa scene, logic gameplay và các quy tắc kiến trúc cần được kiểm tra riêng.

## Kiểm thử Godot

- `addons/dialogic/` được commit cùng dự án, gồm cả file `.uid`, asset và cấu hình import. Dialogic được bật trong `project.godot`, autoload hiện trỏ tới UID; chạy import trước khi kiểm thử để Godot dựng lại ánh xạ UID.
- Các addon khác (ví dụ `godot_ai`) là công cụ cục bộ và vẫn bị Git bỏ qua. Không commit cấu hình bật plugin hay autoload của các công cụ này; CI phải chạy được khi không có chúng.
- Hai preload editor của Dialogic (`plugin.gd` và `timeline_editor.gd`) dùng đường dẫn
  `res://` thay cho UID của panel/icon, để mở checkout sạch trước khi UID cache hoàn tất.
  Giữ thay đổi này khi cập nhật addon; không cần tắt Dialogic trong CI.
- Plugin Godot AI tự thêm lại `_mcp_game_helper` trỏ tới `res://addons/godot_ai/runtime/game_helper.gd` khi bật plugin. Trước khi commit, nên bỏ autoload này và mục `res://addons/godot_ai/plugin.cfg` khỏi diff. CI cũng loại đúng hai mục đó sau checkout, trước khi chạy Godot, để cấu hình cục bộ không làm fail import hoặc báo thiếu plugin.
- Bước chuẩn bị trên chỉ bỏ autoload và mục bật plugin Godot AI có đúng tên và đường dẫn đã biết. Không bỏ các autoload hay plugin khác, không tắt Dialogic và không lọc lỗi engine khỏi log. Thiếu script/resource gameplay vẫn làm CI fail như trước.
- Chạy game hoặc scene liên quan đến thay đổi.
- Với checkout sạch trên Windows, chạy import hai lượt: lượt đầu phát hiện
  GDExtension SpineBridge; lượt sau đăng ký importer native và tạo tài nguyên
  `.atlas`/`.skel`. Không sao chép hoặc commit cache `.godot/` để thay thế bước này.
- Khi sửa scene, resource hoặc `project.godot`, mở lại project bằng Godot để kiểm tra tham chiếu.
- Test độc lập đặt tại `test/**/*_test.gd` hoặc cạnh module trong `gameplay/charms/**/*_test.gd`, kế thừa `SceneTree` hoặc `MainLoop`, gọi `quit()` khi hoàn tất và trả mã thoát khác 0 khi thất bại.
- CI có hai job: lint và kiểm tra Godot. Job Godot import project rồi chỉ chạy các file được liệt kê trong [`.github/godot-tests.txt`](../../.github/godot-tests.txt). Danh sách hiện trống, nên test GDScript phải được chạy thủ công cho tới khi có test được đưa vào CI.
- Ghi cách chạy và kết quả trong PR; thêm ảnh hoặc video nếu thay đổi UI/gameplay.

CI chỉ đặt `.gdignore` tại các thư mục rig nhân vật trong `assets/spine/`;
giữ `assets/spine/main_menu/` để Godot import PNG của menu và loading screen.
Bundle Spine 3.8 trong `main_menu/TitleGame_Spine/` có `.gdignore` riêng.
Không bỏ qua toàn bộ `assets/spine/`, vì khi đó các ảnh menu sẽ thiếu cache `.ctex`
trên runner sạch dù máy phát triển vẫn chạy nhờ cache cũ.

Workflow gọi Godot trực tiếp qua Bash: thất bại khi engine trả mã khác 0,
log có `SCRIPT ERROR:` / `ERROR:`, hoặc vượt timeout. Import có giới hạn
300 giây; mỗi test được liệt kê có giới hạn 60 giây.
Khi xác minh cục bộ phải thu cả stdout và stderr đến khi tiến trình thoát;
file từ `--log-file` có thể thiếu lỗi giải phóng resource ở giai đoạn shutdown.
Chạy ở máy cá nhân bằng PowerShell:

~~~powershell
$godot = 'C:/path/to/Godot_v4.7.2-stable_win64_console.exe'
1..2 | ForEach-Object {
    & $godot --headless --path . --editor --import --quit
    if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
}
foreach ($testScript in Get-ChildItem test, gameplay/charms -Recurse -Filter '*_test.gd' -File) {
    & $godot --headless --path . --script $testScript.FullName
    if ($LASTEXITCODE -ne 0) { throw "Test failed: $($testScript.Name)" }
}
~~~

### Save/Load

Chạy ba bộ test Save/Load và trạng thái phòng, với cùng điều kiện fail như job CI (mã thoát khác 0,
`SCRIPT ERROR:`/`ERROR:` trong log, quá thời gian):

~~~powershell
./test/run_save_load_tests.ps1 -Godot 'C:/path/to/Godot_v4.7.2-stable_win64_console.exe'
~~~

Thêm `-Import` với checkout sạch. Test chỉ ghi vào `user://test_saves/`, tự dọn và fail
nếu save thật của người chơi thay đổi. Chưa đưa vào `.github/godot-tests.txt`; xem
[Save/Load](../systems/save_system.md#kiểm-thử).

### Lỗi shutdown đang theo dõi trên Windows

`test/silas_panel_autowire_test.gd` hiện có thể in `PASS` rồi tiến trình Godot
thoát với `0xC0000005` sau khi mở hội thoại farewell. Không coi dòng `PASS` là
kết quả thành công nếu mã thoát khác `0`.

Đã tái hiện với Godot 4.7.2 Standard/.NET và 4.7.1 Standard, cả headless lẫn
renderer thật trên 4.7.2. Bản thử 4.8 beta4 thoát với mã `0` nhưng báo lỗi đăng ký
member của SpineBridge (`is_valid`, `is_binary`); chưa đổi phiên bản chung của
dự án. Chưa xác định được nguyên nhân native chính xác hoặc bản sửa an toàn.
Không bỏ callback farewell hoặc lọc mã crash khỏi kết quả để làm test xanh.

### Các bộ test hiện có

Đây là test thủ công, không phải danh sách đang chạy trong CI.
Xem thêm [vai trò của fixture](../../test/README.md).

| Test | Phạm vi |
| --- | --- |
| [elite_enemy_test.gd](../../test/elite_enemy_test.gd) | Chỉ số và hành vi của enemy elite |
| [scene_transition_test.gd](../../test/scene_transition_test.gd) | Fade, pause, reload và trigger đến map đích |
| [silas_merchant_test.gd](../../gameplay/merchant/silas_merchant_test.gd) | Giao dịch, cửa hàng và NPC Silas; chạy riêng vì nằm ngoài hai thư mục trong ví dụ trên |
| [charm_active_test.gd](../../gameplay/charms/active/charm_active_test.gd) | Arrow Rain, Crescent Cleave và Tide Grapple |
| [charm_passive_test.gd](../../gameplay/charms/passive/charm_passive_test.gd) | Passive Charm thay đổi chỉ số |
| [charm_event_passive_test.gd](../../gameplay/charms/passive/charm_event_passive_test.gd) | Passive Charm theo sự kiện và điều kiện |
| [charm_progression_test.gd](../../gameplay/charms/progression/charm_progression_test.gd) | Safe location, socket economy, acquisition và snapshot |
| [save_load_flow_test.gd](../../test/save_load_flow_test.gd) | Save/Load đầu-cuối qua menu chính, lửa trại và Continue |
| [room_state_test.gd](../../test/room_state_test.gd) | Phòng giữ trạng thái, nghỉ/chết reset, rơi void về cửa (và rơi đến chết), hồi sinh ở lửa trại, PropSlot |
| [save_load_edge_test.gd](../../test/save_load_edge_test.gd) | Save hỏng, version, thiếu scene/lửa trại, lỗi ghi, từng nhóm dữ liệu, spawn ở mọi lửa trại |

`test/chaos_test.gd` không có trong repository hiện tại. Các test ở trên không
thay thế kiểm thử đầy đủ contract CP và vòng đời dagger boomerang; cần bổ sung
test riêng khi sửa các hành vi đó.

Test headless kiểm tra logic và va chạm, không xác nhận hình ảnh sprite, animation
hay bố cục HUD. Các phần này vẫn cần xem trực tiếp trong game.

Xem [code convention](conventions.md) và [quy trình PR](git_workflow.md).
