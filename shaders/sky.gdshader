shader_type sky;
render_mode use_half_res_pass;
global uniform vec3 g_sky;
global uniform vec3 g_low;
global uniform vec4 g_fog;
uniform float city = 1.0;
uniform vec3 moon = vec3(0.4, 0.6, 0.3);
uniform vec3 moon_c = vec3(0.6, 0.7, 1.0);
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(g_low, g_sky, smoothstep(-0.05, 0.6, d.y));
	c = mix(g_fog.rgb * 1.2, c, smoothstep(-0.02, 0.16, d.y));
	vec3 m = normalize(moon);
	float md = dot(d, m);
	c += moon_c * (smoothstep(0.9993, 0.9996, md) * 1.2 + pow(max(md, 0.0), 60.0) * 0.12);
	vec2 g = vec2(atan(d.x, d.z) * 60.0, d.y * 90.0);
	vec2 s = floor(g * 2.0);
	c += vec3(0.7, 0.8, 1.0) * step(0.9965, h1(s)) * smoothstep(0.5, 0.1, length(fract(g * 2.0) - 0.5)) * smoothstep(0.25, 0.6, d.y) * 0.5 * (1.0 - smoothstep(0.25, 0.55, g_sky.r + g_low.r * 0.4));
	if (city > 0.0 && d.y < 0.3) {
		for (int k = 0; k < 2; k++) {
			float a = atan(d.x, d.z) * (k == 0 ? 14.0 : 9.0) + float(k) * 3.7, i = floor(a), h = 0.03 + (k == 0 ? 0.13 : 0.2) * h1(vec2(i, float(k) + 5.0));
			float y = d.y / max(0.2, length(d.xz));
			if (y < h && y > -0.05) {
				vec3 b = mix(g_fog.rgb, g_low, 0.25) * (k == 0 ? 0.75 : 0.45);
				vec2 w = vec2(fract(a) * 6.0, y * 90.0);
				float on = step(0.72, h1(floor(w) + i * 7.0)) * step(0.25, fract(w.x)) * step(0.35, fract(w.y));
				b += mix(vec3(1.0, 0.72, 0.38), vec3(0.6, 0.8, 1.0), h1(vec2(i, 9.0)) * 0.5) * on * 0.35;
				c = b;
			}
		}
	}
	COLOR = c;
}
