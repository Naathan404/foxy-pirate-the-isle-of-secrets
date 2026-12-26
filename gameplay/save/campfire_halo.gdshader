shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled,
	shadows_disabled;
// The soft blaze of light in the air around the flames, facing the camera. It is drawn before
// the sprites around the fire, so it never washes them out.

uniform vec3 inner_color : source_color = vec3(1.0, 0.62, 0.2);
uniform vec3 outer_color : source_color = vec3(1.0, 0.3, 0.06);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float flicker = 1.0;
uniform float strength = 0.65;
uniform float ray_strength : hint_range(0.0, 1.0) = 0.3;

void vertex() {
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) * (0.7 + 0.3 * flicker);
	MODELVIEW_MATRIX = mat4(vec4(dimensions.x, 0.0, 0.0, 0.0),
		vec4(0.0, dimensions.y, 0.0, 0.0), vec4(0.0, 0.0, dimensions.z, 0.0),
		VIEW_MATRIX * MODEL_MATRIX[3]);
}

void fragment() {
	vec2 offset = (UV - 0.5) * 2.0;
	float radius = length(offset);
	float falloff = max(0.0, 1.0 - radius);
	// Whole multiples of the angle keep the rays seamless; two drifting sets never line up twice.
	float angle = atan(offset.y, offset.x);
	float rays = 0.5 + 0.25 * sin(angle * 7.0 + TIME * 0.45) + 0.25 * sin(angle * 11.0 - TIME * 0.7);
	float blaze = pow(falloff, 2.2) * mix(1.0, rays * 2.0, ray_strength * smoothstep(0.1, 0.5, radius));
	ALBEDO = mix(outer_color, inner_color, falloff * falloff);
	ALPHA = clamp(blaze * strength * intensity * flicker, 0.0, 1.0);
}
