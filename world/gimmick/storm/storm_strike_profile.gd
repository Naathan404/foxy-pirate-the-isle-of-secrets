class_name StormStrikeProfile
extends Resource
## How one kind of telegraphed ground strike looks and hurts: a lightning bolt from the storm,
## a slag vent erupting under the forge,
## or a sea geyser. Directors and rods share a profile, so a room tunes
## its hazard in one place. Strikes never pick a side: Foxy and enemies inside the circle are
## both hit, which is what lets the player turn the storm against the enemies.

enum Look { LIGHTNING, EMBER_VENT, WATER_GEYSER }

@export var look: Look = Look.LIGHTNING

@export_group("Timing")
## Time between the warning ring appearing and the strike. Long enough to read and dash out.
@export_range(0.3, 4.0, 0.05, "suffix:s") var telegraph_seconds: float = 1.15
## How long the scorch mark lingers after the strike.
@export_range(0.0, 6.0, 0.1, "suffix:s") var scorch_seconds: float = 2.2

@export_group("Area")
@export_range(0.5, 8.0, 0.1, "suffix:m") var radius_meters: float = 1.9
## Cargo crates inside the circle burst, so cover can be worn away by the storm.
@export var breaks_cargo: bool = true
## One point of a larger boss pattern: no light, screen feedback or secondary geyser parts, so
## dozens can land together. The pattern's owner plays one cue for the whole beat.
@export var part_of_pattern: bool = false

@export_group("Effect On Foxy")
@export_range(0.0, 10.0, 0.25) var player_damage_hp: float = 1.0
## Scales Foxy's ordinary hit recoil, pushed away from the ring's centre. 0 on narrow decks
## (rafts), so a strike hurts without throwing her overboard.
@export_range(0.0, 3.0, 0.05) var player_knockback_multiplier: float = 1.0

@export_group("Effect On Enemies")
@export_range(0.0, 200.0, 0.5) var enemy_damage_hp: float = 6.0
## Elites take this share of `enemy_damage_hp`, so a strike helps without deleting them.
@export_range(0.0, 1.0, 0.05) var elite_damage_ratio: float = 0.5
@export_range(0.0, 5.0, 0.1, "suffix:s") var enemy_stun_seconds: float = 1.6

@export_group("Side Arcs")
## Enemies outside the ring but within this distance get a side arc (0 turns arcs off). Arcs
## never jump to Foxy: standing just outside the ring while enemies crowd the mast is the play.
@export_range(0.0, 15.0, 0.1, "suffix:m") var arc_radius_meters: float = 0.0
@export_range(0, 8) var arc_max_targets: int = 3
## Share of `enemy_damage_hp` an arc deals; arcs stun like a direct hit.
@export_range(0.0, 1.0, 0.05) var arc_damage_ratio: float = 0.75

@export_group("Look")
@export var telegraph_color := Color(0.55, 0.85, 1.0, 1.0)
@export var core_color := Color(0.92, 0.97, 1.0, 1.0)
@export var glow_color := Color(0.42, 0.7, 1.0, 1.0)
@export var scorch_color := Color(0.04, 0.05, 0.07, 0.62)
## Peak energy of the light flashed at the impact point.
@export_range(0.0, 30.0, 0.5) var light_energy: float = 9.0
@export_range(0.0, 1.0, 0.02) var screen_flash_opacity: float = 0.12
@export_range(0.0, 20.0, 0.5, "suffix:px") var shake_pixels: float = 7.0
@export var sound: AudioStream
@export_range(-30.0, 6.0, 0.5, "suffix:dB") var sound_volume_db: float = -2.0
