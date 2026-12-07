shader_type canvas_item;
render_mode blend_add, unshaded;

// The studio logo is white art on solid black, so additive blending cuts it out on its own.
// `smear` drags a motion trail behind the dashing cat, `split` pulls the colour channels apart
// and `eye_open` squashes the two eyes into a blink.
uniform float smear = 0.0;
uniform float split = 0.0;
uniform float eye_open : hint_range(0.0, 1.0) = 1.0;

// Positions in UV space of the 1254 px artwork.
const vec2 LEFT_EYE = vec2(0.6176, 0.4107);
const vec2 RIGHT_EYE = vec2(0.7329, 0.4334);
const vec2 EYE_HALF_BOX = vec2(0.028, 0.045);
const float EYE_MIN_OPEN = 0.08;
const int SMEAR_SAMPLES = 10;
const float SMEAR_STRENGTH = 0.55;
// Removes the faint noise compression leaves in the black background.
const float INK_BLACK = 0.06;
const float INK_WHITE = 0.94;

// Return the blink-adjusted UV and visibility; sample TEXTURE in fragment() so
// headless compilation does not need to forward a built-in sampler to a helper.
vec3 ink_sample_uv(vec2 uv) {
	vec2 eye = abs(uv.x - LEFT_EYE.x) < EYE_HALF_BOX.x ? LEFT_EYE : RIGHT_EYE;
	vec2 away = uv - eye;
	if (abs(away.x) < EYE_HALF_BOX.x && abs(away.y) < EYE_HALF_BOX.y) {
		float squashed = away.y / max(eye_open, EYE_MIN_OPEN);
		if (abs(squashed) > EYE_HALF_BOX.y) {
			return vec3(uv, 0.0);
		}
		uv.y = eye.y + squashed;
	}
	return vec3(uv, 1.0);
}

void fragment() {
	vec3 red_sample = ink_sample_uv(UV + vec2(split, 0.0));
	vec3 green_sample = ink_sample_uv(UV);
	vec3 blue_sample = ink_sample_uv(UV - vec2(split, 0.0));
	vec3 color = smoothstep(vec3(INK_BLACK), vec3(INK_WHITE), vec3(
		texture(TEXTURE, red_sample.xy).r,
		texture(TEXTURE, green_sample.xy).r,
		texture(TEXTURE, blue_sample.xy).r
	)) * vec3(red_sample.z, green_sample.z, blue_sample.z);
	if (smear > 0.0) {
		float trail = 0.0;
		for (int i = 1; i <= SMEAR_SAMPLES; i++) {
			float t = float(i) / float(SMEAR_SAMPLES);
			vec3 trail_sample = ink_sample_uv(UV + vec2(smear * t, 0.0));
			float ink = smoothstep(INK_BLACK, INK_WHITE, texture(TEXTURE, trail_sample.xy).r);
			trail = max(trail, ink * trail_sample.z * (1.0 - t));
		}
		color = max(color, vec3(trail * SMEAR_STRENGTH));
	}
	COLOR = vec4(color, COLOR.a);
}
