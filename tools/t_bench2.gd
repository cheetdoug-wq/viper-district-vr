extends Rig
# the gunsmith's pages: finish per part, shine, stickers, engraving, a gun that isn't yours yet
func _ready() -> void:
	await boot()
	G.save.cash = 9000
	G.save.own.append_array(["Ak", "Handgun"])
	await tap(L, "b")
	var m: Menu = game.menu
	m.go("armoury")
	m.bench = "Ak"
	await wait(10)
	look(m.global_position + right() * 0.35)
	await wait(6)
	for k in ["paint", "shine", "stick", "engrave", "count", "trace"]:
		m.shelf["gun"] = k
		m.part = "paint_m" if k == "paint" else "paint"
		m.draw()
		if k == "stick":
			game.fit_gun("Ak", "stick", "3", 50, "Skull")
			game.fit_gun("Ak", "engrave", "6", 100, "x")
			game.fit_gun("Ak", "count", "on", 800, "x")
			game.fit_gun("Ak", "trace", "green", 150, "x")
			game.fit_gun("Ak", "paint", 29, 0, "x")
			game.fit_gun("Ak", "paint_m", 8, 0, "x")
			game.fit_gun("Ak", "shine", "satin", 100, "x")
			ok(int(G.save.cash) == 9000 - 50 - 100 - 800 - 150 - 100, "pays once for each, left %d" % G.save.cash)
		await wait(20)
		await shot("bk_" + k)
	var ak: Gun = Item.make("gun", "Ak")
	G.world.add_child(ak)
	var cnt := func() -> int:
		var c := 0
		for q in ak.find_children("*", "Node3D", true, false):
			if q.get_child_count() and (q.get_child(0) is Label3D or (q.get_child(0) is MeshInstance3D and q.get_child(0).mesh is QuadMesh)):
				c += 1
			elif q.get_child_count() > 1 and q.get_child(1) is Label3D:
				c += 1
		return c
	var c0: int = cnt.call()
	for i in 4:
		ak.redress()
	ok(c0 == 5 and cnt.call() == 5, "old stickers go when the look changes: %d then %d" % [c0, cnt.call()])
	G.save.fit.Ak = {}
	ak.redress()
	ok(cnt.call() == 0 and not ak.has_meta("counter"), "stripped bare")
	ak.queue_free()
	G.save.fit.Ak = {"paint": 5}
	m.surprise("Ak")
	ok(int(G.save.fit.Ak.paint) > 0, "surprise look")
	m.everywhere("Ak")
	ok(int(G.save.fit.Handgun.paint) == int(G.save.fit.Ak.paint), "same look on every gun you own")
	ok(not G.save.fit.has("Acr"), "not on the ones you don't")
	m.bench = "Acr"
	m.draw()
	await wait(20)
	await shot("bk_buy")
	var g := Item.make("gun", "P320")
	G.world.add_child(g)
	R.take(g)
	var s = P.slots.filter(func(q): return q.t == "hip")[0]
	s.item = null
	await secs(0.3)
	var keep: Array = P.slots
	P.slots = [{"t": "hip", "at": s.at, "i": s.i, "item": null}]


	P.slots[0].at = s.at
	G.game.set("mode", "hub")
	var hit := [0]
	for own in [false, true]:
		if own:
			G.save.own.append("P320")
		P.slots[0].item = null
		for k in 40:
			if P.slot_dist(P.slots[0], R.palm_goal().origin) < 0.2:
				break
			put(R, Transform3D(R.palm_goal().basis, P.slot_pos(P.slots[0])))
			await wait(2)
		P.try_holster(g, R)
		print("== own ", own, " in the holster ", P.slots[0].item == g, " dist ", snappedf(P.slot_dist(P.slots[0], R.palm_goal().origin), 0.01))
		if (P.slots[0].item == g) == own:
			hit[0] += 1
	ok(hit[0] == 2, "only a gun you own goes in the holster")
	P.slots = keep
	var n := 0
	for q in P.slots:
		if q.item == g:
			n += 1
	ok(n == 0, "a gun you haven't bought stays out of the holster")
	game.buy("Acr", Data.GUNS.Acr.price, "Acr")
	ok(game.owns("Acr"), "bought at the bench")
	var before := Gun.kills_of("Ak")
	Gun.tally("Ak")
	ok(Gun.kills_of("Ak") == before + 1, "counter counts")
	done()
