shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/light.gdshaderinc"
// wet blood on any surface. custom: x picture 0-7, y birth, z seconds to spread, w how thick
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float now = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
varying vec2 at;
varying float grow;
varying float dry;
varying float thick;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	cam = CAMERA_POSITION_WORLD;
	float k = floor(INSTANCE_CUSTOM.x + 0.5), age = now - INSTANCE_CUSTOM.y;
	at = (clamp(UV, 0.008, 0.992) + vec2(mod(k, 4.0), floor(k / 4.0))) * vec2(0.25, 0.5);
	float g = clamp(age / max(INSTANCE_CUSTOM.z, 0.001), 0.0, 1.0);
	grow = 1.0 - (1.0 - g) * (1.0 - g);
	thick = INSTANCE_CUSTOM.w;
	dry = clamp((age - 8.0) / 50.0, 0.0, 1.0);
}
void fragment() {
	vec4 t = texture(tex, at);
	float a = t.a * smoothstep(t.g - 0.05, t.g + 0.01, grow * 1.06) * thick;
	if (a < 0.02) { discard; }
	vec3 gn = normalize(wn), v = normalize(cam - wp);
	// thickness makes the bead edges catch the light
	float hx = dFdx(t.r), hy = dFdy(t.r);
	vec3 px = dFdx(wp), py = dFdy(wp), r1 = cross(py, gn), r2 = cross(gn, px);
	float de = dot(px, r1);
	vec3 n = normalize(abs(de) * gn - sign(de) * (hx * r1 + hy * r2) * 0.0045);
	vec3 al = mix(vec3(0.30, 0.008, 0.008), vec3(0.115, 0.002, 0.003), smoothstep(0.25, 0.9, t.r));
	al = mix(al, vec3(0.055, 0.006, 0.004), dry * 0.75);
	vec4 e, d;
	volume(wp + gn * 0.12, e, d);
	d.w *= 0.7;
	ALBEDO = fogged(lit(wp, n, v, al, mix(0.24, 0.55, dry), 0.0, e, d), wp, cam);
	ALPHA = a * 0.97;
}
