extends Rig
# grabbing at the belt: by the grip you see, by the spot you calibrated, drawing smoothly, and mags while the gun is close by
func down() -> Basis:
	return Basis.looking_at((fwd() * 0.45 - Vector3.UP * 0.9).normalized(), fwd())
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(20)
	for k in [[R, 0], [L, 1]]:
		var h: Hand = k[0]
		var s: Dictionary = P.slots[k[1]]
		var gun: Gun = s.item
		var at: Vector3 = P.slot_grip(s)
		ok(P.belt_xf(s).origin.distance_to(gun.global_position) < 0.01, "%s hangs in the holster" % gun.id)
		await glide(h, Transform3D(down(), at), 20)
		await wait(12)
		ok(h.reach_k > 0.6 and h.ring.visible, "hand closes round the %s (%.2f)" % [gun.id, h.reach_k])
		h.squeeze = 1.0
		await wait(1)
		var worst := 0.0
		var last := gun.global_position
		var t := 0
		for i in 12:
			await wait(1)
			worst = maxf(worst, gun.global_position.distance_to(last))
			last = gun.global_position
			var g := h.palm_goal() * h.on_item.affine_inverse()
			if t == 0 and g.origin.distance_to(gun.global_position) < 0.015:
				t = i + 1
		ok(h.item == gun and h.part == "grip" and h.reach_k == 0.0, "drew the " + gun.id)
		ok(t > 0 and t < 9, "in the hand after %d ticks, biggest step %.3f m" % [t, worst])
		await move(h, P.eye() + fwd() * 0.4 - Vector3.UP * 0.12, fwd())
		await wait(10)
		await glide(h, Transform3D(down(), P.slot_grip(s)), 20)
		h.squeeze = 0.0
		await wait(5)
		ok(s.item == gun, "back in the holster at the grip")
		# the calibrated place still works
		await glide(h, Transform3D(down(), P.slot_pos(s)), 20)
		h.squeeze = 1.0
		await wait(4)
		ok(h.item == gun, "drew the %s from the calibrated spot" % gun.id)
		h.squeeze = 0.0
		await wait(5)
		ok(s.item == gun, "and holstered it there")
		rest()
		await wait(20)
	# mag off the belt with the gun held low, right above it
	for out in [true, false]:
		for d in [0.10, 0.16, 0.24]:
			var s: Dictionary = P.slots[0]
			await glide(R, Transform3D(down(), P.slot_grip(s)), 20)
			R.squeeze = 1.0
			await wait(4)
			var b: Vector3 = P.slot_pos(P.slots[6])
			await glide(R, Transform3D(Basis.looking_at(fwd(), Vector3.UP), b + Vector3.UP * d + fwd() * 0.08 + right() * 0.06), 20)
			await wait(12)
			var g: Gun = R.item
			g.fill()
			g.show_parts()
			if out:
				await tap(R, "a")
			await glide(L, Transform3D(down(), b), 16)
			L.squeeze = 1.0
			await wait(4)
			ok(L.item != null and L.item.kind == "mag" and L.item != g, "belt mag with the gun %d cm above, %s: %s %s" % [int(d * 100), "no mag" if out else "mag in", L.item.kind if L.item else "-", L.part])
			L.squeeze = 0.0
			await wait(4)
			await glide(R, Transform3D(down(), P.slot_grip(s)), 20)
			R.squeeze = 0.0
			await wait(4)
			rest()
			await wait(30)
	# and the support hand still finds the gun when it is up
	await glide(R, Transform3D(down(), P.slot_grip(P.slots[0])), 20)
	R.squeeze = 1.0
	await wait(4)
	await move(R, P.eye() + fwd() * 0.4 - Vector3.UP * 0.12, fwd())
	await wait(10)
	await move(L, R.item.global_transform * (R.item.D.palm as Vector3), fwd())
	L.squeeze = 1.0
	await wait(4)
	ok(L.item == R.item and L.part == "fore", "support hand " + L.part)
	# ducking takes the belt along
	var y0: float = P.belt_xf(P.slots[0]).origin.y
	P.cam.position.y -= 0.5
	await wait(40)
	ok(P.belt_xf(P.slots[1]).origin.y < y0 - 0.2 and P.slots[1].item.global_position.distance_to(P.belt_xf(P.slots[1]).origin) < 0.03, "belt follows when you crouch: %.2f lower" % (y0 - P.belt_xf(P.slots[0]).origin.y))
	# a door charge tucked in the pouch behind you: with a gun in the other hand you still get a mag
	P.L.item = null
	var bs: Dictionary = P.slots[6]
	if is_instance_valid(bs.item):
		bs.item.queue_free()
	var bc := Item.make("nade", "BreachCharge")
	G.world.add_child(bc)
	P.stow(bc, bs)
	if P.R.item is Gun:
		P.take_from(bs, P.L)
		ok(P.L.item != null and P.L.item != bc, "a mag, not the door charge")
	else:
		ok(false, "no gun in the right hand")
	done()
