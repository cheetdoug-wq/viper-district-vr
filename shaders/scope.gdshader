shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// a working telescopic sight: the picture comes from a second small camera, the reticle is always on the bore
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform float on = 0.0;
uniform float r = 0.0165;
varying vec3 p;
varying vec3 c;
void vertex() {
	p = VERTEX;
	c = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec2 q = p.xy / r;
	float e = length(q);
	if (e > 1.0) { discard; }
	vec3 d = p - c;
	vec2 a = d.xy / max(-d.z, 0.001) / (r / 0.10);
	a = mix(q, a, 0.35);
	float m = length(a);
	vec3 far = texture(view, vec2(0.5 + a.x * 0.5, 0.5 - a.y * 0.5)).rgb;
	float w = fwidth(a.x) + 0.0006;
	float l = min(abs(a.x), abs(a.y));
	float k = 1.0 - smoothstep(0.003, 0.003 + w, l);
	float mx = max(abs(a.x), abs(a.y));
	k = max(k, (1.0 - smoothstep(0.016, 0.016 + w, l)) * step(0.45, mx));
	vec2 t = abs(fract(a * 8.0 + 0.5) - 0.5) / 8.0;
	float tick = (1.0 - smoothstep(0.003, 0.003 + w, abs(a.x) < abs(a.y) ? t.y : t.x)) * step(l, 0.020) * step(mx, 0.45);
	k = max(k, tick);
	vec3 col = mix(far, vec3(0.0), k);
	col = mix(col, vec3(1.0, 0.06, 0.03), 1.0 - smoothstep(0.008, 0.008 + w, m));
	col *= 1.0 - smoothstep(0.86, 0.98, m);
	vec3 off = vec3(0.012, 0.016, 0.026) + vec3(0.05, 0.03, 0.09) * smoothstep(0.2, 1.0, q.y * 0.6 + q.x * 0.3 + 0.2);
	ALBEDO = mix(off, col, on) * (1.0 - smoothstep(0.93, 1.0, e));
}
