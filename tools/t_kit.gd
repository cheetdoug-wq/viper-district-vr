extends Rig
# weapons always come back
func have() -> Array:
	return P.slots.filter(func(s): return s.item != null and s.item.kind in ["gun", "melee"]).map(func(s): return s.item.id)
func grab_gun(id: String) -> Item:
	for s in P.slots:
		if s.item and s.item.id == id:
			P.take_from(s, R)
			R.squeeze = 1.0
			await wait(4)
			return R.item
	return null
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(10)
	var all := have()
	print(all)
	ok(all.size() == 4, "starts with everything %s" % [all])
	for id in ["Handgun", "Taser", "Smg", "Baton"]:
		hand(R, P.eye() + fwd() * 0.5, fwd())
		await wait(3)
		var it: Item = await grab_gun(id)
		ok(it != null and it.id == id, "takes " + id)
		R.squeeze = 0.0
		await wait(3)
		ok(R.item == null, "drops " + id)
		await secs(1.0)
		ok(not id in have(), id + " still on the floor after a second")
		await secs(1.8)
		ok(id in have(), id + " is back on you")
	# shot out of the world, deleted, kept ammo
	var g: Item = await grab_gun("Handgun")
	g.fire() if g.has_method("fire") else null
	R.squeeze = 0.0
	await wait(3)
	g.global_position = Vector3(0, -40, 0)
	await secs(0.3)
	ok("Handgun" in have(), "fell off the map: back")
	g = await grab_gun("Handgun")
	R.squeeze = 0.0
	await wait(3)
	g.queue_free()
	await secs(0.5)
	ok("Handgun" in have(), "destroyed: replaced")
	# dropped just before travelling
	await grab_gun("Smg")
	R.squeeze = 0.0
	await wait(3)
	await game.free_roam("Motel")
	await wait(10)
	ok(have().size() == 4, "free roam with everything %s" % [have()])
	await grab_gun("Handgun")
	game.start(1)
	for k in 400:
		if game.mode == "play":
			break
		await get_tree().process_frame
	await wait(10)
	ok(have().size() + (1 if R.item else 0) == 4, "mission with everything %s" % [have()])
	# empty pockets
	for s in P.slots:
		if s.item:
			s.item.queue_free()
			s.item = null
	P.kit.clear()
	R.squeeze = 0.0
	if R.item: R.drop() if R.has_method("drop") else null
	await wait(3)
	game.start(0)
	await wait(5)
	for k in 400:
		if game.mode == "play":
			break
		await get_tree().process_frame
	await wait(10)
	ok("Handgun" in have(), "never without a sidearm %s" % [have()])
	done()
