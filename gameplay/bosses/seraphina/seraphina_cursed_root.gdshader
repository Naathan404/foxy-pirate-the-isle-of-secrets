shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

// One frame of the root sheet: it sways, grows out of the ground and glows with venom.
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform vec2 frame_count = vec2(4.0, 2.0);
uniform float frame = 0.0;
uniform vec4 venom_color : source_color = vec4(0.62, 0.28, 1.0, 1.0);
uniform vec4 bark_tint : source_color = vec4(0.98, 0.84, 1.10, 1.0);
uniform float venom_strength : hint_range(0.0, 2.0) = 0.6;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float sway_meters : hint_range(0.0, 1.0) = 0.22;
uniform float sway_phase = 0.0;
// Height of the soil line in the frame. Everything below the rising edge is still buried.
uniform float buried : hint_range(0.0, 1.0) = 0.0;

varying float height;

void vertex() {
	height = 1.0 - UV.y;
	float bend = height * height;
	VERTEX.x += (sin(TIME * 2.3 + sway_phase) + 0.4 * sin(TIME * 5.1 + sway_phase * 1.7)) * sway_meters * bend;
	float scale_y = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(0.0, scale_y, 0.0, 0.0),
		vec4(normalize(cross(right, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 cell = vec2(mod(frame, frame_count.x), floor(frame / frame_count.x));
	vec4 tex = texture(sheet, (cell + UV) / frame_count);
	if (tex.a < 0.35 || height > 1.0 - buried) {
		discard;
	}
	float value = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 color = tex.rgb * bark_tint.rgb;
	// Venom rises through the lighter grain of the bark.
	float flow = 0.5 + 0.5 * sin(height * 16.0 - TIME * 5.5);
	float grain = smoothstep(0.30, 0.62, value);
	color += venom_color.rgb * grain * mix(0.20, 0.75, flow) * venom_strength;
	color += venom_color.rgb * (1.0 - smoothstep(0.0, 0.28, height)) * 0.35 * venom_strength;
	ALBEDO = mix(color, vec3(1.0), hit_flash);
}
