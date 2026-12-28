extends Rig
# how long until the first shot, how many shoot at once, who gives up
func _ready() -> void:
	await boot()
	G.opts.squad = 0
	G.opts.diff = int(OS.get_environment("DIFF")) if OS.get_environment("DIFF") != "" else 1
	await game.free_roam("Junkyard")
	P.god = true
	await wait(8)
	var W = G.world
	game.mode = "play"
	var o: Vector3 = W.near_spot(Vector3(-2, 0, 14), 0.5)
	var react := []
	var tot := {}
	for kind in ["thug", "gunman", "rifleman", "elite"]:
		var gave := 0
		var shout_gave := 0
		for r in 10:
			P.teleport(o, 0.0)
			var n: NPC = W.spawn_npc(kind, W.near_spot(o + Vector3(randf_range(-1.5, 1.5), 0, -6.5), 0.5), 0.0)
			await wait(2)
			var t0 := G.now
			var a0: int = n.clip_n
			var g: Gun = null
			if r % 2 == 0:  # a gun on them all the time
				g = Item.make("gun", "Handgun")
				W.add_child(g)
				P.R.take(g, "grip")
			var shot := -1.0
			while G.now - t0 < 7.0 and n.hostile():
				if g:
					var d: Vector3 = (n.center() - g.global_position).normalized()
					g.global_basis = Basis(d, Vector3.UP, d.cross(Vector3.UP).normalized()).orthonormalized()
				elif r % 4 == 1 and G.now - t0 > 2.0 and shot < 5.0 and Engine.get_process_frames() % 90 == 0:
					W.shout(P.eye(), (n.center() - P.eye()).normalized())
				if n.clip_n < a0 and shot < 0.0:
					shot = G.now - t0
				await get_tree().process_frame
			if n.state in ["surrender"]:
				if g: gave += 1
				else: shout_gave += 1
			if shot > 0.0:
				react.append(shot)
			if g:
				P.R.release()
				g.queue_free()
			W.people.erase(n)
			n.queue_free()
			await wait(2)
		tot[kind] = [gave, shout_gave]
	react.sort()
	print("gave up of 5 at gunpoint, of 5 without: ", tot)
	print("first shot after s: min %.1f median %.1f n %d" % [react[0], react[react.size() / 2], react.size()] if react.size() else "no shots")
	# a crew of five sees friends go down
	var end := {}
	for r in 3:
		var L := []
		for i in 5:
			L.append(W.spawn_npc(["thug", "gunman", "rifleman", "thug", "sprayer"][i], W.near_spot(o + Vector3(-5 + i * 2.5, 0, -9), 0.8), 0.0))
		await secs(2.5)
		for i in 3:
			L[i].die({"p": L[i].center(), "d": Vector3(0, 0, -1), "dmg": 40.0, "seg": 0, "bone": "Spine1"})
			await secs(2.0)
		for i in [3, 4]:
			end[L[i].state] = int(end.get(L[i].state, 0)) + 1
		for n in L:
			W.people.erase(n)
			n.queue_free()
		await wait(3)
	print("last two of the crew: ", end)
	done()
