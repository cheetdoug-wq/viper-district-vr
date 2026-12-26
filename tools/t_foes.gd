extends Rig
# The new enemies: shield, sniper, thrower, gunner. PIC=1 with gl for a group picture.
func _ready() -> void:
	await boot()
	await game.free_roam("Junkyard")
	await wait(8)
	var W = G.world
	game.toast_q = []
	var o := Vector3(-2, 0, 14)
	P.teleport(o, 0.0)
	await wait(4)
	if OS.get_environment("PIC") != "":
		var ks := ["sprayer", "elite", "shield", "gunner", "operator", "suit", "torcher", "slinger", "sniper", "vale", "cole", "marsh", "sterling"]
		var g: int = int(OS.get_environment("PIC")) - 1
		for j in 4:
			if g * 4 + j < ks.size():
				var n: NPC = W.spawn_npc(ks[g * 4 + j], o + Vector3(-1.5 + j * 1.0, 0, -2.5), 0.0)
				n.dummy = true
		look(o + Vector3(0, 1.1, -2.5))
		await wait(12)
		game.toast_l.visible = false
		await shot("foes%d" % g)
		return done()
	# the shield
	var s: NPC = W.spawn_npc("shield", o + Vector3(0, 0, -6), 0.0)
	await wait(4)
	s.dummy = true
	s.state = "fight"
	s.yaw = 0.0
	await wait(2)
	var h: float = s.hp + s.armor
	var front: Vector3 = s.center() + Vector3(0, 0, 4)
	for i in 6:
		W.fire(front, (s.center() - front).normalized(), "Handgun", P)
	ok(s.hp + s.armor == h and s.guard_hp < 420.0, "shield stops front shots hp %s guard %s" % [s.hp, s.guard_hp])
	var back: Vector3 = s.center() - Vector3(0, 0, 4)
	W.fire(back, (s.center() - back).normalized(), "Handgun", P)
	ok(s.hp + s.armor < h, "shield does not help from behind %s" % s.hp)
	h = s.hp + s.armor
	var foot: Vector3 = s.body.at("LeftFoot") + Vector3.UP * 0.12
	W.fire(foot + Vector3(0, 0.6, 5), Vector3(0, -0.6, -5).normalized(), "Handgun", P)
	ok(s.hp + s.armor < h, "feet stick out %s" % s.hp)
	s.shield_dent(front, 500.0)
	await wait(3)
	ok(s.guard_vis == null, "shield breaks off")
	s.queue_free()
	W.people.erase(s)
	await wait(2)
	# sniper: must be able to see the player, lay a laser and hurt them
	var far: Vector3 = W.near_spot(o + Vector3(0, 0, -30), 1.0)
	for z in range(38, 12, -2):
		var c: Vector3 = W.near_spot(o + Vector3(4, 0, -z), 1.0)
		if W.clear(c + Vector3.UP * 1.6, P.eye()):
			far = c
			break
	var n: NPC = W.spawn_npc("sniper", far, 0.0)
	n.yaw = atan2(o.x - far.x, o.z - far.z)
	n.state = "fight"
	n.last = P.feet()
	var hp0: float = P.hp
	var laser := false
	for i in 72 * 16:
		await wait(1)
		laser = laser or n.beam != null
		if P.hp < hp0 - 1.0:
			break
	ok(laser, "sniper shows a laser first (%.0f m)" % far.distance_to(o))
	ok(P.hp < hp0, "sniper hits, health %s -> %s state %s" % [hp0, P.hp, n.state])
	n.queue_free()
	W.people.erase(n)
	await wait(4)
	# a thrower
	P.god = true
	for k in ["torcher", "elite", "gunner"]:
		var t: NPC = W.spawn_npc(k, W.near_spot(o + Vector3(2, 0, -11), 1.0), 0.0)
		t.yaw = 0.0
		t.state = "fight"
		t.last = P.feet()
		t.nade_t = 0.6
		var threw := false
		var close := 99.0
		var shots0: int = t.clip_n
		var least := shots0
		for i in 72 * 14:
			await wait(1)
			least = mini(least, t.clip_n)
			for c in W.get_children():
				if c is Item and c.arm_t >= 0.0 and c.id in ["Molotov", "FragGrenade"]:
					threw = true
					close = minf(close, c.global_position.distance_to(P.eye()))
			if k != "gunner" and threw and i > 72 * 9:
				break
		ok(threw or k == "gunner", "%s throws, lands %.1f m away; shots fired %d state %s" % [k, close, shots0 - least, t.state])
		t.queue_free()
		W.people.erase(t)
		await wait(3)
	done()
