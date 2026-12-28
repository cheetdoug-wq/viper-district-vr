extends Rig
# where the game freezes for a moment: rides, ropes down, finishes the job and gets picked up, and lists the slow ticks. T = title
var last := 0
var tag := "ride"
var slowest := []
func _physics_process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	if last > 0 and t - last > 5000 and game and game.mode == "play":
		slowest.append([snappedf((t - last) / 1000.0, 0.1), tag, snappedf(G.now, 0.1), G.world.people.size()])
	last = t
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
	last = 0
	await secs(8.0)
	tag = "cover"
	for k in 90:
		for g in game.goals:
			if g.has("time"):
				g.time = minf(g.time, 1.0)
		if game.chase and is_instance_valid(game.chase):
			for e in game.escorts:
				if is_instance_valid(e) and not e.dead:
					e.damaged(9999.0, e.global_position)
		if is_instance_valid(game.heli) and game.heli.state == "hover" and game.heli.rope:
			break
		await secs(0.5)
	tag = "rope"
	await secs(2.0)
	if P.car:
		await tap(R, "a")
	await secs(7.0)
	tag = "fight"
	P.god = true
	await secs(6.0)
	tag = "finish"
	for k in 60:
		for p in G.world.people:
			if p.hostile():
				p.hit({"p": p.center(), "seg": 0, "bone": "Spine2", "d": Vector3.DOWN, "dmg": 3000.0, "gun": "Rifle", "pellets": 1, "dist": 20.0, "mine": true})
		for it in G.world.get_children():
			if it is Item and it.goal:
				game.objective_item(it)
		for c in G.world.people:
			if c.team == "civ" and c.alive and c.state == "cower":
				c.cuff()
		for g in game.goals:
			if g.t == "hold":
				g.time = minf(g.time, 1.0)
		game.clock = maxf(game.clock, 300.0)
		await secs(0.5)
		if game.goals.all(func(g): return g.done or g.t == "evac"):
			break
	tag = "pickup"
	await secs(12.0)
	slowest.sort_custom(func(a, b): return a[0] > b[0])
	print("== %s slow ticks %d: %s" % [game.M.title, slowest.size(), slowest.slice(0, 14)])
	done()
