extends Rig
func _ready() -> void:
	await boot()
	await game.free_roam(OS.get_environment("MAP") if OS.get_environment("MAP") else "CityBlock")
	await wait(8)
	var n := 0
	for a in [1.0, 40.0]:
		for c in G.world.statics.get_children():
			c.lod_bias = a
		P.teleport(G.world.near_spot(Vector3(OS.get_environment("X").to_float(), 0, OS.get_environment("Z").to_float()), 0.5), 0.0)
		look(Vector3(OS.get_environment("X").to_float(), 0.5, OS.get_environment("Z").to_float()))
		await wait(4)
		await shot("prop%d" % n)
		n += 1
	done()
