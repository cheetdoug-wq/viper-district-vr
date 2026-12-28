extends Rig
# the view over the edge of every map
func _ready() -> void:
	await boot()
	for m in OS.get_environment("MAP").split(","):
		await game.free_roam(m)
		await wait(4)
		P.cam.current = false
		var c := Camera3D.new()
		c.fov = 70
		c.far = 900
		G.world.add_child(c)
		c.global_position = P.eye() + Vector3.UP * (float(OS.get_environment("UP")) if OS.get_environment("UP") != "" else 9.0)
		c.current = true
		for k in 2:
			c.rotation = Vector3(0.10, k * 2.2 + 0.4, 0)
			await wait(4)
			await shot("bk_%s%d" % [m, k])
		c.queue_free()
		P.cam.current = true
	done()
