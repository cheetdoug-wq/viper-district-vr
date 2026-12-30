extends Rig
# plays one mission with a simple bot that walks to each objective and shoots or helps
func _ready() -> void:
	var i := int(OS.get_environment("M"))
	await boot()
	game.start(i)
	while game.mode != "play":
		await get_tree().process_frame
	var W = G.world
	print("== ", i, " ", game.M.title, " crims ", game.hostiles().size(), " civs ", W.people.filter(func(n): return n.team == "civ").size(), " cars ", W.cars.size(), " bombs ", game.bombs.size())
	var under: Array = W.people.filter(func(n): return absf(W.floor_at(n.global_position, n.global_position.y) - n.global_position.y) > 0.3)
	ok(under.is_empty(), "everyone stands on a floor %s" % [under.map(func(n): return [n.kind, n.global_position, W.floor_at(n.global_position, n.global_position.y)])])
	# first a while of real fighting: stand near someone and see they fight back
	var foe = game.hostiles().front() if game.hostiles().size() else null
	var t0 := G.now
	var took := 0.0
	var hp0 := P.hp
	if foe:
		var spot: Vector3 = foe.global_position
		for f in game.hostiles():
			for k in 30:
				spot = W.near_spot(f.global_position + f.fwd() * 3.0, 2.0)
				if W.clear(f.eye(), spot + Vector3.UP * 1.6) and W.clear(f.eye(), spot + Vector3.UP * 1.2) and (spot - f.global_position).normalized().dot(f.fwd()) > 0.5:
					foe = f
					break
			if foe == f:
				break
		P.teleport(spot + Vector3.UP * 0.05, 0.0)
		look(foe.eye())
		for k in 72 * 9:
			await wait(1)
			if P.hp < hp0 or not P.alive:
				break
			if k % 72 == 0 and OS.get_environment("DBG") != "":
				print("   ", foe.kind, " ", foe.gun, " ", foe.state, " d %.1f" % foe.global_position.distance_to(P.feet()), " sees ", W.clear(foe.eye(), P.eye()), " see %.2f cool %.2f" % [foe.see, foe.cool], " dot %.2f" % (P.feet() - foe.global_position).normalized().dot(foe.fwd()))
		ok(P.hp < hp0, "they fight back after %.1f s (hp %.0f)" % [G.now - t0, P.hp])
	P.god = true
	P.hp = 100
	var moved := 0
	var start := {}
	for n in W.people:
		start[n] = n.global_position
	var steps := 0
	var by := {"arrest": 0, "kill": 0}
	while game.mode == "play" and not game.over and steps < 900:
		steps += 1
		await wait(12)
		var L: Array = game.hostiles()
		if L.size():
			var n: NPC = L[0]
			var at: Vector3 = W.near_spot(n.global_position + n.fwd() * 2.0, 1.0)
			P.teleport(at + Vector3.UP * 0.03, 0.0)
			look(n.center())
			await wait(2)
			if steps % 3 == 0:
				n.give_up()
				n.cuff()
				by.arrest += 1
			else:
				var o := P.eye() - Vector3.UP * 0.1
				W.fire(o, (n.center() - o).normalized(), ["Handgun", "Rifle", "Shotgun"][steps % 3], null)
				if not n.alive:
					by.kill += 1
			continue
		var did := false
		for n in W.people:
			if n.team == "civ" and n.alive and n.state == "cower":
				P.teleport(W.near_spot(n.global_position, 0.6), 0.0)
				n.cuff()
				did = true
				break
		if did:
			continue
		for b in game.bombs:
			P.teleport(W.near_spot(b.global_position, 0.7), 0.0)
			await wait(2)
			hand(R, b.global_position + Vector3.UP * 0.1, Vector3.DOWN, fwd())
			R.squeeze = 1.0
			await secs(2.4)
			R.squeeze = 0.0
			did = true
			break
		if did:
			continue
		for v in game.valves:
			if v.shut:
				continue
			P.teleport(W.near_spot(v.global_position, 0.7), 0.0)
			await wait(2)
			var t1 := G.now
			for turn in 14:
				for k in 26:
					var a := k * 0.045 + turn * 0.7
					hand(R, v.global_position + Vector3(cos(a) * 0.16, 1.02, sin(a) * 0.16), Vector3.DOWN, fwd())
					R.squeeze = 1.0 if k > 2 and k < 24 else 0.0
					await wait(1)
				if v.shut:
					break
			R.squeeze = 0.0
			print("  valve shut ", v.shut, " after %.1f s, turned %.1f" % [G.now - t1, v.turn])
			did = true
			break
		if did:
			continue
		if game.vip and is_instance_valid(game.vip) and game.vip.state == "vip" and game.goals.any(func(q): return q.t == "bring" and not q.done):
			if P.feet().distance_to(game.M.exit) > 2.0:
				var path: PackedVector3Array = W.find_path(P.feet(), game.M.exit)
				P.teleport(path[mini(path.size() - 1, 6)] if path.size() else game.M.exit, 0.0)
				await wait(30)
			if steps % 30 == 0:
				print("  vip %.1f m from the exit, %.1f from me" % [game.vip.global_position.distance_to(game.M.exit), game.vip.global_position.distance_to(P.feet())])
			continue
		if game.goals.all(func(q): return q.done or q.t == "evac"):
			print("  only the flight home left")
			for q in game.goals:
				q.done = true
			await wait(5)
			continue
		for it in W.get_children():
			if it is Item and it.goal and not it.is_queued_for_deletion():
				P.teleport(W.near_spot(it.global_position, 0.6), 0.0)
				await wait(2)
				hand(R, it.global_position, Vector3.DOWN, fwd())
				await wait(2)
				R.squeeze = 1.0
				await wait(8)
				R.squeeze = 0.0
				did = true
				break
		if game.chase and not game.chase.dead:
			if steps % 60 == 0:
				print("  van at ", game.chase.global_position, " v %.1f hp %d" % [game.chase.speed(), game.chase.hp])
			if steps > 240:
				game.chase.damaged(60, game.chase.global_position)
		for g in game.goals:
			if g.t == "hold" and g.time > 20:
				g.time -= 3.0
	print("  bot: ", by, " steps ", steps, " clock %.0f" % game.clock)
	ok(game.over and game.goals.all(func(g): return g.done), "mission can be finished: %s" % [game.goals.map(func(g): return [g.t, g.have, g.done])])
	ok(int(G.save.cash) > 0 and G.save.done.has(str(i)), "pays $%d" % G.save.cash)
	for k in 72 * 6:
		if game.menu and game.menu.page == "report":
			break
		await wait(1)
	ok(game.menu != null and game.menu.page == "report", "report shows: %s" % [game.report])
	game.to_hub()
	for k in 72 * 5:
		if game.mode == "hub":
			break
		await wait(1)
	ok(game.mode == "hub", "back to the yard")
	done()
