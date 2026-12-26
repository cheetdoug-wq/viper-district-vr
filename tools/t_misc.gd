extends Rig
func _ready() -> void:
	await boot()
	var W = G.world
	# --- ladder on the climbing tower: rungs at z -5.2..-6.6 on the x=24 face
	P.teleport(Vector3(23.5, 0.02, -5.9), -PI / 2)
	await wait(10)
	var h := [L, R]
	var top := 0.0
	var y := 1.38
	for i in 9:
		var a: Hand = h[i % 2]
		var o: Hand = h[(i + 1) % 2]
		var z := -5.9 + (0.15 if a == R else -0.15)
		var rung := Vector3(23.86, 0.54 + 0.42 * floorf((y - 0.54) / 0.42 + 0.5), z)
		await move(a, rung + Vector3(-0.03, 0.03, 0), Vector3(1, 0, 0), 10)
		await grip(a, true)
		if i == 0:
			ok(a.climb_on, "hand holds the rung")
		o.squeeze = 0.0
		await wait(3)
		var g := a.grip_node.global_position
		# pull down 0.42 m relative to the body
		for k in 24:
			a.grip_node.position.y -= 0.42 / 24
			a.aim_node.position.y -= 0.42 / 24
			await wait(1)
		top = maxf(top, P.global_position.y)
		y += 0.42
		if y > 3.0:
			break
	print("  height climbed ", top)
	ok(top > 1.2, "climbs %.2f m" % top)
	L.squeeze = 0
	R.squeeze = 0
	await secs(1.0)
	print("  after letting go ", P.global_position)
	# --- grenade
	P.teleport(Vector3(0, 0.02, 30), PI)
	rest()
	await wait(10)
	var e: NPC = W.spawn_npc("thug", Vector3(0, 0, 40), 0.0)
	e.dummy = true
	for q in [["FragGrenade", 3.4], ["Flashbang", 3.4], ["SmokeGrenade", 2.2], ["Molotov", 0.1]]:
		var it := Item.make("nade", q[0])
		W.add_child(it)
		it.global_position = P.eye() + fwd() * 0.5
		await wait(1)
		put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), it.global_position))
		R.take(it, "free")
		R.squeeze = 1.0
		R.closed = true
		await wait(4)
		await pull(R)
		ok(it.arm_t >= 0.0, "%s armed" % q[0])
		var a := R.grip_node.global_transform
		for i in 7:
			put(R, a.translated((fwd() * 0.8 + Vector3.UP * 0.45) * 0.085 * i))
			await wait(1)
		R.squeeze = 0.0
		await wait(2)
		var v := it.linear_velocity.length()
		var p := Vector3.ZERO
		for i in 72 * 5:
			if not is_instance_valid(it):
				break
			p = it.global_position
			await wait(1)
		ok(not is_instance_valid(it), "%s thrown %.1f m/s, went off at %.1f m, foe %s hp %d" % [q[0], v, P.eye().distance_to(p), e.state if is_instance_valid(e) else "-", e.hp if is_instance_valid(e) else 0])
	# --- medkit
	P.hp = 30
	P.god = false
	var mk := Item.make("pickup", "Medkit")
	W.add_child(mk)
	put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.4))
	mk.global_position = R.grip_node.global_position
	await wait(1)
	R.take(mk, "free")
	R.squeeze = 1
	R.closed = true
	await pull(R)
	await wait(5)
	ok(P.hp > 30, "medkit heals to %d" % P.hp)
	R.squeeze = 0
	# --- jump, snap turn, walk, sprint, crouch
	await secs(0.5)
	P.teleport(Vector3(-50, 0.05, 27), -PI / 2)
	await wait(20)
	var p0 := P.global_position
	L.stick = Vector2(0, 1)
	await secs(1.0)
	var d1 := P.global_position.distance_to(p0)
	L.btn.stick = true
	await wait(3)
	L.btn.stick = false
	p0 = P.global_position
	await secs(1.0)
	var d2 := P.global_position.distance_to(p0)
	L.stick = Vector2.ZERO
	ok(d1 > 1.2 and d2 > d1, "walks %.1f m/s, sprints %.1f m/s" % [d1, d2])
	await secs(0.4)
	var y0 := P.head_yaw()
	R.stick = Vector2(1, 0)
	await wait(6)
	R.stick = Vector2.ZERO
	await wait(6)
	ok(absf(absf(wrapf(P.head_yaw() - y0, -PI, PI)) - deg_to_rad(45)) < 0.05, "snap turn")
	p0 = P.global_position
	await tap(R, "a")
	var hi := 0.0
	for i in 60:
		hi = maxf(hi, P.global_position.y - p0.y)
		await wait(1)
	ok(hi > 0.4, "jumps %.2f" % hi)
	await tap(R, "stick")
	ok(G.slow < 0.5, "slow motion")
	await tap(R, "stick")
	ok(G.slow == 1.0, "normal speed again")
	# --- shouting: some give up
	var give := 0
	for i in 14:
		var n: NPC = W.spawn_npc("thug", P.global_position + fwd() * 4.0, 0.0)
		await wait(2)
		n.sees = false
		n.think = 9
		look(n.eye())
		for k in 3:
			n.heard_shout(P.eye(), (n.eye() - P.eye()).normalized())
		if n.state == "surrender":
			give += 1
		W.remove_npc(n)
	ok(give > 1, "shouting makes %d of 14 surrender" % give)
	# taser + cuff
	var t: NPC = W.spawn_npc("gunman", P.global_position + fwd() * 3.0, 0.0)
	await wait(4)
	W.fire
	t.tased()
	await wait(20)
	ok(t.body.ragged and t.alive and t.gun == "", "taser drops them")
	await secs(7.5)
	ok(t.state in ["surrender", "fight"], "then %s" % t.state)
	done()
