extends Rig
const MT := preload("res://scripts/paint.gd")
# little pictures of every finish for the gunsmith's screen
func _ready() -> void:
	await boot()
	G.world.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = true
	for a in [["g_sky", Vector3(3.2, 3.2, 3.3)], ["g_low", Vector3(1.8, 1.8, 1.9)], ["g_fog", Vector4(0, 0, 0, 0.0)], ["g_flash", Vector4(0, 0, 0, 0.0)]]:
		RenderingServer.global_shader_parameter_set(a[0], a[1])
	var n := Data.PAINT.size()
	var H := (n + 7) / 8 * 88
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, H)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = H / 880.0
	cam.position = Vector3(0, 0, 2)
	cam.make_current()
	for i in n:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.1455, 0.1)
		mi.mesh = q
		vp.add_child(mi)
		mi.position = Vector3((i % 8 * 128 + 64 - 512) / 880.0, (H * 0.5 - (i / 8) * 88 - 44) / 880.0, 0)
		var m: ShaderMaterial = null
		for k in G.models.guns:
			if str(k) == "Handgun:slide":
				var o := MT.inst(G.mesh(k))
				m = o.get_surface_override_material(0).duplicate()
				o.free()
		if i > 0:
			Gun.Deco.finish(m, i, "")
		if i > 0:
			for t in [["tex_c", Color(0.42, 0.42, 0.42)], ["tex_n", Color(0.5, 0.5, 0.6, 0.0)]]:
				var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
				im.fill(t[1])
				m.set_shader_parameter(t[0], ImageTexture.create_from_image(im))
		# the pattern is worked out from where a point is on the part, so give each its own piece of it
		mi.set_surface_override_material(0, MT.track(m))
	await wait(3)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	vp.get_texture().get_image().save_png("res://img/paints.png")
	print("== paints ", n)
	done()
