extends Rig
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	var i := -1
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == "Eye in the Sky":
			i = k
	game.start(i)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	var H: Heli = game.heli
	var c: Car = game.chase
	ok(P.car == H, "sat in the helicopter")
	var clip := 9e9
	var dmin := 9e9
	var dmax := 0.0
	var seen := 0
	var n := 0
	var fast := 0.0
	var stuck := 0
	for k in 72 * 60 / 6:
		await wait(6)
		var d := P.eye().distance_to(c.global_position + Vector3.UP)
		if k > 60:
			dmin = minf(dmin, d)
			dmax = maxf(dmax, d)
			n += 1
			if G.world.ray(P.eye(), c.global_position + Vector3.UP * 1.0, 1).is_empty():
				seen += 1
			stuck += int(c.speed() < 1.0)
			fast = maxf(fast, H.linear_velocity.length())
			# rotor against houses
			for a in 8:
				var q := H.pos + Vector3.UP * 4.4
				var r: Dictionary = G.world.ray(q, q + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 12.0, 1)
				if r:
					clip = minf(clip, q.distance_to(r.position))
		if pic and k in [70, 190, 330, 470]:
			look(c.global_position)
			hand(R, P.eye() + P.cam.global_basis * Vector3(0.12, -0.16, -0.34), -P.cam.global_basis.z)
			hand(L, P.eye() + P.cam.global_basis * Vector3(-0.12, -0.2, -0.4), -P.cam.global_basis.z)
			await wait(2)
			look(c.global_position)
			await shot("he%d" % [70, 190, 330, 470].find(k))
			print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("dist %.0f..%.0f m, in sight %d%%, slow samples %d, top speed %.1f, rotor gap %.1f, truck hp %.0f, riders %d" % [dmin, dmax, 100 * seen / n, stuck, fast, clip, c.hp, G.world.people.filter(func(p): return p.alive).size()])
	ok(clip > 6.5, "rotor stays clear of the houses")
	ok(100 * seen / n > 80, "truck mostly in sight")
	# shoot a gunner, then wear the truck down
	var g0: NPC = G.world.people[0]
	g0.hit({"p": g0.center(), "seg": 0, "bone": "Spine2", "d": Vector3.DOWN, "dmg": 400.0, "gun": "Rifle", "pellets": 1, "dist": 20.0, "mine": true})
	await secs(1.5)
	ok(not g0.alive and g0.ride == null, "gunner falls off")
	c.damaged(5000, c.global_position)
	ok(not c.dead and c.hp > 100, "truck cannot be finished from the air")
	await secs(1.0)
	ok(H.state == "follow", "escorts still rolling: %s" % [game.escorts.map(func(e): return [e.kind, snappedf(e.speed(), 0.1), snappedf(e.global_position.distance_to(c.global_position), 1.0)])])
	for e in game.escorts:
		e.damaged(9999, e.global_position)
	var t0 := G.now
	while H.state != "down" and G.now - t0 < 60:
		await wait(6)
		if pic and H.state == "land" and H.pos.y < 6.0 and not has_meta("p"):
			set_meta("p", 1)
			P.cam.rotation = Vector3(-0.3, 0.0, 0)
			await shot("he4")
	ok(H.state == "down", "landed after %.0f s at %s" % [G.now - t0, H.pos])
	await wait(20)
	await tap(R, "a")
	await secs(0.5)
	ok(P.car == null and absf(P.global_position.y) < 0.6, "hopped out at %s" % P.global_position)
	if pic:
		look(H.global_position + Vector3.UP * 2.0)
		P.teleport(P.global_position + Vector3(0, 0, 7), 0.0)
		await wait(30)
		look(H.global_position + Vector3.UP * 2.0)
		await shot("he5")
	P.teleport(Vector3(-38, 0.05, 9), 0.0)
	await secs(6)
	ok(H.state in ["up", "away"], "helicopter leaves again (%s)" % H.state)
	var cr: Car = G.world.cars.filter(func(q): return q.police)[0]
	cr.enter(P)
	await wait(10)
	ok(P.car == cr, "in the cruiser at %s" % cr.global_position)
	if pic:
		P.cam.rotation = Vector3(-0.1, 0, 0)
		await shot("he6")
	cr.leave()
	c.damaged(1000, c.global_position)
	await secs(1.0)
	ok(c.dead and game.goals[2].done and game.suspect != null, "truck breaks down, driver runs")
	var s: NPC = game.suspect
	P.teleport(G.world.near_spot(c.global_position + Vector3(5, 0, 5), 2.0), 0.0)
	if pic:
		await wait(4)
		look(c.global_position)
		await shot("he7")
	var s0 := s.global_position
	await secs(8)
	ok(s.global_position.distance_to(s0) > 12, "ran %.0f m, state %s" % [s.global_position.distance_to(s0), s.state])
	s.give_up()
	await secs(0.5)
	s.cuff()
	await secs(1.0)
	ok(game.goals.all(func(q): return q.done or q.t == "evac") and game.heli.evac, "only the ride home is left, goals %s" % [game.goals.map(func(q): return q.done)])
	done()
