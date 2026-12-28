shader_type sky;
// Real clouds and a drawn skyline, both coloured by the map: the pictures only hold light and distance.
global uniform vec3 g_sky;
global uniform vec3 g_low;
global uniform vec4 g_fog;
uniform float city = 1.0;  // 0 = nothing on the horizon
uniform vec3 moon = vec3(0.4, 0.6, 0.3);
uniform vec3 moon_c = vec3(0.6, 0.7, 1.0);
uniform sampler2D pano : filter_linear_mipmap, repeat_enable;  // r lit windows, g daylight on it, b haze (1 = open sky)
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec2 span = vec2(-6.0, 24.0);  // degrees the skyline picture covers
uniform float turn = 0.0;
uniform float night = 0.5;
uniform float deep = 1.0;
uniform vec3 land = vec3(1.0);
void sky() {
	vec3 d = EYEDIR;
	float el = asin(clamp(d.y, -1.0, 1.0)), u = atan(d.x, -d.z) / TAU + 0.5 + turn;
	vec3 fog = g_fog.rgb * 1.2, open = mix(g_low, g_sky, smoothstep(-0.05, 0.6, d.y));
	vec3 r = d.y > -0.02 ? textureLod(clouds, vec2(u, 1.0 - max(el, 0.0) / (PI * 0.5)), 0.0).rgb * 2.0 : vec3(1.0);
	r = mix(vec3(1.0), r, smoothstep(-0.02, 0.10, d.y));
	vec3 c = mix(fog, open, smoothstep(-0.06, 0.13, d.y)) * r * deep;
	vec3 m = normalize(moon);
	float md = dot(d, m);
	c += moon_c * (smoothstep(0.9993, 0.9996, md) * 1.2 * night + pow(max(md, 0.0), 60.0) * 0.10);
	float v = (degrees(el) - span.x) / (span.y - span.x);
	if (city > 0.0 && v < 1.0) {
		vec3 q = v > 0.0 ? textureLod(pano, vec2(u, 1.0 - v), 0.0).rgb : vec3(0.0, 0.5, 0.8);
		float solid = 1.0 - smoothstep(0.82, 0.98, q.b), hz = clamp(q.b / 0.8, 0.0, 1.0);
		vec3 air = mix(fog, mix(g_low, g_sky, 0.12), 0.42) * mix(1.0, deep, 0.7);
		vec3 b = (g_low * 0.55 + g_sky * 0.45) * land * q.g * q.g * 0.62 * mix(1.0, deep, 0.8);
		b = mix(b, air, hz) + vec3(1.0, 0.70, 0.36) * q.r * q.r * (0.25 + 0.95 * night) * (1.0 - hz * 0.7);
		b = mix(g_fog.rgb, b, smoothstep(-3.5, 0.6, degrees(el) + (span.x < -20.0 ? 26.0 : 0.0)));  // the ground melts into the fog of the map
		c = mix(c, b, solid);
	}
	if (g_fog.w < 0.0) {
		float g = 1.0 - exp(-dot(c, vec3(0.32, 0.50, 0.18)) * 4.0);
		c = vec3(0.16, 0.62, 0.24) * g * g + vec3(0.008, 0.10, 0.022) * g;
	}
	COLOR = c;
}
