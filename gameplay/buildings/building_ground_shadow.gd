extends Node3D
## Ground projection shared by building sprites, including cropped and atlas textures.

const SHADER := preload("res://world/objects/destructible_ground_shadow.gdshader")
const BOUNDS_MARGIN_METERS := 0.1

@export var anchor_at_parent_origin := false
@export var offset_per_meter := Vector2(0.8, -0.6)
@export var shadow_color := Color(0.04, 0.05, 0.08, 0.6)

var _source: Sprite3D
var _material: ShaderMaterial
var _shadow: MeshInstance3D
var _last_source_transform := Transform3D.IDENTITY
var _last_anchor_transform := Transform3D.IDENTITY
var _last_frame := -1


func _ready() -> void:
	_source = get_parent() as Sprite3D
	assert(_source != null, "BuildingGroundShadow must be a child of Sprite3D")
	_source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process_priority = 120
	top_level = true
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_shadow = MeshInstance3D.new()
	_shadow.mesh = QuadMesh.new()
	_shadow.material_override = _material
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)
	_process(0.0)


func _process(_delta: float) -> void:
	var anchor := _source.get_parent() as Node3D
	if not _source.is_visible_in_tree() or _source.texture == null:
		return
	if (
		_source.frame == _last_frame
		and _source.global_transform == _last_source_transform
		and anchor.global_transform == _last_anchor_transform
	):
		return
	_last_frame = _source.frame
	_last_source_transform = _source.global_transform
	_last_anchor_transform = anchor.global_transform
	global_transform = anchor.global_transform
	if not anchor_at_parent_origin:
		position = anchor.global_transform * Vector3(_source.position.x, 0.0, _source.position.z)
	var texture := _source.texture
	var frame_pixels := Vector2(texture.get_size()) / Vector2(_source.hframes, _source.vframes)
	var region := Rect2(Vector2(_source.frame_coords) * frame_pixels, frame_pixels)
	if _source.region_enabled:
		region = _source.region_rect
		frame_pixels = region.size
	if texture is AtlasTexture:
		region.position += texture.region.position
		texture = texture.atlas
	var texture_size := Vector2(texture.get_size())
	var scale_in_anchor := _source.transform.basis.get_scale()
	var scale_xy := Vector2(scale_in_anchor.x, scale_in_anchor.y)
	var foot := _source.to_local(global_position)
	var corner := (_source.offset - frame_pixels * 0.5) * _source.pixel_size
	corner = (corner - Vector2(foot.x, foot.y)) * scale_xy
	var size_meters := frame_pixels * _source.pixel_size * scale_xy
	_material.set_shader_parameter("sprite_texture", texture)
	_material.set_shader_parameter(
		"frame_uv",
		Vector4(
			region.position.x / texture_size.x,
			region.position.y / texture_size.y,
			region.size.x / texture_size.x,
			region.size.y / texture_size.y
		)
	)
	_material.set_shader_parameter(
		"sprite_rect", Vector4(corner.x, corner.y, size_meters.x, size_meters.y)
	)
	_material.set_shader_parameter("shadow_offset_per_meter", offset_per_meter)
	_material.set_shader_parameter("shadow_color", shadow_color)
	_material.set_shader_parameter("flip_h", _source.flip_h)
	_material.set_shader_parameter("flip_v", _source.flip_v)
	var bounds := AABB(Vector3(corner.x, 0.0, 0.0), Vector3(size_meters.x, 0.0, 0.0))
	for height: float in [corner.y, corner.y + size_meters.y]:
		var shift := offset_per_meter * height
		bounds = bounds.merge(
			AABB(Vector3(corner.x + shift.x, 0.0, shift.y), Vector3(size_meters.x, 0.0, 0.0))
		)
	_shadow.custom_aabb = bounds.grow(BOUNDS_MARGIN_METERS)
