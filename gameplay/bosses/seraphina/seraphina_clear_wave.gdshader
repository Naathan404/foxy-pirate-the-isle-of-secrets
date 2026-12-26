shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A clear wave running along the ground. It only bends the picture of the ground below it.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform float front_meters = 1.0;
uniform float band_meters = 0.9;
uniform float bend_meters = 0.55;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
// Just enough light on the crest to find the edge on dark mud.
uniform float crest_light : hint_range(0.0, 1.0) = 0.20;

varying vec3 ground;

void vertex() {
	ground = VERTEX;
}

void fragment() {
	float dist = length(ground.xz);
	// 0 at the front of the wave, 1 where it stops hurting.
	float behind = (front_meters - dist) / band_meters;
	if (behind < 0.0 || behind > 1.0) {
		discard;
	}
	float swell = sin(behind * PI);
	vec3 outward = vec3(ground.x, 0.0, ground.z) / max(dist, 0.001);
	vec3 seen = ground - outward * swell * bend_meters * (1.0 - fade);
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(seen, 1.0);
	vec2 uv = clamp(clip.xy / clip.w * 0.5 + 0.5, vec2(0.001), vec2(0.999));
	float crest = smoothstep(0.0, 0.06, behind) * (1.0 - smoothstep(0.06, 0.45, behind));
	ALBEDO = texture(screen_texture, uv).rgb + vec3(crest * crest_light);
	ALPHA = smoothstep(0.0, 0.05, behind) * (1.0 - smoothstep(0.8, 1.0, behind)) * (1.0 - fade);
}
