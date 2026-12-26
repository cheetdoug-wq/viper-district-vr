extends Rig
# a pistol on the same limb takes it off, alive or dead; "Blood" and "Off" never do
func _ready() -> void:
	await boot()
	var c := Vector3(1.5, 0.02, -8.0)
	P.teleport(c + Vector3(0, 0, 4.0), 0.0)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	await wait(4)
	var W = G.world
	for q in [[2, "thug", 7], [2, "thug", 10], [1, "thug", 7], [2, "heavy", 7], [2, "kane", 7]]:
		G.opts.gore = q[0]
		var n: NPC = W.spawn_npc(q[1], c, 0.0)
		await wait(10)
		var shots := 0
		for k in 14:
			if not n.body.has(q[2]) or n.body.cuts.size():
				break
			var at: Vector3 = n.body.at(Body.PIVOT[q[2]]).lerp(n.body.at(Body.ENDS[q[2]]), 0.5)
			var o := at + Vector3(0.1, 0.4, 1.6)
			n.hit({"p": at, "d": (at - o).normalized(), "dmg": 38.0, "seg": q[2], "bone": Body.PIVOT[q[2]], "mine": true, "gun": "Handgun", "dist": 1.6})
			shots += 1
			await wait(6)
		var off: bool = n.body.cuts.size() > 0 or not n.body.has(q[2])
		print(q, " shots ", shots, " alive ", n.alive, " off ", off, " spurts ", n.body.spurts.size())
		ok(off == (q[0] == 2 and q[1] != "kane"), "%s limb %d gore %d" % [q[1], q[2], q[0]])
		if q[0] == 2 and q[1] == "thug":
			cam.fov = 55
			cam.look_at_from_position(c + Vector3(1.2, 1.5, 2.0), n.body.at("Spine1"))
			cam.current = true
			await shot("tear%d_a" % q[2])
			await secs(2.0)
			cam.look_at_from_position(n.body.at("Spine1") + Vector3(0.8, 1.3, 1.4), n.body.at("Spine1"))
			await shot("tear%d_b" % q[2])
		W.remove_npc(n)
		await wait(4)
	done()
