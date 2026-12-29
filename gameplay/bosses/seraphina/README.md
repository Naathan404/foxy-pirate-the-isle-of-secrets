# Seraphina trong Misty Swamp

Scene thử boss là `world/tests/seraphina_boss_test.tscn`. Scene dùng phòng
`world/biomes/misty_swamp/map/room_05.tscn`. Các nút debug trong trận chạy chiêu
của phase đang chọn.

## Chuyển động thân

Phần thân trên dùng rig `seraphina_upper_rig.gd`. Eo bám vào đốt đầu của
`SeraphinaTailChain`. Vai, đầu, tay giữ chìa khóa và các lọn tóc rắn xoay quanh
khớp riêng. Rig lấy tiến độ chiêu từ `SeraphinaVisualBridge` để đi qua các nhịp
lấy đà, ra đòn và hồi thế. Các nét mặt nằm trong
`assets/sprites/bosses/seraphina_v2/rig/`. Khi chỉnh ảnh, giữ chung điểm neo
đầu và kiểm tra cả hai hướng quay trong scene thử.

Đoạn eo (`seraphina_waist.gd`) chỉ để hiển thị: ống thân uốn từ đốt đầu lên và chui vào trong
gấu áo, thân trên nghiêng theo hướng cổ. Xương, va chạm và chuyển động không dùng đoạn này.

### Đổi da theo phase

`seraphina_phase_skin.gd` giữ màu và hoa văn của từng phase: P1 xanh rừng, P2 xanh rêu đậm có
khoang vàng chanh, P3 đen than có khoang đỏ và gai vảy dọc lưng. Khi chuyển phase, shader chỉ
chuyển màu dần từ cổ xuống chóp đuôi, không thêm hiệu ứng nào trên thân. Gai và vảy chỉ dựng
trong shader. Shader thân và shader viền dùng chung `seraphina_body_shape.gdshaderinc`.

`SeraphinaTailChain` nhận vị trí đầu, tiến độ chiêu và các điểm đích. Nó dựng
một đường cong hướng dẫn từ đường đầu đã đi. Ngóc lên, cuộn, bay và lực ngang
thay đổi đường hướng dẫn. `SeraphinaSpine` lấy mẫu đường đó theo chiều
dài, xử lý các nhánh thân đi ngang qua nhau và giới hạn mức đổi hướng giữa hai
mẫu kề nhau.

Điểm đầu của kết quả là vị trí gắn eo. Mesh, collider và vị trí đập lấy từ
cùng đường cong. Các capsule bám theo từng
đoạn thân và chừa lối đi khi bụng rắn đã nâng đủ cao. Đầu lượn vào và ra khi
tuần tra quanh sân để thân lặp lại đường lượn.

Tư thế mở màn dùng dáng ôm chìa khóa và thân cuộn xếp tầng. Đầu
bò ra theo mép cuộn khi trận bắt đầu, tăng tốc dần. Các đoạn thân theo đường
đầu đã đi trên mặt phẳng ngang.

### Cuộn và tháo vòng

Dáng cuộn là một gò thấp, các vòng nằm sát nhau (`seraphina_spring_coil.gd`). Độ cao xếp
chồng được ghi vào chính đường đầu đã đi. Khi tháo, đầu trườn ra trước và thân đi theo
đường đó. Vòng trên chỉ hạ khi phần đuôi bên dưới đã trườn ra, không hạ tại chỗ.

Boss không bắt đầu chiêu mới khi `SeraphinaVisualBridge.tightly_coiled` còn đúng, tức là còn
chồng hơn 1,5 vòng (`LOOSE_HEIGHT_METERS`). Phản đòn, cú nhảy nối và nút debug cũng chờ như vậy.
Cú lao cần chỗ rụt cổ nên chờ tới khi `uncoiling` sai. Quật đuôi chỉ dùng phần đuôi không bị thân
đè lên. Chiêu mới có cuộn thân phải giữ quy tắc này. Khi tháo vòng, đầu tăng tốc dần tới
tốc độ lúc cuộn (`leap_coil_mean_speed`), rồi hãm lại khi vòng đã lỏng. Boss chỉ ra chiêu sau khi đã
hãm xong (`has_slowed`), nếu không đầu sẽ khựng lại đột ngột.

Khoảng cách ngang và độ cao giữa hai vòng (`RING_SPACING_METERS`, `RISE_PER_TURN_METERS`) phải cộng
thành khoảng một bề dày thân, nếu không các vòng lún vào nhau. Shader thân làm tối khe tiếp xúc.

### Thân gác lên thân

Khi đường đi cắt qua chính nó, đoạn gần đầu đi qua sau nên luôn nằm trên (`_separate` trong
`seraphina_spine.gd`). Đầu bắt đầu leo trước khi chạm, và thân hạ xuống khi đoạn bên dưới trườn đi.
Các tư thế dựng sẵn (bổ đầu, hạ cổ, rụt cổ) dùng `support_radii` để tựa lên đoạn thân bên dưới.
Test báo lỗi nếu hai đoạn thân lún vào nhau.

Boss chỉ bổ trong góc 70° mỗi bên phía trước thân (`COBRA_CONE_RADIANS`; 100° khi Foxy đang bị
quấn). Foxy ở ngoài góc này thì AI chọn chiêu khác và chuỗi bổ dừng lại, để cổ không bị vặn.

Bụng trắng nằm trong shader thân. Bụng lật dần qua nhiều đốt (`BELLY_SETTLE_PER_JOINT`). `UV2.y` cho biết điểm đó ở lưng (1), sườn (0) hay bụng (-1).

Đòn mở pha 3 cũng chờ vòng lỏng. Nếu boss đang nhảy hoặc quây vòng khi xuống dưới ngưỡng máu,
chiêu đó làm xong, vòng đã lỏng thì pha 3 mới mở (`_embrace_waiting`).

Điểm đáp của cú nhảy đi qua `fit_coil_landing` để cả vòng cuộn nằm trong sân. Nếu vòng bị
ép phẳng vào mép sân, thân gãy góc và chóp đuôi bị hất văng. Khi bay, `SeraphinaSpine.hang`
giới hạn góc uốn trong không gian, vì đoạn thân thẳng đứng không có hướng ngang.

Lần gặp đầu, hội thoại bắt đầu cùng lúc camera lấy khung khi Foxy tới gần.
Trận đấu bắt đầu sau khi hội thoại kết thúc và thanh máu xuất hiện.

Khi lấy đà đập, phần cổ uốn chữ S quanh điểm tựa và đầu rụt về sau.
Cuối nhịp lấy đà, Seraphina chốt điểm đập theo vị trí Foxy, trong tầm với
và giới hạn sân. Vòng báo giữ nguyên tâm và bán kính đến lúc đầu chạm xuống.
Vùng sát thương được kiểm tra một lần tại điểm đó. Nếu Seraphina đập tiếp,
cú mới chốt điểm riêng và hiện vòng báo mới.
Phần sau thân giữ điểm tựa qua cả lúc lấy đà, đập và hạ cổ. Khi trườn tiếp,
đường đi của thân được nối từ tư thế vừa đặt xuống.

Các đường di chuyển trên mặt đất luôn giữ sát sàn (`FRONT_CLEARANCE_METERS = 0.32m`,
trần nâng khi thân vắt chéo `MAX_SEPARATION_LIFT_METERS = 0.25m`), đuôi bám thẳng theo
thân phía trước và không tự quật ngang khi đang di chuyển. Đầu trườn có quán tính, tự
giảm tốc khi ôm cua, biến thiên nhịp tốc độ và lượn sóng ngẫu nhiên mượt
(`step_slither_rhythm`, `apply_velocity_inertia` trong `seraphina_locomotion.gd`).
Độ lắc ngang nhẹ chỉ xuất hiện khi có chiêu thức/va chạm rõ ràng (`TAIL_WHIP`,
`push_sideways`) hoặc khi đứng yên quá `2.2s` (`IDLE_SWAY_DELAY_SECONDS`).

### Tư thế cắm thân

`TAIL_WHIP`, `LUNGE_WINDUP` và `REAR_LOWER` không dựng lại cả thân từ
đường đầu đã đi. Chúng xoay từng khớp quanh một khớp cắm (`seraphina_tail_poses.gd`,
`seraphina_tail_lash.gd`), nên phần thân còn lại nằm yên và khớp không đổi chiều dài.
Khi kết thúc, `_continue_from_pose` lấy tư thế vừa đặt xuống làm đường trườn mới.
Đừng trộn vị trí hai tư thế: cách đó làm thân co giãn hoặc trượt ngang.

- **Quật đuôi:** chỉ phần đuôi vụt, gốc đi trước và chóp theo sau. Đuôi tự nhấc lên khi
  vắt qua thân. Đuôi kéo ra sau, khựng một nhịp rồi vụt trong
  `0.30s` (`WHIP_SWEEP_SECONDS`). Vì đuôi đi nhanh, va chạm và vệt quật lấy thêm tư thế giữa hai
  khung hình (`swing_steps`). Dáng đuôi, vùng báo và sát thương đọc cùng một cú vụt trong
  `seraphina_tail_lash.gd`. Lớp vẽ debug hiện vòng đỏ ở mỗi khớp đang gây sát thương. Boss chỉ chọn chiêu này khi đuôi với tới Foxy (`can_reach`).
- **Lao:** đầu rụt về và thân trước co chữ S rồi mới bật ra. Vùng báo vẽ sẵn đúng đường
  đầu sẽ đi, kể cả đoạn né mép sân (`_lunge_path`), và không đổi sau khi hiện.

### Chui đất qua hai hố

`seraphina_burrow.gd` lái đầu theo cả độ sâu. Đường đầu đi ghi luôn độ cao, và khi có
đốt nào dưới đất thì `SPINE.solve(..., tunneling)` đặt thân đúng lên đường đó. Nhờ vậy cả
thân chui qua đúng những miệng hố đầu đã đào. Đừng dìm từng đốt xuống tại chỗ.

- Thân dài khoảng 48 m, nên đầu trồi ở hố sau khi đuôi còn đang chui vào hố trước.
  Không tăng tốc thân để rút ngắn đoạn này.
- Miệng hố chỉ mở ở chỗ không có thân nằm đè. Hố tự khép khi thân đã qua hết.
- `front_free`: thân trước đã ở trên mặt đất, boss được trườn và dùng các chiêu trong
  `FRONT_SKILLS`. `body_tied_up`: thân còn cuộn chặt hoặc còn dưới đất, các chiêu cần cả
  thân phải chờ.
- Phần thân dưới đất không chặn đường, không nhận đòn và không có bóng.

### Bán kính rẽ

Thân không uốn gắt hơn khoảng 2 m. Nếu đầu rẽ gắt hơn, phần sau bị văng ngang. Mọi di
chuyển qua `_steer_and_move` vì thế rẽ theo `BODY_TURN_RADIUS_METERS = 2.6`, và
`steer_inside_arena` cho đầu rẽ sớm trước mép sân thay vì bị chặn đứng ở mép. Ở góc sân,
`_keep_room_to_turn` chỉ nhận hướng rẽ còn chừa đường quay ra.

## Hiệu ứng và vùng báo

- **Va đập** (`seraphina_impact_vfx.gd`): đất nứt, mây sương tỏa sát đất. Đặt `impact_at` của
  thân để có sóng phồng chạy từ điểm va chạm.
  Cú bật nhảy chỉ rung màn hình; đất chỉ nứt ở chỗ đáp.
- **Độc phun** (`mark_landing`): mỗi phát hiện sẵn vòng đúng cỡ vũng sắp rơi, đầy dần theo đường
  bay. Mỗi loạt lấy vị trí miệng từ rig cho âm thanh và đạn, sau đó rig giật nhẹ theo lực phun.
- **Khói và hạt sáng** (`seraphina_mist_vfx.gd`): mọi chiêu dùng chung `mist_burst()` (mây sương
  cùng kiểu với sương trong đầm) và `spark_burst()` (hạt sáng). Không dùng ảnh khói nâu.
- **Hướng phun độc** (`venom_turn` trong `seraphina_rear_combat.gd`): boss không phun qua hoặc lên
  thân mình. Foxy đứng sau thân thì AI chọn chiêu khác. Nếu Foxy chạy ra sau thân lúc boss đã lấy đà
  thì boss phun sang chỗ trống gần nhất.
- **Khối cản của thân** (`seraphina_tail_colliders.gd`) là tường thẳng đứng, nên chỉ đẩy Foxy sang
  ngang. Khối cản tròn sẽ ép Foxy xuyên đất hoặc hất lên trời. Đòn đẩy lùi mạnh chỉ đẩy xa hơn,
  không hất cao hơn (`knockback_hop_ratio`).
- **Vệt quật** (`seraphina_swing_trail.gd`): dải mờ nối các vị trí vừa qua của đuôi.
- **Lột xác** (`seraphina_venom_skin.gd`): lớp da (`seraphina_shed_husk.gd`) mọc tối đa 3 túi độc ở
  P2, 4 túi ở P3, chỉ ở chỗ trống trong sân và không bị thân đè lên. Túi (`seraphina_venom_sac.gd`)
  phồng và sáng dần trên vòng báo rồi nổ lần lượt từ đầu xuống đuôi: trúng nổ mất 1 máu, chỗ nổ
  để lại vũng độc. Chém hoặc bắn vỡ sớm thì túi vô hại. Phần da còn lại tan, không gây hại.
  `Spring Leap` ở P2/P3 để lại một túi ở chỗ cất cánh.
- **Ánh nhìn độc** (`seraphina_gaze.gd`): mắt sáng dần, rồi chùm sáng quét từ gần ra xa trong hình
  quạt đã báo. Foxy chỉ dính khi chùm sáng tới nơi và đang nhìn về phía boss. Con mắt trên đầu Foxy
  mở là sẽ dính, nhắm là đã quay đi.
- **Rễ độc** (`seraphina_cursed_vine.gd`): ụ đất nứt, rễ trồi, phồng thành nụ khi sắp bắn.
- **Vòng gai** (`seraphina_thorn_ring.gd`): tường rễ gai bán kính `4.6m` quanh Foxy, chừa khe để
  chạy ra, chém 2 nhát là gãy. Đoạn sắp mọc được tô sẵn trên đất. Chỗ thân còn đè lên thì rễ
  chờ, và bỏ hẳn nếu hết chiêu mà thân chưa rời đi. Thân rắn quây bên
  ngoài ở `6.5m`, theo đúng chiều đang trườn. AI bỏ chiêu này khi Foxy đứng quá sát mép sân.
- **Màn sương khi chui đất** (`seraphina_shed_decoy.gd`, `seraphina_shed_mist.gdshader`): viền sáng
  đúng bằng vùng độc và đầy dần tới lúc nổ. Màn sương có hurtbox, chém trúng thì nổ ngay.
- **Vùng báo** phải trùng vùng sát thương. Nền nằm trên đất để không che Foxy, chỉ viền
  mỏng hiện xuyên qua thân và cây. Vết nứt và bụi khi đập nằm gọn trong vòng báo.
  Cú `Cobra Slam` cuối ở P3 báo trước cả mép sóng `5.5m`. Màu báo chỉ lấy từ `VFX.warning`
  (xanh ở P1/P2, đỏ ở P3), không dùng màu tím.
- **Điểm bổ của `Cobra Slam`** (`clear_slam_spot`) luôn là chỗ đất trống gần Foxy nhất, vì bổ lên
  thân mình thì đầu dừng lơ lửng phía trên vòng báo. Foxy ngoài tầm cổ, hoặc quanh đó không còn
  chỗ trống, thì boss chọn chiêu khác.
- **Vòng đáp của `Spring Leap`** đo từ chính cuộn thân lúc bật (`coil_circle`, khoảng `5.5m`), tâm
  là giữa cuộn chứ không phải đầu. Vòng báo, vùng trúng và vết nứt dùng chung số này.
- **Sóng chấn** (`seraphina_clear_wave.gdshader`) trong suốt, chỉ bẻ cong hình mặt đất và có một
  gờ sáng mảnh. Sóng gây sát thương đúng dải `BAND_METERS` được vẽ.

## Cảnh bại trận

`seraphina_defeat.gd` chạy khoảng 4,6 giây từ lúc boss hết máu:

1. Cổ hạ xuống, Seraphina gượng dậy vươn tay lần cuối rồi buông, ngã ra phía không có thân che.
2. Màu nhạt dần từ cổ xuống chóp đuôi, ánh sáng quanh boss tắt.
3. Cả thân tan từ cổ xuống đuôi (`seraphina_crumble.gdshaderinc`, dùng chung cho thân trên, vảy
   và viền), rồi rương mới rơi (`_on_defeat_finished`).

Cổng phòng mở ngay khi boss hết máu và thân không còn cản đường, nên người chơi không phải chờ. Rời
phòng giữa cảnh thì lần sau vào vẫn có rương, vì `BossEncounter` đã lưu chiến thắng. Boss hết máu
khi đang bay thì rơi nốt xuống chỗ đáp, không gây sát thương, rồi mới ngã.

## Hành vi chiến đấu & chống spam

- `PATROL` dùng thế rình mồi cắt góc (`compute_predator_slither_velocity`) và tự đảo
  chiều vòng khi người chơi chạy ngược hướng lâu. `RECOVERY` dùng thế lướt ngang hông
  (`compute_flank_reposition_velocity`) để kéo thân rắn chắn góc đánh.
- `SeraphinaPressure` đọc vận tốc làm mượt để đón đầu ở cú `Cobra Slam` thứ 2–3,
  `Serpent Lunge`, `Spring Leap` và loạt `Venom Spit` (P1 đơn, P2 quạt 3 tia, P3 hai
  loạt so le).
- `SeraphinaAI` chấm điểm từng chiêu theo tình huống (`Situation`): khoảng cách tới Foxy, Foxy ở
  trước hay bên hông đầu, đuôi có với tới không, Foxy đang đứng yên, áp sát, giữ khoảng cách hay
  đứng trong vũng độc. Bảng `FITS` ghi tầm hợp lý của từng chiêu: `Spring Leap` chỉ dùng từ
  `6.5m` trở lên, `Cobra Slam` không dùng quá `9m`. Boss chỉ chọn ngẫu nhiên giữa các chiêu đạt ít
  nhất 60% điểm cao nhất, không lặp chiêu vừa dùng nếu còn chiêu khác.
- `Spring Leap` ngừng nối cú nhảy tiếp khi Foxy ở trong `4.5m`, trừ `Desperate Embrace`.
- Độc không rơi chồng lên vũng còn trên đất hoặc phát đang bay (`spread_landing_spot`). Foxy đứng
  yên thì các vũng nằm cạnh nhau và lấn dần chỗ né. Vệt độc bỏ qua chỗ đã có độc.
- Chống spam cận chiến: 3 đòn vào đầu trong `2.6s` thì boss quây thân quanh Foxy
  (`CONSTRICT_WRAP`). Nếu chiêu này đang hồi, boss dùng `Tail Whip` (P1, hoặc `Cobra Slam` khi
  đuôi không với tới), `Shed Decoy` (P2), `Shed Decoy -> Cobra Slam` / `Coil Guard` (P3). Đánh xa
  hoặc giữ khoảng cách lâu kích hoạt `Serpent Lunge` / `Coil Guard`.
- `COIL_GUARD` giảm 60% sát thương từ phía trước (±70°), giữ 100% sát thương từ sau
  lưng, rồi phản bằng `Tail Whip` hoặc `Venom Spit`.
- Trong `Clinging Ring`, 1–2 đoạn bụng rắn nâng cao vượt `WALK_UNDER_CLEARANCE_METERS`
  để mở cổng chui. Lối ra khỏi tường gai là các khe không được tô.
- Mọi vùng báo và sát thương phải đến từ một động tác của boss: đập, quật, lao, phun, dậm. Không có
  vùng nổ tự sinh theo giờ, chạy dọc thân sau chiêu, hay bật ra khi thân bị chém. Cú `Cobra Slam`
  cuối ở P3 tỏa thêm sóng chấn `5.5m`, có báo trước.
- `Spring Leap` (`seraphina_leap.gd`): P1 nhảy 1 lần, P2/P3 ngẫu nhiên 1–2 lần. Cú hai bật lên ngay
  từ nhịp nén của cú đáp (`0.38s`). Cú đáp nào cũng có nứt đất, sương, sóng và rung. Sau cú cuối ở
  P3 boss mở cửa sổ `VULNERABLE` `1.30s`.

## Lời nguyền sương mù & chiêu đặc trưng (P2/P3)

- `SeraphinaMistDirector` (gắn trong `room_05.tscn`) đổi không khí theo phase:
  P2 phủ sương xanh lục (`fog_density` `0.56`) kèm banner, P3 đậm hơn (`0.78`), rồi trả lại ánh sáng
  và sương khi kết thúc trận. Phần này chỉ tạo không khí, không gây sát thương.
- `Mist Ambush` (`MIST_DIVE -> MIST_STALK -> MIST_ERUPT`): đầu chui xuống hố và đi
  ngầm không để lại dấu. Dấu hiệu duy nhất là vòng báo ở chỗ sắp trồi, hiện khoảng `0.9s`
  (`LOCK_SECONDS`). Còn đứng trong vòng khi đầu trồi lên là dính sát thương. P2 trồi 2
  lần, P3 trồi 3 lần. Thời gian đi ngầm ngẫu nhiên: lượt nhanh `0.3–0.8s`, hoặc một lượt
  rình lâu `1.6–2.8s` lượn quanh Foxy, tối đa một lượt lâu mỗi chiêu. Khi Foxy có
  `has_mist_vision()` (từ `LuminousBloom`), đường rình hiện rõ dưới màn sương.
- `Coil Stomp` (`seraphina_coil_stomp.gd`, `STOMP_COIL -> STOMP_SLAM`): boss cuộn thành ụ, nhấc cả
  cuộn lên rồi dậm xuống tại chỗ, 3 lần ở P2 và 4 lần ở P3. Mỗi cú dậm đẩy một đợt sóng từ mép cuộn.
  Vòng gần và vòng xa xen kẽ, đầy đúng lúc cuộn chạm đất. Sóng chỉ gây sát thương trong vòng đã báo.
- `Cursed Vines` (`VINE_SUMMON`): gọi dây leo `SeraphinaCursedVine` (tối đa 3 dây sống),
  phá được sau 2 đòn, bắn cầu độc chậm báo hiệu trước `0.55s`.
- `SeraphinaAI` giữ khoảng nghỉ `5.5s` giữa các chiêu đặc trưng
  (`CLINGING_RING`, `MIST_AMBUSH`, `COIL_STOMP`, `CURSED_VINES`).
- `seraphina_feedback.gd` bổ sung âm thanh 3D, rung màn hình, chớp màn hình và vòng
  chấn động cho mọi chiêu thức, chuyển phase, đỡ đòn (`COIL_GUARD`) và choáng (`STAGGERED`).
- `SeraphinaSpine` bám mượt theo quỹ đạo đầu (`SMOOTH_RADIUS_METERS = 1.05`,
  `MAX_ROOT_YAW_RADIANS_PER_SECOND = 8.0`, các chiêu lao/cuộn đều bẻ lái theo bán kính tối thiểu)
  để thân rắn lướt đúng đường đầu vừa đi.
- Phản công cuốn siết (`seraphina_constrict.gd` + `TailBodyHurtBox`): chém trúng thân/đuôi
  2 lần trong `5s` (ngoài cooldown) kích hoạt `CONSTRICT_WRAP` cuộn 1 vòng bao vây quanh Foxy,
  sau đó ghim vòng thân và tung liên hoàn `Cobra Slam` (`2` cú P1/P2, `3` cú P3) rồi mới
  `CONSTRICT_RELEASE` trượt rời đi. Chém liên tục vào thân khi bị vây gây rung vảy, đẩy lùi nhẹ,
  tóe tia phản hồi; đủ 3 nhát cắt bớt 1 cú đập bồi để thoát sớm hơn.
  Boss cũng tự quây khi Foxy ở trong `7m` và đủ chỗ (`wants_to_wrap`, tỉ lệ tăng theo phase, cao
  hơn khi Foxy đứng yên hoặc áp sát). Vòng thân trôi theo Foxy `3.5m/s` và không có vòng báo, vì
  chính thân rắn khép lại là dấu hiệu. Foxy chạy ra khỏi `5.8m` trước khi khép thì boss bỏ vòng và
  đánh đuổi ngay (`strike_back`): quật đuôi, bổ đầu hoặc lao, và chiêu quây hồi nhanh gấp đôi.
  `Clinging Ring` cũng đánh đuổi như vậy khi Foxy lọt ra ngoài tường gai.
  Khi chưa siết được, boss đáp trả bằng chiêu thật với tới Foxy: quật đuôi, đập đầu hoặc lao, cách
  nhau ít nhất `2.4s`. Đòn chém trong lúc boss ra chiêu được đáp trả khi chiêu đó xong.
- Vảy không đổi màu khi thân bị chém, khi quật đuôi hay khi lao. Trúng đòn chỉ có tia lửa, tiếng, thân
  giật nhẹ và phần người lóe sáng.
- Cân bằng theo Blubberbeard: 200 máu như nhau, ngưỡng choáng 250 (Blubberbeard 340) vì chém vào
  thân chỉ tính 35% sát thương nên trận vẫn dài hơn một chút.
- Sát thương: Foxy có 8 máu, mỗi cú của boss gây 1.0–2.5 ở độ khó Phiêu lưu, nên Foxy chịu được ít
  nhất 3 cú. Vũng độc gây 0.25 mỗi nhịp.
- Hiệu năng: xương và va chạm của thân tính theo nhịp vật lý, còn mặt ống, bóng và vệt quật chỉ dựng
  một lần cho mỗi hình được vẽ (`_process`). Mã mới cần thứ gì để vẽ thì đặt ở `_draw_body()`.

Để chỉnh độ mềm của thân, xem giới hạn góc và khoảng làm mượt trong
`seraphina_spine.gd`. Kích thước thân và thông số tư thế nằm trong
`seraphina_tail_chain.gd`. Sát thương, hồi chiêu, tầm đánh và số lần lặp của mỗi
phase nằm trong `data/bosses/seraphina_data.tres`.

Sau khi chỉnh, chạy hai bài test với `--headless --path . --script`:

- `res://test/seraphina_tactics_test.gd` (khoảng một phút): cách AI chọn chiêu, phản công, sát
  thương, độc, vòng gai, cú nhảy, cuộn dậm, túi độc và ánh nhìn. Thêm `-- 1` hoặc `-- 2` để chạy
  từng phần song song.
- `res://test/seraphina_tail_motion_test.gd` (vài phút): chiều dài, độ cong, chuyển tư thế và mọi
  chiêu theo phase. Thêm `-- 1`, `-- 2`, `-- 3` hoặc `-- misc` để chạy từng phần song song.

Mở scene thử để xem rig, mesh và vùng va chạm trong chuyển động.

## Thoáng thấy trong sương

`seraphina_mist_shade.tscn` chỉ hiện Seraphina như một bóng tối có hai mắt sáng. `gather()` kéo sương
tới rồi để lộ bóng, `leave()` đưa bà trườn đi cùng màn sương rồi tự giải phóng node. Node chỉ để nhìn,
không gây sát thương và không cản đường, nên đặt được ở bất kỳ phòng nào. `seraphina_mist_warning.gd`
dùng node này cho cảnh mở đầu ở phòng 29 của Misty (cờ `seraphina_mist_warning_seen`): quái trong
`enemies_root` nằm dưới đất cho tới khi Foxy đi lại được.
