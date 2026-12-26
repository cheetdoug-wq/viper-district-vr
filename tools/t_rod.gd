extends Rig
func _ready() -> void:
	await boot()
	var c := Vector3(1.5, 0.02, -8.0)
	P.teleport(c + Vector3(0, 0, 3.0), 0.0)
	await wait(4)
	var n: NPC = G.world.spawn_npc("thug", c, 0.0)
	n.dummy = true
	await wait(12)
	for k in 4:
		var at: Vector3 = n.body.at("Head")
		var o := c + Vector3(0.1, 1.45, 2.4)
		G.world.fire(o, (at - o).normalized(), "Shotgun", null)
		await wait(5)
	await secs(1.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.02
	cam.look_at_from_position(c + Vector3(1.3, 1.5, 2.0), c + Vector3.UP * 0.4)
	cam.fov = 70
	cam.current = true
	await shot("rod0")
	var bs := []
	for b in get_tree().root.find_children("*", "", true, false):
		if b is Body:
			bs.append(b)
			var mx := 0.0
			var w := ""
			for i in b.skel.get_bone_count():
				var d: float = b.skel.get_bone_global_pose(i).origin.length()
				if d > mx: mx = d; w = b.skel.get_bone_name(i)
			print(b.kind, " ", b.mask, " far ", mx, " ", w, " vis ", b.is_visible_in_tree(), " basis ", b.global_basis.get_scale(), " at ", b.global_position - c)
	for m in n.body.meshes: m.visible = false
	await shot("rod1")
	done()
