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
// crossing swells pushed about by a slower one, so no grid shows from the air
float hs(vec2 p) {
	p += vec2(sin(p.y * 0.21 + TIME * 0.17), sin(p.x * 0.17 - TIME * 0.13)) * 2.6;
	return sin(dot(p, vec2(1.61, 0.53)) + TIME * 0.9) * 0.55 + sin(dot(p, vec2(-0.72, 1.37)) - TIME * 0.7) * 0.5 + 0.35 * sin(dot(p, vec2(2.9, -2.3)) - TIME * 1.6);
}
void fragment() {
	vec2 p = wp.xz; float h = hs(p), a = hs(p + vec2(0.1, 0.0)), b = hs(p + vec2(0.0, 0.1));
	vec3 v = cam - wp;
	float k = 1.1 / (1.0 + length(v) * 0.05);  // far waves melt together
	v = normalize(v);
	vec3 n = normalize(vec3((h - a) * k, 1.0, (h - b) * k));
	vec4 e, d;
	volume(wp + vec3(0.0, 0.5, 0.0), e, d);
	ALBEDO = fogged(lit(wp, n, v, color, 0.08, 0.0, e, d), wp, cam);
}
