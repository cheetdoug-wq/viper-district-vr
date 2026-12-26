extends Rig
func _ready() -> void:
	await boot()
	await game.free_roam("Motel")
	await wait(20)
	var W = G.world
	var ok_n := 0
	var tried := 0
	for d in W.doors:
		if tried >= 6:
			break
		if absf(d.a) > 0.4:
			continue
		var t: Vector3 = d.tip()
		var side: Vector3 = d.global_basis.z.normalized()
		var at: Vector3 = W.near_spot(Vector3(t.x, d.global_position.y, t.z) + side * 0.8, 0.15)
		if at.distance_to(d.global_position) > 2.0:
			continue
		tried += 1
		P.teleport(at + Vector3.UP * 0.02, 0.0)
		look(t)
		await wait(6)
		put(R, Transform3D(Basis.looking_at((t - P.eye()).normalized(), Vector3.UP), t))
		await wait(4)
		R.squeeze = 1.0
		await wait(4)
		var got: bool = R.door == d
		var a0: float = d.a
		var pull := t
		for k in 40:
			pull += -side * 0.02 
			put(R, Transform3D(R.grip_node.global_basis, pull))
			await wait(1)
		var a1: float = d.a
		R.squeeze = 0.0
		await wait(4)
		print("door ", got, " angle %.2f -> %.2f" % [a0, a1])
		if got and absf(a1 - a0) > 0.4:
			ok_n += 1
	ok(ok_n > 0 and ok_n >= tried - 1, "opened %d of %d doors by hand" % [ok_n, tried])
	print(W.doors.size(), " doors")
	done()
