extends Rig
# hands on every gun, seen from your eyes and from both sides. HG= list, FIT=1 with everything bolted on, LEFT=1 left-handed
func _ready() -> void:
	await boot()
	var lft := OS.get_environment("LEFT") != ""
	var A := L if lft else R
	var B := R if lft else L
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(6)
	# bare: nothing but the gun and the hands, which draws many times faster
	for q in G.world.get_children():
		if q is Node3D and q != P and not q is WorldEnvironment:
			q.visible = false
	game.toast_l.visible = false
	var c := Camera3D.new()
	c.near = 0.01
	c.fov = 30
	add_child(c)
	for g in OS.get_environment("HG").split(","):
		if OS.get_environment("FIT") != "":
			G.save.fit[g] = {"sight": "Holo" if g != "Rifle" else "Scope", "tip": "on", "under": "GripV" if g != "Ak" else "GripA", "light": "Light", "paint": 9 + randi() % 4}
		var it: Item = Item.make("melee" if Data.MELEE.has(g) else "gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		put(A, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.36 + right() * 0.03 - Vector3.UP * 0.13))
		A.take(it)
		A.squeeze = 1.0
		await wait(16)
		var D: Dictionary = Data.GUNS[g] if Data.GUNS.has(g) else {"palm": Vector3(0.10, -0.10, 0.12), "run": 1}
		var fp: Vector3 = it.global_transform * (D.fore if D.has("fore") else D.palm)
		if D.has("under") and it.fit.get("under", "") != "":
			fp = it.global_transform * (D.under - Vector3(0, 0.043, 0))
		put(B, Transform3D(Basis.looking_at(fwd(), Vector3.UP), fp))
		await wait(6)
		B.squeeze = 1.0
		await wait(25)
		print(g, " other hand ", B.item == it, " ", B.part, " ", B.on_item.origin)
		await shot("h_%s_e" % g)
		c.make_current()
		var m: Vector3 = it.global_transform * Vector3(0.10 if D.has("run") else 0.0, -0.02, 0)
		for k in [["r", 1.0], ["l", -1.0]]:
			c.global_position = m + right() * k[1] * (0.75 if D.has("run") else 0.42) + fwd() * 0.12 + Vector3.UP * 0.07
			c.look_at(m)
			await shot("h_%s_%s" % [g, k[0]])
		P.cam.make_current()
		B.squeeze = 0.0
		A.squeeze = 0.0
		await wait(6)
		it.queue_free()
	done()
