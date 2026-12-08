shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Soft camera-facing puffs for a MultiMesh. INSTANCE_CUSTOM: x = seed, y = clearing delay.

uniform sampler2D puff_noise : filter_linear_mipmap, repeat_enable;
uniform float clear_progress : hint_range(0.0, 1.0) = 0.0;
// World-space distance the bank travels while it clears.
uniform vec3 retreat = vec3(0.0);
uniform vec4 shadow_color : source_color = vec4(0.27, 0.31, 0.40, 1.0);
uniform vec4 light_color : source_color = vec4(0.68, 0.74, 0.80, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.94;

varying float seed;
varying float gone;
varying float world_height;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	// Front puffs leave first, so the road opens from the Cove outwards.
	gone = smoothstep(0.0, 1.0, clamp(clear_progress * 1.6 - INSTANCE_CUSTOM.y * 0.6, 0.0, 1.0));
	vec3 centre = MODEL_MATRIX[3].xyz + retreat * gone;
	centre += vec3(sin(TIME * 0.35 + seed) * 0.35, sin(TIME * 0.5 + seed * 2.0) * 0.1, 0.0);
	// Thinning puffs spread out and sink.
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz) * (1.0 + gone * 0.4),
			length(MODEL_MATRIX[1].xyz) * (1.0 - gone * 0.4));
	vec3 world = centre + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size.x
			+ INV_VIEW_MATRIX[1].xyz * VERTEX.y * size.y;
	world_height = world.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world;
}

void fragment() {
	vec2 drift = vec2(seed * 0.37 + TIME * 0.016, seed * 0.71 - TIME * 0.007);
	float grain = texture(puff_noise, UV * 0.6 + drift).r;
	float outline = length(UV * 2.0 - 1.0) + (grain - 0.5) * 0.9;
	float body = 1.0 - smoothstep(0.3, 1.0, outline);
	// Fading towards the ground hides where the cards cut through it.
	float grounded = smoothstep(0.0, 0.9, world_height);
	float torn = smoothstep(gone - 0.35, gone + 0.05, grain);
	ALBEDO = mix(shadow_color.rgb, light_color.rgb,
			clamp(grain * 1.1 - UV.y * 0.7 + 0.2, 0.0, 1.0));
	ALPHA = body * grounded * torn * (1.0 - gone) * opacity;
}
