# Bàn giao: hiệu năng chuyển cảnh (2026-12-08)

## Đã làm (chưa commit)

- **Nạp sẵn ở menu chính** (`main_menu.gd`, `GameManager.preload_scenes`): Tiếp tục vào Vịnh
  từ 10,6 s còn 3,9 s (Windows, đứng ở menu 15 s).
- **Chia việc dựng phòng** (`GameManager`: tạo node và vào cây ở hai khung riêng,
  `_hide_visuals` / `_reveal_visuals` vẽ dần qua `REVEAL_SLICES = 12`).

| Đứng hình lâu nhất | Trước | Sau |
|---|---|---|
| Vịnh, lần đầu | 2,0 s | 1,7 s |
| room_00, lần đầu | 0,9–1,1 s | 0,7 s |
| room_01 | 0,32 s | 0,17 s |
| Vịnh, quay lại | 0,95 s | 0,31 s |

## Chưa làm: giữ Foxy và HUD khi đổi phòng

**Lý do:** lợi ít, rủi ro cao. `_ready` của Foxy đo được khoảng 0,1–0,23 s mỗi lần đến phòng.
Đổi lại phải sửa những chỗ đang giả định Foxy sinh mới theo phòng:

- Mỗi scene phòng đặt sẵn một Foxy, có override riêng (vị trí, node con như `CursedWisps`).
- `BoundedFollowCamera3D` lấy `CameraBounds` từ node cha một lần trong `_ready`.
- `SceneryVisibility` quét phòng trong `_ready`.
- Vật trong phòng và hiệu ứng bùa nối signal hoặc giữ tham chiếu tới Foxy.
- `PLAYER_SCENE_STATE.capture/restore`, hồi sinh, New Game, Continue.

**Nếu vẫn muốn làm:** đo lại phần Foxy trên bản export và máy yếu trước. Nếu đáng, tách HUD
(`player_hud`, bản đồ thế giới, bảng chế tạo) thành autoload trước, vì ít đụng gameplay hơn
chuyển cả Foxy.

## Việc còn mở

- `test/save_load_edge_test.gd` fail 4 mục, có hay không có phần chia việc đều vậy:
  `damaged save: menu says why`, `write failure: the menu says the save failed`,
  `castaway_cove.tscn campfire 0: rests`, `... no scene transition fired`.
  **Chưa kiểm tra** do thay đổi nào trong working tree. Hai mục cuối liên quan Vịnh,
  nơi vừa làm sương và cổng trụ, nên soát trước khi commit.
- Chưa đo trên web, Intel Arc và bản export. Chưa chơi tay.
- Còn đứng hình khoảng 1,7 s ở lần đầu vào Vịnh (khung vẽ đầu / làm nóng hiệu ứng).
