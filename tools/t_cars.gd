extends Rig
# every car from outside (door open on odd ones) and from the driver's seat
func _ready() -> void:
	await boot()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 55
	var kinds: Array = G.models.cars.meta.keys()
	var part := int(OS.get_environment("M"))
	var i := 0
	for k in kinds:
		i += 1
		if (i - 1) % 2 != part:
			continue
		var c: Car = G.world.spawn_car(k, Vector3(-62, 0.05, 27), 0.0)
		await secs(0.6)
		c.set("door_t", 1.0)
		await secs(0.8)
		cam.look_at_from_position(c.to_global(Vector3(4.2, 1.9, -4.4)), c.to_global(Vector3(0, 0.6, 0)))
		cam.current = true
		await shot("cx_%s" % k)
		P.teleport(c.global_transform * Vector3(0.3, 0.1, -1.6), 0.0)
		c.enter(P)
		await secs(1.5)
		cam.current = false
		P.cam.current = true
		P.cam.rotation = Vector3(-0.25, 0, 0)
		await shot("ci_%s" % k)
		c.leave()
		await wait(3)
		G.world.cars.erase(c)
		c.queue_free()
		await wait(3)
	done()
