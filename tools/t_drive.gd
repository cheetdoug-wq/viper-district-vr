extends Rig
var c: Car
func on_rim(h: Hand, a: float) -> void:
	put(h, Transform3D(Basis.looking_at(c.global_basis.x, Vector3.UP), c.to_global(c.rim(a))))
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	c = G.world.spawn_car("Police", Vector3(-62, 0.05, 27), 0.0)
	P.teleport(c.global_transform * Vector3(0.3, 0.1, -1.6), 0.0)
	await secs(1.0)
	c.enter(P)
	await wait(20)
	ok(P.car == c, "sat in the car")
	on_rim(R, 1.4)
	on_rim(L, -1.4)
	await wait(4)
	await grip(R, true)
	await grip(L, true)
	ok(R.wheel != null and L.wheel != null, "both hands on the wheel")
	if pic:
		P.cam.rotation = Vector3(-0.32, 0, 0)
		await shot("car0")
		P.cam.rotation = Vector3(-0.15, 0.9, 0)
		await shot("car1")
		P.cam.rotation = Vector3(-0.1, -1.0, 0)
		await shot("car2")
	var p0 := c.global_position
	R.trig = 1.0
	for i in 200:
		on_rim(R, 1.4)
		on_rim(L, -1.4)
		await wait(1)
	ok(c.speed() > 5.0, "drives %.1f m/s, went %.1f m, y %.2f" % [c.speed(), c.global_position.distance_to(p0), c.global_position.y])
	var y0 := c.global_rotation.y
	for i in 110:
		var a := minf(1.0, i / 40.0) * 1.3
		on_rim(R, 1.4 + a)
		on_rim(L, -1.4 + a)
		await wait(1)
	var dy := wrapf(c.global_rotation.y - y0, -PI, PI)
	ok(dy < -0.25, "steers right %.2f rad, wheel %.2f, speed %.1f, slip %.1f" % [dy, c.wheel_a, c.speed(), (c.global_basis.inverse() * c.linear_velocity).z])
	if pic:
		P.cam.rotation = Vector3(-0.2, 0, 0)
		await shot("car3")
	R.trig = 0.0
	L.trig = 1.0
	L.squeeze = 0.0
	R.squeeze = 0.0
	for i in 160:
		if c.speed() < 0.4:
			break
		await wait(1)
	ok(absf(c.speed()) < 1.0, "brakes")
	L.trig = 0.0
	await secs(0.6)
	ok(c.global_basis.y.y > 0.9, "upright")
	await tap(R, "a")
	await secs(0.5)
	ok(P.car == null and P.global_position.y > -0.2, "got out at %s, car %s" % [P.global_position, c.global_position])
	# hit someone at speed
	var n: NPC = G.world.spawn_npc("thug", Vector3(-20, 0, 24), 0.0)
	n.dummy = true
	var d: Car = G.world.spawn_car("Police", Vector3(-36, 0.05, 24), 0.0)
	await secs(0.5)
	d.enter(P)
	d.wake()
	R.trig = 1.0
	for i in 260:
		await wait(1)
		if n.body.ragged:
			break
	ok(n.body.ragged or not n.alive, "runs a suspect down, speed %.1f hp %d" % [d.speed(), n.hp])
	# every other vehicle moves too
	R.trig = 0.0
	await tap(R, "a")
	for k in ["SedanRed", "Van"]:
		var e: Car = G.world.spawn_car(k, Vector3(-36, 0.05, 27), 0.0)
		await secs(0.4)
		e.enter(P)
		R.trig = 1.0
		await secs(2.0)
		ok(e.speed() > 4.0, "%s drives %.1f" % [k, e.speed()])
		R.trig = 0.0
		await tap(R, "a")
		await wait(10)
		e.queue_free()
		G.world.cars.erase(e)
	done()
