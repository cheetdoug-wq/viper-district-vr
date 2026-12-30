shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, blend_add;
// A fire that never goes out: tongues of flame on a card that always turns to you.
// How big it is comes from the node's scale (x wide, y high, z how much it leans), so every fire shares one material.
varying flat float seed;
varying flat float tall;
float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float gust = length(MODEL_MATRIX[2].xyz) - 1.0;
	seed = fract(MODEL_MATRIX[3].x * 3.137 + MODEL_MATRIX[3].z * 7.713 + MODEL_MATRIX[3].y) * 9.0;
	tall = min(2.0, size.y / size.x);
	vec3 o = MODEL_MATRIX[3].xyz, to = CAMERA_POSITION_WORLD - o;
	to.y = 0.0;
	to = normalize(to + vec3(0.0001, 0.0, 0.0));
	vec3 s = vec3(to.z, 0.0, -to.x);
	float up = 0.5 + VERTEX.y;
	vec3 p = o + s * VERTEX.x * size.x + vec3(gust * up * up * size.y, up * size.y, 0.0) + to * 0.01 * seed;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.7 + seed * 7.3;
	vec2 q = vec2(u.x * 1.6 + seed * 5.0, u.y * 2.1 * tall - t * 1.6);
	float n = ns(q * 1.5) * 0.55 + ns(q * 3.3 + 7.0) * 0.30 + ns(q * 7.1 + 3.0) * 0.15;
	float x = u.x + (n - 0.5) * 0.9 * u.y;
	float body = 1.0 - abs(x) / (0.80 * sqrt(max(0.0, 1.0 - u.y)) * (0.55 + 0.45 * smoothstep(0.0, 0.2, u.y)) + 0.001);
	float f = clamp(body * 1.5 + (n - 0.55) * 2.4 - u.y * 0.85, 0.0, 1.0);
	f *= smoothstep(0.0, 0.05, u.y);
	vec3 c = mix(vec3(0.75, 0.07, 0.004), vec3(1.0, 0.36, 0.03), smoothstep(0.05, 0.45, f));
	c = mix(c, vec3(1.0, 0.80, 0.36), smoothstep(0.45, 0.95, f));
	ALBEDO = c * f * 1.25;
}
