extends Rig
# how every gun points when it lies in one hand, standing still
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	var bad := 0
	for g in Data.GUNS:
		var it: Gun = Item.make("gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.42 + right() * 0.05 - Vector3.UP * 0.16))
		await wait(2)
		R.take(it)
		R.squeeze = 1.0
		await wait(20)
		var a: float = it.global_basis.x.normalized().dot(fwd())
		var d: float = (R.palm_goal().origin - R.grip_node.global_position).length() if R.get("grip_node") else 0.0
		if a < 0.99:
			bad += 1
			print("FAIL ", g, " %.3f  %s mass %.1f  off %.3f" % [a, it.global_basis.x, it.D.mass, d])
		R.release()
		it.queue_free()
		await wait(3)
	ok(bad == 0, "all %d guns point where the hand points" % Data.GUNS.size())
	done()
