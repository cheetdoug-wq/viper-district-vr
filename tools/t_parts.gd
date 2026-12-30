extends Node
# every gun from both sides with its moving parts in loud colours: slide red, mag green, trigger yellow, handle blue, barrel purple, hammer cyan
# balls: white = where you grab the bolt, magenta = palm, orange = front hand. GUNS=a,b,c  N=name of the picture
const MT := preload("res://scripts/paint.gd")
const C := {"body": Color(0.62, 0.62, 0.62), "slide": Color.RED, "mag": Color(0.1, 0.8, 0.1), "trigger": Color.YELLOW, "handle": Color(0.2, 0.3, 1), "barrel": Color(0.7, 0.3, 0.9), "hammer": Color.CYAN, "cyl": Color(0.7, 0.3, 0.9), "spin": Color(0.7, 0.3, 0.9)}
func paint(c: Color, on_top := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = on_top
	if on_top:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.13, 0.15, 0.2)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	for a in [[-35, 25], [-35, 205]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = Vector3(a[0], a[1], 0)
		d.light_energy = 0.8
		add_child(d)
	if G.models == null or G.models.is_empty():
		G.models = load("res://gen/models.res").get_meta("d") if false else G.models
	var gs := OS.get_environment("GUNS").split(",")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.position = Vector3(0, 0, 5)
	cam.current = true
	var rows := gs.size()
	cam.size = rows * 1.0
	for r in rows:
		var g: String = gs[r]
		var D: Dictionary = Data.GUNS[g]
		var meta: Dictionary = G.models.guns.meta.get(g, {})
		var bb: AABB = G.mesh(g + ":body").get_aabb()
		if G.models.guns.has(g + ":mag") and meta.has("mag"):
			var q: AABB = G.mesh(g + ":mag").get_aabb()
			q.position += Gun.vv(meta.mag)
			bb = bb.merge(q)
		var asp: float = float(get_viewport().get_visible_rect().size.x) / get_viewport().get_visible_rect().size.y
		var k: float = minf(asp * rows * 0.47 / bb.size.x, 0.9 / bb.size.y)
		var near := OS.get_environment("CLOSE") != ""
		if near:
			k = asp * rows * 0.47 / 0.30
		for side in 2:
			var n := Node3D.new()
			add_child(n)
			n.scale = Vector3.ONE * k
			n.rotation.y = PI * side
			n.position = Vector3((side - 0.5) * asp * rows * 0.5, (rows - 1) * 0.5 - r, 0) - n.basis * bb.get_center()
			if near:  # left: at rest, right: pulled back in its real looks. seen from the side the handle is on
				var s_: float = signf(D.bolt_at.z) if absf(D.bolt_at.z) > 0.008 else 1.0
				n.basis = Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.25 + (PI if s_ < 0 else 0.0)) * Basis.from_scale(Vector3.ONE * k)
				n.position = Vector3((side - 0.5) * asp * rows * 0.5, (rows - 1) * 0.5 - r, 0) - n.basis * Vector3(D.bolt_at.x - 0.02, 0.02, 0)
			for p in Gun.PARTS:
				if G.models.guns.has(g + ":" + p):
					var mi := MeshInstance3D.new()
					mi.mesh = G.mesh(g + ":" + p)
					if near and side == 1:
						mi.free()
						mi = MT.inst(G.mesh(g + ":" + p))
						if p == ("handle" if G.models.guns.has(g + ":handle") else "slide"):
							mi.position.x -= D.bolt
					else:
						mi.material_override = paint(C[p])
					n.add_child(mi)
					if p == "mag" and meta.has("mag"):
						mi.position = Gun.vv(meta.mag)
					elif p in ["barrel", "cyl"] and meta.has("hinge"):
						mi.position = Gun.vv(meta.hinge)
			for b in [["bolt_at", Color.WHITE], ["palm", Color.MAGENTA], ["fore", Color.ORANGE], ["eject", Color.BLACK]]:
				if D.has(b[0]):
					var s := MeshInstance3D.new()
					s.mesh = SphereMesh.new()
					s.mesh.radius = 0.004
					s.mesh.height = 0.008
					s.material_override = paint(b[1], true)
					n.add_child(s)
					s.position = D[b[0]]
			if side == 0:
				var l := Label3D.new()
				l.text = g
				l.pixel_size = 0.004
				l.font_size = 40
				l.position = Vector3(-asp * rows * 0.5 + 0.02, (rows - 1) * 0.5 - r + 0.42, 1)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				add_child(l)
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/parts_%s.png" % OS.get_environment("N"))
	print("END bad=0")
	get_tree().quit()
