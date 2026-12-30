extends Rig
var cam: Camera3D
func cam_at(p: Vector3, t: Vector3, f := 55.0) -> void:
	cam.fov = f
	cam.look_at_from_position(p, t)
	cam.current = true
func wall() -> void:
	var c := Vector3(1.5, 0.02, -13.7)
	var h: Dictionary = {}
	for a in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 16)
		for z in [-4.0, -6.0, -8.0, -10.0]:
			for x in [6.0, 9.0, -8.0, -10.0]:
				var p := Vector3(x, 1.4, z)
				var q: Dictionary = G.world.ray(p, p + d * 6.0, 1)
				if q and p.distance_to(q.position) > 2.5 and absf(q.normal.y) < 0.1 and G.world.ray(p + Vector3.UP * 0.8, p + Vector3.UP * 0.8 + d * 6.0, 1) and (h.is_empty()):
					h = q
	var f: Vector3 = -h.normal
	c = h.position - f * 0.55
	c.y = 0.02
	var n: NPC = G.world.spawn_npc("thug", c, 0.0)
	n.dummy = true
	await wait(12)
	for k in 4:
		var at: Vector3 = n.center() + Vector3(0, [0.1, 0.25, 0.0, 0.5][k], 0)
		var o := at - f * 2.6
		G.world.fire(o, (at - o).normalized(), ["Handgun", "Handgun", "Shotgun", "Shotgun"][k], null)
		await wait(4)
	await secs(2.5)
	cam_at(c - f * 2.6 + f.rotated(Vector3.UP, PI / 2) * 1.0 + Vector3.UP * 1.6, c + Vector3.UP * 0.9, 62)
	await shot("gorew0")
	await secs(6.0)
	await shot("gorew1")
func _ready() -> void:
	await boot()
	var c := Vector3(1.5, 0.02, -8.0)
	P.teleport(c + Vector3(0, 0, 3.0), 0.0)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	await wait(4)
	var W = G.world
	var shots := [["Handgun", 0, 5], ["Shotgun", 1, 1], ["Shotgun", 11, 3], ["Shotgun", 6, 3]]
	var i := 0
	if OS.get_environment("M") == "1":
		shots = shots.slice(2)
		i = 2
	if OS.get_environment("PART") == "close":
		await close(c)
		done()
		return
	if OS.get_environment("M") == "2":  # against a wall
		await wall()
		done()
		return
	for s in shots:
		var n: NPC = W.spawn_npc(["thug", "gunman", "bruiser", "thug"][i], c, 0.0)
		n.dummy = true
		await wait(12)
		for k in s[2]:
			var at: Vector3 = n.center() if s[1] == 0 else n.body.at("Head") if s[1] == 1 else n.body.at(Body.PIVOT[s[1]]).lerp(n.body.at(Body.ENDS[s[1]]), 0.55)
			var o := c + Vector3(0.1, 1.45, 2.4)
			W.fire(o, (at - o).normalized(), s[0], null)
			await wait(5)
		n.dummy = false
		cam_at(c + Vector3(1.3, 1.5, 2.0), n.body.at("Spine2") if not n.body.ragged else c + Vector3.UP * 0.8, 60)
		await shot("gore%d" % (i * 2))
		await secs(1.8)
		var h: Vector3 = n.body.at("Spine1")
		cam_at(h + Vector3(0.9, 1.3, 1.5), h, 60)
		await shot("gore%d" % (i * 2 + 1))
		print(s[0], " alive ", n.alive, " hp ", n.hp, " rag ", n.body.ragged, " state ", n.state)
		for b in [n.body] + n.body.get_parent().get_children().filter(func(q): return q is Item and q.kind == "gib"):
			if b is Body and b.cuts.size():
				var q: Node3D = b.cuts[0].cap.get_child(0)
				cam_at(q.global_position + (q.global_basis.y.normalized() * 0.5 + Vector3(0.15, 0.25, 0.1)), q.global_position, 45)
				await shot("stump%d" % i)
		for q in W.get_children():
			if q is Item and q.kind == "gib":
				cam_at(q.global_position + Vector3(0.35, 0.5, 0.45), q.global_position, 50)
				await shot("gib%d" % i)
		W.remove_npc(n)
		await wait(3)
		i += 1
	done()

# one body per way of dying, looked at from close by. K = which ones
func close(c: Vector3) -> void:
	var L := [["Handgun", "Spine2", 3], ["Shotgun", "Spine", 1], ["Shotgun", "LeftArm", 3], ["Spas", "Head", 1], ["M82", "RightUpLeg", 2], ["Katana", "LeftForeArm", 1], ["Katana", "Neck", 1], ["Handgun", "Head", 2]]
	for k in OS.get_environment("K").split(","):
		var q: Array = L[int(k)]
		seed(int(k) + 3)
		var n: NPC = G.world.spawn_npc(["thug", "gunman", "runner", "sprayer"][int(k) % 4], c, 0.0)
		n.dummy = true
		await wait(12)
		if int(k) != 0:
			n.hp = 1.0
		for i in q[2]:
			var at: Vector3 = n.body.at(q[1]) + (Vector3(0, 0.06, 0) if q[1] == "Head" else Vector3(0.03 * i, -0.05 * i, 0))
			if Body.ENDS.values().has(q[1]) or q[1] in ["LeftArm", "RightUpLeg"]:
				at = at.lerp(n.body.at({"LeftArm": "LeftForeArm", "RightUpLeg": "RightLeg", "LeftForeArm": "LeftHand"}.get(q[1], q[1])), 0.5)
			var o := c + Vector3(0.1, 1.35, 2.2)
			if q[0] == "Katana":
				var h: Dictionary = n.body.ray(o, at + (at - o))
				if h:
					n.hit({"p": h.p, "seg": h.seg if q[1] != "Neck" else 1, "bone": h.bone, "d": Vector3(1, 0, -0.3).normalized(), "dmg": 95.0, "melee": true, "blade": true, "mine": true})
					n.cut(4 if q[1] != "Neck" else 1, Vector3(1, 0.1, -0.3).normalized(), at)
			else:
				G.world.fire(o, (at - o).normalized(), q[0], null)
			await wait(6)
		await wait(10)
		cam_at(c + Vector3(0.5, 1.55, 1.7), n.body.at("Spine2"), 50)
		await shot("gc%s_a" % k)
		await secs(5.0)
		var p: Vector3 = n.body.at("Spine") if int(k) in [0, 1] else n.body.at({2: "LeftArm", 3: "Head", 4: "RightUpLeg", 5: "LeftForeArm", 6: "Neck", 7: "Head"}[int(k)])
		cam_at(p + Vector3(0.35, 0.85, 0.75), p, 46)
		await shot("gc%s_b" % k)
		cam_at(p + Vector3(-0.8, 1.5, 1.3), p, 62)
		await shot("gc%s_c" % k)
		if n.body.spilled:
			print("== guts %d us in all" % load("res://scripts/guts.gd").usec)
		G.world.remove_npc(n)
		G.fx.clear()
		await wait(4)
