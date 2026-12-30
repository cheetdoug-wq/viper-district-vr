extends Rig
# Air One really comes back: the job is done, you walk to the door with a rifle in both hands, and it flies you out. T = title
func _ready() -> void:
	await boot()
	var i := 0
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == OS.get_environment("T"):
			i = k
	game.start(i)
	for k in 72 * 20:
		await wait(1)
		if game.mode == "play":
			break
	P.god = true
	await secs(1.0)
	var W = G.world
	var H: Heli = game.heli
	if H:
		H.rider = null
		P.car = null
		P.col.disabled = false
		P.teleport(W.near_spot(game.M.rope.at if game.M.has("rope") else Vector3(-45, 0.1, 35), 2.0), 0.0)
	for c in W.cars:
		if c == game.chase or c in game.escorts:
			c.dead = true
	game.chase = null
	if H:
		H.chase = null
	for g in game.goals:
		g.done = g.done or g.t in ["cover", "rope", "pit"]
	if H:
		H.state = "up"
		H.pad = H.pos
	var kept: NPC = null
	for n in W.people.duplicate():
		if n.hostile():
			if kept == null and OS.get_environment("LONG") != "":
				kept = n  # the job is not done yet
			else:
				W.remove_npc(n)
	if OS.get_environment("LONG") != "":  # it has flown off and waits
		H.pos += Vector3(150, 20, 0)
		H.state = "away"
		await secs(3.0)
		ok(H.state == "wait" and not H.visible, "waits out of sight (%s, %.0f m)" % [H.state, H.pos.distance_to(P.feet())])
	if kept:
		W.remove_npc(kept)
	for q in 2:
		W.spawn_npc(["swat", "breacher"][q], W.near_spot(P.feet(), 2.0), 0.0).state = "alert"
	for g in game.goals:
		if g.t != "evac":
			g.done = true
	await secs(0.5)
	H = game.heli
	ok(H.evac, "Air One is called back")
	var t0 := G.now
	var gap := 9e9
	var gw := ""
	while H.state != "down" and G.now - t0 < 60:
		await wait(6)
		if H.pos.distance_to(game.evac_at) < 40:
			for a in 8:
				var q: Vector3 = H.pos + Vector3.UP * 3.6
				var r: Dictionary = W.ray(q, q + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 12.0, 1)
				if r:
					if q.distance_to(r.position) < gap:
						gap = q.distance_to(r.position)
						gw = "%.1f at %s (%.1f m up, %.1f m off the spot, %s) hit %s" % [gap, H.pos.snappedf(0.1), H.pos.y - game.evac_at.y, Vector2(H.pos.x - game.evac_at.x, H.pos.z - game.evac_at.z).length(), H.state, (r.position as Vector3).snappedf(0.1)]
	ok(gap > 7.0, "room for the rotor " + gw)
	ok(Vector2(H.pos.x - game.evac_at.x, H.pos.z - game.evac_at.z).length() < 1.2, "on its spot")
	ok(H.state == "down", "lands after %.0f s at %s, rotor gap %.1f" % [G.now - t0, game.evac_at, gap])
	if game.M.has("rope"):
		var way: PackedVector3Array = W.find_path(game.M.rope.at, game.evac_at)
		ok(way.size() > 0 and way[-1].distance_to(game.evac_at) < 2.5, "you can walk there (%d steps)" % way.size())
	# a rifle in both hands
	var g: Gun = Item.make("gun", "Rifle")
	W.add_child(g)
	hand(R, P.eye() + fwd() * 0.35 - Vector3.UP * 0.2, fwd())
	await wait(3)
	g.global_position = R.grip_node.global_position
	await grip(R, true)
	if R.item != g:
		R.release()
		R.take(g)
		R.closed = true
	await wait(10)
	# start a few steps from the door, wherever there is floor, and walk
	var door := H.door_spot()
	var from: Vector3 = W.near_spot(H.to_global(Vector3(1.5, 0.0, 7.0)), 1.5)
	var d := door - from
	P.teleport(from, atan2(-d.x, -d.z))
	await wait(5)
	var t1 := G.now
	while P.car != H and G.now - t1 < 12.0:
		d = door - P.feet()
		var b := Basis(Vector3.UP, P.head_yaw()).inverse() * Vector3(d.x, 0, d.z).normalized()
		L.stick = Vector2(b.x, -b.z) if d.length() > 0.5 else Vector2.ZERO
		await wait(1)
	L.stick = Vector2.ZERO
	ok(P.car == H, "in after %.1f s with %s in the hand, %.1f m from the door" % [G.now - t1, R.item.id if R.item else "nothing", door.distance_to(P.feet())])
	await wait(5)
	ok(H.mates.filter(func(m): return m[0].visible).size() == 2 and not W.people.any(func(n): return n.team == "cop"), "both officers on the bench")
	if DisplayServer.get_name() != "headless":
		await secs(2.0)
		await shot("ev_%s" % OS.get_environment("T").left(3).to_lower())
		var c := Camera3D.new()
		c.near = 0.03
		c.fov = 75
		H.add_child(c)
		c.look_at_from_position(H.to_global(Vector3(0.75, 2.5, 2.6)), H.to_global(Vector3(0.1, 2.0, 0.2)))
		c.make_current()
		await shot("ev_dog")
	await secs(7.0)
	ok(game.over and G.save.done.has(str(i)), "mission complete")
	ok(P.car == H and H.pos.y > game.evac_at.y + 11.0, "still riding, %.0f m up" % H.pos.y)
	done()
