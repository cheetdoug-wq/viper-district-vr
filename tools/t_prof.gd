extends Rig
# where a fight spends its time: switch parts off and compare
func run(n: int) -> float:
	var t0 := Time.get_ticks_usec()
	await wait(n)
	return (Time.get_ticks_usec() - t0) / 1000.0 / n
func _ready() -> void:
	await boot()
	await game.free_roam(OS.get_environment("MAP"))
	await wait(6)
	var W = G.world
	P.god = true
	print("== empty map %.2f" % await run(200))
	var cs: Array = W.data.spawn.criminal
	for j in 10:
		var s: Array = cs[j % cs.size()]
		W.spawn_npc(["thug", "gunman", "rifleman"][j % 3], W.near_spot(Vector3(s[0], s[1], s[2]), 0.3), 0.0)
	for m in W.people:
		m.dummy = true
	await wait(5)
	print("== ten standing %.2f" % await run(200))
	for m in W.people:
		m.dummy = false
		m.state = "fight"
		m.last = P.feet()
	print("== ten fighting %.2f" % await run(300))
	for m in W.people:
		m.set_physics_process(false)
	print("== people frozen %.2f" % await run(200))
	P.set_physics_process(false)
	P.set_process(false)
	print("== and the player %.2f" % await run(200))
	W.set_physics_process(false)
	print("== and the world %.2f" % await run(200))
	game.set_process(false)
	game.set_physics_process(false)
	print("== and the game %.2f" % await run(200))
	done()
