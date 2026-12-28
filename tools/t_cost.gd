extends Rig
# what single things cost, first time and again; then what the steady work of a mission is made of. T = title
func us(f: Callable) -> float:
	var t := Time.get_ticks_usec()
	f.call()
	return snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.01)
func _ready() -> void:
	await boot()
	var i := 0
	for k in Data.MISSIONS.size():
		if Data.MISSIONS[k].title == OS.get_environment("T"):
			i = k
	game.start(i)
	for k in 72 * 20:
		await wait(1)
		if game.mode == "play":
			break
	P.god = true
	await secs(3.0)
	var W = G.world
	var o: Vector3 = W.spawn_at
	for k in ["gunman", "gunman", "thug", "operator", "operator", "marksman", "swat"]:
		print("  npc ", k, " ", us(func(): W.spawn_npc(k, o)))
	for r in 2:
		var h: Array = [null]
		print("  heli new ", us(func(): h[0] = Heli.new()), " setup ", us(func(): h[0].setup()), " add ", us(func(): W.add_child(h[0])), " mates ", us(func(): h[0].seat_mates(["marksman", "swat"])))
		print("  rope ", us(func(): h[0].drop_rope(0.0)))
		h[0].queue_free()
	for s in ["rope", "rope_drop", "rope_grab", "v_pilot_land", "v_pilot_down", "v_disp_waves", "v_pilot_hits", "thud"]:
		print("  sound ", s, " ", us(func(): G.stream(s)), " again ", us(func(): G.stream(s)))
	print("  toast ", us(func(): game.toast("Rope's out")), " hint ", us(func(): game.hint("zz", "Grab the rope with either hand, or press A.")))
	await secs(2.0)
	var L := {"none": [], "people": W.people, "cars": W.cars, "heli": [game.heli], "player": [P], "game": [game], "items": W.get_children().filter(func(q): return q is Item), "doors": W.doors, "world": [W], "fx": [G.fx]}
	for g in L:
		var on: Array = L[g].filter(func(q): return is_instance_valid(q))
		if g == "world":
			W.set_physics_process(false)
		else:
			for q in on:
				q.process_mode = Node.PROCESS_MODE_DISABLED
		await wait(10)
		var t0 := Time.get_ticks_usec()
		await wait(250)
		print("== without %s: %.2f ms" % [g, (Time.get_ticks_usec() - t0) / 250000.0])
		W.set_physics_process(true)
		for q in on:
			if is_instance_valid(q) and g != "world":
				q.process_mode = Node.PROCESS_MODE_INHERIT
	done()
