extends Rig
func _ready() -> void:
	await boot()
	for r in 3:
		game.start(2)
		for k in 400:
			if game.mode == "play": break
			await get_tree().process_frame
		await wait(10)
		P.god = true
		for n in G.world.people.duplicate():
			if n.team == "crim": G.world.remove_npc(n)
		for b in game.bombs.duplicate():
			var at: Vector3 = b.global_position
			for q in ["Handgun", "Bat"]:
				var it: Item = Item.make("gun" if q == "Handgun" else "melee", q)
				G.world.add_child(it)
				it.global_position = at + Vector3(0.05, 0.25, 0)
			await wait(30)
			for t in 1:
				if not is_instance_valid(b) or not b in game.bombs: break
				var s: Vector3 = G.world.near_spot(at, 0.7)
				P.teleport(s, 0.0)
				await wait(2)
				hand(R, at + Vector3.UP * 0.1, Vector3.DOWN, fwd())
				R.squeeze = 1.0
				await wait(30)
				if t == 0: print("  me ", s, " hand off by ", R.palm_goal().origin.distance_to(at), " hovers ", R.item)
				await secs(2.0)
				R.squeeze = 0.0
				await wait(3)
			ok(not b in game.bombs, "bomb at %s reachable" % at)
		await game.to_hub()
		await wait(20)
	done()
