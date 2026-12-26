shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, blend_mix;
uniform float fade = 0.0;
uniform float red = 0.0;
uniform float dir = 0.0;
uniform float white = 0.0;
uniform float vig = 0.0;
varying vec3 vp;
void vertex() { vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = vp.xy / max(0.001, -vp.z);
	float r = length(a), e = smoothstep(0.55, 1.25, r);
	float side = 0.55 + 0.45 * cos(atan(-a.x, a.y) - dir);
	vec3 c = mix(vec3(0.0), vec3(0.5, 0.0, 0.0), step(0.001, red));
	float al = max(red * e * side, vig * smoothstep(1.25 - vig * 0.75, 1.55 - vig * 0.55, r));
	if (vig * smoothstep(0.8, 1.2, r) > red * e * side) { c = vec3(0.0); }
	c = mix(c, vec3(1.0), white); al = max(al, white);
	c = mix(c, vec3(0.0), fade); al = max(al, fade);
	ALBEDO = c; ALPHA = al;
}
