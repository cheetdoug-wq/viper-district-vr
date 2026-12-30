extends Rig
# Rex: P=1 pictures of the poses, else: heel, attack, pin, surrender
func _ready() -> void:
	await boot()
	var W = G.world
	if OS.get_environment("P") == "1":
		P.teleport(Vector3(8, 0.02, 4), 0.0)
		var cam := Camera3D.new()
		cam.near = 0.02
		cam.fov = 42
		add_child(cam)
		cam.make_current()
		game.spawn_dog(Vector3(0, 0.02, -8), PI / 2 - 0.35, true)
		var d = game.dog
		d.set_physics_process(false)
		var i := 0
		for q in [["heel", 0.0, 0.0], ["sit", 0.0, 0.0], ["heel", 2.0, 0.8], ["heel", 2.0, 2.4], ["heel", 7.0, 0.6], ["heel", 7.0, 2.2], ["heel", 7.0, 3.8], ["bite", 0.0, 0.0]]:
			d.state = q[0]
			d.vel = Vector3(q[1], 0, 0)
			d.bite_t = 1.0
			d.sit = 1.0 if q[0] == "sit" else 0.0
			d.look = Vector2(0.3, 0) if i < 2 else Vector2.ZERO
			d.ph = q[2]
			d.pose(0.0001)
			cam.look_at_from_position(Vector3(0.15, 0.85, -5.9), Vector3(0, 0.42, -8))
			await wait(3)
			await shot("dog%d" % i)
			i += 1
		done()
		return
	game.start(0)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	W = G.world
	var d = game.dog
	ok(d != null and d.global_position.distance_to(P.feet()) < 3.0, "Rex starts next to you, %.1f m" % d.global_position.distance_to(P.feet()))
	var got := 0
	for n in game.hostiles().slice(0, 4):
		if not is_instance_valid(n) or not n.hostile():
			continue
		var at: Vector3 = W.near_spot(n.global_position + n.fwd() * 5.0, 2.0)
		P.teleport(at + Vector3.UP * 0.03, 0.0)
		look(n.center())
		await wait(3)
		d.global_position = W.near_spot(at, 1.2)
		d.home()
		d.wait = 0.0
		d.send(n)
		var t0 := G.now
		var bit := false
		for k in 72 * 9:
			await wait(1)
			bit = bit or d.state == "bite"
			if not is_instance_valid(n) or not n.hostile():
				break
			if bit and d.state != "bite":
				break
		got += 1 if bit else 0
		print("  dog ", d.state, " prey ", d.prey != null, " gap %.1f path %d stuck %.1f wait %.1f  " % [d.global_position.distance_to(n.global_position) if is_instance_valid(n) else 0.0, d.path.size(), d.stuck, d.wait], n.kind if is_instance_valid(n) else "?", " bit ", bit, " after %.1f s -> " % (G.now - t0), n.state if is_instance_valid(n) else "gone", " alive ", n.alive if is_instance_valid(n) else false)
	ok(got >= 3, "Rex brought down %d of 4" % got)
	await secs(6.0)
	ok(d.global_position.distance_to(P.feet()) < 3.5, "back at heel, %.1f m, %s" % [d.global_position.distance_to(P.feet()), d.state])
	done()
