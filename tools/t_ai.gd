extends Rig
# the new tricks: ducking from near misses, picking up a dropped gun, rushing you while you reload, guessing where you went
func _ready() -> void:
	await boot()
	G.opts.diff = 1
	NPC.plain = false
	var seen := {}
	for k in 60:
		var kk: String = Data.ARMS.keys()[k % Data.ARMS.size()]
		var n: NPC = G.world.spawn_npc(kk, Vector3(0, 0, -8), 0.0)
		seen[n.gun] = 1
		if n.gun_vis == null or n.gun_vis.get_child_count() == 0:
			ok(false, "no model in the hand of %s: %s" % [kk, n.gun])
		n.free()
		G.world.people.erase(n)
	ok(seen.size() > 22, "they turn up with %d different guns" % seen.size())
	for k in Data.ARMS:
		for g in Data.ARMS[k]:
			ok(Data.GUNS.has(g) or Data.MELEE.has(g), "%s exists" % g) if not (Data.GUNS.has(g) or Data.MELEE.has(g)) else null
	game.start(0)
	while game.mode != "play":
		await get_tree().process_frame
	var W = G.world
	P.god = true
	for n in W.people.duplicate():
		if n.team != "civ":
			W.remove_npc(n)
	var f: Vector3 = P.feet()
	# --- a gun on the floor
	var at: Vector3 = W.near_spot(f + Vector3(0, 0, -6), 2.0)
	var a: NPC = W.spawn_npc("thug", at, 0.0)
	var b: NPC = W.spawn_npc("runner", W.near_spot(at + Vector3(1.5, 0, 0), 1.0), 0.0)
	await wait(5)
	a.die({"p": a.center(), "d": Vector3.FORWARD, "dmg": 10.0, "seg": 0, "bone": "Spine2"})
	await wait(20)
	print("a ", a.alive, " gun ", a.gun, " kind loose ", NPC.loose)
	ok(NPC.loose.size() > 0, "the gun is on the floor")
	b.morale = 5.0
	b.last = f
	b.spot()
	var t0 := 0.0
	while b.gun == "Knife" and t0 < 7.0 and is_instance_valid(b):
		b.see = 1.0
		b.morale = 5.0
		t0 += 0.25
		await secs(0.25)
	ok(Data.GUNS.has(b.gun), "knife man picked it up: %s after %.1f s" % [b.gun, t0])
	W.remove_npc(b)
	# --- rounds going past
	var c: NPC = W.spawn_npc("rifleman", at, 0.0)
	c.morale = 5.0
	c.last = f
	await wait(5)
	for i in 4:
		W.fire(c.center() + Vector3(0.6, 0.35, 1.5), Vector3(0, 0, -1), "Rifle", null)
		await wait(4)
	ok(c.state != "guard", "a near miss wakes them up: %s" % c.state)
	c.spot()
	for i in 4:
		W.fire(c.center() + Vector3(0.6, 0.35, 1.5), Vector3(0, 0, -1), "Rifle", null)
	ok(c.pin_t > 1.0 and c.hp >= c.max_hp, "pinned %.2f" % c.pin_t)
	await secs(2.0)
	ok(is_instance_valid(c) and c.alive, "still alive")
	# --- out of rounds
	var g: Gun = Gun.make("gun", "Handgun") as Gun
	W.add_child(g)
	await wait(2)
	g.mag_n = 0
	g.chamber = false
	ok(g.live() == 0, "empty gun")
	P.R.item = g
	P.R.part = "grip"
	ok(c.you_are_dry(), "they can tell you are dry")
	g.chamber = true
	ok(not c.you_are_dry(), "and that you are not")
	P.R.item = null
	P.R.part = ""
	# --- everybody together for a while
	for i in 5:
		var n: NPC = W.spawn_npc(["rifleman", "gunman", "thug", "elite", "shotgunner"][i], W.near_spot(f + Vector3(randf_range(-7, 7), 0, randf_range(-12, -6)), 3.0), 0.0)
		n.last = f
		n.spot()
	var st := {}
	for i in 60:
		for n in W.people:
			if n.team == "crim":
				st[n.phase if n.flank_t <= 0.0 else "flank"] = st.get(n.phase if n.flank_t <= 0.0 else "flank", 0) + 1
				if n.rush_t > 0.0:
					st["rush"] = 1
		await secs(0.2)
	print("what they did: ", st)
	ok(st.size() >= 3, "more than one trick")
	done()
