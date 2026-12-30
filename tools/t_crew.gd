extends Rig
# pictures of suspects by kind: K="inmate,riot,..."
func _ready() -> void:
	await boot()
	var W = G.world
	P.teleport(Vector3(6.5, 0.02, 2.0), 0.0)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var i := 0
	var L := []
	for k in OS.get_environment("K").split(","):
		if k.contains("="):
			NPC.deck[k.get_slice("=", 0)] = [k.get_slice("=", 1)]
			NPC.used = []
			k = k.get_slice("=", 0)
		var n: NPC = W.spawn_npc(k, Vector3(-1.9 + i * 0.95, 0.02, -8.0), 0.0)
		n.dummy = true
		n.state = "alert"
		L.append(n)
		i += 1
	await wait(30)
	cam.current = true
	cam.fov = 58
	cam.look_at_from_position(Vector3(0.0, 1.4, -4.3), Vector3(0.0, 1.0, -8.0))
	for n in L:
		if n.jet:
			n.jet.push()
	await wait(8)
	await shot("crew" + OS.get_environment("TAG"))
	done()
