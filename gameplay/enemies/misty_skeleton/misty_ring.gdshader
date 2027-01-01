shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A shock ring that runs outwards over the ground; the plane is as wide as the ring ends up.

uniform vec3 color : source_color = vec3(0.45, 1.0, 0.78);
uniform vec3 dust_color : source_color = vec3(0.92, 0.84, 0.64);
// 1 is the dust of a strike instead of the light of a soul.
instance uniform float dust : hint_range(0.0, 1.0) = 0.0;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float front = mix(0.25, 0.95, 1.0 - pow(1.0 - progress, 3.0));
	float width = mix(0.22, 0.04, progress);
	float ring = smoothstep(front - width, front, away) * (1.0 - smoothstep(front, front + 0.03, away));
	float fill = (1.0 - smoothstep(0.0, front, away)) * 0.35;
	ALBEDO = mix(color, dust_color, dust);
	ALPHA = (ring + fill) * (1.0 - progress);
}
