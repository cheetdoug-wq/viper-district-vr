extends Rig
func _ready() -> void:
	await boot()
	# sprint in the open
	P.teleport(Vector3(-20, 0.02, 60), 0.0)
	await wait(10)
	for sp in [false, true]:
		L.stick = Vector2(0, 1)
		await wait(2)
		if sp:
			L.btn.stick = true
			await wait(3)
			L.btn.stick = false
		var p0 := P.global_position
		await secs(1.0)
		print("speed ", p0.distance_to(P.global_position), " at ", P.global_position, " sprint ", sp)
		L.stick = Vector2.ZERO
		await secs(0.5)
	# swap the holster for a revolver, go away and come back
	var it: Item = P.slots[0].item
	print("slots ", P.slots.map(func(s): return s.item.id if s.item else "-"))
	P.unslot(it) if P.has_method("unslot") else null
	game.remember()
	print("snap ", game.snap)
	await game.free_roam("Motel")
	print("slots ", P.slots.map(func(s): return s.item.id if s.item else "-"))
	await game.to_hub()
	print("slots ", P.slots.map(func(s): return s.item.id if s.item else "-"), " mode ", game.mode)
	G.store() if G.has_method("store") else null
	await secs(1)
	print(FileAccess.get_file_as_string("user://save.json").left(700))
	# getting shot down: death and return
	await game.start(0)
	while game.mode != "play":
		await get_tree().process_frame
	P.damage(500, P.global_position + Vector3(1, 1, 0))
	await secs(0.5)
	ok(not P.alive, "can die")
	for i in 72 * 12:
		await wait(1)
		if game.mode == "hub":
			break
	ok(game.mode == "hub" and P.alive and P.hp > 90, "respawns in the yard")
	done()
