shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/light.gdshaderinc"
uniform sampler2D tex_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float nk = 1.0;
uniform float wet = 0.0;
uniform float lift = 0.34;
uniform float glow = 0.0;
global uniform float g_wet;

varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
}
void fragment() {
	vec4 c = texture(tex_c, UV);
	// a sign seen from behind would read backwards: hide that side
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	vec3 side = cross(dFdx(wp), dFdy(wp)) * sign(ux.x * uy.y - ux.y * uy.x);
	if (c.a < 0.03 || dot(side, wp - cam) < 0.0) { discard; }
	vec4 m = texture(tex_n, UV);
	vec3 gn = normalize(FRONT_FACING ? wn : -wn);
	vec3 n = bump(gn, wp, UV, m.xy, nk), v = normalize(cam - wp), al = c.rgb * tint;
	vec4 e, d;
	volume(wp + gn * lift, e, d);
	float ro = m.z, up = wet * g_wet * smoothstep(0.8, 0.97, gn.y) * smoothstep(0.25, 0.6, e.a);
	if (up > 0.0) {
		float w = sin(wp.x * 0.61 + sin(wp.z * 0.43) * 1.7) * sin(wp.z * 0.53 + sin(wp.x * 0.37) * 1.9) + 0.35 * sin(wp.x * 2.3 + wp.z * 1.7) * sin(wp.z * 2.9 - wp.x * 1.1);
		float pd = smoothstep(0.15, 0.45, w) * up;
		ro = mix(ro * mix(1.0, 0.62, up), 0.05, pd);
		al *= mix(1.0, 0.62, up * 0.7 + pd * 0.3);
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0), pd * 0.93));
	}
	vec3 o = lit(wp, n, v, al, ro, m.w, e, d) + c.rgb * glow;
	ALBEDO = fogged(o, wp, cam);
	ALPHA = c.a;
}
