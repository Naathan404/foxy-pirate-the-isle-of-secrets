shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Held weapons stand in the same tilted plane as Foxy, so their low end would sink into the
// ground. Pixels below the feet take the depth of the ground they cover; everything else keeps
// its own, so scenery in front still hides the weapon.
uniform sampler2D weapon_texture : source_color, filter_linear, repeat_disable, hint_default_white;
uniform float ground_height = -1000.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 texel = texture(weapon_texture, UV) * COLOR;
	ALBEDO = texel.rgb;
	ALPHA = texel.a;
	vec3 view_ray = PROJECTION_MATRIX[3][3] > 0.5
		? -INV_VIEW_MATRIX[2].xyz
		: world_position - INV_VIEW_MATRIX[3].xyz;
	vec3 resting = world_position;
	if (world_position.y < ground_height && view_ray.y < -0.0001) {
		resting += view_ray * ((ground_height - world_position.y) / view_ray.y);
	}
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(resting, 1.0);
	float depth = clip.z / clip.w;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 0.5 + 0.5;
#endif
	DEPTH = depth;
}
