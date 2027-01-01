shader_type spatial;
render_mode unshaded, depth_draw_always, blend_mix, cull_disabled;
// The body while its soul takes it or gives it back: ghost fire eats it away from the lantern
// outwards, with a glowing rim, and leaves nothing but the flame. Decodes the artwork like
// SpineSprite3D's own material. Every layer burns at the same place, so none shows through.

uniform sampler2D spine_texture : repeat_disable;
uniform bool spine_premultiplied_alpha = false;
uniform bool spine_camera_relative_depth = true;
uniform float spine_alpha_cutoff = 0.001;
// Spine copies these once, when the material is put on. What changes every frame, how far the
// fire has come, arrives in the green of the dark colour instead; its red is the hit flash.
// Where the fire starts, in the space of the skeleton, and how far it gets in the end.
uniform vec3 soul_position;
uniform float burn_meters = 2.9;
// Size of the body, so that the elite burns in the same pattern.
uniform float body_scale = 1.0;
uniform vec3 core_color : source_color = vec3(0.90, 1.0, 0.92);
uniform vec3 fire_color : source_color = vec3(0.22, 0.95, 0.70);
uniform vec3 char_color : source_color = vec3(0.02, 0.16, 0.15);

varying vec4 spine_light_color;
varying vec3 spine_dark_color;
varying float burnt_meters;
varying vec2 soul_view;

vec3 to_linear(vec3 color) {
	return mix(pow((color + vec3(0.055)) / 1.055, vec3(2.4)), color / 12.92,
		lessThanEqual(color, vec3(0.04045)));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	if (spine_camera_relative_depth
		&& dot(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz, MODEL_NORMAL_MATRIX[2]) < 0.0) {
		VERTEX.z = -VERTEX.z;
	}
	spine_light_color = CUSTOM0;
	spine_dark_color = vec3(CUSTOM1.r);
	burnt_meters = CUSTOM1.g * burn_meters;
	soul_view = (MODELVIEW_MATRIX * vec4(soul_position, 1.0)).xy;
	if (!OUTPUT_IS_SRGB) {
		spine_light_color.rgb = to_linear(spine_light_color.rgb);
		spine_dark_color = to_linear(spine_dark_color);
	}
}

void fragment() {
	vec4 tex = texture(spine_texture, UV);
	if (spine_premultiplied_alpha) {
		tex.rgb = tex.a > 0.000001 ? tex.rgb / tex.a : vec3(0.0);
	}
	if (!OUTPUT_IS_SRGB) tex.rgb = to_linear(tex.rgb);
	vec3 color = tex.rgb * spine_light_color.rgb + (vec3(1.0) - tex.rgb) * spine_dark_color;
	ALPHA = tex.a * spine_light_color.a;
	if (ALPHA <= 0.0 || ALPHA < spine_alpha_cutoff) discard;

	// Measured on the screen plane: the same for every layer of the artwork.
	vec2 at = (VERTEX.xy - soul_view) / body_scale;
	// Tongues that lick upwards, and a finer ragged edge.
	float ragged = noise(vec2(at.x * 4.5, at.y * 2.6 - TIME * 2.4)) * 0.62
			+ noise(at * 13.0 + vec2(0.0, -TIME * 3.0)) * 0.22;
	// Fire climbs faster than it sinks.
	float away = length(vec2(at.x, at.y * (at.y > 0.0 ? 0.8 : 1.15)));
	float left = away + ragged * 0.55 - burnt_meters;
	if (left < 0.0) discard;
	float lit = smoothstep(0.0, 0.05, burnt_meters);
	color = mix(color, char_color, lit * (1.0 - smoothstep(0.10, 0.42, left)) * 0.8);
	color = mix(color, fire_color, lit * (1.0 - smoothstep(0.05, 0.13, left)));
	color = mix(color, core_color, lit * (1.0 - smoothstep(0.015, 0.055, left)));
	ALBEDO = color;
}
