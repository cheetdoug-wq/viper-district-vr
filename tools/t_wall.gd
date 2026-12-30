extends Rig
# the armoury walls with everything unlocked
func _ready() -> void:
	G.opts.unlock = true
	await boot()
	G.opts.unlock = true
	game.restock()
	await wait(200)
	var n := 0
	for r in game.racks:
		if r.it: n += 1
	print("== racks ", game.racks.size(), " filled ", n)
	var i := 0
	for q in [[Vector3(13, 0, -15.2), Vector3(13, 1.6, -21)], [Vector3(11, 0, -19.6), Vector3(8, 1.6, -19.6)], [Vector3(15, 0, -19.6), Vector3(18.5, 1.6, -19.6)], [Vector3(12, 0, -20), Vector3(12, 1.6, -14)]]:
		P.teleport(q[0], 0.0)
		await wait(4)
		look(q[1])
		await wait(2)
		await shot("wall%d" % i)
		i += 1
	done()
