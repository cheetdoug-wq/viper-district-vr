extends Rig
# close-ups of the hand round the handle, one hand only. HG= list, LEFT=1 left-handed, TWO=1 with the other hand too
func _ready() -> void:
	await boot()
	var A := L if OS.get_environment("LEFT") != "" else R
	var B := R if A == L else L
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	var c := Camera3D.new()
	c.near = 0.01
	c.fov = 30
	add_child(c)
	RenderingServer.render_loop_enabled = false  # needs --fixed-fps
	await wait(6)
	for g in OS.get_environment("HG").split(","):
		var it: Item = Item.make("gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		put(A, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.40 + right() * 0.05 - Vector3.UP * 0.13))
		put(B, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() - right() * 0.5 - Vector3.UP * 0.8))
		A.take(it)
		A.squeeze = 1.0
		await wait(20)
		var D: Dictionary = Data.GUNS[g]
		if OS.get_environment("TWO") != "":
			put(B, Transform3D(Basis.looking_at(fwd(), Vector3.UP), it.global_transform * (D.fore if D.has("fore") else D.palm)))
			await wait(6)
			B.squeeze = 1.0
			await wait(20)
		c.make_current()
		var m: Vector3 = it.global_transform * (D.palm + Vector3(0.01, 0.0, 0))
		if OS.get_environment("TWO") != "" and D.has("fore"):
			m = it.global_transform * (D.fore as Vector3)
		var a := [["l", -right() * 0.42 + Vector3.UP * 0.05 + fwd() * 0.08], ["r", right() * 0.42 + Vector3.UP * 0.05 + fwd() * 0.08], ["b", -fwd() * 0.36 + Vector3.UP * 0.2 - right() * 0.14], ["f", fwd() * 0.34 - Vector3.UP * 0.12 - right() * 0.26]]
		RenderingServer.render_loop_enabled = true
		for k in a:
			c.look_at_from_position(m + k[1], m)
			await wait(1)
			await shot("o_%s_%s" % [g, k[0]])
		RenderingServer.render_loop_enabled = false
		P.cam.make_current()
		A.squeeze = 0.0
		B.squeeze = 0.0
		await wait(8)
		it.queue_free()
	done()
