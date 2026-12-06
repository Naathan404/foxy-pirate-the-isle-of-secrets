# Chết và thu hồi túi vàng

Sau khi hoàn thành tutorial của Pico (`pico_cove_completed`), mỗi lần Foxy chết sẽ rơi
`floor(vàng đang mang / 2)`. Phần còn lại giữ trong ví. Không có mức trần; 101 vàng
thành 51 vàng trong ví và 50 vàng trong túi. Có 0 hoặc 1 vàng thì không tạo túi.
Chết trong tutorial được miễn phạt.

Chỉ tồn tại một túi vàng cho mỗi lượt chơi. Chết tiếp sẽ xóa túi cũ, kể cả lần chết
mới không có vàng để rơi. Blueprint, vũ khí, Charm, nguyên liệu và tiến trình nhiệm
vụ không bị trừ. Hồi sinh và vòng làm mới phòng vẫn theo campfire hiện tại.

Túi nằm ở vị trí chết trên đất. Chết do rơi vực dùng vị trí an toàn gần nhất đã ghi
nhận trong cùng phòng; nếu chưa có mẫu, dùng vị trí trở lại từ vực của phòng.
Rơi vực chỉ mất HP, chưa chết, không làm rơi vàng. Túi có sprite riêng, ánh vàng và
nhãn số vàng; tới gần sẽ hút vào Foxy, cộng vàng đúng một lần và xóa túi.
Nghỉ lửa trại hoặc đi qua phòng khác không xóa túi. Túi chỉ xuất hiện trong phòng
được lưu trong dữ liệu của nó.

## Pico sau lần chết đầu

Sau lần chết đầu tiên ngoài tutorial, `pico_death_lesson.gd` chạy khi hồi sinh xong:

1. Tạm dừng gameplay và khóa điều khiển.
2. Pico bay từ ngoài khung hình tới cạnh Foxy bằng hoạt ảnh bay hiện có.
3. Hội thoại giải thích số vàng vừa rơi, những gì vẫn giữ, cách tới gần túi để thu
   hồi và việc túi cũ biến mất nếu chết tiếp. Space hoặc chuột trái tiếp tục.
4. Đánh dấu `pico_death_taught`, trả điều khiển, Pico bay đi.

Hội thoại dùng giấy, font và hiệu ứng nói của tutorial hiện có. UI riêng của bài
học cho phép nhận phím khi gameplay pause; các bài tutorial khác giữ hành vi cũ.
Nếu rời scene giữa bài học, khóa được trả lại và bài học còn chờ để có thể chạy lại.

## Mã nguồn và save

- `GameManager.death_recovery`: node quản lý dữ liệu túi, lấy mẫu vị trí an toàn,
  dựng túi khi tới phòng và yêu cầu bài học Pico.
- `Player.die()`: ghi nhận mất vàng một lần, trước hoạt ảnh chết và chuyển scene.
- `gameplay/economy/death_gold_bag.tscn`: dùng lại crop alpha, idle, highlight và hút
  vật phẩm của `ItemPickup`; thu hồi vào ví, không thêm một item vào inventory.
- Save v5 ghi `world.death_recovery`: số vàng, scene, vị trí, bài học còn chờ và số
  vàng vừa mất. Cờ đã học nằm trong `world.story_flags` như các bài học Pico khác.
- Save v1–v4 được migrate sang v5 với túi rỗng. New Game xóa cả túi và cờ bài học.
  Continue khôi phục đúng ví và túi của snapshot; không trộn với lượt đang chạy.

## Asset

Sprite: `assets/sprites/items/death_gold_bag.png`, RGBA nền trong suốt, tạo bằng
built-in ImageGen. Prompt cuối nằm trong [death_gold_bag_prompt.txt](../../art/death_gold_bag_prompt.txt).
