shader_type spatial;
// Camera-facing foliage for MultiMesh rims: alpha-cut art whose top sways in the wind. Cards
// lean back with the camera for depth; their feet must stay at ground level, or the lean carries
// the lower part under the floor and the ground slices it.
// INSTANCE_CUSTOM.r is the sway phase, .g mirrors the art when above 0.5.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform float sway_meters = 0.12;
uniform float sway_speed = 1.3;

varying float mirrored;

void vertex() {
	vec3 scale = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(INV_VIEW_MATRIX[0].xyz) * scale.x, 0.0),
			vec4(normalize(INV_VIEW_MATRIX[1].xyz) * scale.y, 0.0),
			vec4(normalize(INV_VIEW_MATRIX[2].xyz) * scale.z, 0.0),
			MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float bend = smoothstep(0.2, 1.0, 1.0 - UV.y);
	VERTEX.x += sin(TIME * sway_speed + INSTANCE_CUSTOM.r * TAU) * sway_meters * bend;
	mirrored = INSTANCE_CUSTOM.g;
}

void fragment() {
	vec2 uv = vec2(mirrored > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec4 art = texture(albedo_texture, uv);
	ALBEDO = art.rgb * COLOR.rgb;
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
}
