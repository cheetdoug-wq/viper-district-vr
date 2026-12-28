extends Rig
func click(p: Panel3D, px: Vector2) -> void:
	var w := p.to_global(Vector3((px.x / p.size_px.x - 0.5) * p.size_m.x, (0.5 - px.y / p.size_px.y) * p.size_m.y, 0))
	var o := P.eye() + right() * 0.2 - Vector3.UP * 0.3 + fwd() * 0.2
	hand(L, P.eye() - right() * 0.25 - Vector3.UP * 0.7, Vector3.DOWN, fwd())
	hand(R, o, (w - o).normalized())
	await wait(3)
	R.trig = 1.0
	await wait(4)
	R.trig = 0.0
	await wait(4)
func find(p: Menu, tx: String) -> Vector2:
	for b in p.root.find_children("*", "Button", true, false):
		if b.is_queued_for_deletion():
			continue
		if b.text == tx or b.find_children("*", "Label", true, false).any(func(l): return l.text == tx):
			return b.global_position + b.size * 0.5
	return Vector2(-1, -1)
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.5), 0.0)
	await secs(1.0)
	# wrist
	var f := fwd()
	var wx := Basis(-Vector3.UP, (-right()).cross(-Vector3.UP), -right())
	put(L, Transform3D(wx, P.eye() + f * 0.32 - Vector3.UP * 0.22 + right() * 0.05))
	hand(R, P.eye() + right() * 0.3 - Vector3.UP * 0.6, f)
	await wait(20)
	P.cam.rotation = Vector3(-0.6, 0, 0)
	if pic:
		await shot("ui0")
	P.cam.rotation = Vector3.ZERO
	await tap(L, "b")
	ok(game.menu != null, "menu opens")
	await wait(3)
	var m: Menu = game.menu
	var i := 1
	for pg in ["Sandbox", "Armoury", "Settings", "Calibrate", "Missions"]:
		await click(m, find(m, pg))
		ok(m.page == pg.to_lower(), "page %s" % m.page)
		if pic:
			await wait(3)
			await shot("ui%d" % i)
		i += 1
	# sandbox: spawn things
	await click(m, find(m, "Sandbox"))
	var n0: int = G.world.people.size()
	await click(m, find(m, "People"))
	ok(m.cat == "People", "category")
	await click(m, find(m, Data.KINDS.gunman.name))
	ok(G.world.people.size() == n0 + 1, "spawns a gunman")
	await click(m, find(m, "Guns"))
	await click(m, find(m, "Assault Rifle") if find(m, "Assault Rifle").x > 0 else find(m, Data.GUNS.Rifle.label))
	ok(G.world.get_children().any(func(q): return q is Gun and q.id == "Rifle" and not q.free_home), "spawns a rifle")
	await click(m, find(m, "Clear the area"))
	ok(G.world.people.all(func(q): return q.dummy), "clears (%d, had %d, %s)" % [G.world.people.size(), n0, G.world.people.map(func(q): return [q.kind, q.dummy])])
	# settings
	await click(m, find(m, "Settings"))
	var b0: bool = G.opts.vignette
	await click(m, find(m, "Comfort tunnel when moving"))
	ok(G.opts.vignette != b0, "toggles a setting")
	# calibration
	await click(m, find(m, "Calibrate"))
	await wait(4)
	P.cam.position.y = 1.78
	hand(L, P.eye() - right() * 0.78 - Vector3.UP * 0.25, -right())
	hand(R, P.eye() + right() * 0.78 - Vector3.UP * 0.25, right())
	await wait(3)
	R.trig = 1
	L.trig = 1
	await wait(4)
	ok(m.cal == 1 and absf(G.opts.eye - 1.78) < 0.02, "step 1: eye %.2f span %.2f" % [G.opts.eye, G.opts.span])
	R.trig = 0
	L.trig = 0
	await secs(1.1)
	hand(L, P.global_position - right() * 0.27 + Vector3.UP * 0.80, Vector3.DOWN, fwd())
	hand(R, P.global_position + right() * 0.27 + Vector3.UP * 0.80, Vector3.DOWN, fwd())
	await wait(3)
	R.trig = 1
	L.trig = 1
	await wait(4)
	ok(m.cal == 2 and absf(G.opts.hip - 0.84 / 1.78) < 0.01, "step hang: hip %.3f w %.3f arm %.2f" % [G.opts.hip, G.opts.hip_w, G.opts.arm])
	R.trig = 0
	L.trig = 0
	await secs(1.1)
	var o := P.eye() + right() * 0.15 - Vector3.UP * 0.25 + fwd() * 0.3
	hand(L, P.eye() - right() * 0.25 - Vector3.UP * 0.7, Vector3.DOWN, fwd())
	var to: Vector3 = (m.dot_at() - o).normalized()
	hand(R, o, to.rotated(right(), deg_to_rad(20)))
	await wait(3)
	R.trig = 1
	await wait(4)
	R.trig = 0
	ok(m.cal == 3 and absf(G.opts.gun_angle + 20) < 3, "step 3: tilt %d yaw %d" % [G.opts.gun_angle, G.opts.gun_yaw])
	await wait(4)
	if pic:
		rest()
		look(P.global_position + fwd() * 2.0 + right() * 0.7 + Vector3.UP * 1.2)
		await wait(5)
		await shot("ui6")
	G.opts.gun_angle = 0
	await click(m, find(m, "Done"))
	await tap(L, "b")
	ok(game.menu == null, "closes")
	# start a mission from the wall screen
	P.teleport(Vector3(0, 0.02, -11.5), 0.0)
	await wait(6)
	await click(game.console, find(game.console, "Missions"))
	await click(game.console, find(game.console, "Start mission"))
	for k in 400:
		if game.mode == "play":
			break
		await get_tree().process_frame
	ok(game.mode == "play", "mission starts from the wall screen, map %s" % G.world.name_)
	done()
