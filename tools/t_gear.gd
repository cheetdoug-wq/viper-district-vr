extends Rig
# hats, masks, vests and gun parts: buying, wearing, what they do. PART=wear|guns|dark
const Gear := preload("res://scripts/gear.gd")
var cam: Camera3D
func cam_at(p: Vector3, t: Vector3, f := 45.0) -> void:
	cam.fov = f
	cam.look_at_from_position(p, t)
	cam.current = true
func _ready() -> void:
	await boot()
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	match OS.get_environment("PART"):
		"wear":
			await wear()
		"guns":
			await guns()
		"ride":
			await ride()
		_:
			await dark()
	done()
func wear() -> void:
	G.save.cash = 20000
	await tap(L, "b")
	var m: Menu = game.menu
	m.go("armoury")
	m.bench = "officer"
	m.draw()
	await wait(20)
	look(m.global_position + right() * 0.35)
	await wait(6)
	if OS.get_environment("H") == "0":
		await shot("ge_page")
	game.wear_it("head", "H_Helm", 900, "SWAT helmet")
	ok(int(G.save.cash) == 19100 and "wear:head:H_Helm" in G.save.own, "bought the helmet, cash %d" % G.save.cash)
	var sets := [["H_Cap", "F_Avi", "", ""], ["H_Helm", "", "heavy", "SWAT"], ["H_Nvg", "F_Oni", "heavy", "GANG UNIT"], ["", "F_Clown", "light", "VIPER HUNTER"], ["H_Ball", "F_Shade", "", "K-9 UNIT"], ["", "F_Skull", "", "SHERIFF"], ["", "F_Gas", "heavy", "RIOT"]]
	var i := 0
	for q in sets:
		if i % 2 != int(OS.get_environment("H")):
			i += 1
			continue
		G.save.look = {"head": q[0], "face": q[1], "vt": q[2], "patch": q[3], "tape": Gear.TAPE[i + 1][0], "sleeve": ["", "TAC", "SKULL", "SNAKE", "DOG", "STAR", "FLAG"][i], "uni": [0, 1, 2, 0, 5, 3, 4][i], "vest": [0, 0, 1, 0, 4, 2, 3][i]}
		game.rewear()
		await wait(8)
		var T: Body = game.twin
		var h: Vector3 = T.bone("Head").origin
		var f: Vector3 = T.global_basis.z.normalized()
		var s: Vector3 = T.global_basis.x.normalized()
		cam_at(h + f * 1.15 + s * 0.55 + Vector3.UP * 0.05, h - Vector3.UP * 0.18, 42)
		await shot("ge%da" % i)
		if i in [1, 2, 4]:
			cam_at(h - f * 1.15 + s * 0.45 + Vector3.UP * 0.05, h - Vector3.UP * 0.22, 42)
			await shot("ge%db" % i)
		i += 1
	ok(game.twin.skel.get_node_or_null("GearHead") != null and P.body.skel.get_node_or_null("GearHead") == null, "hat on the double, not in your own eyes")
	P.cam.current = true
	m.shelf.officer = "head"
	m.draw()
	await wait(8)
	await shot("ge_page2")
	G.save.look.vt = "heavy"
	P.revive()
	ok(P.max_armor() == 120.0 and P.armor == 60.0, "heavy vest armour %.0f of %.0f" % [P.armor, P.max_armor()])
func guns() -> void:
	G.save.cash = 20000
	G.opts.unlock = true
	await tap(L, "b")
	var m: Menu = game.menu
	m.go("armoury")
	m.bench = "Rifle"
	m.draw()
	await wait(20)
	look(m.global_position + right() * 0.35)
	await wait(6)
	await shot("gg_page")
	await tap(L, "b")
	var sets := [["Rifle", {"sight": "Acog", "tip": "Comp", "under": "Bipod", "light": "LaserG", "mag": "Ext", "charm": "Dice"}], ["Handgun", {"sight": "Dot", "tip": "CanS", "mag": "Ext", "trig": "Auto", "light": "LaserG", "charm": "Donut"}], ["Ak", {"sight": "Acog", "tip": "Brake", "under": "Stop", "mag": "Ext", "charm": "Skull", "paint": 8}], ["Scar", {"sight": "Acog", "tip": "Prong", "under": "Bipod", "mag": "Ext", "charm": "Badge"}], ["Colt", {"tip": "Comp", "mag": "Ext", "charm": "Bullet"}], ["Smg", {"sight": "Acog", "tip": "CanS", "under": "Stop", "mag": "Ext", "charm": "Donut"}]]
	var i := 0
	for q in sets:
		if i % 2 != int(OS.get_environment("H")):
			i += 1
			continue
		G.save.fit[q[0]] = q[1]
		var g: Gun = Item.make("gun", q[0])
		G.world.add_child(g)
		g.freeze = true
		g.global_transform = Transform3D(Basis(), Vector3(-2, 1.5, 2.0))
		await wait(12)
		var c := Vector3(g.D.muzzle.x * 0.42, -0.03, 0)
		cam_at(g.global_transform * (c + Vector3(-0.05, 0.10, 0.62 if g.D.mass > 2 else 0.36)), g.global_transform * c, 62)
		await shot("gg%d" % i)
		ok(g.D.mag == int(ceil(Data.GUNS[q[0]].mag * 1.5)) and g.live() == g.D.mag, "%s holds %d" % [q[0], g.D.mag])
		if g.scope:
			var z: Dictionary = g.scope.Z
			ok(z.fov == 13.0, "%s 4x glass at %s" % [q[0], z.at])
		g.queue_free()
		i += 1
	P.cam.current = true
func dark() -> void:
	G.save.look = {"head": "H_Nvg"}
	game.rewear()
	await wait(4)
	var f := P.eye() + P.cam.global_basis * Vector3(0.02, 0.07, -0.10)
	var g := R.palm_goal().origin - R.grip_node.global_position
	await move(R, f - g, fwd())
	g = R.palm_goal().origin - R.grip_node.global_position
	await move(R, f - g, fwd())
	await grip(R, true)
	ok(G.world.dark_eyes, "hand on the forehead turns night vision on, palm %.3f away" % R.palm_goal().origin.distance_to(f))
	await grip(R, false)
	rest()
	await wait(10)
	G.world.see_dark(false)
	await G.world.load_map("Mansion")
	P.teleport(G.world.spawn_at, 0.0)
	for i in 4:
		G.world.spawn_npc(["thug", "rifleman", "heavy", "runner"][i], G.world.spawn_at + Vector3(-2.0 + i * 1.3, 0, -6.0 - i), 0.3).dummy = true
	await wait(20)
	cam_at(P.eye(), P.eye() + Vector3(0, -0.06, -1), 75)
	await shot("gn0")
	G.world.see_dark(true)
	await wait(4)
	await shot("gn1")
	P.cam.current = true
	# what the ammunition does
	var res := {}
	for a in ["", "hp", "ap", "less"]:
		G.save.fit["Rifle"] = {"ammo": a}
		var T := Data.tuned("Rifle", G.save.fit["Rifle"])
		var hp := 0.0
		var up := 0
		var dead := 0
		for i in 6:
			var n: NPC = G.world.spawn_npc("heavy", G.world.spawn_at + Vector3(2.0, 0, -5.0), 0.0)
			await wait(3)
			var was: float = n.hp
			for k in 3:
				var o: Vector3 = n.center() + Vector3(0, 0.15, 4.0)
				G.world.fire(o, (n.center() + Vector3(0, 0.15, 0) - o).normalized(), "Rifle", null, T)
				await wait(4)
			hp += was - maxf(0.0, n.hp)
			dead += 0 if n.alive else 1
			up += 1 if n.state == "surrender" or n.gun == "" and n.alive else 0
			G.world.people.erase(n)
			n.queue_free()
		res[a] = [hp / 6.0, up, dead]
	print(res)
	ok(res.ap[0] > res[""][0] * 1.5 and res.hp[0] < res[""][0], "armour: AP hurts more, hollow point less")
	ok(res.less[1] >= 2 and res.less[2] == 0, "rubber: %d of 6 gave up or dropped the gun, %d dead" % [res.less[1], res.less[2]])
	var n: NPC = G.world.spawn_npc("thug", G.world.spawn_at + Vector3(0, 0, -5.0), 0.0)
	await wait(3)
	var w: float = n.hp
	n.light_up(3.0)
	await secs(1.5)
	ok(n.hp < w - 20.0 and n.flames != null, "burning: %.0f to %.0f" % [w, n.hp])
	look(n.center())
	await shot("gn2")
# the cruiser you picked, and the 4x scope held up to the eye
func ride() -> void:
	G.save.look = {"ride": "Muscle"}
	await game.free_roam("Downtown")
	await wait(8)
	var c: Car = null
	for q in G.world.cars:
		if q.badge:
			c = q
	ok(c != null and c.kind == "Muscle", "your own car stands on the map")
	if c:
		P.teleport(c.global_transform * Vector3(0.3, 0.1, -1.6), 0.0)
		await wait(20)
		c.enter(P)
		await wait(20)
		ok(P.car == c, "sat in it")
		await tap(R, "b")
		await wait(10)
		ok(c.siren_on, "it has a siren")
		await shot("gr0")
		await tap(R, "a")
		ok(P.car == null, "and out again")
		await wait(20)
	G.save.fit["Rifle"] = {"sight": "Acog", "under": "Bipod", "light": "LaserG", "mag": "Ext"}
	P.teleport(Vector3(-2, 0.02, 14), 0.0)
	await wait(6)
	var n: NPC = G.world.spawn_npc("gunman", G.world.near_spot(P.feet() + fwd() * 18.0, 3.0), 0.0)
	n.dummy = true
	await wait(20)
	look(n.center())
	await wait(3)
	var d := -P.cam.global_basis.z
	hand(R, P.eye() + d * 0.3 - Vector3.UP * 0.1, d)
	await wait(3)
	var g: Gun = Item.make("gun", "Rifle")
	G.world.add_child(g)
	g.global_position = R.grip_node.global_position
	await grip(R, true)
	if R.item != g:
		R.release()
		R.take(g)
		R.closed = true
	await wait(20)
	ok(R.item == g and g.scope != null, "rifle with the scope in the hand")
	for k in 40:
		var z: Vector3 = g.scope.Z.at
		hand(R, R.grip_node.global_position + (P.eye() + d * 0.085 - g.to_global(z)) * 0.4, d)
		await wait(2)
	print("  eye off the glass ", g.to_local(P.eye()) - g.scope.Z.at)
	await shot("gr1")
