shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A camera-facing Chaos wisp: a lavender core, violet ink rim and curling purple halo.
// The dark rim keeps the small particles readable against bright sand.

uniform vec4 tint : source_color = vec4(0.72, 0.46, 1.0, 1.0);
uniform vec4 ink : source_color = vec4(0.14, 0.035, 0.24, 1.0);
uniform vec4 core_tint : source_color = vec4(0.94, 0.83, 1.0, 1.0);
uniform float halo_strength : hint_range(0.0, 1.0) = 0.65;
uniform float swirl_speed : hint_range(0.0, 10.0) = 4.0;

const float SWIRL_TWIST = 9.0;
const float SWIRL_STRENGTH = 0.32;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float radius = length(p);
	// Pinched sides between four long arms.
	float star = pow(abs(p.x), 0.62) + pow(abs(p.y), 0.62);
	float fill = 1.0 - smoothstep(0.92, 1.02, star);
	float body = 1.0 - smoothstep(0.7, 0.78, star);
	float core = 1.0 - smoothstep(0.04, 0.2, radius);
	float halo = pow(max(0.0, 1.0 - radius), 1.6) * halo_strength;
	float angle = atan(p.y, p.x + 0.0001);
	float curl = sin(angle * 2.0 + radius * SWIRL_TWIST - TIME * swirl_speed);
	float swirl = smoothstep(0.78, 1.0, curl) * smoothstep(0.18, 0.35, radius)
		* (1.0 - smoothstep(0.6, 0.9, radius)) * SWIRL_STRENGTH;
	vec3 star_colour = mix(ink.rgb, tint.rgb, body);
	star_colour = mix(star_colour, core_tint.rgb, core);
	float solid = max(fill, core);
	ALBEDO = mix(tint.rgb, star_colour, solid);
	ALPHA = max(solid, max(halo, swirl)) * tint.a;
}
