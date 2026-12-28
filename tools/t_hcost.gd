extends Rig
# what the helicopter missions cost: draws and triangles from the door (gl), milliseconds per tick (headless). T = title, SECS
func rs(k) -> int:
	return RenderingServer.get_rendering_info(k)
func count() -> Array:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return [rs(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func _ready() -> void:
	await boot()
	var gl := DisplayServer.get_name() != "headless"
	var i := 0
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == OS.get_environment("T"):
			i = k
	game.start(i + 1 if OS.get_environment("OFF") != "" else i)
	for k in 72 * 20:
		await wait(1)
		if game.mode == "play":
			break
	P.god = true
	var W = G.world
	print("title ", game.M.title)
	if gl:
		for k in 5:
			await secs(5.0)
			var c: Array = await count()
			print("== %s at %d s: draws %d tris %dk" % [game.M.title, k * 5 + 5, c[0], c[1] / 1000])
			if k in [1, 4]:
				var L := {"people": W.people, "cars": W.cars, "heli": [game.heli], "player": [P], "items": W.get_children().filter(func(q): return q is Item), "doors": W.get_children().filter(func(q): return q is Door)}
				for g in L:
					var was: Array = L[g].filter(func(q): return is_instance_valid(q) and q.visible)
					for q in was:
						q.visible = false
					var b: Array = await count()
					for q in was:
						q.visible = true
					print("    %s (%d): %d draws %dk tris" % [g, was.size(), c[0] - b[0], (c[1] - b[1]) / 1000])
	else:
		for k in 6:
			var t0 := Time.get_ticks_usec()
			var worst := 0.0
			for q in 180:
				var t1 := Time.get_ticks_usec()
				await wait(1)
				worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
			print("== %s ms/tick %.2f worst %.1f people %d cars %d nodes %d" % [game.M.title, (Time.get_ticks_usec() - t0) / 180000.0, worst, W.people.size(), W.cars.size(), get_tree().get_node_count()])
	done()
