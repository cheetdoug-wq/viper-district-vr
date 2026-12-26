extends Rig
var c: Car
func on_rim(h: Hand, a: float) -> void:
	put(h, Transform3D(Basis.looking_at(c.global_basis.x, Vector3.UP), c.to_global(c.rim(a))))
func _ready() -> void:
	await boot()
	c = G.world.spawn_car("Police", Vector3(-60, 0.05, 27), 0.0)
	await secs(0.4)
	c.enter(P)
	await wait(10)
	on_rim(R, 1.4)
	on_rim(L, -1.4)
	await wait(2)
	R.squeeze = 1.0
	L.squeeze = 1.0
	await wait(3)
	R.trig = 1.0
	for i in 260:
		var a := clampf((i - 100) / 40.0, 0, 1) * 1.3
		on_rim(R, 1.4 + a)
		on_rim(L, -1.4 + a)
		await wait(1)
		if i % 20 == 0:
			print(i, " want %.2f wheel %.2f v %.1f steer %.2f yawrate %.2f yaw %.2f" % [a, c.wheel_a, c.speed(), c.steer, c.angular_velocity.y, c.global_rotation.y], " ", c.wheels.map(func(w): return int(w.on)), c.global_position, c.get_colliding_bodies())
	done()
