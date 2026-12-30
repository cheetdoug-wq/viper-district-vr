extends Rig
# the view from the driver's seat of every car you can take. MAP not needed
func _ready() -> void:
	await boot()
	var x := -62.0
	for k in OS.get_environment("CARS").split(","):
		var c: Car = G.world.spawn_car(k, Vector3(x, 0.05, 27), 0.0)
		x += 5.0
		P.teleport(c.global_transform * Vector3(0.3, 0.1, -1.6), 0.0)
		await wait(30)
		c.enter(P)
		await wait(20)
		ok(P.car == c, "sat in " + k)
		P.cam.rotation = Vector3(-0.28, 0, 0)
		await wait(2)
		await shot("st_%s" % k)
		P.cam.rotation = Vector3(-0.35, -0.95, 0)
		await wait(2)
		await shot("st_%s_r" % k)
		c.leave()
		await wait(10)
	done()
