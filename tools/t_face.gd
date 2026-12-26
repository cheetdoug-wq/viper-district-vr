extends Rig
func _ready() -> void:
	await boot()
	for m in Data.MAPS:
		if m == "Hub":
			continue
		await game.free_roam(m)
		var W = G.world
		var a := 0
		var b := 0
		for s in W.data.spawn.criminal:
			var n: NPC = W.spawn_npc("thug", Vector3(s[0], s[1], s[2]), W.open_yaw(Vector3(s[0], s[1], s[2]), s[3]))
			await wait(1)
			var e: Vector3 = n.global_position + Vector3.UP * 1.5
			var d := [0.0, 0.0]
			for k in 2:
				var f: Vector3 = n.fwd() * (1 if k == 0 else -1)
				while d[k] < 15 and W.clear(e, e + f * (d[k] + 0.5)):
					d[k] += 0.5
			if d[0] > d[1]:
				a += 1
			else:
				b += 1
			W.remove_npc(n)
		print(m, " facing open ", a, " facing wall ", b)
	done()
