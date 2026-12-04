# Collision layer

### Physics 3D layers
```
1 - World - Thế giới game, object, địa hình
2 - PlayerBody - Người chơi
3 - EnemyBody - Kẻ địch
4 - PlayerHurtBox - Vùng nhận damage của Người chơi
5 - EnemyHurtBox - Vùng nhận damage của Kẻ địch
6 - PlayerAttack - Vùng tấn công của Người chơi
7 - EnemyAttack - Vùng tấn công của Kẻ địch
8 - TargetDetector - 
9 - PlayerBoundary - Vách giới hạn di chuyển của người chơi
10 - EnemyBoundary - Vách giới hạn di chuyển của quái
```

Vật thể bật `DestructibleProp.receives_enemy_attacks` dùng hurtbox trung lập
(`CombatTeams.NONE`) trên cả `PlayerHurtBox` và `EnemyHurtBox`, nhận mask
`PlayerAttack | EnemyAttack`. Octopus bật sẵn tùy chọn này để đòn của cả hai
phe kích hoạt phun mực; các vật thể khác giữ cấu hình nhận đòn người chơi.

`EnemyBoundary` được thêm vào `CombatLayers.ENEMY_BODY_MASK` và
`CombatLayers.ENEMY_FRONT_OBSTACLE_MASK`. Player, hitbox và các raycast nền
không nhận layer này. Khi bật `Enemy Boundary Enabled`, `base_room.gd` dùng
cơ chế dựng biên nền có sẵn để tạo biên quái từ nền đảo, không tính các path
hay cửa mở dành cho người chơi. Cả base Small, Medium và Large của Coral Valley
bật sẵn tùy chọn này, nên các phòng kế thừa chặn quái đi lên cầu và rơi khỏi
mép đảo.

Vách `PlayerBoundary` và `EnemyBoundary` do `BaseRoom` dựng cao 6 m (trước đây
3 m), đáy vẫn lấn xuống mặt nền 0,05 m để không hở chân vách. Các cửa mở và
đường bao X/Z giữ nguyên. `RoomEdgeFence` dùng chung độ lệch tâm vách từ
`BaseRoom` để hàng rào trang trí vẫn bám mặt nền khi tăng chiều cao collision.
Ống dây nối đúng vị trí buộc trên cọc billboard, với độ võng theo trục lên của camera;
đổi góc camera sẽ dựng lại riêng dây. Nhờ vậy dây không cắt ngang Foxy khi nhân vật
đứng phía trước hàng rào. Mặt ống dùng winding theo chiều kim đồng hồ để lớp viền
mực chỉ vẽ vỏ sau, giữ texture dây ở mặt trước. Va chạm vẫn do `BaseRoom` quản lý.

`treasure_chest.tscn` supplies a shared `MovementBody` on World (layer 1),
with mask 0 and an enabled 1.5 × 1.5 × 0.6 box. The body is narrower than
the attack HurtBox so incoming attacks reach the HurtBox before the solid body.
Opened chests retain this body. The Blubberbeard reward chest inherits it.

Raid rooms (`room_16`, `room_18`, `room_22`) use `BaseRoom.set_exits_locked()` to close the existing
PlayerBoundary around the island during combat. While locked, path floors are
excluded from the player's boundary hull and exit triggers cannot transition.
Configured paths stay visible and retain their floor collision. Enemy boundaries
are unchanged. The interior activation area detects PlayerBody (mask 2), so the
player enters the island before the room closes; no separate barriers are used.

Elite Hermit Crab temporarily removes `PlayerBody` and `EnemyBody` from its body
mask during its three-dash burst. Its front ray also ignores `EnemyBody`; World
and EnemyBoundary still block it. A sweep using the authored contact shape
breaks destructible props and shoves other enemies sideways without friendly
damage. Body/ray masks and prop collision exceptions are restored at the final
stun or on an interrupted attack. Other enemies keep their usual masks.
