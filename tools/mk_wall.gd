extends Rig
const MT := preload("res://scripts/paint.gd")
const Room := preload("res://scripts/armoury.gd")
# one big picture of every gun from the side, with its name and price, for the armoury walls
const PX := 460.0
const W := 2048
const TH := 30
func _ready() -> void:
	await boot()
	G.world.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = true
	for a in [["g_sky", Vector3(1.5, 1.55, 1.7)], ["g_low", Vector3(0.75, 0.75, 0.85)], ["g_fog", Vector4(0, 0, 0, 0.0)], ["g_flash", Vector4(-6.0, 6.0, 9.0, 160.0)]]:
		RenderingServer.global_shader_parameter_set(a[0], a[1])
	var L: Array = []
	for g in Data.GUNS.keys() + Data.MELEE.keys():
		var root := Node3D.new()
		var t: Basis = Room.turn(g)
		var box := AABB()
		var zb := 9.0
		for p in ["body", "slide", "handle", "barrel", "trigger", "hammer", "mag", "cyl", "spin"]:
			if G.models.guns.has(g + ":" + p):
				var m := MT.inst(G.mesh(g + ":" + p))
				root.add_child(m)
				var M: Dictionary = G.models.guns.meta.get(g, {})
				if p == "mag" and M.has("mag"):
					m.position = Gun.vv(M.mag)
				elif p in ["barrel", "cyl"] and M.has("hinge"):
					m.position = Gun.vv(M.hinge)
				var a: AABB = m.transform * m.get_aabb()
				box = a if box.size == Vector3.ZERO else box.merge(a)
		if box.size == Vector3.ZERO:
			print("no mesh ", g)
			continue
		root.basis = t
		box = Transform3D(t) * box
		L.append([g, root, box])
	L.sort_custom(func(a, b): return a[2].size.y > b[2].size.y)
	var x := 2.0
	var y := 2.0
	var hh := 0.0
	var J := {"guns": {}, "th": TH}
	var P: Array = []
	for q in L:
		var w: float = ceil(q[2].size.x * PX) + 6
		var h: float = ceil(q[2].size.y * PX) + 6
		if x + w > W - 2:
			x = 2.0
			y += hh + 2
			hh = 0.0
		hh = maxf(hh, h)
		P.append([q, x, y, w, h])
		x += w + 2
	y += hh + 4
	x = 2.0
	var f: Font = load("res://font/ui_bold.ttf")
	var T: Array = []
	for q in L:
		var D: Dictionary = Data.GUNS.get(q[0], Data.MELEE.get(q[0], {}))
		for k in [["name", D.label], ["price", "$%d" % D.price]]:
			var w: float = ceil(f.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x) + 6
			if x + w > W - 2:
				x = 2.0
				y += TH + 2
			T.append([q[0], k[0], k[1], x, y, w])
			x += w + 4
	y += TH + 2
	var H := int(ceil(y / 256.0)) * 256
	print("== wall ", W, "x", H, " guns ", L.size())
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = H / PX
	cam.far = 40.0
	cam.position = Vector3(0, 0, 10)
	cam.make_current()
	for p in P:
		var b: AABB = p[0][2]
		var c := Vector2(p[1] + p[3] * 0.5, p[2] + p[4] * 0.5)
		var g: String = p[0][0]
		vp.add_child(p[0][1])
		p[0][1].position = Vector3((c.x - W * 0.5) / PX, (H * 0.5 - c.y) / PX, 0) - Vector3(b.get_center().x, b.get_center().y, 0)
		var m := b.get_center()
		var e := Vector2(p[3], p[4]) / PX * 0.5
		J.guns[g] = {"r": [m.x - e.x, m.y - e.y, m.x + e.x, m.y + e.y, b.position.z].map(func(v): return snappedf(v, 0.0001)), "uv": [p[1] / W, p[2] / H, (p[1] + p[3]) / W, (p[2] + p[4]) / H]}
	for t in T:
		var l := Label.new()
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", 22)
		l.text = t[2]
		l.position = Vector2(t[3] + 3, t[4] - 1)
		vp.add_child(l)
		J.guns[t[0]][t[1]] = [t[3] / W, t[4] / H, (t[3] + t[5]) / W, (t[4] + TH) / H, t[5]]
	await wait(3)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	vp.get_texture().get_image().save_png("res://img/wall.png")
	var o := FileAccess.open("res://gen/wall.json", FileAccess.WRITE)
	o.store_string(JSON.stringify(J))
	o.close()
	done()
