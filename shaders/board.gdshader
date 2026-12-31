shader_type spatial;
// the pictures of guns on the armoury walls, seen from a distance
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float bright = 1.0;
varying vec4 tint;
void vertex() {
	UV = mix(INSTANCE_CUSTOM.xy, INSTANCE_CUSTOM.zw, UV);
	tint = COLOR;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint.rgb * bright;
	ALPHA = c.a * tint.a;
}
