extends Rig
# pictures: the crate from the sky, a fire on the ground, the crowd and Rex. SEED
func _ready() -> void:
	await boot()
	seed(int(OS.get_environment("SEED")))
	game.start(98)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	var W = G.world
	game.stand = {"wave": 4, "rest": 0.05, "todo": []}
	await secs(7.0)
	var f: Vector3 = P.feet()
	look(f + Basis(Vector3.UP, W.spawn_yaw) * Vector3(0, 1.0, -4))
	await wait(4)
	game.crate()
	await secs(4.0)
	G.fx.fire(W.near_spot(P.feet() + fwd() * 3.4 + right() * 1.5, 0.5), 8.0)
	for n in game.hostiles().slice(0, 4):
		n.global_position = W.near_spot(P.feet() + fwd() * randf_range(5, 7) + right() * randf_range(-2.5, 2), 0.6)
	game.dog.global_position = W.near_spot(P.feet() + fwd() * 2.2 - right() * 1.0, 0.3)
	await secs(1.2)
	await shot("end%s" % OS.get_environment("SEED"))
	print(W.name_, " ", game.hostiles().size())
	done()
