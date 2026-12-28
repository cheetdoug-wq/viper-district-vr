extends Rig
# plays a rope raid by its title: T="Black Water"
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	var want := OS.get_environment("T")
	var i := -1
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == want:
			i = k
	G.opts.squad = 2
	game.start(i)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	var H = game.heli
	var tag := want.substr(0, 3).to_lower()
	ok(P.car == H and H.rider == P, "%s: sitting in the helicopter, %d inside with you, %d targets below" % [want, H.mates.size(), game.decks.size()])
	var clip := 9e9
	var t0 := G.now
	var seen := 0
	var n := 0
	var snapped := false
	while H.state != "hover" or H.rope == null:
		await wait(6)
		for a in 8:
			var q: Vector3 = H.pos + Vector3.UP * 3.6
			var r: Dictionary = G.world.ray(q, q + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 12.0, 1)
			if r:
				clip = minf(clip, q.distance_to(r.position))
		if H.state == "circle":
			n += 1
			for d in game.decks:
				if is_instance_valid(d) and d.hostile() and G.world.ray(P.eye(), d.center(), 1).is_empty():
					seen += 1
					break
			if pic and G.now - t0 > 11.0 and not snapped:
				snapped = true
				look(game.M.rope.get("ring", game.M.rope.at))
				await shot("rp_%s0" % tag)
			if G.now - t0 > 24.0:  # shoot them
				for d in game.decks:
					if is_instance_valid(d) and d.hostile():
						d.hit({"p": d.center(), "seg": 0, "bone": "Spine2", "d": Vector3.DOWN, "dmg": 900.0, "gun": "Rifle", "pellets": 1, "dist": 20.0, "mine": true})
						break
		if want == "Convoy":
			if G.now - t0 > 14.0:
				for e in game.escorts:
					e.damaged(9999, e.global_position)
			if G.now - t0 > 17.0 and not game.chase.dead:
				game.chase.damaged(9999, game.chase.global_position)
		if G.now - t0 > 80:
			break
	ok(H.rope != null, "rope out after %.0f s, rotor gap %.1f, targets in sight %d%%" % [G.now - t0, clip, 100 * seen / maxi(1, n)])
	ok(clip > 6.2, "rotor clear of the buildings")
	if H.rope == null:
		done()
		return
	await secs(1.2)
	if pic:
		look(H.to_global(Vector3(0.7, 0.4, 3.0)))
		await shot("rp_%s1" % tag)
	var rp = H.rope
	var y0 := P.eye().y
	# take hold of it with the right hand
	var at: Vector3 = rp.at(P.eye().y - 0.25)
	print("rope is %.2f m from the eyes" % Vector2(at.x - P.eye().x, at.z - P.eye().z).length())
	R.squeeze = 0.0
	hand(R, at, (at - P.eye()).normalized())
	await wait(3)
	for k in 20:
		at = rp.at(P.eye().y - 0.25)
		var off: Vector3 = R.palm_goal().origin - R.grip_node.global_position
		hand(R, at - off, (at - P.eye()).normalized())
		await wait(1)
	await grip(R, true)
	ok(P.line == rp and P.car == null, "on the rope by hand (line %s)" % (P.line != null))
	if P.line == null:
		R.squeeze = 0.0
		await wait(4)
		await tap(R, "a")
		ok(P.line == rp, "on the rope with A")
	var top := 0.0
	var jump := 0.0
	var last := P.eye()
	var took := G.now
	var shot1 := false
	while P.line and G.now - took < 12:
		at = rp.at(P.eye().y + 0.05)
		hand(R, at, fwd())
		hand(L, rp.at(P.eye().y - 0.25), fwd())
		L.squeeze = 1.0
		await wait(1)
		var v := last.distance_to(P.eye()) * 72.0
		if G.now - took > 0.4:
			jump = maxf(jump, v)
		top = maxf(top, rp.v)
		last = P.eye()
		if pic and not shot1 and P.eye().y < y0 - 4.6:
			shot1 = true
			P.cam.rotation = Vector3(-0.15, P.cam.rotation.y, 0)
			await shot("rp_%s2" % tag)
			look(H.pos)
			await shot("rp_%s3" % tag)
	R.squeeze = 0.0
	L.squeeze = 0.0
	ok(P.line == null, "down in %.1f s, top %.1f m/s, eye never faster than %.1f m/s" % [G.now - took, top, jump])
	ok(absf(P.global_position.y - game.drop_at.y) < 0.6 and G.world.cell(P.global_position, P.global_position.y) >= 0, "standing on the floor at %s" % P.global_position)
	ok(game.goals.any(func(g): return g.t == "rope" and g.done), "rope goal ticked")
	var w0 := G.now
	while G.now - w0 < 9.0:
		await wait(6)
		if pic and not has_meta("m") and G.world.people.any(func(p): return p.on_rope):
			set_meta("m", 1)
			await secs(0.5)
			P.cam.rotation = Vector3(-0.1, 0, 0)
			var c := fwd()
			look(rp.at(P.eye().y + 2.0) if is_instance_valid(rp) else H.pos)
			await shot("rp_%s4" % tag)
	var men: Array = G.world.people.filter(func(p): return p.team == "cop" and p.alive)
	ok(men.size() == 2 and men.all(func(m): return m.on_rope == null and m.global_position.distance_to(P.global_position) < 18.0), "two officers came down too %s" % [G.world.people.filter(func(p): return p.team == "cop").map(func(m): return [m.alive, m.on_rope != null, snappedf(m.global_position.distance_to(P.global_position), 0.1)])])
	ok(not is_instance_valid(H) or H.state in ["up", "away"], "helicopter leaves (%s)" % (H.state if is_instance_valid(H) else "gone"))
	# finish the job
	for k in 40:
		for p in G.world.people:
			if p.hostile():
				p.hit({"p": p.center(), "seg": 0, "bone": "Spine2", "d": Vector3.DOWN, "dmg": 3000.0, "gun": "Rifle", "pellets": 1, "dist": 20.0, "mine": true})
		for it in G.world.get_children():
			if it is Item and it.goal:
				game.objective_item(it)
		for c in G.world.people:
			if c.team == "civ" and c.alive and c.state == "cower":
				c.cuff()
		for g in game.goals:
			if g.t == "hold":
				g.time = minf(g.time, 1.0)
		game.clock = maxf(game.clock, 300.0)
		await secs(0.5)
		if game.goals.all(func(g): return g.done or g.t == "evac"):
			break
	print("left: ", game.goals.filter(func(g): return not g.done).map(func(g): return g.t), " over ", game.over)
	if game.goals.any(func(g): return g.t == "evac"):
		await secs(1.0)
		H = game.heli
		ok(is_instance_valid(H) and H.evac, "Air One comes back")
		var e0 := G.now
		var gap := 9e9
		while H.state != "down" and G.now - e0 < 50:
			await wait(6)
			for a in 8:
				var q: Vector3 = H.pos + Vector3.UP * 3.6
				var r: Dictionary = G.world.ray(q, q + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 12.0, 1)
				if r:
					gap = minf(gap, q.distance_to(r.position))
		ok(H.state == "down", "landed after %.0f s, rotor gap %.1f" % [G.now - e0, gap])
		P.teleport(H.to_global(Vector3(0.75, 0.05, 1.75)), 0.0)
		if pic:
			P.teleport(H.to_global(Vector3(2.5, 0.05, 7.5)), 0.0)
			look(H.pos + Vector3.UP * 1.6)
			await shot("rp_%s5" % tag)
			P.teleport(H.to_global(Vector3(0.75, 0.05, 1.75)), 0.0)
		await wait(10)
		await tap(R, "a")
		await wait(4)
		ok(P.car == H, "climbed aboard")
		await secs(6.0)
	ok(game.over and G.save.done.has(str(i)), "mission complete")
	done()
