extends Rig
func _ready() -> void:
	await boot()
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	P.teleport(Vector3(1.5, 0.02, -4.0), 0.0)
	var all: Array = ["Police_Male_01","Police_Male_02","Police_Male_03","Police_Male_04","Police_Male_06","Police_Male_07","Police_Female_01","Security_Male_01","Business_Male_06","Military_Male_01"]
	var m := int(OS.get_environment("M")) if OS.get_environment("M") != "" else 0
	var B := []
	for i in 10:
		var j := m * 10 + i
		if j >= all.size(): break
		var b := Body.new()
		add_child(b)
		b.setup("criminal", {"who": all[j], "veil": [0, 0, 0, 0, 0][i % 5]})
		b.global_position = Vector3(-1.6 + (i % 5) * 0.75, 0.0, -8.0)
		b.play(["none_idle", "pistol_aim", "long_idle", "none_walk", "smg_aim"][i % 5], 0.0)
		b.advance(0.4)
		b.visible = i < 5
		B.append(b)
		print(i, " ", all[j])
	cam.fov = 50
	for k in 2:
		for i in B.size():
			B[i].visible = (i / 5) == k
		cam.look_at_from_position(Vector3(-0.1, 1.2, -4.9), Vector3(-0.1, 0.95, -8.0))
		await shot("pa%d_%d" % [m, k])
		cam.look_at_from_position(Vector3(-0.1, 1.62, -6.4), Vector3(-0.1, 1.55, -8.0))
		await shot("pb%d_%d" % [m, k])
	done()
