extends Rig
func _ready() -> void:
	await boot()
	game.start(8)
	while game.mode != "play":
		await get_tree().process_frame
	var c: Car = game.chase
	P.god = true
	var stuck := 0
	var far := 0.0
	var last := c.global_position
	for i in 72 * 130 / 12:
		await wait(12)
		far += last.distance_to(c.global_position)
		last = c.global_position
		if absf(c.speed()) < 1.0 and i > 15:
			stuck += 1
			if stuck % 25 == 1:
				print("slow at ", c.global_position, " ri ", c.ri, " touching ", c.get_colliding_bodies().map(func(b): return [b.name, b.get_class(), b.global_position]), " up %.2f" % c.global_basis.y.y)
	# wedge it against the pole and see it get out
	c.global_transform = Transform3D(Basis(), Vector3(-40.4, 0.05, 32.4))
	c.linear_velocity = Vector3.ZERO
	c.ri = 10
	await secs(12)
	ok(c.global_position.distance_to(Vector3(-40.4, 0.05, 32.4)) > 15, "frees itself, now at %s" % c.global_position)
	print("distance ", far, " stuck samples ", stuck, " of 780, hp ", c.hp)
	done()
