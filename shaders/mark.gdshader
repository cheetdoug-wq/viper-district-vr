shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec4 col;
void vertex() { col = COLOR; }
void fragment() { vec4 c = texture(tex, UV); ALBEDO = c.rgb * col.rgb; ALPHA = c.a * col.a; }
