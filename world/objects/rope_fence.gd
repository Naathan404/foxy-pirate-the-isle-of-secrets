class_name RopeFence
extends Node3D
## Draws driftwood stakes and the sagging rope between them. Visual only: whoever owns the
## invisible wall feeds the lines, so the drawing can never drift apart from the collision.
##
## Stakes are hand-painted camera-facing sprites (art from make_fence_post.py in the
## coral-valley-room-art skill), drawn as one MultiMesh per variant and pivoting at their foot
## like every tall Coral Valley prop. Ropes are textured tubes between the lashings.

## Posts closer than this are the same post; wall ends this close are the same run.
const JOIN_DISTANCE_METERS := 0.35
const ROPE_SEGMENTS := 6
const ROPE_SIDES := 6
## Height share of the stake art, from its foot, where the lashing is painted (TIE_RATIO).
const LASHING_RATIO := 0.66
## Gameplay camera pitch below the horizon, used when no camera exists yet.
const DEFAULT_CAMERA_PITCH_DEGREES := 40.0
const POST_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/biomes/coral_valley/fence_post_1.png"),
	preload("res://assets/sprites/biomes/coral_valley/fence_post_2.png"),
	preload("res://assets/sprites/biomes/coral_valley/fence_post_3.png"),
]
const ROPE_TEXTURE: Texture2D = preload("res://assets/sprites/biomes/coral_valley/fence_rope.png")

## Same layout on every visit; change it to reshuffle the stake variants.
@export var variant_seed: int = 7

@export_group("Stake")
## On-screen height of the stake sprite.
@export_range(0.3, 2.5, 0.05, "suffix:m") var post_height_meters: float = 1.4
## Sinks the foot a little so the stake reads as driven into the sand.
@export_range(0.0, 0.3, 0.01, "suffix:m") var post_sink_meters: float = 0.04

@export_group("Rope")
@export_range(0.01, 0.15, 0.005, "suffix:m") var rope_radius_meters: float = 0.06
@export_range(0.0, 0.6, 0.01, "suffix:m") var rope_sag_meters: float = 0.16
@export var rope_ink_color: Color = Color(0.21, 0.13, 0.15)
@export_range(0.0, 0.05, 0.002, "suffix:m") var rope_outline_meters: float = 0.018

var _rope_spans: Array[PackedVector3Array] = []
var _rope_mesh: MeshInstance3D
var _rope_up := Vector3.ZERO


func _process(_delta: float) -> void:
	if is_instance_valid(_rope_mesh) and not _rope_up.is_equal_approx(_billboard_up()):
		draw_ropes(_rope_spans)


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rope_mesh = null
	_rope_spans.clear()


## Plants one stake on every point, in this node's space.
func draw_posts(posts: Array[Vector3]) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = variant_seed
	var by_variant: Array[Array] = []
	for texture in POST_TEXTURES:
		by_variant.append([])
	for post: Vector3 in posts:
		by_variant[random.randi_range(0, POST_TEXTURES.size() - 1)].append(post)
	for variant in POST_TEXTURES.size():
		var group: Array = by_variant[variant]
		if group.is_empty():
			continue
		var texture := POST_TEXTURES[variant]
		var quad := QuadMesh.new()
		var width := post_height_meters * texture.get_width() / texture.get_height()
		quad.size = Vector2(width, post_height_meters)
		# Pivot at the foot, so the billboard tilt never drags the base towards the camera.
		quad.center_offset = Vector3(0.0, post_height_meters * 0.5 - post_sink_meters, 0.0)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = quad
		multimesh.instance_count = group.size()
		for i in group.size():
			multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, group[i]))
		var instance := MultiMeshInstance3D.new()
		instance.name = "Stakes%d" % (variant + 1)
		instance.multimesh = multimesh
		instance.material_override = _stake_material(texture)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)


## Replaces the ropes with one per span (a pair of post feet, in this node's space).
func draw_ropes(spans: Array[PackedVector3Array]) -> void:
	if is_instance_valid(_rope_mesh):
		remove_child(_rope_mesh)
		_rope_mesh.queue_free()
	_rope_mesh = null
	_rope_spans = spans
	if spans.is_empty():
		return
	_rope_up = _billboard_up()
	var tie := _rope_up * (post_height_meters * LASHING_RATIO - post_sink_meters)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for span: PackedVector3Array in spans:
		var from := span[0] + tie
		var to := span[1] + tie
		var direction := (to - from).normalized()
		var side := direction.cross(_rope_up).normalized()
		var radial_up := side.cross(direction).normalized()
		var length := from.distance_to(to)
		var base := vertices.size()
		for i in ROPE_SEGMENTS + 1:
			var t := float(i) / ROPE_SEGMENTS
			var center := from.lerp(to, t) - _rope_up * rope_sag_meters * 4.0 * t * (1.0 - t)
			for k in ROPE_SIDES + 1:
				var angle := TAU * k / ROPE_SIDES
				var normal := side * cos(angle) + radial_up * sin(angle)
				vertices.append(center + normal * rope_radius_meters)
				normals.append(normal)
				uvs.append(Vector2(t * length / 0.6, float(k) / ROPE_SIDES))
		for i in ROPE_SEGMENTS:
			for k in ROPE_SIDES:
				var a := base + i * (ROPE_SIDES + 1) + k
				var b := a + ROPE_SIDES + 1
				# Godot uses clockwise front faces; the ink pass must draw the back shell.
				indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ROPE_TEXTURE
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Ink outline like the painted props.
	var ink := StandardMaterial3D.new()
	ink.albedo_color = rope_ink_color
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = rope_outline_meters
	material.next_pass = ink
	_rope_mesh = MeshInstance3D.new()
	_rope_mesh.name = "Ropes"
	_rope_mesh.mesh = mesh
	_rope_mesh.material_override = material
	_rope_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rope_mesh)


func _stake_material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.roughness = 1.0
	return material


## Match the stakes' actual billboard geometry, including its depth away from the camera.
func _billboard_up() -> Vector3:
	var pitch := deg_to_rad(DEFAULT_CAMERA_PITCH_DEGREES)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var up := Vector3(0.0, cos(pitch), -sin(pitch))
	if is_instance_valid(camera):
		up = camera.global_basis.y.normalized()
	return (global_basis.inverse() * up).normalized() if is_inside_tree() else up
