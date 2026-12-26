extends Rig
# your view with each gun held up in both hands
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(6)
	var i := 0
	for g in (OS.get_environment("GUNS") if OS.get_environment("GUNS") != "" else "Handgun,Revolver,Smg,Rifle,Shotgun,Taser").split(","):
		var it: Item = Item.make("gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.36 + right() * 0.03 - Vector3.UP * 0.13))
		R.take(it)
		R.squeeze = 1.0
		await wait(20)
		var fp: Vector3 = it.global_transform * (Data.GUNS[g].fore if Data.GUNS[g].has("fore") else Data.GUNS[g].palm)
		put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), fp - Vector3.UP * 0.02))
		await wait(6)
		L.squeeze = 1.0
		await wait(25)
		await shot("gun_" + g)
		if Data.GUNS[g].has("zoom"):
			var at: Vector3 = it.to_global((Data.GUNS[g].zoom.at as Vector3) + Vector3(-0.085, 0, 0))
			var d: Vector3 = at - P.eye()
			put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.36 + right() * 0.03 - Vector3.UP * 0.13 - d))
			put(L, Transform3D(Basis.looking_at(fwd(), Vector3.UP), fp - Vector3.UP * 0.02 - d))
			await wait(30)
			print(g, " eye to glass ", it.to_local(P.eye()), " at ", Data.GUNS[g].zoom.at)
			await shot("zoom_" + g)
		print(g, " L item ", L.item == it, " part ", L.part)
		L.squeeze = 0.0
		R.squeeze = 0.0
		await wait(10)
		it.queue_free()
		i += 1
	done()
