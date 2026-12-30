extends Rig
# pictures from given places: MAP, E="x,y,z,tx,ty,tz;..."
func _ready() -> void:
	await boot()
	var n := OS.get_environment("MAP")
	await game.free_roam(n)
	await wait(6)
	P.visible = false
	if P.has_method("hide_hands"):
		P.hide_hands()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 80
	cam.far = 300
	cam.make_current()
	var k := 0
	var tag := OS.get_environment("TAG")
	for e in OS.get_environment("E").split(";"):
		var v := e.split_floats(",")
		cam.global_position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
		P.teleport(Vector3(v[0], v[1] - 1.65, v[2]), 0.0)
		cam.make_current()
		game.toast_q = []
		game.toast_l.visible = false
		await wait(int(OS.get_environment("W")) if OS.get_environment("W") != "" else 5)
		await shot("e%s%d" % [tag, k])
		print("== ", k, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		k += 1
	done()
