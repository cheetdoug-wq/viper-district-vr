extends Rig
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	game.toast_q.clear()
	var gl := OS.get_environment("HG").split(",") if OS.get_environment("HG") != "" else PackedStringArray(["Handgun", "Smg", "Rifle", "Taser", "Shotgun", "Revolver"])
	for g in gl:
		print("== ", g)
		var it: Gun = Item.make("gun", g)
		G.world.add_child(it)
		it.global_position = P.eye() + fwd() * 0.4
		var hold := Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.42 + right() * 0.05 - Vector3.UP * 0.16)
		put(R, hold)
		put(L, hold.translated(right() * -0.3 - Vector3.UP * 0.2))
		await wait(2)
		it.global_position = hold.origin
		await grip(R, true)
		if R.item != it:
			R.release()
			R.take(it)
			R.closed = true
		await wait(15)
		var aim: float = it.global_basis.x.normalized().dot(fwd())
		ok(aim > 0.99, "points where the hand points %.3f" % aim)
		var n0 := it.live()
		await pull(R)
		await wait(30)
		ok(it.live() == n0 - 1, "fired once %d > %d" % [n0, it.live()])
		if it.revolving():
			await tap(R, "b")
			await wait(25)
			ok(it.is_open, "opens")
			for i in (it.ch.size() if it.brk else 1):
				P.last_gun = g
				var b = P.slots[6]
				await move(L, P.slot_pos(b), fwd())
				await grip(L, true)
				ok(L.item is Item and L.item.kind in ["shell", "loader"], "ammo off the belt %s" % [L.item.kind if L.item else "none"])
				if L.item == null:
					continue
				for k in 40:
					var c: Vector3 = it.to_global(it.parts.barrel.transform * (Gun.vv(it.meta.chambers[k % it.ch.size()]) - Gun.vv(it.meta.hinge))) if it.brk else it.to_global(it.parts.cyl.transform * Vector3(-0.03, 0.02, 0))
					if L.item == null:
						break
					var off: Vector3 = L.grip_node.global_position - L.item.global_position
					await move(L, L.grip_node.global_position.lerp(c + off, 0.3), null, 1)
				await grip(L, false)
			print("  loaded ", it.ch)
			await tap(R, "b")
			await wait(20)
			ok(not it.is_open and it.live() == it.ch.size(), "full and shut")
		else:
			while it.live() > 0 and g != "Taser":
				if it.chamber and it.mag_n > 1:
					it.mag_n = 1
				await pull(R)
				await wait(16)
			if g != "Taser":
				ok(it.locked and it.slide > 0.9, "slide locks back empty")
			await tap(R, "a")
			await wait(8)
			ok(it.mag_n == -1, "mag out")
			await move(L, P.slot_pos(P.slots[6]), fwd())
			await grip(L, true)
			ok(L.item is Item and L.item.kind == "mag" and L.item.id == g, "mag off the belt")
			if L.item:
				var seat := Gun.vv(it.meta.mag)
				var dir := Gun.vv(it.meta.dir)
				var rel: Transform3D = L.item.global_transform.affine_inverse() * L.grip_node.global_transform
				for k in 36:
					var s := lerpf(-0.8, 1.25, k / 35.0)
					var want := it.global_transform * Transform3D(Basis(), seat - dir * (1.0 - s) * float(it.meta.travel))
					var tg := want * rel
					if k == 0:
						await glide(L, tg, 14)
					put(L, tg)
					await wait(1)
				await wait(4)
			ok(it.mag_n > 0 or (g == "Taser" and it.live() > 0), "mag seated %d" % it.mag_n)
			await grip(L, false)
			if g != "Taser":
				var sp: Vector3 = it.global_transform * (it.D.bolt_at - Vector3(it.slide * it.D.bolt, 0, 0))
				await move(L, sp, fwd())
				await grip(L, true)
				ok(L.part == "slide", "grabbed the slide (%s)" % L.part)
				await move(L, sp - fwd() * 0.09, null, 12)
				await grip(L, false)
				await wait(12)
				ok(it.chamber and it.slide < 0.1 and it.live() == it.D.mag, "round chambered %s %d" % [it.chamber, it.live()])
			await pull(R)
			await wait(12)
			ok(it.live() < it.D.mag if g != "Taser" else it.live() == 0, "fires again")
		# second hand steadies it
		if g != "Taser":
			var o: Array = it.offer(Transform3D(Basis.looking_at(fwd(), Vector3.UP), it.global_transform * Vector3(0.2 if g in ["Rifle", "Shotgun"] else 0.1 if g == "Smg" else 0.0, -0.02, 0)), L)
			await move(L, it.global_transform * (it.D.fore if it.D.has("fore") and g not in ["Rifle", "Shotgun", "Smg"] else Vector3(0.2 if g in ["Rifle", "Shotgun"] else 0.12 if g == "Smg" else it.D.palm.x, -0.02 if g != "Handgun" else it.D.palm.y, 0)), fwd())
			await grip(L, true)
			ok(L.item == it and L.part == "fore", "second hand on (%s)" % L.part)
			await grip(L, false)
		await grip(R, false)
		await wait(30)
		ok(not it.held(), "let go")
		it.queue_free()
		await wait(4)
	done()
