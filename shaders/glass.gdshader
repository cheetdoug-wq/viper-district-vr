shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/light.gdshaderinc"
uniform vec3 color = vec3(0.5);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float glow = 0.0;
uniform float alpha = 1.0;
uniform float lift = 0.34;

varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
}
void fragment() {
	vec3 gn = normalize(FRONT_FACING ? wn : -wn), v = normalize(cam - wp);
	vec4 e, d;
	volume(wp + gn * lift, e, d);
	vec3 o = lit(wp, gn, v, color * (glow > 0.0 ? 0.2 : 1.0), rough, metal, e, d) + color * glow;
	float fr = pow(1.0 - abs(dot(gn, v)), 4.0);
	ALBEDO = fogged(o, wp, cam);
	ALPHA = clamp(alpha + fr * 0.6, 0.0, 1.0);
}
