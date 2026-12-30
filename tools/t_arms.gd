extends Rig
# the odd ones: guns fed round by round, launchers, the minigun
func feed(it: Gun, times: int) -> void:
	for i in times:
		P.last_gun = it.id
		await move(L, P.slot_pos(P.slots[6]), fwd())
		await grip(L, true)
		ok(L.item is Item and L.item.kind == "shell", "%s ammo off the belt: %s" % [it.id, L.item.label if L.item else "none"])
		if L.item == null:
			return
		for k in 50:
			if L.item == null:
				break
			var c: Vector3 = it.to_global(it.parts.barrel.transform * (Gun.vv(it.meta.chambers[0]) - Gun.vv(it.meta.hinge))) if it.brk else it.to_global(Gun.vv(it.meta.tube))
			var off: Vector3 = L.grip_node.global_position - L.item.global_position
			await move(L, L.grip_node.global_position.lerp(c + off, 0.3), null, 1)
		await grip(L, false)
		await wait(20)
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	game.toast_q.clear()
	for g in ["Winchester", "Kar98", "Spas", "Gl06", "Minigun", "Aa12"]:
		if OS.get_environment("HG") != "" and not g in OS.get_environment("HG").split(","):
			continue
		var it: Gun = Item.make("gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		var hold := Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.42 + right() * 0.05 - Vector3.UP * 0.16)
		put(R, hold)
		put(L, hold.translated(right() * -0.3 - Vector3.UP * 0.2))
		await wait(2)
		R.take(it)
		R.closed = true
		R.squeeze = 1.0
		await wait(15)
		var n0 := it.live()
		R.trig = 1.0
		await wait(4 if g != "Minigun" else 90)
		R.trig = 0.0
		await wait(6)
		ok(it.live() < n0, "%s fires %d > %d, kick %.2f" % [g, n0, it.live(), it.climb])
		await wait(60)
		match g:
			"Winchester":
				ok(it.chamber and it.slide < 0.05 and it.live() == n0 - 1, "lever worked itself %d" % it.live())
				await feed(it, 1)
				ok(it.live() >= n0, "rounds back in %d" % it.live())
				it.mag_n = 0
				it.chamber = false
				await feed(it, 1)
				await wait(40)
				ok(it.chamber, "loads itself from empty %d" % it.live())
			"Kar98":
				it.mag_n = 0
				it.chamber = false
				it.spent = false
				await feed(it, 1)
				ok(it.live() == 5, "clip of five %d" % it.live())
			"Spas":
				await feed(it, 1)
				ok(it.live() >= n0 - 1, "shell in %d" % it.live())
			"Gl06":
				await tap(R, "b")
				await wait(25)
				ok(it.is_open, "opens")
				await feed(it, 1)
				await tap(R, "b")
				await wait(20)
				ok(it.live() == 1 and not it.is_open, "loaded and shut")
			"Minigun":
				it.mag_n = 0
				it.chamber = false
				await feed(it, 1)
				ok(it.live() == 300, "new box %d" % it.live())
			"Aa12":
				ok(it.parts.has("mag") and it.mag_n > 0, "box magazine %d" % it.mag_n)
		R.squeeze = 0.0
		await wait(8)
		R.release()
		it.queue_free()
		await wait(4)
	done()
