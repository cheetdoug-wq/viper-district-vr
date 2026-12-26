extends Rig
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	G.opts.diff = 1
	var mi := int(OS.get_environment("MI"))
	if pic:
		game.open_menu()
		game.menu.sel = 9
		game.menu.draw()
		await wait(20)
		P.cam.look_at(game.menu.global_position)
		await shot("ta0")
		game.close_menu()
	game.start(mi)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	var W = G.world
	var locks: Array = W.doors.filter(func(d): return d.locked)
	print("doors ", W.doors.size(), " locked ", locks.size(), " charge ", P.slots.any(func(s): return is_instance_valid(s.item) and s.item.id == "BreachCharge"))
	var cops: Array = W.people.filter(func(n): return n.team == "cop")
	ok(cops.size() == 2, "two officers came along")
	await secs(1)
	if pic:
		look(cops[0].center().lerp(cops[1].center(), 0.5))
		await wait(20)
		await shot("ta1")
	# they keep up
	var to: Vector3 = W.near_spot(P.feet() + Vector3(6, 0, 2), 5.0)
	P.teleport(to, 0.0)
	await secs(7)
	ok(cops.all(func(n): return n.global_position.distance_to(P.feet()) < 4.5 or n.foe != null or n.job != null), "officers follow %s" % [cops.map(func(n): return snappedf(n.global_position.distance_to(P.feet()), 0.1))])
	# breach a door by hand
	if locks.is_empty() and W.doors.size():
		W.doors[0].locked = true
		locks = [W.doors[0]]
	if locks.size():
		var d: Door = locks[0]
		var n_: Vector3 = d.global_basis * (Vector3(0, 0, 1) if d.half.x > d.half.z else Vector3(1, 0, 0))
		var c: Vector3 = d.to_global(d.ctr)
		var side := 1.0 if W.floor_at(c + n_ * 0.8, d.global_position.y + 0.1) > -900 else -1.0
		P.teleport(Vector3(c.x, d.global_position.y + 0.1, c.z) + n_ * side * 0.75, atan2(n_.x * side, n_.z * side))
		await wait(10)
		ok(d.locked and absf(d.a) < 0.02, "locked door holds")
		var tries := 0
		while d.locked and tries < 8:
			tries += 1
			var from: Vector3 = d.tip() + n_ * side * 0.5 + Vector3.UP * 0.3
			hand(R, from, -n_ * side)
			await wait(8)
			for k in 7:
				hand(R, from.lerp(d.tip() + n_ * side * 0.02, (k + 1) / 7.0), -n_ * side)
				await wait(1)
			await wait(14)
		ok(not d.locked, "punched open in %d hits, angle %.2f" % [tries, d.a])
		await secs(0.6)
		ok(absf(d.a) > 0.5, "flies open %.2f" % d.a)
		if pic:
			look(c)
			await shot("ta2")
		# a charge
		if locks.size() > 1:
			d = locks[1]
		else:
			d.locked = true
			d.lock_hp = 1.0
			d.a = 0
		n_ = d.global_basis * (Vector3(0, 0, 1) if d.half.x > d.half.z else Vector3(1, 0, 0))
		var it := Item.make("nade", "BreachCharge")
		W.add_child(it)
		it.global_position = d.to_global(d.ctr) + n_ * 0.14
		await wait(12)
		ok(it.stuck_to == d, "charge sticks to the door")
		P.teleport(W.near_spot(d.global_position + n_ * 5.0, 2.0), 0.0)
		look(d.to_global(d.ctr))
		if pic:
			await shot("ta3")
		await secs(3.6)
		ok(not d.locked and not is_instance_valid(it), "charge takes the door out")
	# somebody pretending
	var L: Array = game.hostiles().filter(func(n): return not n.K.get("boss", false))
	if L.size():
		var f: NPC = L[0]
		for n in cops:
			n.dummy = true
		P.teleport(W.near_spot(f.global_position + f.fwd() * 3.5, 1.0), 0.0)
		f.give_up()
		f.fake_t = 1.0
		await secs(1.6)
		ok(f.state == "fight" and f.gun == "Handgun", "fake surrender draws a pistol (%s %s)" % [f.state, f.gun])
		if pic:
			look(f.center())
			await shot("ta4")
		for n in cops:
			n.dummy = false
		var h0 := f.hp
		for n in cops:
			n.global_position = W.near_spot(P.feet() + Vector3(0.6, 0, 0.6), 0.8)
		await secs(6)
		ok(f.hp < h0 or not f.alive or not f.hostile(), "officers shoot back (hp %.0f of %.0f, %s)" % [f.hp, h0, f.state])
	L = game.hostiles().filter(func(n): return not n.K.get("boss", false) and not n.body.ragged)
	if L.size():
		var f: NPC = L[0]
		P.teleport(W.near_spot(f.global_position + f.fwd() * 5.0, 1.5), 0.0)
		for n in W.people:
			if n.hostile() and n != f:
				n.hit({"p": n.center(), "seg": 0, "bone": "Spine2", "d": Vector3.FORWARD, "dmg": 2000.0, "gun": "Handgun", "pellets": 1, "dist": 5.0, "mine": true})
		for n in cops:
			n.global_position = W.near_spot(P.feet(), 1.2)
		f.give_up()
		f.fake_t = -1.0
		await secs(8)
		if f.state != "cuffed":
			for n in cops:
				print("  officer ", n.state, " job ", n.job, " foe ", n.foe.kind if n.foe_ok() else "-", " dist %.1f" % n.global_position.distance_to(f.global_position), " path ", n.path.size(), " ", n.pi_, " busy %.1f" % n.busy_t, " fake %.1f" % f.fake_t, " alive ", n.alive, " y ", n.global_position.y, " ", f.global_position.y)
		ok(f.state == "cuffed", "an officer cuffs them (%s)" % f.state)
	for n in W.people:
		if n.team == "civ":
			n.cuff()
	for n in game.hostiles():
		n.give_up()
		n.cuff()
	await secs(6)
	ok(game.over and game.menu != null and game.menu.page == "report", "report: %s" % [game.report])
	if pic and game.menu:
		P.cam.look_at(game.menu.global_position)
		await wait(20)
		await shot("ta5")
	# a random raid
	game.start(Data.RAID_ID)
	while game.mode != "play":
		await get_tree().process_frame
	print("raid: ", game.M.map, " ", game.M.title, " ", game.M.enemies, " ", game.M.goals.map(func(g): return g.t), " dark ", game.M.get("dark", false))
	if pic:
		P.cam.rotation = Vector3.ZERO
		RenderingServer.global_shader_parameter_set("g_power", float(Data.MAPS[game.M.map].power) * 0.22)
		await wait(30)
		await shot("ta6")
	done()
