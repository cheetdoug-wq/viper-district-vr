extends Rig
# how the hand looks on a magazine: loose, half way in, home
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	var i := 0
	for g in OS.get_environment("HG").split(","):
		var it: Gun = Item.make("gun", g)
		G.world.add_child(it)
		var o := P.eye() + fwd() * 0.42 + right() * 0.03 - Vector3.UP * 0.05
		put(R, Transform3D(Basis.looking_at(fwd().rotated(Vector3.UP, 0.75), Vector3.UP), o))
		it.global_position = o
		await wait(2)
		R.take(it)
		R.closed = true
		R.squeeze = 1.0
		await wait(4)
		it.mag_n = -1
		it.parts.mag.visible = false
		var lf := R.grip_node.global_basis
		for k in 3:
			if k == 0:
				L.release()
				var m: Item = Item.make("mag", g)
				m.rounds = 5
				G.world.add_child(m)
				put(L, Transform3D(lf, it.global_transform * (it.mag_home - Gun.vv(it.meta.dir) * 0.24 + Vector3(0, -0.02, 0))))
				await wait(2)
				L.take(m, "free", m.offer(L.palm_goal(), L)[2])
				L.squeeze = 1.0
				L.closed = true
			else:
				for q in 24:
					var want: Vector3 = it.global_transform * (it.mag_home - Gun.vv(it.meta.dir) * float(it.meta.travel) * ([0.55, 0.16][k - 1]))
					var now: Vector3 = it.mag_xf().origin if L.part == "insert" else L.item.global_position
					if L.part == "insert" and k == 2 and it.ins_s > 0.8:
						break
					put(L, Transform3D(lf, L.grip_node.global_position + (want - now) * 0.35))
					await wait(1)
			await wait(12)
			print(g, " ", k, " part ", L.part, " ins ", it.ins_s)
			var c: Vector3 = L.palm_now().origin
			P.cam.global_position = c - right() * 0.10 - fwd() * 0.34 + Vector3.UP * 0.05
			look(c)
			await wait(1)
			await shot("mg_%s%d" % [g, k])
			P.cam.position = Vector3(0, 1.66, 0)
			await wait(1)
		L.release()
		L.squeeze = 0.0
		R.release()
		await wait(3)
		it.queue_free()
		i += 1
	done()
