extends Rig
func _ready() -> void:
	await boot()
	var names := Data.MAPS.keys()
	var k := int(OS.get_environment("M"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 78
	cam.far = 260
	if OS.get_environment("ONLY") != "":
		names = [OS.get_environment("ONLY")]
		k = 0
	for i in range(k * 3, mini(names.size(), k * 3 + 3)):
		await game.free_roam(names[i]) if names[i] != "Hub" else null
		await wait(8)
		P.visible = false
		var W = G.world
		var pts := [P.eye()]
		var cs: Array = W.data.spawn.criminal
		for j in cs.size():
			pts.append(Vector3(cs[j][0], cs[j][1] + 1.75, cs[j][2]))
		var sc := []
		for p in pts:  # the longest open views make the best pictures
			for a in 16:
				var d := Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 16)
				var s := 0.0
				for q in [-0.6, -0.3, 0.0, 0.3, 0.6]:
					var h: Dictionary = W.ray(p, p + d.rotated(Vector3.UP, q) * 40.0, 1)
					s += minf(22.0, p.distance_to(h.position) if h else 14.0)
				sc.append([s, p, d])
		sc.sort_custom(func(x, y): return x[0] > y[0])
		var used := []
		var n := 0
		for e in sc:
			if used.any(func(u): return u.distance_to(e[1]) < 3.0):
				continue
			used.append(e[1])
			cam.look_at_from_position(e[1] + Vector3.UP * 0.25, e[1] + e[2] * 6.0 - Vector3.UP * 0.5)
			cam.current = true
			await shot("m_%s_%d" % [names[i], n])
			n += 1
			if n == 4:
				break
	done()
