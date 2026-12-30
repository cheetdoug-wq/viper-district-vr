shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/light.gdshaderinc"
// Rain and snow around the head. Every drop works out for itself where it is, and stays out from under roofs.
uniform vec3 at = vec3(0.0);
uniform vec3 box = vec3(18.0, 11.0, 18.0);
uniform vec3 fall = vec3(0.0, -9.0, 0.0);
uniform vec3 went = vec3(0.0);  // how far everything has fallen, kept small
uniform float now = 0.0;
uniform int kind = 0;  // 0 rain, 1 snow, 2 splashes
uniform vec2 size = vec2(0.004, 0.42);
uniform vec3 col = vec3(0.8);
uniform float dense = 0.4;
uniform highp sampler2D roof : filter_nearest, repeat_disable;
uniform vec2 org = vec2(0.0);
uniform vec2 span = vec2(1.0);
varying float k;
varying vec3 li;
vec3 rnd(uint i) {
	uvec3 q = uvec3(i * 1597334673u, i * 3812015801u, i * 2798796415u);
	q ^= q >> 15u; q *= 2246822519u; q ^= q >> 13u;
	return vec3(q & uvec3(65535u)) / 65535.0;
}
void vertex() {
	uint id = uint(INSTANCE_ID);
	vec3 r = rnd(id + 7u), q;
	vec3 h = box * 0.5;
	k = 1.0;
	if (kind == 2) {
		float t = now * 2.6 + r.y * 17.0, cy = floor(t), f = t - cy;
		vec3 c = rnd(id * 131u + uint(cy) * 977u);
		q = vec3(mod(c.x * box.x - at.x + h.x, box.x) + at.x - h.x, 0.0, mod(c.z * box.z - at.z + h.z, box.z) + at.z - h.z);
		q.y = textureLod(roof, (q.xz - org) / span, 0.0).r + 0.015;
		k = (1.0 - f) * step(abs(q.y - at.y), 6.0);
		q += vec3(VERTEX.x, 0.0, VERTEX.y) * size.x * (0.25 + f);
	} else {
		q = r * box + went * (0.85 + 0.3 * fract(r.x * 7.0 + r.z * 5.0));
		if (kind == 1) { q += vec3(sin(now * 1.1 + r.x * 40.0), 0.0, cos(now * 0.9 + r.z * 40.0)) * 0.22; }
		q = mod(q - at + h, box) + at - h;
		vec3 d = q - at;
		vec2 e = 1.0 - abs(d.xz) / h.xz;
		k = smoothstep(0.0, 0.25, min(e.x, e.y)) * smoothstep(0.35, 0.9, length(d));
		if (q.y < textureLod(roof, (q.xz - org) / span, 0.0).r) { k = 0.0; }
		vec3 up = kind == 0 ? -normalize(fall) : normalize(vec3(0.02, 1.0, 0.03)), to = normalize(at - q);
		vec3 s = normalize(cross(up, to));
		if (kind == 1) { up = cross(to, s); }
		q += s * VERTEX.x * size.x * (0.7 + 0.6 * r.y) + up * VERTEX.y * size.y * (0.7 + 0.6 * r.y);
	}
	vec4 e_, d_;
	volume(q, e_, d_);
	li = e_.rgb * 0.9 + sky_at(vec3(0.0, 0.5, 0.0)) * (0.10 + 0.5 * e_.a) + extra(q, vec3(0.0, 1.0, 0.0)) * 0.7;
	POSITION = k > 0.004 ? PROJECTION_MATRIX * (VIEW_MATRIX * vec4(q, 1.0)) : vec4(2.0, 2.0, 2.0, 0.0);
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float a = kind == 0 ? (1.0 - abs(u.x)) * (1.0 - u.y * u.y) : kind == 1 ? smoothstep(1.0, 0.25, length(u)) : smoothstep(1.0, 0.82, length(u)) * smoothstep(0.45, 0.85, length(u));
	ALBEDO = 1.0 - exp(-li * col * 1.6);
	ALPHA = a * k * dense;
}
