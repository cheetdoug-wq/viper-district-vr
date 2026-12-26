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
	for g in Data.CARS:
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
	for k in Data.KINDS.keys() + ["dummy"]:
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
	done()
func snap(vp: SubViewport, n: String) -> void:
	await wait(2)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	vp.get_texture().get_image().save_png("res://img/%s.png" % n)
	print(n)
