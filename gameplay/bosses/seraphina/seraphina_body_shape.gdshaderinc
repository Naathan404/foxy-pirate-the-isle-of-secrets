// The shape of the body. The skin and its outline include this, so they always move together.

// A blow swells the flesh in a wave that runs away from it. UV.y is the distance from the head.
uniform float bulge_strength = 0.0;
uniform float bulge_origin = 0.0;
uniform float bulge_reach = 0.0;
// Meters the scales on the back stand up. The new skin fades in from the neck down to `morph`.
uniform float spine_meters = 0.0;
uniform float previous_spine_meters = 0.0;
uniform float morph = 1.3;

const float MORPH_SOFTNESS = 0.3;
const float LAST_JOINT = 142.0;
const float JOINTS_PER_SPINE = 3.0;

float renewed_share(float progress) {
	return 1.0 - smoothstep(morph - MORPH_SOFTNESS, morph, progress);
}

vec3 body_offset(vec3 normal, float distance_from_head, float progress, float back) {
	float bulge_offset = (abs(distance_from_head - bulge_origin) - bulge_reach) / 1.5;
	float meters = 0.30 * bulge_strength * exp(-bulge_offset * bulge_offset);
	float joint = floor(progress * LAST_JOINT + 0.5);
	// Each spine rises over one joint and leans back over the next two.
	float tooth = vec3(0.0, 1.0, 0.38)[int(mod(joint, JOINTS_PER_SPINE))];
	float along = smoothstep(4.0, 16.0, joint) * (1.0 - smoothstep(0.72, 0.96, progress));
	float height = mix(previous_spine_meters, spine_meters, renewed_share(progress));
	meters += height * tooth * along * pow(max(back, 0.0), 8.0);
	return normal * meters;
}
