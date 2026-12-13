extends Node
## Fades foreground scenery that covers Foxy's upper body, independent of collision.

const WIND_PATH := "res://world/objects/destructible_wind.gdshader"
const UPRIGHT_PATH := "res://world/objects/destructible_wind_upright.gdshader"
const FLAG_PATH := "res://world/biomes/coral_valley/objects/flag_wave.gdshader"
const FADE_SHADER := preload("res://world/objects/scenery_fade.gdshader")
const UPRIGHT_FADE_SHADER := preload("res://world/objects/scenery_fade_upright.gdshader")
const FLAG_FADE_SHADER := preload("res://world/biomes/coral_valley/objects/flag_wave_fade.gdshader")
const DEPTH_MARGIN_METERS := 0.05
const RESTORE_EPSILON := 0.001
const OCCLUSION_HOLD_MILLISECONDS := 120
const GROUP := &"scenery_visibility"
const MASK_ALPHA_THRESHOLD := 0.5
const WARMUP_OPACITY := 0.5

## Kept across rooms: reading a texture back and decompressing it costs tens of milliseconds.
static var _alpha_masks: Dictionary[Texture2D, BitMap] = {}
## Per room: OpenGL and WebGL build another program for the same shader under other lighting.
static var _warmed_variants: Dictionary[String, bool] = {}

@export var actor: Node3D
@export var visual: Node3D
@export_range(0.1, 0.8, 0.05) var occluding_opacity := 0.3
@export_range(0.05, 1.0, 0.01, "suffix:s") var fade_seconds := 0.18

var _sprites: Array[Sprite3D] = []
var _fading: Dictionary[Sprite3D, Dictionary] = {}
var _ray_origins := PackedVector3Array()
var _ray_directions := PackedVector3Array()
var _probe_depths := PackedFloat32Array()
var _view_transform := Transform3D.IDENTITY


func _ready() -> void:
	process_priority = 110
	add_to_group(GROUP)
	get_tree().node_added.connect(_on_node_added)
	_scan.call_deferred(get_tree().current_scene)


func _exit_tree() -> void:
	for sprite in _fading:
		if is_instance_valid(sprite):
			_restore(sprite, _fading[sprite])


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(actor) or not is_instance_valid(visual):
		return
	var probes: PackedVector3Array = visual.get_occlusion_probes(camera)
	_view_transform = camera.global_transform.affine_inverse()
	_ray_origins.resize(probes.size())
	_ray_directions.resize(probes.size())
	_probe_depths.resize(probes.size())
	for index in probes.size():
		var pixel := camera.unproject_position(probes[index])
		_ray_origins[index] = camera.project_ray_origin(pixel)
		_ray_directions[index] = camera.project_ray_normal(pixel)
		_probe_depths[index] = -(_view_transform * probes[index]).z
	for index in range(_sprites.size() - 1, -1, -1):
		var sprite := _sprites[index]
		if not is_instance_valid(sprite) or not sprite.is_inside_tree():
			_sprites.remove_at(index)
			continue
		var covers := sprite.is_visible_in_tree() and _covers_player(sprite, camera, probes)
		if covers and not _fading.has(sprite):
			_begin_fade(sprite)
		if not _fading.has(sprite):
			continue
		var state: Dictionary = _fading[sprite]
		if covers:
			state.last_occluded = Time.get_ticks_msec()
		elif sprite.is_visible_in_tree():
			covers = Time.get_ticks_msec() - state.last_occluded < OCCLUSION_HOLD_MILLISECONDS
		var target := occluding_opacity if covers else 1.0
		var opacity := move_toward(float(state.opacity), target, delta / fade_seconds)
		if opacity != state.opacity:
			state.opacity = opacity
			_apply_opacity(sprite, state)
		if not covers and state.opacity >= 1.0 - RESTORE_EPSILON:
			_restore(sprite, state)
			_fading.erase(sprite)


func needs_preparation() -> bool:
	# The loading screen asks before the deferred registration of a new room has run.
	_scan(get_tree().current_scene)
	return _sprites.any(
		func(sprite: Sprite3D) -> bool:
			return (
				is_instance_valid(sprite)
				and sprite.texture != null
				and (
					not _alpha_masks.has(sprite.texture)
					or not _warmed_variants.has(_variant_key(sprite))
				)
			)
	)


## Builds this room's alpha masks and returns one faded copy per kind of scenery material in it.
## Call behind the loading screen; the copies only need to be drawn once.
func build_warmup_visuals() -> Array[Node]:
	var copies: Array[Node] = []
	for sprite in _sprites:
		if not is_instance_valid(sprite) or sprite.texture == null:
			continue
		_get_alpha_mask(sprite.texture)
		var variant := _variant_key(sprite)
		if _warmed_variants.has(variant):
			continue
		_warmed_variants[variant] = true
		var material := sprite.material_override as ShaderMaterial
		var copy := sprite.duplicate(0) as Sprite3D
		for child: Node in copy.get_children():
			child.free()
		copy.transform = Transform3D.IDENTITY
		if material != null:
			copy.material_override = material.duplicate()
		var state := _fade_in_place(copy)
		state.opacity = WARMUP_OPACITY
		_apply_opacity(copy, state)
		copies.append(copy)
	return copies


func _variant_key(sprite: Sprite3D) -> String:
	var material := sprite.material_override as ShaderMaterial
	var look := (
		material.shader.resource_path
		if material != null
		else (
			"sprite/%d/%s/%s/%d"
			% [sprite.billboard, sprite.shaded, sprite.double_sided, sprite.texture_filter]
		)
	)
	var room := get_tree().current_scene
	return "%s|%s" % [room.scene_file_path if room != null else "", look]


func _on_node_added(node: Node) -> void:
	if node is Sprite3D:
		_register.call_deferred(node)


func _scan(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is Sprite3D:
		_register(node)
	for child in node.get_children():
		_scan(child)


## Untyped on purpose: a deferred call can arrive after the sprite was freed, and a typed
## parameter would reject it before the validity check runs.
func _register(node: Variant) -> void:
	if not is_instance_valid(node) or not node is Sprite3D or _sprites.has(node):
		return
	var sprite := node as Sprite3D
	if sprite.texture == null:
		return
	var ancestor: Node = sprite
	var scenery := false
	var explicit_fade := false
	while ancestor != null:
		if ancestor == actor or ancestor is BaseNpc or ancestor is EnemyBase:
			return
		if ancestor.scene_file_path.begins_with("res://gameplay/"):
			return
		if ancestor.is_in_group(&"keep_opaque"):
			return
		scenery = scenery or ancestor.scene_file_path.begins_with("res://world/")
		explicit_fade = explicit_fade or ancestor.is_in_group(&"scenery_fade")
		ancestor = ancestor.get_parent()
	if not scenery:
		return
	if sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED and not explicit_fade:
		return
	var material := sprite.material_override as ShaderMaterial
	if sprite.material_override != null:
		if (
			material == null
			or material.shader == null
			or material.shader.resource_path not in [WIND_PATH, UPRIGHT_PATH, FLAG_PATH]
		):
			return
	_sprites.append(sprite)
	sprite.tree_exiting.connect(_unregister.bind(sprite))


func _unregister(sprite: Sprite3D) -> void:
	if _fading.has(sprite):
		_restore(sprite, _fading[sprite])
		_fading.erase(sprite)
	_sprites.erase(sprite)


func _covers_player(sprite: Sprite3D, camera: Camera3D, probes: PackedVector3Array) -> bool:
	if camera.is_position_behind(sprite.global_position):
		return false
	var scale_world := sprite.global_basis.get_scale()
	var item := sprite.get_item_rect()
	# Native Sprite3D rects use Y up, while texture UVs use Y down.
	item.position.y = -item.end.y
	var reach := item.size.length() * sprite.pixel_size * maxf(scale_world.x, scale_world.y)
	if actor.global_position.distance_squared_to(sprite.global_position) > reach * reach:
		return false
	var right := camera.global_basis.x * scale_world.x
	var up := camera.global_basis.y * scale_world.y
	if sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
		right = sprite.global_basis.x
		up = sprite.global_basis.y
	var center := sprite.global_position
	var plane := Plane(right.cross(up).normalized(), center)
	if sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
		# Tilted character art can cross an upright fence even with its feet in front.
		# Only fade that fence when the actor actually stands on its far side.
		var camera_side := signf(plane.distance_to(camera.global_position))
		if plane.distance_to(actor.global_position) * camera_side >= -DEPTH_MARGIN_METERS:
			return false
	var image_right := right.normalized() / scale_world.x / sprite.pixel_size
	var image_up := -up.normalized() / scale_world.y / sprite.pixel_size
	for index in probes.size():
		var intersection: Variant = plane.intersects_ray(
			_ray_origins[index], _ray_directions[index]
		)
		if intersection == null:
			continue
		# An upright or rotated card's center is not its depth at this screen pixel.
		if _probe_depths[index] <= -(_view_transform * intersection).z + DEPTH_MARGIN_METERS:
			continue
		var relative: Vector3 = intersection - center
		var image_point := Vector2(relative.dot(image_right), relative.dot(image_up))
		if not item.has_point(image_point):
			continue
		var uv := (image_point - item.position) / item.size
		if _opaque_pixel(sprite, uv):
			return true
	return false


func _opaque_pixel(sprite: Sprite3D, uv: Vector2) -> bool:
	var texture := sprite.texture
	var mask := _get_alpha_mask(texture)
	if sprite.flip_h:
		uv.x = 1.0 - uv.x
	if sprite.flip_v:
		uv.y = 1.0 - uv.y
	var frame := Vector2(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes)
	var texture_point := Vector2i(
		(frame + uv) * Vector2(texture.get_size()) / Vector2(sprite.hframes, sprite.vframes)
	)
	if sprite.region_enabled:
		texture_point = Vector2i(sprite.region_rect.position + uv * sprite.region_rect.size)
	texture_point = texture_point.clamp(Vector2i.ZERO, mask.get_size() - Vector2i.ONE)
	return mask.get_bitv(texture_point)


func _get_alpha_mask(texture: Texture2D) -> BitMap:
	if not _alpha_masks.has(texture):
		var image := _read_alpha_image(texture)
		if image.is_compressed():
			image.decompress()
		var mask := BitMap.new()
		mask.create_from_image_alpha(image, MASK_ALPHA_THRESHOLD)
		_alpha_masks[texture] = mask
	return _alpha_masks[texture]


func _read_alpha_image(texture: Texture2D) -> Image:
	if texture is AtlasTexture:
		# AtlasTexture.get_image() blits before decompressing its source on some imports.
		var atlas := texture as AtlasTexture
		var source := _read_alpha_image(atlas.atlas)
		if source.is_compressed():
			source.decompress()
		var region := Rect2i(atlas.region)
		if region.size == Vector2i.ZERO:
			region.size = source.get_size()
		var image := Image.create_empty(
			int(texture.get_width()), int(texture.get_height()), false, source.get_format()
		)
		image.blit_rect(source, region, Vector2i(atlas.margin.position))
		return image
	return texture.get_image()


func _begin_fade(sprite: Sprite3D) -> void:
	_fading[sprite] = _fade_in_place(sprite)


## Switches `sprite` to its fadeable look and returns what is needed to restore it.
func _fade_in_place(sprite: Sprite3D) -> Dictionary:
	var material := sprite.material_override as ShaderMaterial
	var state := {
		"opacity": 1.0,
		"color": sprite.modulate,
		"cut": sprite.alpha_cut,
		"last_occluded": Time.get_ticks_msec(),
	}
	if material != null:
		if material.shader.resource_path == FLAG_PATH:
			# Flags can share their authored material; fade only this instance.
			state.material = material
			var faded_material := material.duplicate() as ShaderMaterial
			faded_material.shader = FLAG_FADE_SHADER
			sprite.material_override = faded_material
		else:
			state.shader = material.shader
			material.shader = (
				UPRIGHT_FADE_SHADER
				if material.shader.resource_path == UPRIGHT_PATH
				else FADE_SHADER
			)
	else:
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	return state


func _apply_opacity(sprite: Sprite3D, state: Dictionary) -> void:
	if state.has("shader") or state.has("material"):
		(sprite.material_override as ShaderMaterial).set_shader_parameter(
			"scenery_opacity", state.opacity
		)
	else:
		var color: Color = state.color
		color.a *= state.opacity
		sprite.modulate = color


func _restore(sprite: Sprite3D, state: Dictionary) -> void:
	if state.has("material"):
		sprite.material_override = state.material
	elif state.has("shader"):
		(sprite.material_override as ShaderMaterial).shader = state.shader
	else:
		sprite.modulate = state.color
		sprite.alpha_cut = state.cut
