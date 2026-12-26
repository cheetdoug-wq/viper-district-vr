shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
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
float hs(vec2 p) { return sin(p.x * 1.7 + TIME * 0.9) * sin(p.y * 1.3 - TIME * 0.7) + 0.5 * sin(p.x * 3.9 - TIME * 1.6 + p.y * 2.1); }
void fragment() {
	vec2 p = wp.xz; float h = hs(p), a = hs(p + vec2(0.1, 0.0)), b = hs(p + vec2(0.0, 0.1));
	vec3 n = normalize(vec3((h - a) * 1.1, 1.0, (h - b) * 1.1)), v = normalize(cam - wp);
	vec4 e, d;
	volume(wp + vec3(0.0, 0.5, 0.0), e, d);
	ALBEDO = fogged(lit(wp, n, v, color, 0.08, 0.0, e, d), wp, cam);
}
