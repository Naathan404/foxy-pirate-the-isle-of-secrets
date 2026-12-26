shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// One puff of swamp mist for a particle burst. It reads the same noise as the fog in the room,
// so her blows seem to stir up the mist that already lies there.
uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform float shade : hint_range(0.0, 1.0) = 0.42;

varying vec2 patch_of_noise;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
	// Every particle shows another part of the noise.
	patch_of_noise = vec2(float(INSTANCE_ID) * 0.37, float(INSTANCE_ID) * 0.61);
}

float cloud(vec2 at) {
	return texture(noise_texture, at * 0.55).r * 0.65 + texture(noise_texture, at * 1.5).r * 0.35;
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	vec2 at = UV + patch_of_noise + vec2(TIME * 0.05, -TIME * 0.03);
	float density = cloud(at);
	float lit = cloud(at + vec2(-0.06, -0.08));
	float edge = length(centered) + (density - 0.5) * 0.9;
	float body = 1.0 - smoothstep(0.15, 0.85, edge);
	body *= 1.0 - smoothstep(0.70, 1.0, length(centered));
	float relief = clamp(0.62 + (density - lit) * 3.0 - centered.y * 0.30, 0.0, 1.0);
	ALBEDO = COLOR.rgb * mix(shade, 1.0, relief);
	ALPHA = clamp(body * COLOR.a, 0.0, 1.0);
}
