extends Rig
# close-ups of people
func _ready() -> void:
	await boot()
	await game.free_roam("Hub") if false else null
	var W = G.world
	P.teleport(Vector3(1.5, 0.02, -4.0), 0.0)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var i := 0
	for k in ["thug", "gunman", "civ", "heavy"]:
		var c := Vector3(-1.5 + i * 1.1, 0.02, -8.0)
		var n: NPC = W.spawn_npc(k, c, 0.0)
		n.dummy = true
		i += 1
	await wait(30)
	cam.current = true
	cam.fov = 50
	cam.look_at_from_position(Vector3(0.15, 1.35, -4.6), Vector3(0.15, 0.95, -8.0))
	await shot("ppl0")
	i = 0
	for n in W.people.slice(-4):
		var h: Vector3 = n.body.at("Head") + Vector3.UP * 0.05
		cam.fov = 40
		cam.look_at_from_position(h + Vector3(0.25, 0.05, 0.75), h - Vector3.UP * 0.06)
		await shot("ppl%d" % (i + 1))
		var r: Vector3 = n.body.at("RightHand")
		cam.look_at_from_position(r + Vector3(-0.35, 0.15, 0.55), r)
		if i < 3:
			await shot("ppl%d" % (i + 5))
		i += 1
	done()
