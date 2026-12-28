extends Rig
# do they use cover, lean out, go round the side, run from grenades? MAP, KIND
func _ready() -> void:
	var pic := DisplayServer.get_name() != "headless"
	await boot()
	G.opts.squad = 0
	var map := OS.get_environment("MAP")
	await game.free_roam(map)
	P.god = true
	await wait(8)
	var W = G.world
	var o: Vector3 = P.global_position
	var L := []
	var ks := ["rifleman", "gunman", "thug", "rifleman", "sprayer"]
	for i in 5:
		var best := Vector3.INF
		for t in 200:
			var c: Vector3 = W.cells[randi() % W.cells.size()]
			var d := c.distance_to(o)
			if d > 9.0 and d < 18.0 and absf(c.y - o.y) < 0.8 and W.clear(c + Vector3.UP * 1.6, P.eye()) and not L.any(func(n): return n.global_position.distance_to(c) < 2.0):
				best = c
				break
		if best == Vector3.INF:
			continue
		var n: NPC = W.spawn_npc(ks[i], best, atan2(o.x - best.x, o.z - best.z))
		n.state = "guard"
		L.append(n)
	print(map, " ", L.size(), " fighters")
	var c0 := {"": 0, "run": 0, "hide": 0, "peek": 0}
	var hid := 0
	var hid_ok := 0
	var low := 0
	var flanks := {}
	var ducked := 0
	var idle := 0
	var shots := {}
	var ammo := L.map(func(n): return n.clip_n)
	var fired := 0
	var usec := 0
	for k in 72 * 24 / 6:
		await wait(6)
		for i in L.size():
			var n: NPC = L[i]
			if not n.hostile():
				continue
			if n.clip_n < ammo[i]:
				fired += ammo[i] - n.clip_n
			ammo[i] = n.clip_n
			if n.state != "fight":
				idle += 1
				continue
			c0[n.phase] += 1
			if n.flank_t > 0.0:
				flanks[i] = 1
			if n.phase == "hide" and n.pi_ >= n.path.size() and n.vel.length() < 0.2:
				hid += 1
				if not W.clear(n.eye(), P.eye()):
					hid_ok += 1
				elif hid % 40 == 1:
					print("  open: %.2f from its spot, low %s, eye %.2f, spot clear %s, foe %s, ph %.1f open %.2f sees %s" % [n.global_position.distance_to(n.cov), n.low, n.eye().y - n.global_position.y, W.clear(n.cov + Vector3.UP * 1.5, P.eye()), n.foe, n.ph_t, n.open_t, n.sees])
				if n.low:
					low += 1
					if low % 60 == 1:
						print("  crouched eye %.2f" % (n.eye().y - n.global_position.y))
		if pic and k % 60 == 40:
			P.cam.current = false
			var c3 := Camera3D.new()
			W.add_child(c3)
			var t: NPC = null
			for n in L:
				if n.phase in ["hide", "peek"] and n.hostile():
					t = n
			if t:
				c3.look_at_from_position(t.global_position + Vector3(t.fwd().z, 0.8, -t.fwd().x) * 2.6 - t.fwd() * 0.6, t.global_position + Vector3.UP * 0.9)
				c3.current = true
				await shot("cv%d" % (k / 60))
				print("shot ", t.phase, " low ", t.low)
			c3.queue_free()
			P.cam.current = true
	print("phases ", c0, " not fighting ", idle, " hidden for real %d%% of %d (%d crouched)" % [100 * hid_ok / maxi(1, hid), hid, low], " flankers ", flanks.size(), " rounds fired ", fired)
	ok(c0.hide + c0.peek > (c0[""] + c0.run) * 0.4, "they fight from cover")
	ok(hid == 0 or 100 * hid_ok / hid > 60, "cover really covers")
	ok(fired > 60, "and still shoot")
	# a grenade next to them
	var n: NPC = null
	for q in L:
		if q.hostile() and q.stun_t <= 0.0:
			n = q
	if n:
		var it := Item.make("nade", "FragGrenade")
		W.add_child(it)
		it.global_position = n.global_position + n.fwd() * 0.8 + Vector3.UP * 0.1
		it.ignite()
		it.arm_t = -6.0
		var p0 := it.global_position
		await secs(1.8)
		ok(n.global_position.distance_to(p0) > 2.6, "runs from a grenade: %.1f m away" % n.global_position.distance_to(p0))
	done()
