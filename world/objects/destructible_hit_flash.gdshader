shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform vec4 flash_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

// BaseMaterial3D.BillboardMode of the sprite underneath: 0 none, 1 faces the camera, 2 upright.
uniform int billboard = 1;

void vertex() {
	vec3 scale = vec3(
		length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)
	);
	if (billboard == 1) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * scale.x, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * scale.y, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * scale.z, 0.0),
			MODEL_MATRIX[3]
		);
	} else if (billboard == 2) {
		vec3 up = vec3(0.0, 1.0, 0.0);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(up, INV_VIEW_MATRIX[2].xyz)) * scale.x, 0.0),
			vec4(up * scale.y, 0.0),
			vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, up)) * scale.z, 0.0),
			MODEL_MATRIX[3]
		);
	}
}

void fragment() {
	ALBEDO = flash_color.rgb;
	ALPHA = texture(sprite_texture, UV).a * COLOR.a * flash_color.a * strength;
}
