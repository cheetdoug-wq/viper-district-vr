extends Rig
func _ready() -> void:
	await boot()
	seed(int(OS.get_environment("SEED")))
	for m in OS.get_environment("MAPS").split(","):
		await game.free_roam(m)
		await wait(10)
		var W = G.world
		var ys := {}
		for c in W.cells:
			ys[snappedf(c.y, 1.0)] = ys.get(snappedf(c.y, 1.0), 0) + 1
		var good := 0
		var all := 0
		var bad := []
		var L := []
		for i in 14:
			var a: Vector3
			var b: Vector3
			for t in 400:
				a = W.cells[randi() % W.cells.size()]
				b = W.cells[randi() % W.cells.size()]
				if absf(a.y - b.y) > 2.0 and a.distance_to(b) < 40.0:
					break
			if absf(a.y - b.y) <= 2.0:
				break
			var n: NPC = W.spawn_npc("thug", a, 0.0)
			n.dummy = true
			n.set_meta("to", b)
			n.set_meta("from", a)
			L.append(n)
		await wait(4)
		for n in L:
			n.go(n.get_meta("to"), 4.0)
			n.set_meta("len", n.path.size())
		for k in 72 * 40:
			for n in L:
				if n.pi_ < n.path.size():
					n.move(1.0 / 72.0)
				elif n.global_position.distance_to(n.get_meta("to")) > 1.0 and k % 72 == 0:
					n.go(n.get_meta("to"), 4.0)
			if k % 30 == 0:
				await get_tree().process_frame
		for n in L:
			all += 1
			if n.global_position.distance_to(n.get_meta("to")) < 1.0:
				good += 1
			else:
				bad.append("%s > %s at %s  path %d end %s" % [n.get_meta("from"), n.get_meta("to"), n.global_position, n.get_meta("len"), n.path[-1] if n.path.size() else "none"])
		ok(good == all, "%s %d of %d reach the other floor, heights %s" % [m, good, all, ys])
		for b in bad:
			print("   ", b)
	done()
