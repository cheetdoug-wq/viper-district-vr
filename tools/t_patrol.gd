extends Rig
# a patrol shift. T = traffic, stop, calls, look
var D
var cam: Camera3D
func pic(n: String, from: Vector3, to: Vector3, fov := 70.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if cam == null:
		cam = Camera3D.new()
		add_child(cam)
	cam.fov = fov
	cam.far = 400.0
	cam.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
	cam.make_current()
	var vis: bool = G.opts.get("cull", true)
	G.opts["cull"] = false
	await wait(3)
	await shot(n)
	G.opts["cull"] = vis
	P.cam.make_current()
func _ready() -> void:
	await boot()
	game.start_patrol()
	while game.mode != "patrol":
		await get_tree().process_frame
	D = game.patrol
	P.god = true
	await wait(10)
	var want := OS.get_environment("T")
	if want == "":
		want = "traffic"
	await call("go_" + want)
	done()
func go_traffic() -> void:
	ok(D.cars.size() == 6, "six cars: %d" % D.cars.size())
	ok(D.peds.size() >= 5, "people: %d" % D.peds.size())
	D.call_wait = 999.0
	var stuck := 0
	var clash := 0
	var run := {}
	var us := 0
	for k in 40:
		var t0 := Time.get_ticks_usec()
		await secs(1.0)
		us += Time.get_ticks_usec() - t0
		for c in D.cars:
			if is_instance_valid(c):
				run[c] = float(run.get(c, 0.0)) + c.rv
				if c.rv < 0.2:
					stuck += 1
				for o in G.world.cars:
					if o != c and o.global_position.distance_to(c.global_position) < 2.6:
						clash += 1
		if k % 10 == 9:
			print("  t%d " % k, D.cars.map(func(c): return "%s %.0f,%.0f v%.1f" % [c.kind, c.global_position.x, c.global_position.z, c.rv] if is_instance_valid(c) else "-"))
	print("  seconds standing %d  overlapping %d  average %.1f m/s  tick %.2f ms" % [stuck, clash, run.values().reduce(func(a, b): return a + b, 0.0) / maxf(1.0, 40.0 * 6), us / 40.0 / Engine.physics_ticks_per_second / 1000.0])
	ok(stuck < 70, "traffic keeps moving")
	ok(clash < 6, "cars don't drive through each other")
	var moved: int = D.peds.filter(func(n): return n.global_position.distance_to(n.home) > 3.0).size()
	ok(moved >= 3, "people walk about: %d" % moved)
func go_look() -> void:
	D.call_wait = 999.0
	var j: Vector3 = D.jail.position
	await pic("pt_top", Vector3(-45, 95, 30.1), Vector3(-45, 0, 30))
	await pic("pt_jail", j + Vector3(8, 2.6, 5), j + Vector3(0, 1.2, 0))
	await pic("pt_cell", j + Vector3(1.6, 1.6, 0.2), j + Vector3(-1.5, 0.9, 0.0), 80)
	P.look_wait() if P.has_method("look_wait") else null
	await secs(3.0)
	var c: Car = D.cars[0]
	await pic("pt_car", c.to_global(Vector3(7, 2.0, 5)), c.to_global(Vector3(0, 0.8, 0)))
	var n: NPC = D.peds[0]
	await pic("pt_ped", n.global_position + n.fwd() * 3.0 + Vector3(0, 1.5, 0.6), n.global_position + Vector3.UP)
	game.open_menu()
	game.menu.go("patrol")
	await secs(0.5)
	var m: Menu = game.menu
	await pic("pt_menu", m.global_position + m.global_basis.z * 0.85, m.global_position, 60)
func siren_behind(c: Car) -> Car:
	var me: Car = D.mine
	if P.car == null:
		me.enter(P)
	for k in 260:
		if not is_instance_valid(c) or c.halt or not c.roam:
			break
		var b := Basis(Vector3.UP, c.global_rotation.y)
		me.global_transform = Transform3D(b, c.global_position + b * Vector3(-11.0, 0.05, 0))
		me.linear_velocity = b.x * c.rv
		me.angular_velocity = Vector3.ZERO
		me.siren_on = true
		await wait(1)
	return me
func go_stop() -> void:
	D.call_wait = 999.0
	await secs(2.0)
	var kind := OS.get_environment("Q")
	var c: Car = null
	for o in D.cars:
		if o.rv > 3.0:
			c = o
			break
	var q: Dictionary = D.file[c]
	q.stolen = false
	q.licence = "valid"
	q.why = "Speeding"
	q.stash = "drugs" if kind != "clean" else ""
	q.bad = false
	var me := await siren_behind(c)
	ok(c.halt, "told to pull over")
	ok(D.S.size() > 0 and D.S.stage == "stopping", "stop is on")
	D.S.q.plan = ""
	for k in 40:
		await secs(0.5)
		me.linear_velocity = Vector3.ZERO
		if c.parked:
			break
	ok(c.parked, "stopped at the kerb %s" % c.global_position)
	var b := Basis(Vector3.UP, c.global_rotation.y)
	me.global_transform = Transform3D(b, c.global_position + b * Vector3(-8.5, 0.05, -0.3))
	me.linear_velocity = Vector3.ZERO
	await secs(0.6)
	me.siren_on = false
	me.leave()
	await secs(0.3)
	var win: Vector3 = c.to_global(Vector3(c.seat_at.x + 0.1, 0, c.lo.z - 0.75))
	P.teleport(Vector3(win.x, c.global_position.y + 0.02, win.z), 0.0)
	look(c.to_global(c.seat_at))
	rest()
	await secs(2.6)
	ok(D.pad.visible, "notepad is up")
	await pic("ps_window", win + Vector3.UP * 1.9 - c.global_basis.z * 1.6 - c.global_basis.x * 0.9, c.to_global(c.seat_at))
	await pic("ps_pad", P.eye(), D.pad.global_position, 60)
	if kind == "clean":
		D.let_go()
		await secs(4.0)
		ok(is_instance_valid(c) and c.roam and c.rv > 2.0, "drives on")
		return
	D.ask_name()
	await secs(3.0)
	ok(q.known, "name checked")
	D.step_out()
	await secs(1.0)
	var n: NPC = D.S.npc
	ok(n != null and n.state == "calm", "driver stands outside")
	await pic("ps_out", n.global_position + n.fwd() * 2.6 + Vector3(0.8, 1.7, 0.5), n.global_position + Vector3.UP * 1.0)
	# the boot
	P.teleport(c.to_global(Vector3(c.lo.x - 0.8, 0.02, 0)), 0.0)
	look(c.to_global(Vector3(c.lo.x, 0.9, 0)))
	hand(R, c.to_global(Vector3(c.lo.x, 0.95, 0)), fwd())
	await wait(6)
	await grip(R, true)
	await secs(2.4)
	await grip(R, false)
	ok(q.looked and q.found == "drugs", "found it in the boot")
	for it in G.world.get_children():
		if it is Item and it.id == "EvidenceBag":
			print("  bag at ", it.global_position)
	D.S.erase("nerve")
	D.S.q.plan = ""
	P.teleport(n.global_position + n.fwd() * 1.0, 0.0)
	look(n.eye())
	await wait(5)
	D.hold_them()
	await wait(5)
	ok(n.state == "surrender", "hands up: " + n.state)
	hand(R, n.center(), fwd())
	await wait(4)
	await grip(R, true)
	await secs(0.8)
	await grip(R, false)
	ok(n.state == "cuffed", "cuffed")
	await secs(0.5)
	await pic("ps_pad2", P.eye(), D.pad.global_position, 60)
	# by the arm
	hand(R, n.center() + Vector3.UP * 0.05, fwd())
	await wait(4)
	await grip(R, true)
	ok(n.state == "led" and n.held_by == R, "taken by the arm: " + n.state)
	var door: Vector3 = D.back_door(me, -1.0) - me.global_basis.z * 0.55
	for k in 700:
		var to := door - P.global_position
		to.y = 0
		if to.length() < 0.7:
			break
		P.global_position += to.normalized() * 0.028
		hand(R, P.eye() + fwd() * 0.4 + right() * 0.2 - Vector3.UP * 0.35, fwd())
		await wait(1)
		if k == 60:
			await pic("ps_led", n.global_position + Vector3(1.9, 1.5, 1.9), n.global_position + Vector3.UP * 1.0)
			await pic("ps_led2", n.global_position - n.fwd() * 2.2 + Vector3(0, 1.6, 0.3), n.global_position + Vector3.UP * 1.0)
	await secs(0.5)
	print("  at the car: suspect to door %.2f" % (n.global_position - door).length(), " state ", n.state)
	await grip(R, false)
	await wait(5)
	ok(n.state == "seated" and D.seats.size() == 1, "in the back seat: " + n.state)
	await pic("ps_seat", me.to_global(Vector3(me.seat_at.x + 0.6, 2.3, -3.0)), me.to_global(Vector3(me.seat_at.x - 0.9, 0.9, 0)))
	# drive to the cells
	me.enter(P)
	await wait(5)
	var j: Vector3 = D.jail.position
	me.global_transform = Transform3D(Basis(Vector3.UP, 0.0), j + Vector3(6.5, 0.05, 0))
	me.linear_velocity = Vector3.ZERO
	await secs(1.0)
	ok(n.body.global_position.distance_to(me.global_position) < 2.5, "came along")
	me.leave()
	await secs(0.5)
	var bd: Vector3 = D.back_door(me, -1.0)
	P.teleport(bd - me.global_basis.z * 1.2 - Vector3.UP * 0.85, 0.0)
	look(bd)
	hand(R, bd, fwd())
	await wait(4)
	await grip(R, true)
	await wait(4)
	ok(n.state == "led" and n.held_by == R, "out again: " + n.state)
	var cell: Dictionary = D.cells[1]
	for k in 420:
		var to: Vector3 = j + cell.at + Vector3(1.55, 0, 0) - P.global_position
		to.y = 0
		if to.length() < 0.15:
			break
		P.global_position += to.normalized() * 0.03
		look(P.eye() + Vector3(-1, -0.1, 0))
		hand(R, P.eye() + fwd() * 0.55 - Vector3.UP * 0.35, fwd())
		await wait(1)
	hand(R, j + cell.at + Vector3(0.1, 1.2, 0), fwd())
	await secs(0.6)
	print("  suspect at ", n.global_position - j, " player ", P.global_position - j)
	await grip(R, false)
	P.global_position = j + Vector3(2.2, 0.05, 0.6)
	for k in 12:
		await secs(0.5)
		if n.state == "jailed":
			break
	ok(n.state == "jailed" and cell.door.locked, "locked up: %s door %.2f" % [n.state, cell.door.a])
	await secs(0.5)
	await pic("ps_cell", j + Vector3(2.6, 1.7, 1.4), j + cell.at + Vector3.UP * 0.9)
	ok(int(G.save.patrol.booked) >= 1, "booked %d, points %d" % [G.save.patrol.booked, G.save.patrol.xp])
	print("  notes: ", game.toast_l.text, " | ", D.words().replace("\n", " / "))
func go_chase() -> void:
	for i in 3:
		D.call = {}
		D.make_call("chase")
		var c: Car = D.call.car
		var L := []
		for k in 12:
			await secs(1.0)
			L.append("%.0f" % c.speed())
			if c.speed() < 2.0:
				var near = null
				for o in G.world.cars:
					if o != c and (near == null or o.global_position.distance_to(c.global_position) < near.global_position.distance_to(c.global_position)):
						near = o
				var h: Dictionary = G.world.ray(c.to_global(Vector3(c.hi.x + 0.1, 0.5, 0)), c.to_global(Vector3(c.hi.x + 3.0, 0.5, 0)), 1 | 32, [c.get_rid()])
				print("    slow at %s ri %d near %s roam %s unit %s in car-space %s ahead %s" % [c.global_position, c.ri, near.kind, near.roam, near.has_meta("unit"), c.to_local(near.global_position), h.get("collider")])
			if k == 3:
				P.teleport(G.world.near_spot(c.global_position + Vector3(12, 0, 0), 3.0), 0.0)
		print("  ", c.kind, " ", L, " at ", c.global_position)
		ok(L.filter(func(q): return absf(float(q)) > 7.0).size() >= 7, "keeps running")
		c.floor_hp = 0.0
		c.damaged(9999.0, c.global_position)
		await secs(0.5)
		for n in D.call.get("who", []):
			n.state = "surrender"
			n.cuff()
		await secs(0.6)
func count() -> Array:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func go_perf() -> void:
	RenderingServer.render_loop_enabled = false
	var sum := [0, 0]
	var worst := [0, 0]
	for i in 12:
		P.teleport(G.world.near_spot([Vector3(-45, 0.1, 42), Vector3(-4, 0.1, 6), Vector3(60, 0.1, -4), Vector3(-80, 0.1, -40)][i % 4], 2.0), i * TAU / 7.0)
		await secs(0.5)
		var a: Array = await count()
		for k in 2:
			sum[k] += a[k]
			worst[k] = maxi(worst[k], a[k])
	RenderingServer.render_loop_enabled = true
	print("== patrol draws avg %d max %d  tris avg %dk max %dk" % [sum[0] / 12, worst[0], sum[1] / 12000, worst[1] / 1000])
func clean() -> void:
	D.done_stop()
	D.S = {}
	D.call = {}
	D.call_wait = 999.0
	game.chase = null
	for n in D.ours.duplicate():
		if is_instance_valid(n):
			G.world.remove_npc(n)
	D.ours.clear()
func go_bad() -> void:
	D.call_wait = 999.0
	await secs(1.0)
	for what in ["run", "shoot", "wanted", "bump"].filter(func(w): return OS.get_environment("Q") in ["", w]):
		var c: Car = D.cars.filter(func(o): return is_instance_valid(o) and o.roam and not o.halt)[0]
		var q: Dictionary = D.file[c]
		q.licence = "warrant" if what in ["wanted", "shoot"] else "valid"
		q.stash = ""
		q.stolen = false
		D.pull_over(c)
		if D.S.is_empty():
			clean()
			continue
		D.S.q.plan = what if what in ["run", "shoot"] else ""
		for k in 60:
			await secs(0.5)
			if c.parked:
				break
		ok(c.parked, what + ": parked")
		if what == "bump":
			P.teleport(G.world.near_spot(c.global_position + Vector3(8, 0, 8), 4.0), 0.0)
			await secs(0.5)
			c.damaged(3.0, c.global_position)
			await secs(1.0)
			ok(not c.roam and D.S.is_empty(), "hitting the car breaks it out of the traffic")
			await secs(3.0)
			ok(c.driver == null, "driver got out")
			clean()
			continue
		var win: Vector3 = c.to_global(Vector3(c.seat_at.x + 0.1, 0, c.lo.z - 0.75))
		P.teleport(Vector3(win.x, c.global_position.y + 0.02, win.z), 0.0)
		look(c.to_global(c.seat_at))
		await secs(2.4)
		if what == "run":
			var n: NPC = D.call.who[0] if D.call.size() else null
			ok(n != null and n.state == "flee", "bails out and runs")
			await secs(3.0)
			ok(n.global_position.distance_to(P.global_position) > 5.0, "gets away from you: %.0f m" % n.global_position.distance_to(P.global_position))
		else:
			D.ask_name()
			await secs(2.8)
			ok(D.S.is_empty() or D.S.q.known, "name back")
			if what == "shoot":
				await secs(5.5)
				var n: NPC = D.call.who[0] if D.call.size() else null
				ok(n != null and n.hostile(), "comes out fighting: %s %s" % [n.state if n else "-", n.gun if n else ""])
			else:
				ok(D.why_hold(D.S.q) != "", "there's a reason to hold them: " + D.why_hold(D.S.q))
				D.hold_them()
				await wait(5)
				var n: NPC = D.S.npc
				ok(n and n.state == "surrender", "out of the car with hands up")
				n.cuff()
				await wait(5)
				ok(D.pad_for == "cuffed", "pad offers the wagon")
				D.wagon()
				P.teleport(G.world.near_spot(P.global_position + Vector3(25, 0, 0), 3.0), 0.0)
				await secs(9.0)
				ok(not is_instance_valid(n) or n.is_queued_for_deletion(), "wagon took them")
		clean()
	# somebody on foot
	var n: NPC = D.peds[0]
	P.teleport(n.global_position + n.fwd() * 0.7, 0.0)
	look(n.eye())
	hand(R, n.center(), fwd())
	await wait(4)
	await grip(R, true)
	await wait(3)
	ok(D.S.size() > 0 and D.S.npc == n and D.pad.visible, "touch somebody to stop them")
	D.S.q.plan = ""
	await secs(2.2)
	await grip(R, false)
	ok(D.S.q.frisked, "searched them")
	D.let_go()
	await secs(1.0)
	ok(n.state == "calm" and not n.talk, "walks on")
	n.scared(P.feet())
	await secs(1.0)
	ok(n.vel.length() > 2.0, "scared people run: %.1f" % n.vel.length())
func go_seat() -> void:
	D.call = {}
	D.make_call("knife")
	await secs(0.8)
	var n: NPC = D.call.who[0]
	n.drop_gun()
	n.state = "surrender"
	n.cuff()
	D.seat_in(n, D.mine, -1.0)
	await wait(8)
	var me: Car = D.mine
	P.teleport(me.global_position + Vector3(0, 0, 12), 0.0)
	await pic("pq_side", me.to_global(Vector3(-0.8, 1.35, -2.6)), me.to_global(Vector3(-0.8, 0.8, 0)), 60)
	await pic("pq_front", me.to_global(Vector3(0.1, 1.25, 0.0)), me.to_global(Vector3(-1.4, 0.85, -0.4)), 85)
	D.S = {}
	game.open_menu()
	game.menu.go("patrol")
	await secs(0.4)
	var m: Menu = game.menu
	await pic("pt_menu", m.global_position + m.global_basis.z * 0.85, m.global_position, 60)
	game.toast_l.visible = false
func go_end() -> void:
	D.call = {}
	D.make_call("robbery")
	await secs(0.8)
	var n: NPC = D.call.who[0]
	n.drop_gun()
	n.state = "surrender"
	n.cuff()
	n.state = "led"
	D.seat_in(n, D.mine, 1.0)
	await wait(5)
	ok(n.state == "seated", "one in the back")
	P.god = false
	P.damage(9999.0, P.eye() + Vector3.FORWARD * 3.0)
	await secs(6.0)
	ok(P.alive and game.mode == "patrol", "back on the shift after going down: " + game.mode)
	ok(D.call.is_empty() and D.seats.size() == 1, "call dropped, suspect still in the car")
	P.god = true
	D.points(400, "")
	ok("Pump" in G.save.own and "wear:ride:Classic" in G.save.own, "promotion gave the gun and the car")
	await game.to_hub()
	await secs(1.0)
	ok(game.mode == "hub" and game.patrol == null and not is_instance_valid(n), "back in the yard, all gone")
	ok(get_tree().root.find_children("*", "Body", true, false).filter(func(b): return b.get_parent() is Car and b.get_parent().crew == null).is_empty(), "nobody left behind")
	await game.start_patrol()
	await secs(1.0)
	ok(game.mode == "patrol" and game.patrol.cars.size() == 6, "a second shift")
	await game.start(0)
	await secs(1.0)
	ok(game.mode == "play" and game.patrol == null, "straight into a mission")
func go_long() -> void:
	var worst := [0, 0, 0]
	var seen := {}
	for k in 28:
		D.call_wait = minf(D.call_wait, 1.0)
		await secs(3.0)
		if D.call.size():
			seen[D.call.t] = int(seen.get(D.call.t, 0)) + 1
			D.call.left -= 45.0
		if k % 4 == 1:
			P.teleport(G.world.near_spot(Vector3(randf_range(-85, 85), 0.1, randf_range(-65, 65)), 6.0) + Vector3.UP * 0.05, 0.0)
		if k % 5 == 2:
			for c in D.cars:
				if is_instance_valid(c) and c.roam:
					c.damaged(5.0, c.global_position)
					break
		worst = [maxi(worst[0], G.world.people.size()), maxi(worst[1], G.world.cars.size()), maxi(worst[2], get_tree().get_node_count())]
		if k % 7 == 6:
			print("  %ds people %d cars %d (traffic %d wrecks %d) ours %d nodes %d file %d call %s" % [k * 3, G.world.people.size(), G.world.cars.size(), D.cars.size(), D.wrecks.size(), D.ours.size(), get_tree().get_node_count(), D.file.size(), D.call.get("title", "-")])
	print("  most people %d cars %d nodes %d  calls %s" % [worst[0], worst[1], worst[2], seen])
	ok(worst[0] <= 20, "never too many people")
	ok(worst[1] <= 30, "never too many cars")
func go_calls() -> void:
	var only := OS.get_environment("Q")
	for k in D.CALLS:
		if only != "" and not k in only.split(","):
			continue
		var P0: Vector3 = G.world.spawn_at
		D.call = {}
		D.make_call(k)
		await secs(0.8)
		var who: Array = D.call.get("who", [])
		ok(D.call.size() > 0 and (who.size() > 0 or D.call.car), "%s: %d people, car %s, at %s" % [k, who.size(), D.call.car, D.call.at])
		if who.size() == 0 and D.call.car == null:
			continue
		if D.call.car == null:
			P.teleport(G.world.near_spot(who[0].global_position + Vector3(7, 0, 0), 2.0) + Vector3.UP * 0.05, 0.0)
			look(who[0].eye())
			await secs(2.0)
			await pic("pc_" + k, who[0].global_position + Vector3(3.0, 1.9, 2.6), who[0].global_position + Vector3.UP * 0.9)
			print("   ", who.map(func(n): return [n.kind, n.state, n.gun]))
			for n in who:
				if is_instance_valid(n) and n.alive:
					if n.state == "calm":
						n.team = "crim"
					n.drop_gun()
					n.state = "surrender"
					n.cuff()
			if D.call.has("free"):
				D.call.free.cuff()
			await secs(0.6)
			ok(D.call.is_empty(), k + " is over")
		else:
			var c: Car = D.call.car
			await secs(4.0)
			print("   %s roam %s speed %.1f chase %s" % [c.kind, c.roam, c.speed() if not c.roam else c.rv, game.chase == c])
			if k == "chase":
				ok(c.speed() > 5.0, "running")
				c.floor_hp = 0.0
				c.damaged(9999.0, c.global_position)
				for z in 6:
					await secs(0.15)
					print("    ", D.call.get("who", "over"), " ", D.call.get("who", []).map(func(n): return [n.state, n.alive, n.global_position.distance_to(P.global_position)] if is_instance_valid(n) else "gone"), game.toast_q)
				ok(D.call.get("who", []).size() == 1, "driver bails out")
				for n in D.call.get("who", []):
					n.state = "surrender"
					n.cuff()
				await secs(0.6)
				ok(D.call.is_empty(), "chase is over")
		for n in D.ours.duplicate():
			if is_instance_valid(n):
				G.world.remove_npc(n)
		game.queue.clear()
	print("  points ", G.save.patrol.xp, " cash ", G.save.cash)
