shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, fog_disabled;

#define SCENERY_FADE
#define UPRIGHT_DEPTH
#include "res://world/objects/destructible_wind.gdshaderinc"
