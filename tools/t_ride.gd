extends Rig
# the gunmen on the truck shoot back at the helicopter
func _ready() -> void:
	await boot()
	game.start(9)
	for i in 72 * 20:
		await wait(1)
		if game.mode == "play":
			break
	P.god = false
	var shots := 0
	var ammo := {}
	var low := P.hp
	for i in 72 * 40:
		await wait(1)
		low = minf(low, P.hp + P.armor)
		for n in G.world.people:
			if n.gun and n.get("team") == "crim":
				var r = n.get("mag") if n.get("mag") != null else 0
				if ammo.has(n) and r < ammo[n]:
					shots += 1
				ammo[n] = r
		if i % 360 == 0:
			print("t ", i / 72, " hp ", P.hp, " ", G.world.people.map(func(n): return [n.kind, n.state, snappedf(n.global_position.distance_to(P.eye()), 1.0)]))
	print("== lowest ", low, " shots ", shots)
	done()
