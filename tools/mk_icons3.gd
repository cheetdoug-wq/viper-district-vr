extends Rig
const MT := preload("res://scripts/paint.gd")
# renders the pictures the menu uses into res://img
func _ready() -> void:
	await boot()
	G.world.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = true
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	RenderingServer.global_shader_parameter_set("g_sky", Vector3(1.5, 1.55, 1.7))
	RenderingServer.global_shader_parameter_set("g_low", Vector3(0.75, 0.75, 0.85))
	RenderingServer.global_shader_parameter_set("g_fog", Vector4(0, 0, 0, 0.0))
	RenderingServer.global_shader_parameter_set("g_flash", Vector4(-6.0, 6.0, 9.0, 160.0))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.make_current()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 30
	vp.size = Vector2i(640, 360)
	var part := OS.get_environment("PART")
	for g in (["Police", "PoliceSUV", "Muscle", "Coupe", "GWagon", "Classic", "Taxi", "Import", "Luxury", "Lowrider", "Saloon", "Skyline", "Turbo"].filter(func(q): return hash(q) % 2 == int(OS.get_environment("H"))) if part == "cars" else []):
		var m := MT.inst(G.models.cars["Car_" + g].mesh, false)
		vp.add_child(m)
		var a: AABB = m.get_aabb()
		var car := Car.new().setup(g)
		for w in car.wheels:
			var wh := MT.inst(w.mi.mesh, false)
			m.add_child(wh)
			wh.position = Vector3(w.at.x, w.r, w.at.z)
			wh.transform.basis = w.mi.transform.basis
		car.free()
		var c := a.get_center()
		cam.look_at_from_position(c + Vector3(5.6, 2.4, 7.4) * (1.12 if g in ["Van", "Swat", "Ambulance"] else 1.0), c)
		for q in ["CarIn_", "CarD_"]:
			if G.models.cars.has(q + g):
				var e := MT.inst(G.models.cars[q + g].mesh, false)
				m.add_child(e)
				if q == "CarD_":
					e.position = Gun.vv(G.models.cars.meta[g].hinge)
		await snap(vp, "c_" + g)
		m.queue_free()
		await wait(1)
	cam.fov = 20
	for k in (Data.KINDS.keys().filter(func(q): return not FileAccess.file_exists("res://img/p_%s.png.import" % q)) if part == "people" else []):
		NPC.used = []
		seed(hash(k) + 7)
		var lk := NPC.dress(k if k != "dummy" else "bruiser")
		var b := Body.new().setup("criminal", lk)
		vp.add_child(b)
		b.play("none_idle", 0.0)
		b.advance(0.3, 1.0)
		await wait(3)
		var h: Vector3 = b.at("Head") + Vector3.UP * 0.02
		cam.look_at_from_position(h + Vector3(0.45, 0.02, 1.25), h - Vector3.UP * 0.05)
		await snap(vp, "p_" + k)
		b.queue_free()
		await wait(1)
	if part == "guns":
		vp.size = Vector2i(640, 360)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var i := 0
		for g in (Data.GUNS.keys() + Data.MELEE.keys()).filter(func(q): return not FileAccess.file_exists("res://img/i_%s.png.import" % q)):
			i += 1
			if i % 2 != int(OS.get_environment("H")) or not G.models.guns.has(g + ":body"):
				continue
			var root := Node3D.new()
			vp.add_child(root)
			if Data.MELEE.has(g) and g != "Chainsaw":
				root.rotation.z = -1.15
			var box := AABB()
			for p in ["body", "slide", "handle", "barrel", "trigger", "hammer", "mag", "cyl", "spin"]:
				if G.models.guns.has(g + ":" + p):
					var m := MT.inst(G.mesh(g + ":" + p))
					root.add_child(m)
					var mt: Dictionary = G.models.guns.meta.get(g, {})
					if p == "mag" and mt.has("mag"):
						m.position = Gun.vv(mt.mag)
					if p in ["barrel", "cyl"] and mt.has("hinge"):
						m.position = Gun.vv(mt.hinge)
					var b: AABB = root.transform * m.transform * m.get_aabb()
					box = b if box.size == Vector3.ZERO else box.merge(b)
			var c := box.get_center()
			cam.look_at_from_position(c + Vector3(-0.10, 0.16, 1.0).normalized() * 3.0, c)
			cam.size = maxf(box.size.y + box.size.z * 0.5, box.size.x * 9.0 / 16.0) * 1.14
			cam.near = 0.5
			await snap(vp, "i_" + g)
			root.queue_free()
			await wait(1)
	if part == "gear":
		cam.fov = 14
		var L: Array = []
		for q in G.models.guns:
			if str(q).begins_with("H_") or str(q).begins_with("F_") or str(q).begins_with("Att:") or str(q).begins_with("Charm:"):
				L.append(q)
		for q in L:
			var m := MT.inst(G.mesh(q))
			vp.add_child(m)
			var a: AABB = m.get_aabb()
			var c := a.get_center()
			var r := a.size.length() * 0.5
			var side: bool = str(q).begins_with("Att:") or str(q).begins_with("Charm:")
			cam.look_at_from_position(c + (Vector3(0.45, 0.28, 1.0) if side and not str(q).begins_with("Charm") else Vector3(1.0, 0.1, 0.45) if side else Vector3(0.55, 0.12, 1.0)).normalized() * r * (6.2 if side else 7.4), c)
			cam.near = r
			await snap(vp, "g_" + str(q).replace("Att:", "").replace("Charm:", "C_"))
			m.queue_free()
			await wait(1)
	done()
func snap(vp: SubViewport, n: String) -> void:
	await wait(2)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	vp.get_texture().get_image().save_png("res://img/%s.png" % n)
	print(n)
