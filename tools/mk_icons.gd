extends Rig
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
	G.save.fit = {}
	for g in Data.GUNS.keys():
		print(g, " ", Time.get_ticks_msec())
		var kind := "gun" if Data.GUNS.has(g) else "melee" if Data.MELEE.has(g) else "pickup"
		var it: Item = Item.make(kind, g)
		vp.add_child(it)
		it.freeze = true
		await wait(1)
		var long: bool = kind != "pickup"
		it.global_transform = Transform3D(Basis(Vector3.UP, 0.0 if kind == "gun" else 0.0 if long else 0.6), Vector3.ZERO)
		if g in ["Bat", "Crowbar", "Knife"]:
			it.global_transform = Transform3D(Basis(Vector3(0, 0, 1), -1.25), Vector3.ZERO)
		await wait(2)
		var box := AABB()
		var first := true
		for m in it.find_children("*", "MeshInstance3D", true, false):
			if m.is_visible_in_tree() and m.mesh is ArrayMesh:
				var a: AABB = m.global_transform * m.get_aabb()
				box = a if first else box.merge(a)
				first = false
		if first:
			print("no mesh ", g)
			it.queue_free()
			continue
		var c := box.get_center()
		var d := Vector3(-0.10, 0.16, 1.0).normalized() if long else Vector3(0, 0.45, 1).normalized()
		cam.look_at_from_position(c + d * 3.0, c)
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = maxf(box.size.y + box.size.z * 0.5, (box.size.x) * 9.0 / 16.0) * 1.14
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var im := vp.get_texture().get_image()
		im.save_png("res://img/i_%s.png" % g)
		it.queue_free()
		await wait(1)
	done()
