extends Rig
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	var it: Gun = Item.make("gun", "Pump")
	G.world.add_child(it)
	it.global_position = P.eye() + fwd() * 0.4
	var hold := Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.3 + right() * 0.05 - Vector3.UP * 0.16)
	put(R, hold)
	put(L, hold.translated(right() * -0.3 - Vector3.UP * 0.2))
	await wait(2)
	P.last_gun = "Pump"
	R.take(it)
	R.closed = true
	R.squeeze = 1.0
	await wait(20)
	var fp: Vector3 = it.to_global(it.D.fore)
	put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), fp - Vector3.UP * 0.02))
	await wait(6)
	L.squeeze = 1.0
	await wait(25)
	ok(L.item == it and L.part == "fore", "front hand on the pump")
	var n0: int = it.mag_n
	await pull(R)
	await wait(20)
	ok(not it.chamber, "fired")
	await pull(R)
	ok(it.mag_n == n0 and not it.chamber, "won't fire again before pumping")
	for i in 3:
		var at: Vector3 = L.grip_node.global_position
		await move(L, at - fwd() * 0.14, null, 10)
		print('  ref %.3f a %.3f want %.3f free %s hands %d hand %s' % [it.fore_ref, it.hands[0].on_item.origin.x, (L.palm_goal().origin - R.palm_goal().origin).dot(it.global_basis.x), it.pump_free, it.hands.size(), L.global_position - R.global_position])
		ok(it.racked, "pumped back %.2f" % it.slide)
		await move(L, at, null, 10)
		await wait(4)
		ok(it.chamber and it.mag_n == n0 - 1 - i, "round in, %d left in the tube" % it.mag_n)
		await pull(R)
		await wait(20)
		ok(not it.chamber, "fires")
	await grip(L, false)
	var had: int = it.mag_n
	var b = P.slots[6]
	await move(L, P.slot_pos(b), fwd())
	await grip(L, true)
	ok(L.item is Item and L.item.kind == "shell", "shells off the belt")
	if L.item:
		for k in 60:
			if L.item == null:
				break
			var off: Vector3 = L.grip_node.global_position - L.item.global_position
			await move(L, L.grip_node.global_position.lerp(it.to_global(Gun.vv(it.meta.tube)) + off, 0.3), null, 1)
	ok(it.mag_n > had, "tube %d > %d" % [had, it.mag_n])
	# two officers on exactly one spot have to step apart
	var a: NPC = G.world.spawn_npc("swat", P.feet() + fwd() * 2.0, 0.0)
	var c: NPC = G.world.spawn_npc("swat", P.feet() + fwd() * 2.0, 0.0)
	c.global_position = a.global_position
	c.post = 1
	await secs(1.5)
	ok(a.global_position.distance_to(c.global_position) > 0.5, "officers apart %.2f m" % a.global_position.distance_to(c.global_position))
	done()
