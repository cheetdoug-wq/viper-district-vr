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
uniform vec4 shine = vec4(0.0); // how rough, how metallic, worn edges, sparkle; x is 0 when it stays as it came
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
	float neon = 0.0;
	if (paint.a > 0.0) {  // sprayed finish: keeps the wear and the shading of the part underneath
		float lu = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		vec3 pc = paint.rgb;
		if (paint2.a > 0.0) {
			vec3 q = op * 34.0;
			float s = 0.0;
			if (paint2.a < 1.5) {  // camouflage
				s = sin(q.x + sin(q.y * 1.9) * 1.5) * sin(q.y * 1.4 + sin(q.x * 1.3 + q.z) * 1.4) + 0.5 * sin(q.x * 2.7 + q.z * 1.9) * sin(q.y * 3.1 - q.x * 1.2);
				pc = mix(pc, paint2.rgb, smoothstep(0.02, 0.06, s));
				pc = mix(pc, (paint.rgb + paint2.rgb) * 0.42, smoothstep(0.02, 0.06, sin(q.x * 0.7 + 2.0) * sin(q.y * 1.1 + q.x * 0.5) - 0.32));
			} else if (paint2.a < 2.5) {  // stripes that taper to a point
				s = sin(q.x * 2.6 + sin(q.y * 2.1 + q.x * 0.4) * 1.1 + sin(q.y * 0.9 + 1.0) * 1.6) + 0.55 * sin(q.y * 1.7 + q.x * 0.6 + sign(op.z) * 0.6) - 0.25;
				pc = mix(pc, paint2.rgb, smoothstep(0.0, 0.10, s));
			} else if (paint2.a < 3.5) {  // square blocks
				vec3 b = floor(op * 260.0) / 260.0 * 34.0;
				s = sin(b.x + sin(b.y * 1.9) * 1.5) * sin(b.y * 1.4 + sin(b.x * 1.3 + b.z) * 1.4) + 0.5 * sin(b.x * 2.7 + b.z * 1.9) * sin(b.y * 3.1 - b.x * 1.2);
				pc = mix(pc, paint2.rgb, step(0.10, s));
				pc = mix(pc, (paint.rgb + paint2.rgb) * 0.5, step(0.38, sin(b.x * 0.7 + 2.0) * sin(b.y * 1.3 + b.x * 0.5)));
			} else if (paint2.a < 4.5) {  // woven carbon
				vec2 w = (abs(gn.y) > 0.75 ? op.xz : op.xy) * 420.0;
				float k = mod(floor(w.x) + floor(w.y) * 2.0, 4.0);
				pc = mix(paint2.rgb, pc, k < 2.0 ? 0.35 + 0.65 * abs(fract(w.x) - 0.5) * 2.0 : 0.25 * abs(fract(w.y) - 0.5) * 2.0);
				ro *= 0.55;
			} else if (paint2.a < 5.5) {  // honeycomb
				vec2 w = (abs(gn.y) > 0.75 ? op.xz : op.xy) * 120.0;
				vec2 h = vec2(1.0, 1.7320508), a = mod(w, h) - h * 0.5, b = mod(w - h * 0.5, h) - h * 0.5, g = dot(a, a) < dot(b, b) ? a : b;
				g = abs(g);
				pc = mix(pc, paint2.rgb, smoothstep(0.40, 0.45, max(dot(g, vec2(0.5, 0.8660254)), g.x)));
			} else if (paint2.a < 6.5) {  // splashes
				s = sin(q.x * 1.7 + sin(q.y * 2.9) * 1.8) * sin(q.y * 2.3 + sin(q.x * 2.1 + q.z) * 1.7) + 0.6 * sin(q.x * 5.1 + q.y * 3.3) * sin(q.y * 6.7 - q.x * 2.2) + 0.35 * sin(q.x * 15.0 + q.z * 9.0) * sin(q.y * 14.0 - q.x * 6.0);
				pc = mix(pc, paint2.rgb, smoothstep(0.62, 0.68, s));
			} else if (paint2.a > 7.5) {
				vec2 w = abs(gn.y) > 0.75 ? op.xz : op.xy;
				if (paint2.a < 8.5) {  // scales
					vec2 h = w * vec2(95.0, 120.0);
					h.y += 0.5 * mod(floor(h.x), 2.0);
					vec2 f = fract(h) - vec2(0.5, 0.0);
					float r = length(f * vec2(1.0, 0.85));
					pc = mix(paint.rgb * (0.45 + 1.1 * fract(h).y), paint2.rgb, smoothstep(0.42, 0.52, r) * (1.0 - smoothstep(0.60, 0.80, r)));
				} else if (paint2.a < 9.5) {  // flames licking back from the muzzle
					float x = op.x * 9.0;
					float f = sin(op.y * 95.0 + sin(op.x * 23.0) * 1.7) * 0.75 + 0.45 * sin(op.y * 210.0 + op.x * 40.0 + 1.0) + x * 0.9 - 0.7;
					pc = mix(pc, paint2.rgb, smoothstep(0.0, 0.10, f));
					pc = mix(pc, vec3(0.86, 0.52, 0.03), smoothstep(0.55, 0.75, f));
				} else if (paint2.a < 10.5) {  // height lines
					float f = sin(q.x * 0.9 + sin(q.y * 1.1) * 1.3) + sin(q.y * 1.3 + sin(q.x * 0.7 + 2.0) * 1.6);
					float g = abs(fract(f * 3.5) - 0.5);
					pc = mix(pc, paint2.rgb, 1.0 - smoothstep(0.05, 0.12, g));
				} else if (paint2.a < 11.5) {  // folded steel
					float f = sin(q.x * 1.1 + sin(q.y * 1.7) * 1.4) * 1.8 + q.y * 1.5 + sin(q.x * 3.1 + q.y * 2.0) * 0.4;
					pc = mix(pc, paint2.rgb, smoothstep(0.35, 0.65, abs(fract(f * 1.6) - 0.5) * 2.0));
				} else if (paint2.a < 12.5) {  // scrollwork
					vec2 c0 = floor(w * 48.0), f = fract(w * 48.0) - 0.5;
					float r = length(f), a = atan(f.y, f.x) * (mod(c0.x + c0.y, 2.0) < 0.5 ? 1.0 : -1.0);
					float g = abs(fract(r * 3.6 - a / 6.2831853) - 0.5);
					pc = mix(pc, paint2.rgb, (1.0 - smoothstep(0.10, 0.17, g)) * step(r, 0.5));
				} else if (paint2.a < 13.5) {  // hard-edged shards
					vec2 u = w * vec2(19.0, 27.0);
					vec2 t0 = floor(u), f = fract(u);
					float a = fract(sin(dot(t0, vec2(12.9898, 78.233))) * 43758.5453), k = a < 0.5 ? step(f.x * 1.2, f.y) : step(f.x + f.y, 1.0);
					float h = fract(a * 7.13 + k * 0.47);
					pc = h < 0.36 ? paint2.rgb : h < 0.62 ? (paint.rgb + paint2.rgb) * 0.33 : pc;
				} else if (paint2.a < 14.5) {  // a glowing grid
					vec2 f = abs(fract(w * 62.0) - 0.5);
					float g = smoothstep(0.43, 0.49, max(f.x, f.y));
					pc = mix(pc, paint2.rgb, g);
					neon = g;
				} else if (paint2.a < 15.5) {  // colours of hot steel
					float f = 0.5 + 0.5 * sin(op.x * 24.0 + sin(op.y * 40.0) * 0.6);
					pc = mix(pc, paint2.rgb, f * f);
					pc = mix(pc, vec3(0.32, 0.03, 0.26), smoothstep(0.25, 0.5, f) * (1.0 - smoothstep(0.5, 0.75, f)) * 0.8);
				} else if (paint2.a < 16.5) {
					vec2 f = floor(w * 72.0);
					pc = mod(f.x + f.y, 2.0) < 0.5 ? pc : paint2.rgb;
				} else if (paint2.a < 17.5) {  // slanted stripes
					pc = fract((w.x + w.y) * 24.0) < 0.5 ? pc : paint2.rgb;
				} else {  // wood
					float f = sin(w.x * 14.0 + sin(w.y * 90.0) * 0.5) * 2.0 + w.y * 160.0 + sin(w.x * 60.0) * 0.35;
					pc = mix(pc, paint2.rgb, smoothstep(0.2, 0.9, abs(fract(f * 0.7) - 0.5) * 2.0) * 0.85);
				}
			} else {  // clouds and stars
				s = 0.5 + 0.5 * sin(q.x * 0.8 + sin(q.y * 1.3) * 1.6 + sin(q.z * 2.0));
				pc = mix(pc, paint2.rgb, s * s) * (0.35 + 0.9 * (0.5 + 0.5 * sin(q.y * 1.9 + sin(q.x * 1.1) * 2.0)));
				vec2 w = op.xy * 480.0;
				float h = fract(sin(dot(floor(w), vec2(12.9898, 78.233))) * 43758.5453);
				pc += vec3(0.9) * step(0.975, h) * smoothstep(0.5, 0.1, length(fract(w) - 0.5));
			}
		}
		al = mix(al, pc * (0.72 + min(lu * 5.0, 0.75)), 0.94);
		m.w = mix(m.w, paint.r > 0.55 && paint.b < 0.1 ? 0.9 : 0.12, 0.85);
		ro = clamp(ro + 0.05, 0.3, 0.8);
	}
	if (shine.x > 0.0) {
		ro = clamp(shine.x + (m.z - 0.5) * 0.25, 0.05, 0.95);
		m.w = clamp(shine.y, 0.0, 1.0);
		if (shine.z > 0.0) {  // paint gone where hands and holsters rub
			vec3 q = op * 60.0;
			float s = sin(q.x * 1.3 + sin(q.y * 2.3) * 1.6) * sin(q.y * 1.9 + sin(q.x * 1.7 + q.z * 2.0) * 1.3) + 0.5 * sin(q.x * 7.0 + q.y * 5.0) * sin(q.y * 11.0 - q.x * 3.0) + 0.30 * sin(q.x * 23.0 + q.z * 9.0) * sin(q.y * 29.0);
			float k = smoothstep(0.62, 0.72, s) * shine.z;
			al = mix(al, vec3(0.30, 0.29, 0.28) * (0.7 + 0.5 * m.z), k);
			m.w = mix(m.w, 0.9, k);
			ro = mix(ro, 0.42, k);
		}
		if (shine.w > 0.0) {
			vec2 w = op.xy * 900.0 + op.z * 300.0;
			float h = fract(sin(dot(floor(w), vec2(12.9898, 78.233))) * 43758.5453);
			neon += step(0.955, h) * smoothstep(0.55, 1.0, sin(h * 900.0 + dot(v, vec3(31.0, 47.0, 23.0)))) * shine.w;
		}
	}
	vec3 o = lit(wp, n, v, al, ro, m.w, e, d) + c.rgb * glow + (neon > 0.0 ? neon * (paint2.a > 13.5 && paint2.a < 14.5 ? paint2.rgb * 0.8 : vec3(0.7)) : vec3(0.0));
	ALBEDO = fogged(o, wp, cam);
}
