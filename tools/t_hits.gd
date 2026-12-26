extends Rig
# Does a shot at any spot you can see on somebody count, and does a clean miss miss?
func snap() -> Image:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return get_viewport().get_texture().get_image()
func _ready() -> void:
	await boot()
	await game.free_roam("Junkyard")
	await wait(8)
	var W = G.world
	game.toast_l.visible = false
	G.fx.visible = false
	var o := Vector3(-2, 0, 14)
	P.teleport(o, 0.0)
	await wait(20)
	look(o + Vector3(0, 0.95, -3.2))
	await wait(3)
	var cam := get_viewport().get_camera_3d()
	var vs := get_viewport().get_visible_rect().size
	for k in ["thug", "gunman", "elite", "gunner", "suit", "sterling", "bruiser", "marsh"]:
		var n: NPC = W.spawn_npc(k, o + Vector3(0, 0, -3.2), 0.0)
		n.dummy = true
		n.state = ["guard", "fight"][randi() % 2]
		await wait(30)
		n.set_physics_process(false)
		await wait(1)
		n.body.visible = true
		var a: Image = await snap()
		n.body.visible = false
		var b: Image = await snap()
		var on := 0
		var lost := 0
		var off := 0
		var ghost := 0
		var parts := {}
		var out_im: Image = a.duplicate()
		for y in range(4, int(vs.y) - 4, 4):
			for x in range(4, int(vs.x) - 4, 4):
				var c0 := a.get_pixel(x, y)
				var c1 := b.get_pixel(x, y)
				var see := absf(c0.r - c1.r) + absf(c0.g - c1.g) + absf(c0.b - c1.b) > 0.03
				var f := cam.project_ray_origin(Vector2(x, y))
				var d := cam.project_ray_normal(Vector2(x, y))
				var h: Dictionary = W.bullet(f + d * 0.3, d, 60.0, null, 0.0, [])
				var hit: bool = h.has("npc")
				if see:
					on += 1
					if not hit:
						lost += 1
						out_im.fill_rect(Rect2i(x - 1, y - 1, 3, 3), Color.RED)
				elif hit:
					ghost += 1
					out_im.fill_rect(Rect2i(x - 1, y - 1, 3, 3), Color.CYAN)
				else:
					off += 1
		out_im.save_png(out + "/hit_%s.png" % k)
		print("== %s seen %d, shot goes through %.1f%%, hits air %.1f%%" % [k, on, 100.0 * lost / on, 100.0 * ghost / on])
		W.remove_npc(n)
		await wait(2)
	done()
