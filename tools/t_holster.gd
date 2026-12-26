extends Rig
# the holster: how the guns sit there, how the hand meets them, how they come out. Pictures from your eyes and from outside.
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(10)
	var c := Camera3D.new()
	c.near = 0.01
	c.fov = 42
	add_child(c)
	for s in P.slots:
		print(s.i, " ", s.t, " ", s.item.id if s.item else "-", " slot ", P.slot_pos(s) - P.feet())
	var sl = P.slots[0]
	print("gun origin ", sl.item.global_position - P.feet(), " grip ", sl.item.global_transform * (sl.item.D.palm as Vector3) - P.feet())
	var down := Basis.looking_at((fwd() * 0.55 - Vector3.UP * 0.85).normalized(), fwd())
	var at: Vector3 = sl.item.global_transform * (sl.item.D.palm as Vector3)
	var m := at + Vector3.UP * 0.02
	for st in ["0far", "1near", "2held", "3up"]:
		match st:
			"0far":
				put(R, Transform3D(down, at + fwd() * 0.25 + right() * 0.12 + Vector3.UP * 0.1))
			"1near":
				put(R, Transform3D(down, at))
			"2held":
				R.squeeze = 1.0
			"3up":
				put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.4 + right() * 0.05 - Vector3.UP * 0.12))
		await wait(20)
		if st == "3up":
			m = P.eye() + fwd() * 0.4 - Vector3.UP * 0.12
		c.make_current()
		c.global_position = m + right() * 0.75 + fwd() * 0.25 + Vector3.UP * 0.12
		c.look_at(m)
		await shot("hs_%s_side" % st)
		P.cam.make_current()
		var keep := P.cam.transform
		if st != "3up":
			P.cam.look_at(m)
		await shot("hs_%s_eye" % st)
		P.cam.transform = keep
	# the left carrier, the back, and both hips from the front
	put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.45 - right() * 0.45 - Vector3.UP * 0.2))
	R.squeeze = 0.0
	await wait(200)
	put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.45 + right() * 0.45 - Vector3.UP * 0.2))
	await wait(10)
	c.make_current()
	for k in [["left", -right() * 0.9 + Vector3.UP * 0.15, 1.0], ["front", fwd() * 1.3, 1.05], ["back", -fwd() * 1.5 + Vector3.UP * 0.2, 1.2]]:
		m = P.feet() + Vector3.UP * k[2]
		c.global_position = m + k[1]
		c.look_at(m)
		await shot("hs_" + k[0])
	done()
