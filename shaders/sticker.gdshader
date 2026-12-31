shader_type spatial;
// stickers and engraving on a gun: a thin layer that takes the light of the room
render_mode unshaded, shadows_disabled, fog_disabled, cull_back, depth_draw_never, blend_mix;
#include "res://shaders/light.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float lift = 0.34;
varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
void vertex() {
	UV = uv.xy + UV * uv.zw;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec3 gn = normalize(wn), v = normalize(cam - wp);
	vec4 e, d;
	volume(wp + gn * lift, e, d);
	ALBEDO = fogged(lit(wp, gn, v, c.rgb, 0.5, 0.0, e, d), wp, cam);
	ALPHA = c.a;
}
