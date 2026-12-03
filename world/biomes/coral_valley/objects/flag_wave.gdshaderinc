// A flag painted on the same sprite as its pole: only the cloth waves. The quad faces the
// camera like a billboard Sprite3D; the UVs ripple from the hoist (still, tied to the pole)
// toward the free edge. Needs transparent margin around the cloth for the ripple to move into.

#ifdef SCENERY_FADE
uniform float scenery_opacity : hint_range(0.0, 1.0) = 1.0;
#endif

uniform sampler2D sprite_texture : source_color, filter_linear_mipmap, repeat_disable;

// Cloth region in texture UVs.
uniform float hoist_u : hint_range(0.0, 1.0) = 0.31;
uniform float fly_u : hint_range(0.0, 1.0) = 0.89;
uniform float cloth_bottom_v : hint_range(0.0, 1.0) = 0.39;
uniform float cloth_bottom_feather_v : hint_range(0.001, 0.2) = 0.03;

uniform float wave_height_uv : hint_range(0.0, 0.1) = 0.017;
uniform float flutter_width_uv : hint_range(0.0, 0.1) = 0.018;
uniform float waves_across : hint_range(0.0, 4.0) = 1.3;
uniform float wave_speed : hint_range(0.0, 20.0) = 5.5;
uniform float gust_strength : hint_range(0.0, 1.0) = 0.35;
// Brightness swing of the folds as they travel along the cloth.
uniform float fold_shade : hint_range(0.0, 1.0) = 0.28;

varying float wind_phase;

void vertex() {
	// Flags standing in different places do not wave in step.
	wind_phase = MODEL_MATRIX[3].x * 0.73 + MODEL_MATRIX[3].z * 0.41;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	float along = clamp((UV.x - hoist_u) / (fly_u - hoist_u), 0.0, 1.0);
	float cloth = along * (1.0 - smoothstep(
		cloth_bottom_v, cloth_bottom_v + cloth_bottom_feather_v, UV.y));
	float time = TIME + wind_phase;
	float gust = 1.0 + gust_strength * (0.6 * sin(time * 0.9) + 0.4 * sin(time * 2.3));
	float phase = along * waves_across * TAU - time * wave_speed;
	float ripple = sin(phase) + 0.35 * sin(phase * 2.1 + UV.y * 14.0);
	vec2 sample_uv = UV;
	sample_uv.y -= ripple * wave_height_uv * cloth * gust;
	// The free edge snaps in and out, so the cloth also seems to shorten as it folds.
	sample_uv.x += sin(phase * 1.4 + UV.y * 22.0) * flutter_width_uv * cloth * along * gust;
	vec4 texel = textureGrad(sprite_texture, sample_uv, dFdx(UV), dFdy(UV));
	float folds = 1.0 + cos(phase) * fold_shade * smoothstep(0.0, 0.25, cloth) * gust;
	ALBEDO = texel.rgb * COLOR.rgb * folds;
	ALPHA = texel.a * COLOR.a;
#ifdef SCENERY_FADE
	if (ALPHA < 0.5) discard;
	ALPHA *= scenery_opacity;
#else
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Compatibility keeps the mesh normal when vertex() rewrites MODELVIEW_MATRIX.
	NORMAL = vec3(0.0, 0.0, 1.0);
#endif
}
