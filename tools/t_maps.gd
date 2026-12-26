extends Rig
func _ready() -> void:
	await boot()
	var k := int(OS.get_environment("M"))
	var names := Data.MAPS.keys().filter(func(q): return q != "Hub")
	var todo := [k * 2, k * 2 + 1]
	if OS.get_environment("ONLY") != "":
		todo = Array(OS.get_environment("ONLY").split(",")).map(func(q): return names.find(q))
	for i in todo:
		await game.free_roam(names[i])
		await wait(8)
		var W = G.world
		var cs: Array = W.data.spawn.criminal
		for j in mini(8, cs.size()):
			var n: NPC = W.spawn_npc(["thug", "gunman", "bruiser"][j % 3], Vector3(cs[j][0], cs[j][1], cs[j][2]), W.open_yaw(Vector3(cs[j][0], cs[j][1], cs[j][2]), cs[j][3]))
			n.dummy = true
		await wait(10)
		game.toast_q = []
		game.toast_t = 0.0
		game.toast_l.visible = false
		await shot("map%d" % (i * 2))
		var a: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var b: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var n: NPC = W.people[mini(2, W.people.size() - 1)]
		for q in 30:
			var sp: Vector3 = W.near_spot(n.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 0.5)
			if sp.distance_to(n.global_position) > 2.2 and W.clear(n.eye(), sp + Vector3.UP * 1.6):
				P.teleport(sp, 0.0)
				break
		look(n.center())
		await wait(8)
		await shot("map%d" % (i * 2 + 1))
		print(names[i], " draws ", a, "/", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", b, "/", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " spawn y ", W.spawn_at)
	done()
