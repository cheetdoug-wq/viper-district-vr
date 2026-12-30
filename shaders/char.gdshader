shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "res://shaders/light.gdshaderinc"
uniform sampler2D tex_c : source_color, filter_linear_mipmap;
uniform sampler2D tex_n : filter_linear_mipmap;
uniform ivec4 mask = ivec4(-1, 0, 0, 0);
uniform int wounds = 0;
uniform vec4 hits[8];
uniform int hit_n = 0;
uniform vec3 top = vec3(1.0);
uniform vec3 bot = vec3(1.0);
uniform int kind = 0;
uniform vec4 cutp[4];  // limbs taken off part way: keep what lies below the plane (rest pose)
uniform int cuts[4];
uniform int cut_n = 0;
uniform bool cut = false;
uniform bool shut = false; // a glove: nobody sees the inside until something comes off
uniform vec4 dye = vec4(0.0);  // new cloth colour, a = the old average brightness
uniform float burn = 0.0;
uniform vec3 suit = vec3(-1.0);  // prison overalls: one colour from neck to ankle, keeps the folds
uniform int veil = 0;  // 1 balaclava, 2 bandana over the mouth, 3 beanie, 4 beanie + bandana
uniform vec3 veil_c = vec3(0.012);
// how much of a mask covers this spot of the head
float cover(vec3 r) {
	if (veil == 0 || r.y < 1.50) { return 0.0; }
	float low = smoothstep(1.652 - abs(r.x) * 0.10, 1.647 - abs(r.x) * 0.10, r.y), hat = smoothstep(1.716, 1.721, r.y + max(0.0, -r.z) * 0.28);
	if (veil == 1) {
		vec2 q = vec2(abs(r.x) - 0.031, r.y - 1.671);
		float slit = max(abs(r.y - 1.672) - 0.0165 + abs(r.x) * 0.06, abs(r.x) - 0.057);
		return r.z > 0.03 ? smoothstep(-0.0015, 0.0015, slit) : 1.0;
	}
	return veil == 2 ? low : veil == 3 ? hat : max(low, hat);
}
uniform float arms = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 cam;
varying vec3 rest;
varying float seg;
varying float hid;
varying vec4 ve;
varying vec4 vd;
void vertex() {
	rest = CUSTOM0.xyz;
	seg = CUSTOM0.w;
	int s = int(seg + 0.5), k = s >> 5, b = 1 << (s & 31);
	int m = k == 0 ? mask.x : k == 1 ? mask.y : k == 2 ? mask.z : k == 3 ? mask.w : wounds;
	if (veil > 0 && kind >= 4 && seg > 0.5 && seg < 2.5) { VERTEX += NORMAL * 0.0035 * cover(rest); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hid = 0.0;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	cam = CAMERA_POSITION_WORLD;
	{ vec4 e_, d_; volume(wp + normalize(wn) * 0.12, e_, d_); ve = e_; vd = d_; }
	if ((m & b) == 0 || (arms > 0.0 && abs(rest.x) < arms)) { hid = 1.0; VERTEX = vec3(0.0); wp = vec3(0.0); POSITION = vec4(2.0, 2.0, 2.0, 0.0); }
	else { POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); }
}
void fragment() {
	bool out_ = FRONT_FACING != shut;  // the gloves are wound the other way round
	// a triangle that joins a missing part to a present one must not stretch
	if (hid > 0.0002 || (shut && cut_n == 0 && !out_)) { discard; }
	vec4 c = texture(tex_c, UV), m = texture(tex_n, UV);
	if (cut && c.a < 0.45) { discard; }
	float torn = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= cut_n) { break; }
		if (abs(seg - float(cuts[i])) > 0.4) { continue; }
		float rag = 0.008 * sin(rest.x * 310.0 + rest.z * 130.0) + 0.007 * sin(rest.z * 270.0 - rest.y * 190.0) + 0.004 * sin((rest.x - rest.z) * 730.0);
		float q = cutp[i].w - dot(rest, cutp[i].xyz) + rag;
		if (q < 0.0) { discard; }
		torn = max(torn, out_ ? 1.0 - smoothstep(0.004, 0.075 + rag * 2.0, q) : 1.0);
	}
	vec3 gn = normalize(out_ ? wn : -wn), n = bump(gn, wp, UV, m.xy, 1.0), v = normalize(cam - wp), al = c.rgb;
	float ro = m.z, me = m.w;
	if (dye.a > 0.0) {
		float lu = dot(al, vec3(0.3, 0.6, 0.1)), keep = smoothstep(1.7, 2.4, al.r / (al.b + 0.004)) * smoothstep(0.05, 0.12, al.r);  // the badge stays gold
		al = mix(dye.rgb * clamp(lu / dye.a, 0.25, 2.6), al, max(keep, smoothstep(0.22, 0.4, lu)));
	}
	if (kind == 1) {
		vec3 t = seg < 8.5 && al.r > al.b * 1.02 ? top : bot;
		float lu = dot(al, vec3(0.3, 0.6, 0.1));
		if (seg < 8.5 && al.r > al.b * 2.5) { al = mix(t * t, t * 0.55, 0.45) * lu * 11.0; }  // the hoodie takes any colour
		else { al = mix(al * t, t * lu * 1.6, 0.6 * step(0.02, abs(t.r - t.b) + abs(t.r - t.g))); }
	} else if (kind == 2 || kind == 6) { al *= top; }
	if (kind == 5) { ro = 0.62; me = 0.0; n = gn; if (veil > 0 && cover(rest) > 0.5) { discard; } }
	if (kind == 4) {
		me = 0.0;
		if (seg < 2.5) { ro = max(ro, 0.5) * 0.45 + 0.42; }  // skin is soft, not oily
		if (seg > 2.5 || rest.y < 1.50) {
			vec3 t = seg > 8.5 || rest.y < 0.90 ? bot : top;
			float skin = smoothstep(0.06, 0.16, al.r - al.b) * step(al.b, al.g) * smoothstep(1.25, 1.5, al.r / max(al.g, 0.01));  // bare arms and hands keep their colour
			if (suit.r >= 0.0 && rest.y > 0.105) {
				float lu = dot(al, vec3(0.3, 0.6, 0.1)), lo = dot(textureLod(tex_c, UV, 5.0).rgb, vec3(0.3, 0.6, 0.1));
				al = mix(suit * clamp(0.35 + 0.65 * lu / (lo + 0.004), 0.45, 1.5), al, skin);
				ro = max(ro, 0.8);
			}
			else { al *= mix(t, vec3(1.0), skin); }
		}
		if (veil > 0 && seg < 2.5) {
			float k = cover(rest), rib = 0.72 + 0.28 * sin(rest.y * 1700.0) * sin(atan(rest.x, rest.z) * 150.0);
			al = mix(al, veil_c * rib, k);
			ro = mix(ro, 0.92, k);
		}
	}
	if (kind == 2 && seg < 2.5 && rest.z > 0.055) {  // open the eyelids: the ball sits just behind
		vec2 q = vec2(abs(rest.x) - 0.0315, rest.y - 1.6708);
		q.y -= q.x * 0.10;
		float w = q.x / 0.0126, o = max(0.0, 1.0 - w * w), e = q.y > 0.0 ? q.y - 0.0050 * o : -q.y - 0.0040 * o;
		if (abs(w) < 1.0 && e < 0.0) { discard; }
		if (abs(w) < 1.25) { al *= mix(1.0, q.y > 0.0 ? 0.16 : 0.55, 1.0 - smoothstep(0.0003, q.y > 0.0 ? 0.0016 : 0.0010, e)); }
	}
	if (kind == 3 && UV.x > 0.74 && UV.y < 0.2 && seg < 2.5) {
		float lid = smoothstep(0.0055, 0.0020, rest.y - 1.6708);  // shade from the upper lid
		al = min(al * 1.15, vec3(0.7)) * (0.35 + 0.65 * lid);
		ro = 0.08;
	}
	if (hit_n > 0) {
		vec3 rn = normalize(cross(dFdx(rest), dFdy(rest)) + vec3(1e-12));
		float hole = 9.0, run = 0.0, b = 0.0, n1 = 0.5 + 0.25 * (sin(rest.x * 71.0 + sin(rest.y * 53.0) * 2.0) + sin(rest.y * 83.0 + sin(rest.z * 61.0) * 2.0));
		for (int i = 0; i < 8; i++) {
			if (i >= hit_n) { break; }
			vec3 q = rest - hits[i].xyz;
			float off_ = dot(q, rn);
			if (abs(off_) < 0.055) { hole = min(hole, length(q - rn * off_)); }
			if (q.y < 0.0 && dot(q, q) < hits[i].w * hits[i].w * 16.0) {  // it runs down in thin lines, further the longer it bleeds
				float ang = q.x * 95.0 + q.z * 71.0, ln = 0.5 + 0.5 * sin(ang + sin(ang * 0.37 + float(i) * 2.0) * 2.2 + sin(rest.y * 26.0) * 0.35);
				float reach_ = hits[i].w * (1.5 + 2.6 * fract(sin(floor(ang / 6.2832 + 0.25) * 12.99 + float(i) * 7.1) * 43758.5));
				run = max(run, smoothstep(0.80, 0.96, ln) * step(q.y, 0.0) * smoothstep(reach_, reach_ * 0.8, -q.y) * smoothstep(hits[i].w * 0.85, hits[i].w * 0.55, length(q.xz)));
			}
			q.y *= q.y < 0.0 ? 0.42 : 1.25;
			b = max(b, 1.0 - smoothstep(0.55, 1.0, length(q) / hits[i].w + n1 * 0.7 - 0.35));
		}
		al = mix(al, vec3(0.13, 0.003, 0.004) * (0.6 + 0.8 * n1), b * 0.94);
		ro = mix(ro, 0.2, b);
		al = mix(al, vec3(0.17, 0.003, 0.004), run * (1.0 - b) * 0.93);
		ro = mix(ro, 0.13, max(run, b * 0.6));
		me *= (1.0 - b) * (1.0 - run);
		// the hole itself: a dark channel, raw meat round it and a lifted, torn rim
		float rim = hole + 0.0035 * (n1 - 0.5) + 0.0016 * sin(rest.x * 900.0 + rest.y * 700.0) * sin(rest.z * 800.0 - rest.y * 500.0);
		if (rim < 0.024) {
			float raw = 1.0 - smoothstep(0.0090, 0.0130, rim), deep = 1.0 - smoothstep(0.0042, 0.0070, rim);
			al = mix(al, mix(vec3(0.21, 0.014, 0.013), vec3(0.11, 0.004, 0.005), n1), raw);
			al = mix(al, vec3(0.24, 0.050, 0.035), (1.0 - smoothstep(0.0135, 0.0165, rim)) * (1.0 - raw) * 0.45);
			al = mix(al, vec3(0.010, 0.0004, 0.0005), deep);
			ro = mix(ro, 0.10, raw);
			vec3 up_ = normalize(gn + 0.0001);
			n = normalize(n + (1.0 - smoothstep(0.0110, 0.0190, rim)) * 0.8 * normalize(cross(cross(up_, vec3(0.0, 1.0, 0.01)), up_)) * sin(rim * 300.0));
		}
	}
	if (torn > 0.0) {
		al = mix(al, out_ ? vec3(0.11, 0.003, 0.004) : vec3(0.20, 0.018, 0.016), min(1.0, torn * 1.25));
		ro = mix(ro, 0.22, torn);
		me *= 1.0 - torn;
	}
	if (burn > 0.0) { al = mix(al, vec3(0.012, 0.010, 0.009), burn); }
	vec4 d = vec4(normalize(vd.xyz + vec3(0.0, 0.0001, 0.0)), vd.w);
	ALBEDO = fogged(lit(wp, n, v, al, ro, me, ve, d), wp, cam);
}
