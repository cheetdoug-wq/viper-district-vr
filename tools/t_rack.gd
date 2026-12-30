extends Rig
func _ready() -> void:
	await boot()
	G.opts.unlock = true
	game.restock()
	await secs(3.0)
	for i in 80:
		game.rack_tick(9.0)
	P.teleport(Vector3(11, 0.02, -19.6), 0.0)
	await secs(0.5)
	game.toast_q = []
	game.toast_t = 0
	print(game.racks.map(func(r): return [r.id, r.it != null and is_instance_valid(r.it) and r.it.visible]))
	await shot("rack0")
	P.teleport(Vector3(15.3, 0.02, -19.6), 0.0)
	await wait(20)
	await shot("rack1")
	P.teleport(Vector3(14.6, 0.02, -2.0), 0.0)
	for i in 80:
		game.rack_tick(9.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 62
	cam.make_current()
	for q in [[-5.6, 2], [-1.6, 3], [-6.2, 4]]:
		cam.look_at_from_position(Vector3(16.5, 1.8, q[0]), Vector3(19.6, 1.8, q[0]))
		await wait(10)
		await shot("rack%d" % q[1])
	done()
