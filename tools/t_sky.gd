extends Rig
# where a helicopter can hang over each map
func _ready() -> void:
	await boot()
	for m in OS.get_environment("MAPS").split(","):
		game.free_roam(m)
		while game.mode != "free":
			await get_tree().process_frame
		var W = G.world
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for c in W.cells:
			lo = lo.min(c)
			hi = hi.max(c)
		print("== ", m, " cells ", W.cells.size(), " ", lo, " ", hi, " spawn ", W.spawn_at, " crim ", W.data.spawn.criminal.size(), " pads ", W.data.get("pads", []))
		var good := []
		for k in 5000:
			var c: Vector3 = W.cells[randi() % W.cells.size()]
			if good.any(func(q): return Vector2(q[1].x - c.x, q[1].z - c.z).length() < 7.0):
				continue
			var a := c + Vector3.UP * 0.6
			if W.ray(a, a + Vector3.UP * 60.0, 1):
				continue
			var r := 14.0
			for h in [9.0, 13.0]:
				for d in 12:
					var o: Vector3 = c + Vector3.UP * h
					var q: Dictionary = W.ray(o, o + Vector3(cos(d * TAU / 12), 0, sin(d * TAU / 12)) * 14.0, 1)
					if q:
						r = minf(r, o.distance_to(q.position))
			if r > 6.5:
				good.append([r, c])
		good.sort_custom(func(x, y): return x[0] > y[0])
		for g in good.slice(0, 14):
			print("   %.1f  %s" % [g[0], g[1].snapped(Vector3.ONE * 0.1)])
	done()
