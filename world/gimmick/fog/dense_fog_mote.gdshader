shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mote_texture : source_color, filter_linear_mipmap;
uniform sampler2D fog_field_texture : repeat_disable, filter_linear;
uniform mat4 zone_inv_transform = mat4(1.0);
uniform vec2 field_span = vec2(20.7, 18.7);
uniform float use_fog_field : hint_range(0.0, 1.0) = 1.0;
uniform vec4 mote_color : source_color = vec4(0.88, 0.94, 0.92, 1.0);
uniform float player_eye_height = 0.9;
uniform vec2 sightline_step_local_xz = vec2(0.0, 1.0);

varying vec3 world_pos;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
	world_pos = (INV_VIEW_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	vec4 tex = texture(mote_texture, UV);
	float alpha = tex.a * COLOR.a * mote_color.a;
	if (alpha <= 0.005) {
		discard;
	}

	if (use_fog_field > 0.5) {
		vec3 local_pos = (zone_inv_transform * vec4(world_pos, 1.0)).xyz;
		float dy = local_pos.y - player_eye_height;
		vec2 proj_local_xz = local_pos.xz - sightline_step_local_xz * dy;
		vec2 field_uv = clamp(proj_local_xz / max(field_span, vec2(1.0)) + vec2(0.5), vec2(0.002), vec2(0.998));
		float field_val = texture(fog_field_texture, field_uv).r;
		alpha *= mix(0.28, 1.0, smoothstep(0.0, 1.0, field_val));
	}

	if (alpha <= 0.005) {
		discard;
	}
	ALBEDO = tex.rgb * mote_color.rgb * COLOR.rgb;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
