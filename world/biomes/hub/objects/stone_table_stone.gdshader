shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D stone_texture : source_color, repeat_enable;
uniform vec4 stone_tint : source_color = vec4(0.96, 0.95, 0.93, 1.0);
uniform float texture_blend = 1.0;
uniform float texture_repeat_x = 4.0;
uniform vec4 bottom_edge_color : source_color = vec4(0.1882, 0.1725, 0.1569, 1.0);
uniform float bottom_edge_y = -100.0;
uniform float bottom_edge_width = 0.12;

varying float local_height;


void vertex() {
	local_height = VERTEX.y;
}


void fragment() {
	vec2 scaled_uv = vec2(UV.x * texture_repeat_x, UV.y);
	vec3 painted_stone = texture(stone_texture, scaled_uv).rgb;
	vec3 stone_color = mix(stone_tint.rgb, painted_stone, texture_blend);
	float bottom_edge = 1.0 - smoothstep(
		bottom_edge_width * 0.18,
		bottom_edge_width,
		local_height - bottom_edge_y
	);
	ALBEDO = mix(stone_color, bottom_edge_color.rgb, bottom_edge);
	ROUGHNESS = 0.94;
}
