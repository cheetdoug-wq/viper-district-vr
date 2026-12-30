extends Rig
# The hand-worked bolt (Sniper) and the shell-fed automatic (Auto12)
func hold_gun(g: String) -> Gun:
	var it: Gun = Item.make("gun", g)
	G.world.add_child(it)
	it.global_position = P.eye() + fwd() * 0.4
	var h := Transform3D(Basis.looking_at(fwd(), Vector3.UP), P.eye() + fwd() * 0.3 + right() * 0.05 - Vector3.UP * 0.16)
	put(R, h)
	put(L, h.translated(right() * -0.3 - Vector3.UP * 0.2))
	await wait(2)
	P.last_gun = g
	R.take(it)
	R.closed = true
	R.squeeze = 1.0
	await wait(20)
	return it
func bolt(it: Gun) -> void:
	var sp: Vector3 = it.global_transform * (it.D.bolt_at - Vector3(it.slide * it.D.bolt, 0, 0))
	await move(L, sp, fwd())
	await grip(L, true)
	ok(L.part == "slide", "took the bolt (%s)" % L.part)
	await move(L, sp - fwd() * 0.11, null, 10)
	await move(L, sp + fwd() * 0.01, null, 10)
	await wait(6)
	await grip(L, false)
	await wait(6)
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-8.0, 0.02, -9.6), PI / 2)
	await wait(6)
	print("== Sniper")
	var it: Gun = await hold_gun(OS.get_environment("HG") if OS.get_environment("HG") != "" else "Sniper")
	var n: int = it.mag_n
	await pull(R)
	await wait(30)
	ok(not it.chamber, "fired")
	await pull(R)
	await wait(10)
	ok(it.mag_n == n and not it.chamber, "needs the bolt first")
	await bolt(it)
	ok(it.chamber and it.mag_n == n - 1, "bolt loads the next one %s %d" % [it.chamber, it.mag_n])
	await pull(R)
	await wait(20)
	ok(not it.chamber, "fires again")
	await tap(R, "a")
	await wait(8)
	ok(it.mag_n == -1, "mag out")
	await move(L, P.slot_pos(P.slots[6]), fwd())
	await grip(L, true)
	ok(L.item is Item and L.item.kind == "mag" and L.item.id == "Sniper", "mag off the belt")
	if L.item:
		var seat := Gun.vv(it.meta.mag)
		var rel: Transform3D = L.item.global_transform.affine_inverse() * L.grip_node.global_transform
		for k in 36:
			var tg := it.global_transform * Transform3D(Basis(), seat - Gun.vv(it.meta.dir) * (1.0 - lerpf(-0.8, 1.25, k / 35.0)) * float(it.meta.travel)) * rel
			if k == 0:
				await glide(L, tg, 14)
			put(L, tg)
			await wait(1)
		await wait(4)
	ok(it.mag_n == it.D.mag, "mag in %d" % it.mag_n)
	await grip(L, false)
	await bolt(it)
	await pull(R)
	await wait(20)
	ok(it.live() == it.D.mag - 1, "fires after the reload %d" % it.live())
	await grip(R, false)
	it.queue_free()
	await wait(20)
	print("== Auto12")
	it = await hold_gun("Auto12")
	for i in 7:
		await pull(R)
		await wait(20)
	ok(it.live() == 0, "seven shots, no pumping %d" % it.live())
	for i in 2:
		var had: int = it.live()
		await move(L, P.slot_pos(P.slots[6]), fwd())
		await grip(L, true)
		ok(L.item is Item and L.item.kind == "shell", "shell off the belt")
		for k in 60:
			if L.item == null:
				break
			await move(L, L.grip_node.global_position.lerp(it.to_global(Gun.vv(it.meta.tube)) + L.grip_node.global_position - L.item.global_position, 0.3), null, 1)
		await grip(L, false)
		ok(it.live() > had, "goes in %d > %d" % [had, it.live()])
	if not it.chamber:
		await bolt(it)
	ok(it.chamber, "round up")
	await pull(R)
	await wait(20)
	ok(it.live() == 3, "fires %d" % it.live())
	done()
