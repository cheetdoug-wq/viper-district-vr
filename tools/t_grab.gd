extends Rig
func _ready() -> void:
	await boot()
	# --- props: pick up a crate, carry, throw
	P.teleport(Vector3(12, 0.05, -12), 0.0)
	await wait(6)
	var it: Item = Item.make("melee", "Bat")
	G.world.add_child(it)
	it.global_position = P.eye() + fwd() * 0.5 - Vector3.UP * 0.4
	await wait(1)
	it.global_position = P.eye() + fwd() * 0.5 - Vector3.UP * 0.4
	await move(R, it.global_position, fwd(), 1)
	await grip(R, true)
	ok(R.item == it, "picked up the bat")
	await move(R, P.eye() + fwd() * 0.45 + right() * 0.2 - Vector3.UP * 0.2, fwd(), 20)
	ok(it.global_position.distance_to(R.grip_node.global_position) < 0.5, "bat follows")
	# swing it at a dummy
	var d: NPC = G.world.people[1]
	var hp0 := d.hp
	P.teleport(d.global_position + Vector3(0, 0, -1.25), PI)
	await wait(10)
	print("dummy at ", d.global_position, " me ", P.global_position, " fwd ", fwd())
	await move(R, P.eye() + fwd() * 0.2 + right() * 0.6 - Vector3.UP * 0.1, Vector3.DOWN, 20, (right() + fwd() * 0.3).normalized())
	await move(R, P.eye() + fwd() * 0.55 - right() * 0.35 - Vector3.UP * 0.15, Vector3.DOWN, 9, (fwd() - right() * 0.3).normalized())
	await wait(10)
	ok(d.hp < hp0, "bat hurts %d > %d (%s)" % [hp0, d.hp, d.state])
	# throw it
	await move(R, P.eye() + right() * 0.3 - fwd() * 0.1, fwd(), 14)
	var a := R.grip_node.global_transform
	for i in 7:
		put(R, a.translated(fwd() * 0.09 * i))
		await wait(1)
	R.squeeze = 0.0
	await wait(3)
	ok(it.linear_velocity.length() > 4.0, "throws at %.1f m/s" % it.linear_velocity.length())
	# holster and draw
	rest()
	await wait(40)
	var gun = P.slots[0].item
	await move(R, P.slot_pos(P.slots[0]), fwd())
	await grip(R, true)
	ok(R.item == gun and gun != null, "draws from the hip")
	await move(R, P.eye() + fwd() * 0.4, fwd())
	await move(R, P.slot_pos(P.slots[0]), Vector3.DOWN, 14, fwd())
	await grip(R, false)
	await wait(4)
	ok(P.slots[0].item == gun, "goes back in the holster")
	# back slot
	var smg = P.slots[2].item
	await move(R, P.slot_pos(P.slots[2]), fwd())
	await grip(R, true)
	ok(R.item == smg and smg != null, "gun off the back")
	await move(R, P.eye() + fwd() * 0.4, fwd())
	R.squeeze = 0
	await wait(60)
	ok(not smg.held(), "dropped it")
	# grab a person and shove them
	var v: NPC = G.world.spawn_npc("thug", Vector3(10, 0.0, -14), 0.0)
	v.arm("")
	P.teleport(Vector3(10, 0.05, -13.2), 0.0)
	v.dummy = true
	await wait(8)
	await move(L, v.center() + Vector3(0, 0.05, 0.10), fwd(), 16)
	await grip(L, true)
	ok(L.npc == v and v.state == "held", "grabbed by the shirt (%s)" % v.state)
	var p0 := v.global_position
	await move(L, L.grip_node.global_position + right() * 0.35 + Vector3(0, 0, 0.1), null, 30)
	ok(v.global_position.distance_to(p0) > 0.12, "dragged %.2f m" % v.global_position.distance_to(p0))
	a = L.grip_node.global_transform
	for i in 6:
		put(L, a.translated(fwd() * 0.07 * i))
		await wait(1)
	L.squeeze = 0.0
	await wait(6)
	ok(v.body.ragged, "shoved to the floor")
	await secs(1.2)
	print("  head y ", v.body.at("Head").y, " hips ", v.body.rag.Hips.global_position if v.body.rag.has("Hips") else 0)
	ok(v.body.at("Head").y < 0.8, "lying down")
	# drag them by an arm
	var h: Vector3 = v.body.rag.RightForeArm.global_position if v.body.rag.has("RightForeArm") else v.center()
	P.teleport(Vector3(h.x, 0.05, h.z + 0.6), 0.0)
	await wait(4)
	h = v.body.rag.RightForeArm.global_position
	await move(R, h, fwd(), 10)
	await grip(R, true)
	ok(R.limb != null, "holding a limb")
	await move(R, h + Vector3(0.0, 0.7, 0.4), null, 40)
	await wait(20)
	if R.limb:
		ok(R.limb.to_global(R.limb_at).distance_to(R.grip_node.global_position) < 0.35, "limb comes with the hand %.2f" % R.limb.to_global(R.limb_at).distance_to(R.grip_node.global_position))
	await grip(R, false)
	await secs(5)
	print("  after: ", v.state, " ragged ", v.body.ragged, " alive ", v.alive)
	ok(not v.body.ragged, "gets back up")
	# arrest
	v.dummy = false
	v.stun(0.0)
	v.state = "fight"
	v.give_up()
	await wait(20)
	P.teleport(v.global_position + Vector3(0, 0.05, 0.7), 0.0)
	await wait(4)
	await move(R, v.center() - fwd() * 0.12, fwd(), 40)
	R.squeeze = 1.0
	await secs(2.0)
	ok(v.state == "cuffed" and game.arrests == 1, "cuffed (%s)" % v.state)
	R.squeeze = 0.0
	done()
