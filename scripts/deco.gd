extends RefCounted
# What makes a gun yours: a finish per part, stickers, engraving and a kill counter.
const MT := preload("res://scripts/paint.gd")
static var plates := {}
static func plate(g: String, k: String) -> Array:
	if plates.is_empty():
		plates = JSON.parse_string(FileAccess.get_file_as_string("res://gen/plates.json"))
	return plates.get(g, {}).get(k, [])
static func slot(part: String) -> String:
	return {"slide": "paint_s", "barrel": "paint_s", "cyl": "paint_s", "mag": "paint_m", "trigger": "paint_t", "hammer": "paint_t"}.get(part, "paint")
# the finish: every part may have its own, otherwise it takes that of the whole gun
static func spray(pt: Dictionary, f: Dictionary) -> void:
	var sh := str(f.get("shine", ""))
	for n in pt:
		var k := slot(n)
		var p := int(f.get(k, -1))
		if p < 0:
			p = int(f.get("paint", 0))
		p = clampi(p, 0, Data.PAINT.size() - 1)
		if p == 0 and sh == "":
			continue
		for mi in pt[n].find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m = mi.get_surface_override_material(i)
				if m is ShaderMaterial and m.shader.resource_path.ends_with("tex2.gdshader"):
					var q: ShaderMaterial = m.duplicate()
					finish(q, p, sh)
					mi.set_surface_override_material(i, MT.track(q))
static func finish(q: ShaderMaterial, p: int, sh: String) -> void:
	var P: Array = Data.PAINT[p]
	if p > 0:
		var c: Color = P[1]
		q.set_shader_parameter("paint", Vector4(c.r, c.g, c.b, 1.0))
		if P[2] != null:
			var e: Color = P[2]
			q.set_shader_parameter("paint2", Vector4(e.r, e.g, e.b, float(P[3]) if P.size() > 3 else 1.0))
	if sh != "":
		q.set_shader_parameter("shine", {"matte": Vector4(0.86, 0.0, 0, 0), "satin": Vector4(0.42, 0.25, 0, 0), "mirror": Vector4(0.14, 0.85, 0, 0), "worn": Vector4(0.60, 0.15, 1.0, 0), "spark": Vector4(0.30, 0.35, 0, 1.0)}.get(sh, Vector4.ZERO))
static func on(root: Node3D, pt: Dictionary, a: Array, side: float) -> Node3D:
	var n := Node3D.new()
	var to: Node3D = pt.get(a[0], root) if a[0] != "body" else root
	n.name = "AttDeco%d" % to.get_child_count()  # a name of its own, or it's not found again when the look changes
	to.add_child(n)
	n.position = Vector3(a[1], a[2], side * (a[3] + 0.0007))
	n.rotation.y = 0.0 if side > 0.0 else PI
	return n
static func put_on(root: Node3D, pt: Dictionary, g: String, f: Dictionary, kills: int) -> void:
	var s := str(f.get("stick", ""))
	if s != "":
		for k in [["stick", 1.0], ["stick_l", -1.0]]:
			var a := plate(g, k[0])
			if a.is_empty():
				continue
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(a[4], a[5])
			mi.mesh = q
			var m := ShaderMaterial.new()
			m.shader = MT.shader("sticker")
			m.set_shader_parameter("tex", load("res://img/stick.png"))
			var i := int(s) - 1
			m.set_shader_parameter("uv", Vector4((i % 4) * 0.25, (i / 4) * 0.25, 0.25, 0.25))
			mi.material_override = MT.track(m)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			on(root, pt, a, k[1]).add_child(mi)
	s = str(f.get("engrave", ""))
	if s != "":
		var t := ""
		for o in Data.FIT.engrave:
			if o[0] == s:
				t = o[1]
		for k in [["eng_r", 1.0], ["eng_l", -1.0]]:
			var a := plate(g, k[0])
			if a.is_empty():
				continue
			var l := words(t, 48)
			var w: float = l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
			l.pixel_size = minf(a[4] / w, a[5] / 40.0)
			l.modulate = Color(0.80, 0.63, 0.30)
			on(root, pt, a, k[1]).add_child(l)
	if str(f.get("count", "")) != "":
		var a := plate(g, "cnt")
		if a.size():
			var n := on(root, pt, a, -1.0)
			var b := MeshInstance3D.new()
			var x := BoxMesh.new()
			x.size = Vector3(a[4], a[5], 0.004)
			b.mesh = x
			b.material_override = MT.plain(Color(0.012, 0.013, 0.015))
			b.position.z = 0.001
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(b)
			var l := words("%04d" % (kills % 10000), 48)
			l.name = "Kills"
			l.pixel_size = minf(a[4] * 0.86 / 120.0, a[5] / 46.0)
			l.modulate = Color(1.0, 0.46, 0.06)
			l.position.z = 0.0034
			n.add_child(l)
			root.set_meta("counter", l)
static func words(t: String, sz: int) -> Label3D:
	var l := Label3D.new()
	l.font = load("res://font/ui_bold.ttf")
	l.font_size = sz
	l.outline_size = 0
	l.text = t
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return l
