extends Rig
func _ready() -> void:
	await boot()
	P.teleport(Vector3(1.5, 0.02, -4.0), 0.0)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var L := [[6, 0.5], [11, 0.5], [7, 0.55], [12, 0.4], [4, 0.0], [9, 0.0]]
	for i in L.size():
		var c := Vector3(-2.0 + i * 1.3, 0.02, -8.0)
		var n: NPC = G.world.spawn_npc(["thug", "gunman", "bruiser", "rifleman", "shotgunner", "thug"][i], c, 0.0)
		n.dummy = true
		n.set_physics_process(false)
		await wait(6)
		var s: int = L[i][0]
		var g: Body = n.body.sever_at(s, L[i][1]) if L[i][1] > 0 else n.body.sever(s)
		G.world.add_child(g)
		g.global_transform = n.body.global_transform
		var it := Item.gib(g, s, L[i][1])
		it.freeze = true
		it.global_position += Vector3(0, -0.10, 0.45)
		n.set_meta("it", it)
	await wait(3)
	cam.current = true
	cam.fov = 50
	cam.look_at_from_position(Vector3(1.2, 1.35, -3.4), Vector3(1.2, 0.95, -8.0))
	await shot("st0")
	var i := 0
	for n in G.world.people.slice(-6):
		var it: Item = n.get_meta("it")
		var p := it.global_position
		cam.fov = 45
		cam.look_at_from_position(p + Vector3(0.3, 0.45, 0.75), p + Vector3(0, 0, -0.2))
		i += 1
		await shot("st%d" % i)
	done()
