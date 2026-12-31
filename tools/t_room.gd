extends Rig
# pictures of the gun room, and a count of what it holds
func _ready() -> void:
	await boot()
	var A = game.room
	ok(A != null and A.spots.size() == Data.GUNS.size() + Data.MELEE.size(), "every gun hangs in the room: %d of %d" % [A.spots.size(), Data.GUNS.size() + Data.MELEE.size()])
	var out_ := 0
	for s in A.spots:
		var o: Vector3 = s.t.origin
		if o.x < 7.7 or o.x > 19.7 or o.z > -9.2 or o.z < -21.7:
			out_ += 1
			print("== outside ", s.g, o)
	ok(out_ == 0, "nothing hangs outside the room")
	if OS.get_environment("U") != "":
		G.opts.unlock = true
		game.restock()
	game.toast_q = []
	game.toast_t = 0
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 75
	cam.make_current()
	var V := [["r0", Vector3(2.6, 0, -13.2), Vector3(12, 1.6, -15.4)], ["r1", Vector3(9.2, 0, -15.1), Vector3(19.6, 1.5, -15.1)], ["r2", Vector3(13.7, 0, -14), Vector3(13.7, 1.5, -21.6)], ["r3", Vector3(13.7, 0, -16.4), Vector3(13.7, 1.5, -9.3)], ["r4", Vector3(14.5, 0, -16.6), Vector3(7.7, 1.5, -17.6)], ["r5", Vector3(17.7, 0, -13.0), Vector3(19.6, 1.45, -12.6)], ["r6", Vector3(16.4, 0, -11.4), Vector3(16.2, 1.45, -9.3)], ["r7", Vector3(11.7, 0, -15.1), Vector3(13.7, 1.6, -15.1)]]
	var only := OS.get_environment("V")
	for v in V:
		if only != "" and not v[0] in only.split(","):
			continue
		P.teleport(v[1], 0.0)
		for i in 60:
			A.tick(0.1)
		await wait(2)
		P.body.visible = false
		cam.look_at_from_position(v[1] + Vector3.UP * 1.65, v[2])
		await wait(4)
		await shot(v[0])
	var n := 0
	for s in A.spots:
		if s.real:
			n += 1
	print("== real ones at the last stop ", n)
	done()
