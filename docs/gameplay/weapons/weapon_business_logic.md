# Hệ thống vũ khí

WeaponController quyết định có cho đánh hay không và quản lý thời gian đòn đánh.
Scene đòn đánh chịu trách nhiệm tạo hitbox, đạn hoặc hiệu ứng thực tế.

## Nhịp đánh và phong cách vũ khí

Các giá trị dưới đây chưa áp dụng Forge hoặc charm. Nhịp thực tế chia thời gian
windup/active/recovery cho `WeaponData.attack_speed_multiplier`, rồi áp dụng
hệ số Forge. Inventory và shop Tortuga dùng cùng tốc độ cơ bản này.

Dòng Attack Speed trong Inventory và shop hiển thị số đòn thường mỗi giây
(`2.22 / sec`) thay cho phần trăm bonus. `WeaponData.get_normal_attacks_per_second()`
tính thời gian windup/active/recovery sau tốc đánh, Startup/Recovery Forge và
cooldown; với Dagger lấy trung bình toàn bộ combo, gồm nhát kết thúc. Đây là nhịp
tối đa khi nối đòn liên tục, chưa tính hitstop, thời gian ngắm hoặc chờ tài nguyên.
Tooltip giải thích đơn vị và cách lấy trung bình. Các dòng modifier Forge vẫn
hiển thị phần trăm để thể hiện bonus riêng của lần rèn.

Bảng so sánh Now → New khi chọn Forge cũng dùng cùng công thức, hiển thị gọn
`4.31/s → 5.17/s`. Xu hướng tốt/xấu dựa trên nhịp đánh sau toàn bộ hiệu ứng Forge,
bao gồm cả thay đổi Startup/Recovery, thay vì chỉ so hệ số Attack Speed riêng lẻ.

| Vũ khí | Damage thường | Tốc đánh | Chí mạng | Lối đánh |
| --- | --- | --- | --- | --- |
| Dagger | 1; kết thúc combo x2 | +0% | 18%, x1,75 | Nhịp combo và bước đánh ban đầu; đứng yên khi ngắm ném dao |
| Storm Bow | 1 | -16,91% | 10%, x1,6 | Giữ chuột bắn khoảng 2,97 phát/giây; đứng yên khi bắn hoặc tụ lực |
| Thunderpike | 1 mỗi mục tiêu; cú thứ 5 gấp đôi | +25% | 8%, x1,8 | Đứng chắc chân (cú thứ 5 tiến 1,2), đâm nhanh xuyên hàng; vùng đâm dài 4,2, rộng 1,25, cao 1,6 |
| Meteor Staff | 3 mỗi mục tiêu | -20% | 5%, x2 | Đứng yên vận chiêu thường và skill; nổ bán kính 2,3 |
| Hellfire Blunderbuss | 0,85 mỗi viên × 7 viên, giảm theo khoảng cách | -10% | 8%, x1,5 | Đứng yên bắn chùm nón tầm 6,5; băng đạn 4 viên, nạp 0,5 giây mỗi viên khi chưa Forge ([chi tiết](shotgun_weapon.md)) |

`AttackData.movement_speed_multiplier` giữ locomotion trong state Attack, vẫn
chịu slow/charm và gia tốc hiện tại. Giá trị 0 giữ hành vi đứng tại chỗ của các
đòn không cấu hình. `forward_step_enabled = false` bỏ bước lao tới của melee;
Thunderpike dùng bước tiến 0 cho cú 1-4 và chỉ cú kết thúc thứ 5 tiến lên. `repeat_while_held` chỉ nối đòn thường khi còn giữ
input và còn đủ tài nguyên. Nhả input, bị ngắt, mở UI hoặc hết tên sẽ dừng chuỗi.
Đòn thường cũng nhận một input buffer để click sớm không bị mất. Đòn không có combo
cho dash huỷ trong recovery, kể cả đòn phụ, trừ khi bật `lock_input_during_cast`.
Combo dùng `dash_cancel_fraction` và `windup_cancel_fraction` riêng từng nhát. Lệnh
dash bấm giữa đòn được giữ tới khi cửa sổ huỷ mở.

Cung thường bỏ release-to-fire, khớp animation theo phase, tốn một Wooden Arrow
mỗi phát và bay 26 đơn vị/giây. `auto_target_cone_degrees = 110` hỗ trợ mục tiêu
sống phía trước trong tầm 12; ưu tiên gần hướng chuột và kiểm tra tường chắn.
Không có mục tiêu phù hợp thì vẫn bắn theo hướng chuột. Stormstring tụ đủ 8 tên
trong 0,75 giây và yêu cầu đứng yên; Thunder Star chuẩn bị 0,25 giây trước hệ số tốc đánh.
Meteor Staff khóa di chuyển khi vận chiêu thường và Meteor Rain;
các thiên thạch đã thả tiếp tục độc lập.
Các thời gian, tốc độ di chuyển và ngưỡng hỗ trợ đều nằm trong resource vũ khí.

## Các thành phần chính

| Thành phần | Dùng để làm gì? |
| --- | --- |
| [WeaponData](../../../data/weapon/weapon_data.gd) | Cấu hình chung: tên, loại, đòn thường, đòn phụ và effect |
| [AttackData](../../../data/weapon/attack_data.gd) | Cấu hình một đòn: damage, cách ngắm, thời gian, tài nguyên và scene thực hiện |
| [WeaponInstance](../../../gameplay/weapons/weapon_instance.gd) | Một món vũ khí cụ thể, giữ forge và cooldown riêng |
| [WeaponForge](../../../data/weapon/weapon_affix.gd) | Các hệ số thay đổi chỉ số sau rèn |
| [WeaponController](../../../gameplay/weapons/weapon_controller.gd) | Trang bị, nhận yêu cầu đánh, trừ tài nguyên và quản lý đòn đang chạy |
| [WeaponAttack](../../../gameplay/weapons/weapon_attack.gd) | Lớp gốc cho scene thực hiện đòn đánh |
| [WeaponEffect](../../../gameplay/weapons/weapon_effect.gd) | Hiệu ứng đi kèm khi trang bị vũ khí |
| [AttackContext](../../../gameplay/combat/attack_context.gd) | Thông tin một lần đánh: nguồn, hướng, mục tiêu và chỉ số đã chốt |
| [ChaosComponent](../../../core/components/chaos_component.gd) | Giữ CP của Player, báo thay đổi và tiêu toàn bộ khi đầy |

Hai món vũ khí có thể dùng chung WeaponData nhưng có forge và cooldown khác nhau
qua WeaponInstance. Controller trang bị một món và chạy một đòn tại một thời điểm.

## Trang bị vũ khí

Khi setup, controller nhận Player, component SP và ammo. Nếu có `default_weapon`,
nó tạo WeaponInstance rồi trang bị làm vũ khí khởi đầu.

`setup(owner_actor: Node3D, stamina_component: StaminaComponent = null,
ammo_component: AmmoComponent = null) -> bool` giữ nguyên chữ ký. Chaos được gán qua
`controller.chaos: ChaosComponent` trước khi nhận đòn; Player gán component này trong
`_setup_combat()`. Không có chaos thì đòn `secondary` bị từ chối, đòn thường vẫn dùng được.

`equip()` kiểm tra vũ khí mới trước khi thay vũ khí cũ:

1. Controller không đang đánh và Player cho phép đổi vũ khí.
2. Đòn thường tồn tại, dữ liệu và animation hợp lệ.
3. Nếu có đòn phụ, đòn này cũng phải hợp lệ.
4. Nếu có scene effect, scene phải tạo được một `WeaponEffect`.

Sau đó, controller gọi `on_unequip()` và xóa effect cũ, gán vũ khí mới, tạo effect
mới rồi gọi `on_equip()`. Cuối cùng nó phát `weapon_changed`. Lỗi ở các bước kiểm
tra thì giữ vũ khí cũ.

Player chỉ cho đổi vũ khí trong Idle, Run hoặc Fall, xét cả state hiện tại và state
đang chờ. Đổi đi rồi đổi lại không reset cooldown. Trang bị lại cùng một instance
vẫn khởi tạo lại effect.

## Một đòn đánh bắt đầu như thế nào?

State Attack của Player tạo yêu cầu và gọi `try_attack()`. Controller kiểm tra:

- Có vũ khí, actor hợp lệ và không đang bận chạy đòn khác.
- Player cho phép bắt đầu đánh: còn sống, trên sàn, state phù hợp.
- Action `normal` hoặc `secondary` có dữ liệu và animation hợp lệ.
- Với `secondary`, có ChaosComponent hợp lệ và `is_full()` trả true.
- Vũ khí không bị khóa, action đã hết cooldown.
- Hướng ngắm/mục tiêu hợp lệ và đủ SP hoặc đạn.
- Scene tạo được `WeaponAttack` và vượt qua `validate()`.

Một đòn hợp lệ cần damage/range dương, active time dương; các thời gian và chi phí
còn lại không âm. Đòn có thể miễn phí, dùng SP hoặc dùng đạn. Dữ liệu hiện không cho
một đòn đồng thời tốn cả SP và đạn.

Mọi action `secondary` đều yêu cầu đầy CP và tiêu toàn bộ CP, ngoài chi phí SP hoặc
ammo nếu AttackData khai báo. Dagger secondary hiện không tốn thêm SP/ammo.

```text
Nhận yêu cầu → kiểm tra điều kiện → chốt context và chỉ số
→ tạo scene đòn đánh trong world → trừ SP hoặc đạn nếu có → secondary tiêu hết CP
→ bắt đầu cooldown
→ chuẩn bị → ra đòn → hồi phục → báo kết thúc
```

Controller đặt `busy = true` trước khi scene vào tree và trước khi trừ tài nguyên,
để callback không nhận thêm đòn trong lúc này. Các lỗi kiểm tra thông thường được
phát hiện trước khi trừ tài nguyên. Nếu bước thanh toán cuối thất bại, đòn bị hủy.

`try_attack()` trả false thì Player phát `action_rejected` và quay về di chuyển.
Trả true nghĩa là đòn đã được nhận; callback trong lúc trừ tài nguyên vẫn có thể
hủy đòn trước khi hàm trả về.

## Ba giai đoạn và cooldown

```mermaid
flowchart LR
    A[WINDUP: chuẩn bị] --> B[ACTIVE: ra đòn]
    B --> C[RECOVERY: hồi phục]
    C --> D[attack_finished]
```

| Giai đoạn | Controller làm gì? |
| --- | --- |
| **WINDUP** | Chờ trước khi triển khai đòn |
| **ACTIVE** | Gọi `activate()` lúc bắt đầu, sau đó gọi `tick_active()` |
| **RECOVERY** | Gọi `deactivate()` khi vào giai đoạn này, chờ hết thời gian rồi kết thúc |

Trong cả ba giai đoạn, `busy` chặn đánh tiếp và đổi vũ khí. Nếu một tick đi qua nhiều
giai đoạn, controller chia thời gian cho từng phần. Windup bằng 0 có thể ra đòn ngay;
recovery bằng 0 thì kết thúc ngay sau khi tắt đòn.

Cooldown bắt đầu sau khi trả chi phí, nên giảm cả trong lúc đòn còn chạy. Hết cooldown
vẫn chưa được đánh tiếp nếu controller còn busy. Các vũ khí từng trang bị cũng được
cập nhật cooldown khi không cầm trên tay.

`cooldowns[action]` khóa từng đòn riêng; `unavailable_seconds` khóa cả món vũ khí.
Hiện đã có kiểm tra và giảm timer khóa toàn bộ, nhưng chưa có đòn cụ thể đặt timer này.

## Ngắm và rèn vũ khí

Controller tạo context mới khi nhận đòn, chốt hướng và các chỉ số sau forge để dùng
cho lần đánh đó. Dữ liệu gốc trong WeaponData/AttackData được giữ nguyên.

| Cách ngắm | Hành vi hiện tại |
| --- | --- |
| `FACING` | Đánh theo hướng nhìn của Player |
| `CURSOR_DIRECTION` | Lấy hướng từ Player tới vị trí chuột, giới hạn mục tiêu theo range |
| `CURSON_POSITION` | Hiện xử lý giống mode trên; tên enum trong code đang viết như vậy |

Các mode dùng chuột cần target hợp lệ. Player lấy target bằng cách chiếu chuột xuống
mặt phẳng ngang qua nhân vật. Hướng ngang bằng zero bị từ chối. Controller trả hướng
cuối cùng về Player để animation quay đúng hướng.

| Chỉ số sau forge | Cách tính |
| --- | --- |
| Damage | Damage gốc × damage multiplier × stamina damage multiplier nếu đòn tiêu hao SP; giữ `float`, không làm tròn hoặc ép tối thiểu 1 |
| Range | Range gốc × range multiplier, multiplier tối thiểu 0,01 |
| Kích thước hitbox | Dùng hitbox multiplier, tối thiểu 0,01 |
| SP tiêu hao | SP gốc × cost multiplier, multiplier tối thiểu 0 |
| Startup | Windup gốc × windup multiplier ÷ speed multiplier |
| Active | Active gốc ÷ speed multiplier |
| Recovery | Recovery gốc × recovery multiplier ÷ speed multiplier |
| Cooldown | Cooldown gốc ÷ speed multiplier |

Ví dụ, speed multiplier bằng 2 làm thời gian đòn và cooldown còn một nửa.
Các hệ số thời gian tối thiểu 0,01. Timing lấy từ combo step nếu có, rồi mới áp forge.
`AttackData.delivery_type` phân biệt MELEE / PROJECTILE / AREA, độc lập với category
của vũ khí. Titan Sweep chỉ tăng hitbox của MELEE; True Flight chỉ tăng range của
PROJECTILE. Range và hitbox multiplier chung vẫn áp dụng như trước.

Ammo cost và CP không đổi theo forge. Pool chung và API rèn được mô tả trong
[hệ thống forge](weapon_forges.md); chưa có giao diện/thanh toán thợ rèn trong game.

## Dagger gây sát thương ra sao?

[DaggerAttack](../../../gameplay/weapons/attack scenes/dagger_attack.gd) dùng HitBox phía
trước hướng đánh. Khi ACTIVE bắt đầu, nó xoay scene theo hướng đã chốt, đặt HitBox
ra phía trước và mở đòn. Sang RECOVERY thì tắt HitBox.

```text
DaggerAttack → HitBox → HurtBox của mục tiêu → xử lý damage → trừ HP
```

HurtBox lọc mục tiêu cùng đội và tự đánh. HitBox mặc định chỉ cho một actor mất HP
một lần trong mỗi đòn, kể cả có nhiều HurtBox. Nếu damage bị chặn hết, actor chưa
bị đánh dấu là đã trúng nên có thể được xét lại. Policy `ONCE_PER_CONTACT` cho phép
trúng lại sau khi rời hẳn vùng va chạm rồi quay vào; dagger dùng `ONCE_PER_ATTACK`.

Scene đòn được đặt trong world. Dagger combo cập nhật vị trí theo actor khi activate
và trong ACTIVE; `range_units` quyết định chiều dài vùng quét, còn hitbox multiplier
scale vùng này. Đòn melee không có combo vẫn dùng hình dạng hitbox đã cấu hình.

Thông số của [dagger hiện tại](../../../data/weapon/weapon_dagger.tres):

| Thuộc tính | Giá trị |
| --- | --- |
| Đòn / cách ngắm | Normal cận chiến, đánh theo hướng nhìn; có secondary boomerang |
| Damage / SP tiêu hao | 1 HP / 1 SP |
| Windup / active / recovery | Mỗi giai đoạn 0,125 giây |
| Tổng thời gian / cooldown | 0,375 giây / 0 giây |
| Khoảng đặt HitBox phía trước | 0,8 đơn vị |
| Forge / effect | Chưa gán |

## Contract của dagger boomerang

[dagger_throw.gd](../../../gameplay/weapons/attack scenes/dagger_throw.gd) kế thừa
`WeaponAttack`; scene dùng sprite xoay và một node con `HitBox` kiểu `HitBox`.
[dagger_throw.tscn](../../../gameplay/weapons/attack scenes/dagger_throw.tscn) bật
`persist_after_release = true`.

| API / dữ liệu | Contract |
| --- | --- |
| `validate() -> bool` | Chạy trước khi scene vào tree; cần node `HitBox`, speed, return_speed, lifetime và catch_distance dương. Không dùng biến `@onready` để validate |
| `context: AttackContext` | Controller gán trước khi thêm scene vào world; giữ actor, team, direction, damage, range và hitbox multiplier đã chốt |
| `activate() -> void` | Gọi sau windup; đánh dấu launched qua `super.activate()`, đặt vị trí phóng, gọi `launch()`, cấu hình HitBox và bật physics |
| `launch(direction: Vector3, player: Node3D) -> void` | Chuẩn hóa hướng trên XZ, gán người ném, lưu độ cao tương đối và reset lượt bay. Đây là bước khởi tạo bên trong `activate()`, không thay thế toàn bộ quy trình kích hoạt |
| `max_distance` | Lấy từ `context.range_units` lúc activate, không chỉnh trực tiếp trong Inspector của projectile |
| `deactivate() -> void` | Kế thừa lớp gốc; đánh dấu hết pha ACTIVE của controller, không tắt HitBox hay dừng projectile đã phóng |
| `release()` / `cancel()` | Giữ dao đã phóng khi bật persist; cancel trước activate sẽ xóa scene |

Controller chỉ nhận đòn trong thời gian animation; projectile cập nhật vật lý và
gây damage bằng vòng đời riêng. `attack_finished` không có nghĩa dao đã quay về.
Dao không đặt `unavailable_seconds`, nên có thể đánh thường hoặc đổi vũ khí sau
recovery dù dao vẫn đang bay.

Luật bay và va chạm:

- Lượt đi bay thẳng theo hướng đã chốt; không cập nhật hướng theo chuột mỗi frame.
- Hết tầm hoặc chạm body thuộc `WORLD` thì chuyển sang lượt về đúng một lần.
  Ray quét đoạn đường lượt đi để tránh bỏ qua tường mỏng; HitBox cũng nghe body va chạm.
- Lượt về bám vị trí hiện tại của người ném cộng độ cao đã lưu; không chặn đường về bằng ray tường.
- Tự xóa khi gần người ném trong `catch_distance`, hết `lifetime`, hoặc người ném
  không còn hợp lệ. Code không kiểm tra cờ `Player.dead`; player chết nhưng node
  còn tồn tại không tự làm dao bị xóa ngay.
- HitBox dùng `ONCE_PER_ATTACK`: mỗi actor nhận tối đa một hit có damage ở lượt đi.
  Khi quay về, gọi lại `begin_attack()` để reset danh sách đã trúng, cho phép thêm
  một hit ở lượt về. Không ngắt kết nối hoặc gọi trực tiếp callback nội bộ của HitBox.

| Thông số secondary mặc định | Giá trị |
| --- | --- |
| Action / aim mode | `secondary` / `FACING` |
| Damage | 3 HP mỗi lượt; cùng enemy có thể mất tổng 6 HP nếu trúng cả hai lượt |
| Chi phí | Toàn bộ CP khi đầy; 0 SP, 0 ammo |
| Windup / active / recovery | 0,15 / 0,05 / 0,2 giây |
| Tổng thời gian controller / cooldown | 0,4 giây / 0 giây |
| Tầm bay đi | 10 đơn vị trước forge, lấy từ `weapon_dagger.tres` |
| Tốc độ đi / về | 12 / 16 đơn vị mỗi giây |
| Lifetime / khoảng bắt dao / độ cao phóng | 6 giây / 0,5 / 0,9 đơn vị |

Forge điều chỉnh damage, range và kích thước HitBox qua context; attack speed đổi
thời gian các pha của controller, không tự đổi tốc độ bay hay lifetime.

## Khi đòn kết thúc hoặc bị ngắt

Đòn hoàn tất thì controller gọi `release()`; bị ngắt thì gọi `cancel()`.
Cả hai đều bỏ khóa busy và phát `attack_finished`. Signal này không có tham số
để phân biệt hai trường hợp. Khi action `secondary` đang chạy bị hủy, CP được đưa
về đúng 50% thanh tối đa và khởi động lại thời gian chờ decay. Quy tắc này áp dụng
cả lúc đang ngắm/tụ lực lẫn thi triển: nếu đã tiêu hết CP thì hoàn về nửa thanh;
nếu đang tụ lực và còn hơn nửa thanh thì giảm về nửa thanh. Gọi hủy lặp lại khi
controller đã hết busy không hoàn thêm CP. Đòn thường không áp dụng quy tắc này.
SP, đạn và cooldown đã trả không được hoàn; kỹ năng hoàn tất giữ luật tiêu CP hiện có.

Player dùng signal để rời state Attack và trả tốc độ animation về bình thường.
Khi bị Hit hoặc chết, Player hủy đòn ngay. Controller cũng hủy nếu actor hoặc scene
đòn đánh không còn hợp lệ.

Mặc định, hoàn tất hoặc hủy sẽ xóa scene. Nếu bật `persist_after_release`, scene đã
activate có thể tiếp tục tồn tại sau khi bị hủy; hoàn tất cũng không tự xóa scene.
Loại đòn này phải tự quản lý vòng đời còn lại; dagger boomerang đang dùng cơ chế này.

## Effect và những phần còn thiếu

WeaponEffect có các hook khi trang bị, tháo, dash, gây damage và nhận damage.
Effect tự thêm/gỡ thay đổi trong `on_equip()`/`on_unequip()`. Phòng thủ được gọi
trước khi trừ HP; kết quả được giữ tối thiểu bằng 0. Hiện chưa có effect cụ thể.

### Contract báo damage

```text
HitBox.hit_confirmed(damage, target, applied_hp)
→ scene đòn đánh chuyển tiếp AttackContext.damage_applied(damage, target, applied_hp)
→ WeaponController.damage_dealt(damage, target, applied_hp)
→ Player xét điều kiện cộng chaos
```

`damage: DamageContext`, `target: Node`, `applied_hp: float` là dữ liệu của hit thực tế.
HitBox chỉ phát `hit_confirmed` khi `applied_hp > 0`; scene phải chuyển tiếp đúng một
lần, không tự cộng chaos hay phát hit khi đánh hụt. DaggerAttack và dagger boomerang
đều đã nối signal này. Vũ khí mới muốn có chaos và hook damage cũng phải nối tương tự.

Controller chỉ gọi `WeaponEffect.on_damage_dealt()` nếu instance vũ khí nguồn vẫn
đang được trang bị, nhưng luôn chuyển tiếp `damage_dealt`. Do đó dao đang bay vẫn
có thể cộng chaos sau khi đổi vũ khí, nếu Player còn sống và hit đạt điều kiện.

[AmmoComponent](../../../gameplay/combat/ammo_component.gd) quản lý API đạn theo loại,
thêm/tiêu đạn và báo `ammo_changed`. Foxy đã gắn component này với Inventory:
số đạn đọc từ item trong túi, không có bộ đếm runtime thứ hai. Cung tiêu hao
1 `wooden_arrow` và 0 SP mỗi phát. Actor không gắn inventory vẫn dùng bộ đếm
AmmoComponent độc lập. Xem [bow_weapon.md](bow_weapon.md) để thêm tên và chơi thử.

Khi thêm vũ khí mới, cần kiểm tra layer/mask bên cạnh team. Scene dagger đang dùng
PLAYER_ATTACK và ENEMY_HURTBOX; đổi team không tự đổi bộ lọc va chạm.

Test tích hợp chaos và dagger nằm ở `chaos_test.gd`;
cách chạy và phạm vi kiểm tra nằm trong [Kiểm thử Godot](../../project/testing.md).
Nên kiểm tra thêm trong game: đổi vũ khí rồi quay lại, forge tăng tốc và bị Hit giữa ACTIVE.
