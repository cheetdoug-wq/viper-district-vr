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
	done()
