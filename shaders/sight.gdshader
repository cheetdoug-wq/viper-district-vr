shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never;
// a true collimated sight: the dot sits on the bore line however you hold your head
uniform float ring = 0.0;
uniform float drop = 0.0;
varying vec3 p;
varying vec3 c;
void vertex() {
	mat4 inv = inverse(MODEL_MATRIX);
	p = VERTEX;
	c = (inv * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 d = normalize(p - c);
	vec2 a = d.yz / max(d.x, 0.001) + vec2(drop, 0.0);
	float r = length(a), w = fwidth(r) + 0.0002;
	float k = 1.0 - smoothstep(0.0022, 0.0022 + w, r);
	if (ring > 0.5) {
		k = max(k, 1.0 - smoothstep(0.0011, 0.0011 + w, abs(r - 0.017)));
		k = max(k, (1.0 - smoothstep(0.0010, 0.0010 + w, min(abs(a.x), abs(a.y)))) * step(0.017, r) * step(r, 0.0215));
	}
	if (d.x < 0.2) { k = 0.0; }
	ALBEDO = mix(vec3(0.03, 0.07, 0.10), vec3(1.0, 0.07, 0.04), k);
	ALPHA = mix(0.10, 1.0, k);
}
