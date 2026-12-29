class_name MistyRoomLook
extends Node
## Gives a Misty Swamp room its look from one place: the dark environment, the sun, the murky
## swamp water around the island (the Coral lagoon shader in swamp colours), the colour grade,
## the drifting leaves, the weather, and the dark fade-out towards the edge of the water.
##
## A room instances this node once and sets the exports of its environment type. Nothing here
## runs per frame. The room's own scene keeps only gameplay content and scenery.

const WATER_SHADER: Shader = preload("res://world/biomes/coral_valley/ground/coral_lagoon.gdshader")
const WATER_NOISE: Texture2D = preload(
	"res://world/biomes/misty_swamp/effects/swamp_water_noise.tres"
)
const ATMOSPHERE_SCENE: PackedScene = preload("res://world/effects/room_atmosphere.tscn")
const WATER_QUAD_METERS := Vector2(400.0, 400.0)
## Share of the ambient fog left once the Homeward Star is lit.
const STAR_LIT_FOG_SHARE := 0.55
const TONEMAP_FILMIC := 2
const TONEMAP_WHITE := 6.0
const WATER_REEF_WORLD_METERS := 14.0
const WATER_CAUSTIC_WORLD_METERS := 9.0
const WATER_CAUSTIC_SPEED := 0.03
const WATER_SWASH_SPEED := 0.5
const WATER_RING_SPACING_METERS := 3.0
const WATER_RING_SPEED := 0.25
const WATER_RING_STRENGTH := 0.1
const WATER_SWASH_METERS := 0.12

@export_group("Environment")
@export var background_color := Color(0.03, 0.04, 0.03, 1.0)
@export var ambient_color := Color(0.58, 0.66, 0.58, 1.0)
@export_range(0.0, 2.0, 0.01) var ambient_energy: float = 0.65
@export_range(0.0, 2.0, 0.01) var glow_intensity: float = 0.55
@export_range(0.0, 2.0, 0.01) var glow_strength: float = 0.9

@export_group("Sun")
@export var light_color := Color(0.86, 0.93, 0.86, 1.0)
@export_range(0.0, 2.0, 0.01) var light_energy: float = 0.78

@export_group("Swamp Water")
@export var water_deep_color := Color(0.045, 0.055, 0.035, 1.0)
@export var water_lagoon_color := Color(0.17, 0.2, 0.12, 1.0)
@export var water_shallow_color := Color(0.21, 0.18, 0.11, 1.0)
@export var water_reef_color := Color(0.15, 0.17, 0.1, 1.0)
@export var water_caustic_color := Color(0.5, 0.6, 0.4, 1.0)
@export var water_foam_color := Color(0.3, 0.32, 0.2, 1.0)
@export_range(0.0, 1.0, 0.01) var reef_coverage: float = 0.45
@export_range(0.0, 1.0, 0.01) var reef_strength: float = 0.35
@export_range(0.0, 1.0, 0.01) var caustic_strength: float = 0.06
@export_range(0.05, 1.0, 0.01, "suffix:m") var foam_width_meters: float = 0.18
## Distance-to-island texture baked by build_swamp_room.py, and the world rectangle it covers
## (x, z, width, depth). The same value as the farthest distance it encodes.
@export var shore_texture: Texture2D
@export var shore_rect := Vector4(-40.0, -40.0, 80.0, 80.0)
@export_range(1.0, 40.0, 0.5, "suffix:m") var shore_reach_meters: float = 16.0
@export_range(-1.0, 2.0, 0.001, "suffix:m") var surface_height_meters: float = 0.294

@export_group("Grade")
@export_range(0.5, 1.5, 0.01) var grade_exposure: float = 0.96
@export_range(0.0, 1.5, 0.01) var grade_saturation: float = 0.74
@export var grade_tint := Color(0.9, 1.0, 0.9, 1.0)
@export_range(0.0, 1.0, 0.01) var grade_vignette: float = 0.32

@export_group("Wind And Leaves")
@export var wind_velocity := Vector2(40.0, 12.0)
@export_range(0, 40, 1) var leaf_count: int = 8
@export var leaf_color := Color(0.35, 0.4, 0.22, 0.7)
@export_range(2.0, 40.0, 0.5) var leaf_size: float = 12.0
@export_range(0, 20, 1) var trail_count: int = 5
@export var trail_color := Color(0.72, 0.8, 0.74, 0.07)
@export_range(1.0, 30.0, 0.5, "suffix:s") var gust_period: float = 9.0

@export_group("Weather")
## Rain, ash, petals... of this district; see MistyWeather. NONE costs nothing.
@export var weather := MistyWeather.Kind.NONE


func _ready() -> void:
	var room := get_parent()
	_apply_environment(room.get_node_or_null("General/WorldEnvironment") as WorldEnvironment)
	var light := room.get_node_or_null("General/DirectionalLight3D") as DirectionalLight3D
	if light != null:
		light.light_color = light_color
		light.light_energy = light_energy
	_apply_water(room.get_node_or_null("General/VoidSmoke") as MeshInstance3D)
	room.add_child.call_deferred(_build_atmosphere())
	if get_node("/root/GameManager").has_story_flag(MistyStar.LIT_FLAG):
		_thin_fog(room)
	if weather != MistyWeather.Kind.NONE:
		var sky := MistyWeather.new()
		sky.name = "MistyWeather"
		sky.kind = weather
		room.add_child.call_deferred(sky)


## The Homeward Star burns again: the fog hangs thinner over the whole swamp.
func _thin_fog(room: Node) -> void:
	for node: Node in room.get_children():
		var fog := node as AmbientFogCloud
		if fog != null:
			fog.fog_density *= STAR_LIT_FOG_SHARE


func _apply_environment(world_environment: WorldEnvironment) -> void:
	if world_environment == null or world_environment.environment == null:
		return
	# Duplicate: the base room's Environment is a resource shared by every room.
	var environment := world_environment.environment.duplicate() as Environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = background_color
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = ambient_energy
	environment.tonemap_mode = TONEMAP_FILMIC as Environment.ToneMapper
	environment.tonemap_white = TONEMAP_WHITE
	environment.glow_enabled = true
	environment.glow_intensity = glow_intensity
	environment.glow_strength = glow_strength
	world_environment.environment = environment


func _apply_water(void_smoke: MeshInstance3D) -> void:
	if void_smoke == null:
		return
	var material := ShaderMaterial.new()
	material.shader = WATER_SHADER
	material.set_shader_parameter("shore_distance", shore_texture)
	material.set_shader_parameter("shore_rect", shore_rect)
	material.set_shader_parameter("shore_reach_meters", shore_reach_meters)
	material.set_shader_parameter("surface_height_meters", surface_height_meters)
	material.set_shader_parameter("water_noise", WATER_NOISE)
	material.set_shader_parameter("deep_color", water_deep_color)
	material.set_shader_parameter("lagoon_color", water_lagoon_color)
	material.set_shader_parameter("shallow_color", water_shallow_color)
	material.set_shader_parameter("reef_color", water_reef_color)
	material.set_shader_parameter("caustic_color", water_caustic_color)
	material.set_shader_parameter("foam_color", water_foam_color)
	material.set_shader_parameter("caustic_world_size_meters", WATER_CAUSTIC_WORLD_METERS)
	material.set_shader_parameter("caustic_speed", WATER_CAUSTIC_SPEED)
	material.set_shader_parameter("caustic_strength", caustic_strength)
	material.set_shader_parameter("reef_world_size_meters", WATER_REEF_WORLD_METERS)
	material.set_shader_parameter("reef_coverage", reef_coverage)
	material.set_shader_parameter("reef_strength", reef_strength)
	material.set_shader_parameter("foam_width_meters", foam_width_meters)
	material.set_shader_parameter("swash_meters", WATER_SWASH_METERS)
	material.set_shader_parameter("swash_speed", WATER_SWASH_SPEED)
	material.set_shader_parameter("ring_spacing_meters", WATER_RING_SPACING_METERS)
	material.set_shader_parameter("ring_speed_meters_per_second", WATER_RING_SPEED)
	material.set_shader_parameter("ring_strength", WATER_RING_STRENGTH)
	var quad := QuadMesh.new()
	quad.size = WATER_QUAD_METERS
	quad.material = material
	void_smoke.mesh = quad


func _build_atmosphere() -> Node:
	var atmosphere := ATMOSPHERE_SCENE.instantiate()
	var grade := atmosphere.get_node("Overlay/Vintage") as CanvasItem
	var grade_material := grade.material as ShaderMaterial
	grade_material.set_shader_parameter("exposure", grade_exposure)
	grade_material.set_shader_parameter("saturation", grade_saturation)
	grade_material.set_shader_parameter("tint", grade_tint)
	grade_material.set_shader_parameter("vignette_strength", grade_vignette)
	var wind := atmosphere.get_node("Overlay/WindAndLeaves")
	wind.set("wind_velocity", wind_velocity)
	wind.set("leaf_count", leaf_count)
	wind.set("leaf_color", leaf_color)
	wind.set("leaf_size", leaf_size)
	wind.set("trail_count", trail_count)
	wind.set("trail_color", trail_color)
	wind.set("gust_period", gust_period)
	return atmosphere
