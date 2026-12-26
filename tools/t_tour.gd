extends Rig
# Pictures from chosen places: MAP=Name V="x,y,z,tx,ty,tz;..." (game axes, y = floor height)
func _ready() -> void:
	await boot()
	var m := OS.get_environment("MAP")
	await game.free_roam(m)
	await wait(8)
	var W = G.world
	var cs: Array = W.data.spawn.criminal
	var ks := ["sprayer", "elite", "shield", "gunner", "operator", "suit", "torcher", "slinger", "sniper"]
	for j in mini(ks.size(), cs.size()):
		var n: NPC = W.spawn_npc(ks[j], Vector3(cs[j][0], cs[j][1], cs[j][2]), W.open_yaw(Vector3(cs[j][0], cs[j][1], cs[j][2]), cs[j][3]))
		n.dummy = true
	game.toast_q = []
	game.toast_t = 0.0
	game.toast_l.visible = false
	var k := 0
	for s in OS.get_environment("V").split(";"):
		var f := Array(s.split(",")).map(func(q): return float(q))
		P.teleport(Vector3(f[0], f[1], f[2]), 0.0)
		await wait(2)
		look(Vector3(f[3], f[4], f[5]))
		rest()
		await wait(6)
		await shot("tour_%s%d" % [m, k])
		print(m, k, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		k += 1
	done()
