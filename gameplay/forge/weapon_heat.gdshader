shader_type canvas_item;

// Metal straight from the fire: at full heat the art is a white-hot silhouette, then it cools
// through orange to its own colours.
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hot_color : source_color = vec4(1.0, 0.97, 0.84, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);

void fragment() {
	vec3 glow = mix(ember_color.rgb, hot_color.rgb, smoothstep(0.45, 1.0, heat));
	COLOR.rgb = mix(COLOR.rgb, glow, smoothstep(0.0, 0.7, heat));
}
