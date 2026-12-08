shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D sprite_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool billboard = false;
uniform bool unshaded = false;
uniform bool sort_at_foot = false;
uniform vec3 foot_local = vec3(0.0);
uniform float depth_offset_meters = 0.0;

varying vec3 foot_view;
varying vec3 upright_normal_view;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
			MODEL_MATRIX[3]
		);
	}
	foot_view = (VIEW_MATRIX * MODEL_MATRIX * vec4(foot_local, 1.0)).xyz;
	vec3 toward_camera = vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z);
	if (dot(toward_camera, toward_camera) < 1e-6) {
		toward_camera = vec3(0.0, 0.0, 1.0);
	}
	upright_normal_view = (VIEW_MATRIX * vec4(normalize(toward_camera), 0.0)).xyz;
	if (sort_at_foot) {
		// Screen-parallel actors must sort as whole cards, not intersect an upright plane.
		upright_normal_view = vec3(0.0, 0.0, 1.0);
	}
}

void fragment() {
	vec4 texel = texture(sprite_texture, UV) * COLOR;
	ALBEDO = unshaded ? vec3(0.0) : texel.rgb;
	EMISSION = unshaded ? texel.rgb : vec3(0.0);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL = vec3(0.0, 0.0, 1.0);

	// Use the selected depth plane through the feet: upright scenery or whole-card sorting.
	bool orthographic = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 ray_origin = orthographic ? vec3(VERTEX.xy, 0.0) : vec3(0.0);
	vec3 ray = orthographic ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	float facing = dot(ray, upright_normal_view);
	DEPTH = FRAGCOORD.z;
	if (abs(facing) > 1e-4) {
		float distance_along_ray = dot(foot_view - ray_origin, upright_normal_view) / facing;
		vec3 depth_position = ray_origin + ray * distance_along_ray;
		depth_position.z += depth_offset_meters;
		vec4 clip = PROJECTION_MATRIX * vec4(depth_position, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
		DEPTH = clip.z / clip.w;
#endif
	}
}
