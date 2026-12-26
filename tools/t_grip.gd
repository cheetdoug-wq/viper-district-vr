extends Rig
# hands on every gun, seen from the left, the right and below
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(6)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 26
	cam.near = 0.02
	var lamp := []
	var i := 0
	var only := OS.get_environment("G").split(",", false)
	for g in ["Handgun", "Revolver", "Smg", "Rifle", "Shotgun", "Taser"]:
		if only.size() and not g in only:
			i += 1
			continue
		var it: Item = Item.make("gun", g)
		G.world.add_child(it)
		put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.40 + right() * 0.05 - Vector3.UP * 0.15))
		it.global_transform = Transform3D(Basis(fwd(), Vector3.UP, right()), P.eye() + fwd() * 0.4)
		R.take(it)
		R.squeeze = 1.0
		await wait(25)
		var fx: float = Gun.LONG[g].x + 0.03 if g in Gun.LONG else -0.02
		if OS.get_environment("MAG") == "1" and it.meta.has("mag") and g != "Taser":
			put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), it.global_transform * (it.mag_home - Gun.vv(it.meta.dir) * 0.055)))
		else:
			put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), it.global_transform * Vector3(fx, -0.02, 0)))
		await wait(6)
		L.squeeze = 1.0
		await wait(25)
		print(g, " ", L.part)
		cam.make_current()
		var c: Vector3 = it.global_transform * Vector3(0.05, -0.03, 0)
		for k in 3:
			var o: Vector3 = [-right() * 0.75 + Vector3.UP * 0.12 + fwd() * 0.2, right() * 0.75 + Vector3.UP * 0.12 + fwd() * 0.2, -right() * 0.25 - Vector3.UP * 0.68 + fwd() * 0.25][k]
			cam.look_at_from_position(c + o, c)
			await shot("grip%d" % (i * 3 + k))
		P.cam.make_current()
		L.squeeze = 0.0
		R.squeeze = 0.0
		await wait(10)
		it.queue_free()
		i += 1
	done()
