extends Rig
# Last Stand: MAP=name, plays waves with a bot that takes everyone down
func _ready() -> void:
	await boot()
	if OS.get_environment("MAP") != "":
		G.save["stand_map"] = OS.get_environment("MAP")
	game.start(98)
	while game.mode != "play":
		await get_tree().process_frame
	var W = G.world
	print("== ", W.map_name if "map_name" in W else "", " at ", P.feet())
	P.god = true
	var top := 0
	var seen := {}
	var far := 0.0
	var t0 := G.now
	while game.stand.get("wave", 0) < 3 and G.now - t0 < 420.0:
		if game.stand.get("rest", 0.0) > 1.0:
			game.stand.rest = 0.6
		await wait(20)
		if game.stand.get("wave", 0) != top:
			top = game.stand.wave
			print("  wave ", top, " at %.0f s, todo " % (G.now - t0), game.stand.todo)
		for n in game.hostiles():
			seen[n.kind] = seen.get(n.kind, 0) + 1
			if absf(W.floor_at(n.global_position, n.global_position.y) - n.global_position.y) > 0.4 and n.state != "jump":
				print("  off the floor ", n.kind, n.global_position, n.state)
			if n.global_position.distance_to(P.feet()) < 9.0 or randf() < 0.12:
				n.hit({"p": n.center(), "seg": 0, "bone": "Spine2", "d": -n.fwd(), "dmg": 120.0, "mine": true})
	ok(top >= 3, "reached wave %d in %.0f s" % [top, G.now - t0])
	print("  kinds ", seen.keys())
	ok(int(G.save.best.get("98", 0)) >= 2, "best wave saved: %s" % G.save.best.get("98", 0))
	P.god = false
	P.hp = 1
	P.damage(50.0, P.eye() + Vector3(1, 0, 0))
	await secs(4.0)
	print("  after dying: ", game.mode, " over ", game.over, " ", game.stand)
	done()
