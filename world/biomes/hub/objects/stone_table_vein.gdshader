shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D vein_texture : source_color, filter_linear_mipmap;
uniform vec3 light_tint : source_color = vec3(1.0);
uniform bool horizontal = false;
uniform bool reverse_flow = false;
uniform float phase = 0.0;
uniform float waves_per_second = 0.45;

void fragment() {
	vec4 ink = texture(vein_texture, UV);
	float along = horizontal ? UV.x : UV.y;
	if (reverse_flow) {
		along = 1.0 - along;
	}
	float crest = fract(TIME * waves_per_second + phase);
	float distance_to_crest = abs(fract(along - crest + 0.5) - 0.5);
	float wave = 1.0 - smoothstep(0.02, 0.18, distance_to_crest);
	ALBEDO = mix(ink.rgb, light_tint, 0.4) * (0.9 + 0.35 * wave);
	ALPHA = ink.a * (0.65 + 0.35 * wave);
}
