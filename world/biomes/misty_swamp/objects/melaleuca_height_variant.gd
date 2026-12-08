extends "res://world/biomes/misty_swamp/objects/misty_swamp_tree.gd"
## Shortens the bare trunk while retaining the original crown and trunk width.

const BARE_TRUNK_FRACTION := 0.34

@export_range(0.1, 1.0, 0.05) var trunk_height_ratio: float = 1.0


func _configure_wind() -> void:
	super._configure_wind()
	var sprite := visual_root as Sprite3D
	if sprite == null:
		return
	var material := sprite.material_override as ShaderMaterial
	if material == null:
		return
	material.set_shader_parameter("trunk_height_ratio", trunk_height_ratio)
	material.set_shader_parameter("trunk_fraction", BARE_TRUNK_FRACTION)
	var frame_height_pixels := float(sprite.texture.get_height()) / sprite.vframes
	var bottom_pixels := sprite.offset.y - (frame_height_pixels * 0.5 if sprite.centered else 0.0)
	material.set_shader_parameter("sprite_bottom_meters", bottom_pixels * sprite.pixel_size)


func _configure_ground_shadow() -> void:
	super._configure_ground_shadow()
	var shadow := get_node_or_null("GroundShadow") as MeshInstance3D
	if shadow == null:
		return
	var material := shadow.material_override as ShaderMaterial
	if material == null:
		return
	material.set_shader_parameter("trunk_height_ratio", trunk_height_ratio)
	material.set_shader_parameter("trunk_fraction", BARE_TRUNK_FRACTION)
