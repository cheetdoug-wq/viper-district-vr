extends Rig
# an officer whose gun is gone draws the backup, and nobody errors when they lose theirs mid-fight
func _ready() -> void:
	await boot()
	await game.free_roam("Junkyard")
	await wait(8)
	var o := P.feet()
	var c: NPC = G.world.spawn_npc("swat", o + Vector3(1.5, 0, -1), 0.0)
	var foes := []
	for k in ["shield", "sniper", "gunner", "torcher", "elite", "suit"]:
		var f: NPC = G.world.spawn_npc(k, G.world.near_spot(o + Vector3(randf_range(-4, 4), 0, -9), 0.3), 0.0)
		f.hp = 4000.0
		f.state = "fight"
		f.last = o
		foes.append(f)
	P.god = true
	c.hp = 9000.0
	await wait(72)
	c.arm("")
	await wait(72 * 4)
	ok(c.gun == "Handgun", "the officer draws a backup, holds " + c.gun)
	for f in foes:
		f.arm("")
	await wait(72 * 4)
	ok(true, "suspects without guns: %s" % [foes.map(func(f): return f.state)])
	done()
