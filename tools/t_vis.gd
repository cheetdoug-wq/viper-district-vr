extends Rig
# Leaving out what is behind walls must never change the picture. Counts the savings and compares.
func snap() -> Array:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return [get_viewport().get_texture().get_image(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func _ready() -> void:
	await boot()
	var n := OS.get_environment("MAP")
	await game.free_roam(n)
	await wait(6)
	var W = G.world
	var cs: Array = W.data.spawn.criminal
	for j in mini(12, cs.size()):
		W.spawn_npc(["thug", "elite", "suit"][j % 3], Vector3(cs[j][0], cs[j][1], cs[j][2]), 0.0).dummy = true
	await wait(20)
	game.toast_l.visible = false
	G.fx.visible = false
	seed(int(OS.get_environment("SEED")) + 7)
	var sum := [0, 0, 0, 0]
	var N := 14
	var bad_px := 0
	for i in N:
		P.teleport(W.cells[randi() % W.cells.size()], randf() * TAU)
		await wait(2)
		W.process_mode = Node.PROCESS_MODE_DISABLED
		P.process_mode = Node.PROCESS_MODE_DISABLED
		game.process_mode = Node.PROCESS_MODE_DISABLED
		G.opts.cull = true
		for q in 9:
			W.cull()
		var a: Array = await snap()
		G.opts.cull = false
		for q in 9:
			W.cull()
		var b: Array = await snap()
		G.opts.cull = true
		W.process_mode = Node.PROCESS_MODE_INHERIT
		P.process_mode = Node.PROCESS_MODE_INHERIT
		game.process_mode = Node.PROCESS_MODE_INHERIT
		for k in 2:
			sum[k] += a[k + 1]
			sum[k + 2] += b[k + 1]
		var A: PackedByteArray = a[0].get_data()
		var B: PackedByteArray = b[0].get_data()
		var ch: int = A.size() / (a[0].get_width() * a[0].get_height())
		var px := 0
		for q in range(0, A.size(), ch * 3):
			if absi(A[q] - B[q]) + absi(A[q + 1] - B[q + 1]) > 14:
				px += 1
		if px > 12:
			bad_px += 1
			a[0].save_png(out + "/vis_%s_%d_a.png" % [n, i])
			b[0].save_png(out + "/vis_%s_%d_b.png" % [n, i])
			print("== spot %d: %d of %d differ at %s" % [i, px, A.size() / ch / 3, P.global_position])
	print("== %s draws %d -> %d   tris %dk -> %dk" % [n, sum[2] / N, sum[0] / N, sum[3] / N / 1000, sum[1] / N / 1000])
	ok(bad_px == 0, "nothing goes missing")
	done()
