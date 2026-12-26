shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "res://shaders/light.gdshaderinc"
uniform float lift = 0.34;
uniform vec3 tint = vec3(1.0);
uniform float gk = 1.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
varying vec4 vc;
varying vec2 rm;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
	vc = COLOR;
	rm = UV;
}
void fragment() {
	vec3 color = vc.rgb * vc.rgb * tint;
	float glow = vc.a * 8.0 * gk;
	vec3 gn = normalize(FRONT_FACING ? wn : -wn), v = normalize(cam - wp);
	vec4 e, d;
	volume(wp + gn * lift, e, d);
	vec3 o = lit(wp, gn, v, color * (glow > 0.01 ? 0.2 : 1.0), rm.x, rm.y, e, d) + color * glow;
	ALBEDO = fogged(o, wp, cam);
}
