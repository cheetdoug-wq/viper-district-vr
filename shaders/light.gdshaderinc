// Baked light volume + sky + muzzle flash + flashlight + police lights, all in one cheap pass.
uniform highp sampler3D vol_a : filter_linear, repeat_disable;
uniform highp sampler3D vol_b : filter_linear, repeat_disable;
uniform vec3 vol_o = vec3(0.0);
uniform vec3 vol_s = vec3(1.0);
uniform float vol_k = 1.0;
uniform vec3 vol_sd = vec3(0.0, 1.0, 0.0);  // sunlight past the edge of the baked light
uniform vec3 vol_sc = vec3(0.0);
global uniform vec4 g_flash;
global uniform vec4 g_torch_p;
global uniform vec4 g_torch_d;
global uniform vec3 g_sky;
global uniform vec3 g_low;
global uniform vec4 g_fog;
global uniform vec4 g_siren;
global uniform float g_power;

vec3 sky_at(vec3 d) { return mix(g_low, g_sky, smoothstep(-0.25, 0.75, d.y)); }

// e.rgb light arriving, e.a how much sky is seen; d.xyz main direction, d.w how directional
void volume(vec3 p, out vec4 e, out vec4 d) {
	vec3 u = (p - vol_o) * vol_s;
	vec4 a = textureLod(vol_a, u, 0.0), b = textureLod(vol_b, u, 0.0);
	vec3 o = max(vec3(0.0), max(-u, u - 1.0));
	float away = clamp((o.x + o.y + o.z) * 9.0, 0.0, 1.0);
	e = vec4(mix(a.rgb * a.rgb * vol_k, vol_sc, away) * g_power, mix(a.a, 1.0, away));
	vec3 q = mix(b.xyz * 2.0 - 1.0, vol_sd, away);
	float l = min(1.0, length(q));
	d = l > 0.02 ? vec4(q / l, l) : vec4(0.0, 1.0, 0.0, 0.0);
}

vec3 extra(vec3 p, vec3 n) {
	vec3 f = g_flash.xyz - p;
	float f2 = dot(f, f);
	vec3 r = vec3(1.0, 0.68, 0.36) * g_flash.w * max(0.0, dot(n, f) * 0.8 / sqrt(f2 + 0.001) + 0.2) / (f2 + 0.6);
	if (g_torch_p.w > 0.0) {
		vec3 t = g_torch_p.xyz - p;
		float t2 = dot(t, t);
		t *= inversesqrt(t2 + 0.0001);
		float c = dot(-t, g_torch_d.xyz);
		r += vec3(1.0, 0.96, 0.88) * g_torch_p.w * (smoothstep(0.86, 0.985, c) + 0.10 * smoothstep(0.6, 0.9, c)) * max(0.0, dot(n, t) * 0.9 + 0.1) / (1.0 + t2 * 0.045);
	}
	if (abs(g_siren.w) > 0.0) {
		vec3 s = g_siren.xyz - p;
		float s2 = dot(s, s);
		r += (g_siren.w > 0.0 ? vec3(1.0, 0.05, 0.04) : vec3(0.05, 0.16, 1.0)) * abs(g_siren.w) * max(0.0, dot(n, s) / sqrt(s2 + 0.01) * 0.6 + 0.4) / (s2 + 6.0);
	}
	return r;
}

vec3 lit(vec3 p, vec3 n, vec3 v, vec3 alb, float ro, float me, vec4 e, vec4 d) {
	float di = mix(0.5, max(0.0, dot(n, d.xyz) * 0.70 + 0.30) * 1.55, d.w);
	vec3 ex = extra(p, n);
	vec3 irr = e.rgb * di + sky_at(n) * e.a * (0.85 + 0.45 * n.y) + vec3(0.030, 0.031, 0.040) + vec3(0.045, 0.055, 0.080) * e.a + ex;
	vec3 rd = reflect(-v, n);
	float nv = max(0.001, dot(n, v));
	vec3 rad = e.rgb * (0.40 + 0.9 * pow(max(0.0, dot(rd, d.xyz)), 3.0) * d.w) + sky_at(rd) * e.a * 0.9 + vec3(0.012) + ex * 0.6;
	vec4 r = ro * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a4 = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
	vec2 ab = vec2(-1.04, 1.04) * a4 + r.zw;
	vec3 f0 = mix(vec3(0.04), alb, me);
	vec3 h = normalize(v + d.xyz);
	float a2 = ro * ro * ro * ro + 0.002, nh = max(0.0, dot(n, h)), q = nh * nh * (a2 - 1.0) + 1.0;
	vec3 sp = f0 * e.rgb * d.w * max(0.0, dot(n, d.xyz)) * min(a2 / (q * q) * 0.35, 5.0);
	return alb * (1.0 - me) * irr + rad * (f0 * ab.x + ab.y) + sp;
}

vec3 fogged(vec3 c, vec3 p, vec3 cam) {
	float l = distance(p, cam);
	float k = 1.0 - exp(-l * l * g_fog.w * g_fog.w);
	// bright spots roll off softly instead of clipping to white
	if (g_fog.w < 0.0) {  // night vision: everything there is, turned up, in green
		float g = dot(mix(c, g_fog.rgb * 0.6, k * 0.7), vec3(0.32, 0.50, 0.18));
		g = 1.0 - exp(-(g + 0.004) * 5.0);
		return vec3(0.16, 0.62, 0.24) * g * g + vec3(0.008, 0.10, 0.022) * g;
	}
	c = min(c, 0.45 + 0.50 * (1.0 - exp(-max(c - 0.45, 0.0) / 0.95)));
	return mix(c, g_fog.rgb, k);
}

vec3 bump(vec3 n, vec3 p, vec2 uv, vec2 m, float k) {
	vec3 dx = dFdx(p), dy = dFdy(p);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	vec3 a = cross(dy, n), b = cross(n, dx);
	vec3 t = a * ux.x + b * uy.x, s = a * ux.y + b * uy.y;
	float l = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20));
	vec2 q = (m * 2.0 - 1.0) * k;
	return normalize(n * sqrt(max(0.05, 1.0 - dot(q, q))) + (t * q.x - s * q.y) * l);
}
