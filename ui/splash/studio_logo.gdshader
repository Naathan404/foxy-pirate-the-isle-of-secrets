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

float ink(sampler2D art, vec2 uv) {
	vec2 eye = abs(uv.x - LEFT_EYE.x) < EYE_HALF_BOX.x ? LEFT_EYE : RIGHT_EYE;
	vec2 away = uv - eye;
	if (abs(away.x) < EYE_HALF_BOX.x && abs(away.y) < EYE_HALF_BOX.y) {
		float squashed = away.y / max(eye_open, EYE_MIN_OPEN);
		if (abs(squashed) > EYE_HALF_BOX.y) {
			return 0.0;
		}
		uv.y = eye.y + squashed;
	}
	return smoothstep(INK_BLACK, INK_WHITE, texture(art, uv).r);
}

void fragment() {
	vec3 color = vec3(
		ink(TEXTURE, UV + vec2(split, 0.0)),
		ink(TEXTURE, UV),
		ink(TEXTURE, UV - vec2(split, 0.0))
	);
	if (smear > 0.0) {
		float trail = 0.0;
		for (int i = 1; i <= SMEAR_SAMPLES; i++) {
			float t = float(i) / float(SMEAR_SAMPLES);
			trail = max(trail, ink(TEXTURE, UV + vec2(smear * t, 0.0)) * (1.0 - t));
		}
		color = max(color, vec3(trail * SMEAR_STRENGTH));
	}
	COLOR = vec4(color, COLOR.a);
}
