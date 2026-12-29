# Tài liệu Foxy Pirate

Chọn nhóm theo phần việc. [README dự án](../README.md) hướng dẫn mở và chạy game; trang này dẫn tới tài liệu kỹ thuật và thiết kế. Tài liệu trong `plans/` là kế hoạch và có thể khác với code hiện tại.

Tài liệu nhóm: [Google Drive dự án](https://drive.google.com/drive/folders/1AwHAfRRBQpqWvLnF-SikzAA0n-ovKINQ) · [Cấu hình và cân bằng game](https://docs.google.com/spreadsheets/d/1GFGub8L-NBznHdhdoDl4mzo-B9xavXrR2RNTXG-1DmU/edit).

## Cốt truyện và nhân vật

Nguồn hiện hành là [Narrative Context](lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đồng bộ cốt truyện, Foxy và NPC từ GDD chủ dự án gửi ngày 08/12/2026. Foxy khởi hành
vì danh vọng, dần hiểu các linh hồn và chọn giải thoát đảo mà vẫn giữ ước mơ phiêu lưu.
Pico sợ bị bỏ lại, che giấu sự thật rồi chủ động thú nhận sau ba Ancient Key; Silas
mắc kẹt trong việc tích vàng, Tortuga trong việc tìm sự hoàn hảo. Đây là thông tin
cho người phát triển; không đưa twist hoặc lời thú nhận vào nội dung đầu game.
Tài liệu hệ thống ghi rõ gameplay đã có và những điểm còn khác GDD.
Cốt truyện riêng của Đầm lầy Sương Mù: [Misty Swamp](lore/FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md)
và [thoại Pico, Seraphina](lore/FOXY_PIRATE_MISTY_SWAMP_DIALOGUE_2026-12-26.md).


## Dự án · `project/`

| Bắt đầu | Quy trình |
| --- | --- |
| [Hướng dẫn phát triển](project/development_guideline.md) · [Kiến trúc](project/architecture.md) | [Quy tắc code và thiết kế](project/conventions.md) · [Git workflow](project/git_workflow.md) |
| [Kiểm thử](project/testing.md) | [Agent contract](project/AGENTS_CONTRACT.md) |

## Gameplay · `gameplay/`

| Nhóm | Tài liệu |
| --- | --- |
| Player | [Luồng Player](gameplay/player/player_business_logic.md) · [Hút vật phẩm](gameplay/player/player_attraction.md) |
| Enemy | [Hành vi enemy](gameplay/enemies/enemy_business_logic.md) · [Coral Skeleton](gameplay/enemies/coral_skeleton_business_logic.md) · [Biến thể quái Coral Valley (đề xuất)](gameplay/enemies/coral_valley_variants_design.md) · [Mushroom](gameplay/enemies/mushroom_business_logic.md) · [Enemy khi thủy triều rút](world/flat_tide.md#enemy-khi-nước-rút) |
| NPC | [Hệ NPC](gameplay/npcs/npc_business_logic.md) · [Silas](gameplay/npcs/silas_merchant.md) · [Master Tortuga](gameplay/npcs/master_tortuga.md) |
| Vũ khí | [Tổng quan](gameplay/weapons/weapon_business_logic.md) · [Thu thập](gameplay/weapons/weapon_collection.md) · [Rèn](gameplay/weapons/weapon_forges.md) · [Dao găm](gameplay/weapons/dagger_combo.md) · [Cung](gameplay/weapons/bow_weapon.md) · [Thunderpike](gameplay/weapons/harpoon_weapon.md) · [Meteor staff](gameplay/weapons/meteor_staff.md) |
| Trang bị và tài nguyên | [Inventory](gameplay/economy/equipment_inventory.md) · [Item data](gameplay/economy/item_data.md) · [Tiền](gameplay/economy/currency_system.md) · [Charm](gameplay/economy/charm_system.md) · [Potion](gameplay/economy/potion_capacity.md) |
| Chiến đấu | [Screen flash](gameplay/combat/combat_screen_flash.md) |

## Thế giới · `world/`

[Chuyển scene](world/scene_transition.md) · [Thiết kế màn chơi](world/level_design.md) · [Bố cục Hub](world/hub_layout.md) · [Bố cục Coral Valley](world/coral_valley_layout.md) · [Đặt quái Coral Valley](world/coral_valley_enemy_placement.md) · [Phòng kỳ quan Coral Valley](world/coral_valley_wonder_rooms.md) · [Collision layers](world/collision_layers.md) · [Sương mù (Fog)](world/fog.md)

## Hệ thống · `systems/`

[AudioManager](systems/audio_manager.md) · [Save/Load](systems/save_system.md) · [Trạng thái phòng và hồi sinh](systems/room_state.md) · [Menu chính và tạm dừng](systems/main_pause_menu.md) · [Bản đồ thế giới](systems/world_map.md) · [Camera và độ mượt](systems/camera_and_motion.md)

## Hình ảnh · `art/`

[Art direction Coral Valley](art/coral_valley_art_direction.md) · [Shader nước](art/shaders/water_shader.md) · [Prompt ảnh Foxy cầm cung](art/references/foxy_bow_imagegen_prompt.md)

## Kế hoạch · `plans/`

[Cấu hình tạm về vũ khí, công trình và nguyên liệu](plans/temporary_game_balance.md).

[Kế hoạch Charm System](plans/charm-system-development-plan.md) · [Kế hoạch phát triển Captain Blubberbeard](plans/blubberbeard_development_plan.md) · [Kế hoạch phát triển Mushroom](plans/mushroom_development_plan.md)

Sổ quái: [Monster Notes](gameplay/economy/monster_notes.md).
