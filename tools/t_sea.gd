extends Rig
# over the railing on the rig: you and a suspect
func _ready() -> void:
	await boot()
	await game.free_roam("Rig") if game.has_method("free_roam") else null
	while not game.mode in ["free", "play"]:
		await get_tree().process_frame
	await wait(20)
	var W = G.world
	print("at ", P.feet())
	var out := P.feet() + Vector3(0, 1.0, 0)
	for a in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 16) * 70.0
		if W.ray(d + Vector3.UP * 60.0, d - Vector3.UP * 14.0, 1).is_empty():
			out = d + Vector3.UP * 8.0
			break
	print("over the side at ", out)
	P.teleport(out, 0.0)
	var low := 0.0
	for k in 72 * 6:
		await wait(1)
		low = minf(low, P.feet().y)
	ok(P.feet().y > -2.0, "back on deck at %s, fell to %.1f, hp %.0f" % [P.feet(), low, P.hp])
	var n: NPC = W.spawn_npc("thug", W.near_spot(P.feet() + Vector3(2, 0, 0), 1.0), 0.0)
	await wait(5)
	n.knock(Vector3.UP, n.center(), 9.0)
	for b in n.body.bodies if "bodies" in n.body else []:
		b.global_position += out - n.global_position
	await secs(6.0)
	print("suspect: ", [n.state, n.alive, n.global_position] if is_instance_valid(n) else "gone")
	done()
