shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "res://shaders/light.gdshaderinc"
uniform sampler2D tex_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float nk = 1.0;
uniform float uvk = 1.0;
uniform float mean = 0.0;
uniform float wet = 0.0;
uniform float lift = 0.34;
uniform float glow = 0.0;
uniform float gore = 0.0;
uniform vec4 paint = vec4(0.0);
uniform vec4 paint2 = vec4(0.0);
global uniform float g_wet;

varying vec3 wp;
varying vec3 op;
varying vec3 wn;
varying vec3 cam;
void vertex() {
	UV *= uvk;
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
}
void fragment() {
	vec4 c = texture(tex_c, UV);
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
	if (gore > 0.0) {
		vec3 q = op * 95.0;
		float s = sin(q.x + sin(q.y * 1.7) * 1.3) * sin(q.y * 1.3 + sin(q.z * 1.9) * 1.1) + 0.6 * sin(q.x * 3.1 + q.z * 2.3) * sin(q.y * 3.7 - q.x * 1.1) + 0.35 * sin(q.x * 9.0 + q.y * 5.0) * sin(q.y * 8.0 + q.z * 9.0);
		float b = smoothstep(1.35 - gore * 1.1, 1.5 - gore * 1.1, s);
		al = mix(al, vec3(0.14, 0.003, 0.004), b * 0.95);
		ro = mix(ro, 0.14, b);
		m.w *= 1.0 - b;
	}
	if (paint.a > 0.0) {  // sprayed finish: keeps the wear and the shading of the part underneath
		float lu = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		vec3 pc = paint.rgb;
		if (paint2.a > 0.0) {
			vec3 q = op * 34.0;
			float s = sin(q.x + sin(q.y * 1.9) * 1.5) * sin(q.y * 1.4 + sin(q.x * 1.3 + q.z) * 1.4) + 0.5 * sin(q.x * 2.7 + q.z * 1.9) * sin(q.y * 3.1 - q.x * 1.2);
			pc = mix(pc, paint2.rgb, smoothstep(0.02, 0.06, s));
			pc = mix(pc, (paint.rgb + paint2.rgb) * 0.42, smoothstep(0.02, 0.06, sin(q.x * 0.7 + 2.0) * sin(q.y * 1.1 + q.x * 0.5) - 0.32));
		}
		al = mix(al, pc * (0.72 + min(lu * 5.0, 0.75)), 0.94);
		m.w = mix(m.w, paint.r > 0.55 && paint.b < 0.1 ? 0.9 : 0.12, 0.85);
		ro = clamp(ro + 0.05, 0.3, 0.8);
	}
	vec3 o = lit(wp, n, v, al, ro, m.w, e, d) + c.rgb * glow;
	ALBEDO = fogged(o, wp, cam);
}
