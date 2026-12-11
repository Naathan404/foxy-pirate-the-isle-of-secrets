shader_type canvas_item;

#include "res://gameplay/croak/croak_hue.gdshaderinc"

void fragment() {
	COLOR.rgb = croak_recolor(COLOR.rgb);
}
