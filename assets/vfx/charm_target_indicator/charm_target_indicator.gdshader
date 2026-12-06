// Ground target ring with the same bright core, soft halo and stepped motion as the aim telegraph.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.16, 1.0);
uniform float core_emission = 3.0;
uniform float halo_emission = 0.75;
uniform float anim_fps = 15.0;
uniform float sweep_speed = 1.6;
const float RING_RADIUS_FRACTION = 0.86;
const float SWEEP_COUNT = 3.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float stepped_time = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;
	float wobble = sin(angle * 12.0 + stepped_time * 4.0) * 0.008;
	float ring_distance = abs(radius - RING_RADIUS_FRACTION - wobble);
	float core = 1.0 - smoothstep(0.012, 0.032, ring_distance);
	float halo = exp(-ring_distance / 0.065) * (1.0 - smoothstep(0.94, 1.0, radius));
	float sweep_angle = (angle - TIME * sweep_speed * 6.283185) * SWEEP_COUNT;
	float sweep = pow(max(cos(sweep_angle), 0.0), 4.0);
	sweep *= exp(-ring_distance / 0.045);
	float mask = clamp(core + halo * 0.35 + sweep * 0.6, 0.0, 1.0);
	ALBEDO = tint.rgb * (core * core_emission + halo * halo_emission + sweep);
	ALPHA = mask * tint.a;
}
