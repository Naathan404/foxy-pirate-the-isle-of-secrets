class_name DestructibleFragments
extends Node3D

## Each piece is an irregular, texture-mapped polygon cut from an opaque part of the sprite.

const MIN_SIDES: int = 5
const MAX_SIDES: int = 8
const CENTER_ATTEMPTS: int = 48
## Opaque pixels remembered per sprite frame; each burst picks its pieces from them.
const CENTER_SAMPLES: int = 192
const FragmentSettings = preload("res://world/objects/destructible_fragment_settings.gd")

## Reading a sprite's alpha means decompressing its whole texture, which costs about 10 ms
## for a 1536x1024 image, so each frame's opaque pixels are sampled once and kept.
static var _centers_by_frame: Dictionary[String, PackedVector2Array] = {}

var _pieces: Array[MeshInstance3D] = []
var _origins: Array[Vector3] = []
var _velocities: Array[Vector3] = []
var _spins: Array[float] = []
var _gravity: float
var _lifetime: float
var _elapsed: float = 0.0
var _fade_start: float
var _material: StandardMaterial3D
var _tint: Color


func _ready() -> void:
	# Pieces are animated every frame in _process, not on physics ticks.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


static func is_prepared(source: Sprite3D, alpha_threshold: float) -> bool:
	return (
		source != null
		and source.texture != null
		and _centers_by_frame.has(_frame_key(source, alpha_threshold))
	)


## Reads the sprite's alpha ahead of time, so the first break does not stall to decompress it.
static func prepare_source(source: Sprite3D, alpha_threshold: float) -> void:
	if source != null and source.texture != null:
		_get_centers(source, alpha_threshold)


func burst_from_sprite(source: Sprite3D, settings: FragmentSettings) -> void:
	if source == null or source.texture == null:
		queue_free()
		return
	var centers := _get_centers(source, settings.alpha_threshold)
	if centers.is_empty():
		queue_free()
		return
	var image_size := _get_image_size(source)
	var atlas := source.texture as AtlasTexture
	var frame_size := Vector2i(
		image_size.x / maxi(1, source.hframes), image_size.y / maxi(1, source.vframes)
	)
	var frame_origin := Vector2i(
		(source.frame % maxi(1, source.hframes)) * frame_size.x,
		(source.frame / maxi(1, source.hframes)) * frame_size.y
	)
	_gravity = settings.gravity
	_lifetime = settings.lifetime
	_fade_start = settings.fade_start
	var camera := get_viewport().get_camera_3d()
	var camera_basis := camera.global_basis if camera != null else Basis.IDENTITY
	var right := camera_basis.x
	var up := camera_basis.y
	var pixel_scale_x := source.global_basis.x.length() * source.pixel_size
	var pixel_scale_y := source.global_basis.y.length() * source.pixel_size
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Keep the imported GPU texture; map fragment UVs into its atlas region directly.
	material.albedo_texture = atlas.atlas if atlas != null else source.texture
	var texture_origin := atlas.region.position if atlas != null else Vector2.ZERO
	var texture_size := Vector2i(material.albedo_texture.get_size())
	material.albedo_color = source.modulate
	# Pieces fade together, so the shared material carries the fade. A per-instance
	# `transparency` would compile another shader variant the first time a piece fades.
	_material = material
	_tint = source.modulate
	for index in settings.count:
		var center := centers[randi() % centers.size()]
		var diameter := (
			float(mini(frame_size.x, frame_size.y))
			* randf_range(settings.min_size, settings.max_size)
		)
		var piece := MeshInstance3D.new()
		piece.mesh = _make_piece_mesh(
			center + texture_origin,
			diameter,
			texture_size,
			pixel_scale_x,
			pixel_scale_y,
			source.flip_h,
			source.flip_v
		)
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		piece.basis = camera_basis
		var local_center := center - Vector2(frame_origin)
		# Pixel space points down, but Sprite3D.offset.y raises the sprite (3D y points up).
		var sprite_offset := Vector2(source.offset.x, -source.offset.y)
		var offset := local_center - Vector2(frame_size) * 0.5 + sprite_offset
		piece.position = right * (offset.x * pixel_scale_x) - up * (offset.y * pixel_scale_y)
		_pieces.append(piece)
		_origins.append(piece.position)
		var angle := TAU * float(index) / float(settings.count) + randf_range(-0.45, 0.45)
		var horizontal_speed := randf_range(
			settings.min_horizontal_speed, settings.max_horizontal_speed
		)
		_velocities.append(
			Vector3(
				cos(angle) * horizontal_speed,
				randf_range(settings.min_launch_speed, settings.max_launch_speed),
				sin(angle) * horizontal_speed
			)
		)
		_spins.append(randf_range(-settings.max_spin, settings.max_spin))
	if _pieces.is_empty():
		queue_free()


static func _get_centers(source: Sprite3D, alpha_threshold: float) -> PackedVector2Array:
	var key := _frame_key(source, alpha_threshold)
	if _centers_by_frame.has(key):
		return _centers_by_frame[key]
	var centers := _sample_centers(source, alpha_threshold)
	_centers_by_frame[key] = centers
	return centers


static func _frame_key(source: Sprite3D, alpha_threshold: float) -> String:
	var atlas := source.texture as AtlasTexture
	var base: Texture2D = atlas.atlas if atlas != null else source.texture
	var region := atlas.region if atlas != null else Rect2()
	var texture_id := (
		base.resource_path if not base.resource_path.is_empty() else str(base.get_instance_id())
	)
	return (
		"%s|%s|%d,%d,%d|%.3f"
		% [texture_id, region, source.hframes, source.vframes, source.frame, alpha_threshold]
	)


static func _get_image_size(source: Sprite3D) -> Vector2i:
	var atlas := source.texture as AtlasTexture
	if atlas == null:
		return Vector2i(source.texture.get_size())
	if atlas.region.size == Vector2.ZERO:
		return Vector2i(atlas.atlas.get_size())
	return Vector2i(atlas.region.size)


## Pixel positions inside the sprite's frame that are opaque enough to start a piece.
static func _sample_centers(source: Sprite3D, alpha_threshold: float) -> PackedVector2Array:
	var centers := PackedVector2Array()
	# AtlasTexture.get_image() crops before decompressing and fails on VRAM imports.
	var atlas := source.texture as AtlasTexture
	var image := atlas.atlas.get_image() if atlas != null else source.texture.get_image()
	if image == null or image.is_empty():
		return centers
	if image.is_compressed() and image.decompress() != OK:
		push_warning("DestructibleFragments: cannot read the source texture's alpha")
		return centers
	if atlas != null:
		var region := atlas.region
		if region.size == Vector2.ZERO:
			region.size = image.get_size()
		image = image.get_region(Rect2i(region))
	var frame_size := Vector2i(
		image.get_width() / maxi(1, source.hframes), image.get_height() / maxi(1, source.vframes)
	)
	var frame_origin := Vector2i(
		(source.frame % maxi(1, source.hframes)) * frame_size.x,
		(source.frame / maxi(1, source.hframes)) * frame_size.y
	)
	for sample in CENTER_SAMPLES:
		var center := _pick_opaque_center(image, frame_origin, frame_size, alpha_threshold)
		if center.x >= 0.0:
			centers.append(center)
	return centers


static func _pick_opaque_center(
	image: Image, frame_origin: Vector2i, frame_size: Vector2i, threshold: float
) -> Vector2:
	for attempt in CENTER_ATTEMPTS:
		var pixel := (
			frame_origin
			+ Vector2i(randi_range(0, frame_size.x - 1), randi_range(0, frame_size.y - 1))
		)
		if image.get_pixelv(pixel).a >= threshold:
			return Vector2(pixel)
	return Vector2(-1.0, -1.0)


func _make_piece_mesh(
	center: Vector2,
	diameter: float,
	texture_size: Vector2i,
	pixel_scale_x: float,
	pixel_scale_y: float,
	flip_h: bool,
	flip_v: bool
) -> ArrayMesh:
	var sides := randi_range(MIN_SIDES, MAX_SIDES)
	var radius_x := diameter * randf_range(0.35, 0.65)
	var radius_y := diameter * randf_range(0.3, 0.6)
	var phase := randf_range(0.0, TAU)
	var outline: Array[Vector2] = []
	for side in sides:
		var angle := phase + TAU * float(side) / float(sides)
		var jitter := randf_range(0.62, 1.18)
		outline.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y) * jitter)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for side in sides:
		for point in [Vector2.ZERO, outline[side], outline[(side + 1) % sides]]:
			vertices.append(Vector3(point.x * pixel_scale_x, point.y * pixel_scale_y, 0.0))
			var texel := (
				center + Vector2(-point.x if flip_h else point.x, point.y if flip_v else -point.y)
			)
			uvs.append(Vector2(texel.x / float(texture_size.x), texel.y / float(texture_size.y)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		queue_free()
		return
	var fade := 1.0
	if _elapsed > _fade_start:
		fade = 1.0 - (_elapsed - _fade_start) / maxf(_lifetime - _fade_start, 0.001)
	for index in _pieces.size():
		_pieces[index].position = (
			_origins[index]
			+ _velocities[index] * _elapsed
			- Vector3.UP * (0.5 * _gravity * _elapsed * _elapsed)
		)
		_pieces[index].rotation.z += _spins[index] * delta
	if _material != null:
		_material.albedo_color = Color(_tint, _tint.a * fade)
