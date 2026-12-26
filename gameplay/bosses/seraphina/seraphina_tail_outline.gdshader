shader_type spatial;
render_mode unshaded, cull_front;

#include "res://gameplay/bosses/seraphina/seraphina_body_shape.gdshaderinc"
#include "res://gameplay/bosses/seraphina/seraphina_crumble.gdshaderinc"

uniform vec4 outline_color : source_color = vec4(0.025, 0.035, 0.025, 1.0);
uniform float outline_width : hint_range(0.0, 0.12) = 0.07;

void vertex() {
	VERTEX += body_offset(NORMAL, UV.y, UV2.x, UV2.y) + NORMAL * outline_width;
}

void fragment() {
	if (crumble_burn(UV, UV2.x) > 0.0) {
		discard;
	}
	ALBEDO = outline_color.rgb;
}
