extends Rig
func _ready() -> void:
	await boot()
	G.save.cash = 9000
	G.save.own.append_array(["Ak", "Rifle", "Pump"])
	await tap(L, "b")
	var m: Menu = game.menu
	m.go("armoury")
	await wait(20)
	look(m.global_position + right() * 0.35)
	await wait(6)
	await shot("be0")
	m.bench = "Ak"
	m.draw()
	game.fit_gun("Ak", "sight", "Holo", 500, "Holo")
	game.fit_gun("Ak", "under", "GripA", 250, "Grip")
	game.fit_gun("Ak", "paint", 8, 0, "Gold")
	ok(G.save.fit.Ak.sight == "Holo" and int(G.save.cash) <= 8250, "fits and pays, cash %d" % G.save.cash)
	await secs(4.0)
	await shot("be1")
	m.bench = "officer"
	G.save.look = {"uni": 1, "vest": 2, "glove": 6, "skin": 3}
	P.body.wear(G.save.look)
	m.draw()
	await wait(20)
	await shot("be2")
	ok(game.piece == null and game.twin != null, "officer on show")
	m.go("sandbox")
	m.cat = "Cars"
	m.draw()
	await wait(20)
	await shot("be3")
	done()
