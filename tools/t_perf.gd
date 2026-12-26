extends Rig
# How much there is to draw from many spots of a map (gl), and what a fight costs the processor (headless).
func count() -> Array:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func _ready() -> void:
	await boot()
	var gl := DisplayServer.get_name() != "headless"
	var n := OS.get_environment("MAP")
	await game.free_roam(n)
	await wait(6)
	var W = G.world
	var cs: Array = W.data.spawn.criminal
	for j in 10:
		var s: Array = cs[j % cs.size()]
		W.spawn_npc(["thug", "gunman", "rifleman"][j % 3], W.near_spot(Vector3(s[0], s[1], s[2]), 0.3 if j < cs.size() else 2.0), 0.0)
	if gl:
		seed(4)
		var worst := [0, 0]
		var sum := [0, 0]
		var at := []
		for i in 14:
			P.teleport(W.cells[randi() % W.cells.size()], randf() * TAU)
			await wait(1)
			var a: Array = await count()
			for k in 2:
				sum[k] += a[k]
			if a[0] > worst[0]:
				at = [P.position, P.rotation]
				worst = a
		print("== %s draws avg %d max %d  tris avg %dk at worst %dk" % [n, sum[0] / 14, worst[0], sum[1] / 14000, worst[1] / 1000])
		P.position = at[0]
		P.rotation = at[1]
		var b: Array = await count()
		for g in [["people", W.people], ["items", W.get_children().filter(func(q): return q is Item)], ["cars", W.get_children().filter(func(q): return q is Car)], ["doors", W.get_children().filter(func(q): return q is Door)], ["the player", [P]]]:
			var was: Array = g[1].filter(func(q): return q.visible)
			for q in was:
				q.visible = false
			var c: Array = await count()
			print("==   %s: %d draws %dk tris" % [g[0], b[0] - c[0], (b[1] - c[1]) / 1000])
			for q in was:
				q.visible = true
	else:
		P.god = true
		for m in W.people:
			m.state = "fight"
			m.last = P.feet()
		var t0 := Time.get_ticks_usec()
		await wait(360)
		print("== %s fight ms/tick %.2f  nodes %d" % [n, (Time.get_ticks_usec() - t0) / 360000.0, get_tree().get_node_count()])
	done()
