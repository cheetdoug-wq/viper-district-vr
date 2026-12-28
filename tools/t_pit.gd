extends Rig
# chase a runaway and turn it round. T=title
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	var want := OS.get_environment("T")
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == want:
			game.start(k)
	while game.mode != "play":
		await get_tree().process_frame
	P.god = true
	var cars: Array = G.world.cars.filter(func(c): return c.police and c.driver == null)
	var near := 1e9
	var me: Car
	for c in cars:
		if c.global_position.distance_to(P.global_position) < near:
			near = c.global_position.distance_to(P.global_position)
			me = c
	print("closest cruiser %s %.1f m away; target %s; unit %s" % [me.kind, near, game.chase.kind, game.unit != null])
	me.enter(P)
	var rounds: int = 3 if want == "Runaway" else 1
	for q in rounds:
		var o: Car = game.chase
		var vm := 0.0
		for k in 30:
			await secs(0.1)
			vm = maxf(vm, o.speed())
		ok(vm > 6.0, "%s is running at %.1f m/s" % [o.kind, vm])
		var hits := 0
		var t0 := G.now
		while not o.dead and G.now - t0 < 60.0:
			# line up beside its back wheel, then steer in
			var ob := Basis(Vector3.UP, o.global_rotation.y)
			var s := 1.0
			me.global_transform = Transform3D(ob, o.global_position + ob * Vector3(o.lo.x - me.hi.x + 0.9, 0.08, s * (o.hi.z + me.hi.z + 0.25)))
			me.linear_velocity = o.linear_velocity + ob * Vector3(0.8, 0, 0)
			me.angular_velocity = Vector3.ZERO
			var n0 := o.pitted_n
			var y0 := o.global_rotation.y
			for k in 60:
				P.L.stick = Vector2(-0.75, 0.9)
				await wait(1)
				if o.pitted_n > n0:
					break
			P.L.stick = Vector2.ZERO
			if o.pitted_n == n0:
				print("  no contact: speed %.1f / %.1f" % [me.speed(), o.speed()])
				await secs(1.0)
				continue
			hits += 1
			var turn := 0.0
			var y := o.global_rotation.y
			for k in 170:
				await wait(1)
				turn += wrapf(o.global_rotation.y - y, -PI, PI)
				y = o.global_rotation.y
				if pic and k == 45 and q == 0 and hits == 1:
					var c3 := Camera3D.new()
					G.world.add_child(c3)
					c3.look_at_from_position(o.global_position + Vector3(7, 5, 7), o.global_position)
					c3.current = true
					await shot("pit0")
					c3.queue_free()
					P.cam.current = true
			print("  PIT %d: turned %.0f degrees, health %.0f, my car %.0f" % [hits, rad_to_deg(turn), o.hp, me.hp])
			await secs(1.2)
		ok(o.dead, "%s stopped after %d PITs" % [o.kind, hits])
		ok(not me.dead, "the cruiser survives (%.0f)" % me.hp)
		await secs(7.0)
	ok(game.goals[0].done, "PIT goal done, hostiles left %d" % game.hostiles().size())
	await secs(8.0)
	print("officers on foot: ", G.world.people.filter(func(p): return p.kind == "patrol").size())
	for p in game.hostiles():
		p.hit({"p": p.center(), "seg": 0, "bone": "Spine2", "d": Vector3.DOWN, "dmg": 3000.0, "gun": "Rifle", "pellets": 1, "dist": 20.0, "mine": true})
	await secs(1.5)
	ok(game.over, "mission complete")
	done()
