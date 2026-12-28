class_name Rig
extends Node
# Test driver: runs the real game with pretend hands.
var game
var P: Player
var L: Hand
var R: Hand
var out := ""
var bad := 0
func boot(skip_intro := true) -> void:
	out = OS.get_environment("SHOTS")
	RenderingServer.render_loop_enabled = false
	if skip_intro:
		G.save.first = false
	game = load("res://main.tscn").instantiate()
	add_child(game)
	P = G.player
	L = P.L
	R = P.R
	L.sim = true
	R.sim = true
	while game.mode != "hub":
		await get_tree().process_frame
	rest()
	await wait(20)
func rest() -> void:
	hand(R, P.eye() + fwd() * 0.35 + right() * 0.22 - Vector3.UP * 0.45, fwd())
	hand(L, P.eye() + fwd() * 0.35 - right() * 0.22 - Vector3.UP * 0.45, fwd())
func fwd() -> Vector3:
	return Basis(Vector3.UP, P.head_yaw()) * Vector3(0, 0, -1)
func right() -> Vector3:
	return Basis(Vector3.UP, P.head_yaw()) * Vector3(1, 0, 0)
func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func secs(s: float) -> void:
	await wait(int(s * Engine.physics_ticks_per_second))
func hand(h: Hand, p: Vector3, f: Vector3, u := Vector3.UP) -> void:
	put(h, Transform3D(Basis.looking_at(f, u), p))
func put(h: Hand, t: Transform3D) -> void:
	h.grip_node.global_transform = t
	h.aim_node.global_transform = t
func glide(h: Hand, to: Transform3D, n := 14) -> void:
	var a := h.grip_node.global_transform
	for i in range(1, n + 1):
		put(h, a.interpolate_with(to, float(i) / n))
		await wait(1)
func move(h: Hand, p: Vector3, f = null, n := 14, u := Vector3.UP) -> void:
	var b := h.grip_node.global_basis if f == null else Basis.looking_at(f, u)
	await glide(h, Transform3D(b, p), n)
func grip(h: Hand, on: bool) -> void:
	h.squeeze = 1.0 if on else 0.0
	await wait(3)
func pull(h: Hand) -> void:
	h.trig = 1.0
	await wait(3)
	h.trig = 0.0
	await wait(3)
func tap(h: Hand, b: String) -> void:
	h.btn[b] = true
	await wait(3)
	h.btn[b] = false
	await wait(3)
func look(at: Vector3) -> void:
	var d := at - P.eye()
	var y := atan2(-d.x, -d.z)
	P.cam.global_basis = Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, atan2(d.y, Vector2(d.x, d.z).length()))
	await wait(1)
func ok(c, what: String) -> void:
	print("PASS " if c else "FAIL ", what)
	if not c:
		bad += 1
# drawing is switched off while the game plays, and back on for the last frames before a picture
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
func done() -> void:
	print("END bad=", bad)
	get_tree().quit()
