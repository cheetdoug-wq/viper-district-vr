extends Rig
# the guns that load their own way, and the new blades: W=gun,gun  M_=melee,melee
func hold_gun(k: String, g: String) -> Item:
	var it: Item = Item.make(k, g)
	G.world.add_child(it)
	it.global_position = P.eye() + fwd() * 0.4
	var h := Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.3 + right() * 0.05 - Vector3.UP * 0.16)
	put(R, h)
	put(L, h.translated(right() * -0.3 - Vector3.UP * 0.2))
	await wait(2)
	if k == "melee":
		it.global_transform = Transform3D(Basis(Vector3.UP, atan2(-fwd().z, fwd().x)), h.origin)
	P.last_gun = g
	R.take(it)
	R.closed = true
	R.squeeze = 1.0
	await wait(20)
	return it
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	for g in OS.get_environment("W").split(",", false):
		print("== ", g)
		var it: Gun = await hold_gun("gun", g)
		print("  aim %.2f" % it.global_basis.x.normalized().dot(fwd()), " tube ", it.tube, " feed ", it.feed_k, " mag ", it.mag_n, " ch ", it.chamber, " live ", it.live())
		if g == "Flamer":
			R.trig = 1.0
			await wait(60)
			R.trig = 0.0
			ok(it.live() < 110, "burns fuel %d" % it.live())
			it.mag_n = 0
			await wait(10)
		else:
			for k in 13:
				if it.live() == 0:
					break
				await pull(R)
				await wait(26)
				if it.live() > 0 and (it.manual or it.pumped):
					it.chamber = it.mag_n > 0
					it.mag_n -= 1 if it.chamber else 0
			ok(it.live() == 0, "empty after shooting, %d" % it.live())
		if not it.tube:
			await tap(R, "a")
			await wait(8)
		for k in 9:
			if it.mag_n >= it.D.mag or it.feed_k == "ball" and it.chamber:
				break
			await move(L, P.slot_pos(P.slots[6]), fwd())
			await grip(L, true)
			if k == 0:
				ok(L.item is Item, "belt gives %s" % [[L.item.kind, L.item.id] if L.item else "nothing"])
			if L.item == null:
				break
			var c: Vector3 = it.to_global(Gun.vv(it.meta.tube) if it.meta.has("tube") else it.mag_home)
			if it.brk:
				c = it.to_global(it.parts.barrel.transform * (Gun.vv(it.meta.chambers[maxi(0, it.ch.find(0))]) - Gun.vv(it.meta.hinge)))
			if L.item.kind == "mag":
				var dir := Gun.vv(it.meta.dir)
				var rel: Transform3D = L.item.global_transform.affine_inverse() * L.grip_node.global_transform
				for q in 36:
					var tg := it.global_transform * Transform3D(Basis(), it.mag_home - dir * (1.0 - lerpf(-0.8, 1.25, q / 35.0)) * float(it.meta.travel)) * rel
					if q == 0:
						await glide(L, tg, 14)
					put(L, tg)
					await wait(1)
			else:
				for q in 30:
					if L.item == null:
						break
					await move(L, L.grip_node.global_position.lerp(c + L.grip_node.global_position - L.item.global_position, 0.3), null, 1)
			await wait(4)
			await grip(L, false)
			await wait(14)
		ok(it.live() > 0 or it.mag_n > 0, "loaded again: mag %d chamber %s live %d" % [it.mag_n, it.chamber, it.live()])
		R.squeeze = 0.0
		await wait(10)
		it.queue_free()
	for g in OS.get_environment("M_").split(",", false):
		print("== ", g)
		var n: NPC = G.world.people[1]
		P.teleport(n.global_position + Vector3(0, 0, -0.72 if g in ["Knife", "Karambit"] else -0.95 if g == "Chainsaw" else -1.25), PI)
		await wait(10)
		var it: Item = await hold_gun("melee", g)
		n.hp = n.max_hp
		var hp := n.hp
		if g == "Chainsaw":
			R.trig = 1.0
			await move(R, P.eye() + fwd() * 0.62 - Vector3.UP * 0.30, fwd(), 30)
			for q in 7:
				P.teleport(Vector3(n.global_position.x, 0.02, n.center().z - 0.85), PI)
				put(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.45 - Vector3.UP * 0.35))
				await wait(10)
				print("  rev %.2f" % it.get_meta("saw").rev if it.has_meta("saw") else "", " base ", it.global_transform * Data.MELEE.Chainsaw.base, " tip ", it.global_transform * Data.MELEE.Chainsaw.tip, " them ", n.center())
			R.trig = 0.0
		else:
			await move(R, P.eye() + fwd() * 0.3 + right() * 0.6 - Vector3.UP * 0.1, Vector3.DOWN, 20, (right() + fwd() * 0.3).normalized())
			await move(R, P.eye() + fwd() * 0.75 - right() * 0.35 - Vector3.UP * 0.15, Vector3.DOWN, 9, (fwd() - right() * 0.3).normalized())
			await wait(10)
		ok(not is_instance_valid(n) or n.hp < hp or not n.alive, "hurts: %s > %s" % [hp, n.hp if is_instance_valid(n) else "gone"])
		R.squeeze = 0.0
		await wait(6)
		it.queue_free()
		await secs(1.0)
	done()
