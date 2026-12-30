extends Rig
# a line-up of particular people: W=name,name  V=back
func _ready() -> void:
	await boot()
	P.teleport(Vector3(1.5, 0.02, -4.0), 0.0)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var L := OS.get_environment("W").split(",")
	var i := 0
	for w in L:
		NPC.deck = {"rifleman": [w]}
		var n: NPC = G.world.spawn_npc("rifleman", Vector3(-1.5 + i * 0.95, 0.02, -8.0), PI if OS.get_environment("V") == "back" else 0.0)
		n.dummy = true
		i += 1
	await wait(30)
	cam.current = true
	cam.fov = 50
	var m := -1.5 + (i - 1) * 0.475
	cam.look_at_from_position(Vector3(m, 1.35, -4.9), Vector3(m, 0.95, -8.0))
	await shot("new_%s0" % L[0])
	cam.fov = 26
	cam.look_at_from_position(Vector3(m, 1.6, -4.9), Vector3(m, 1.45, -8.0))
	await shot("new_%s1" % L[0])
	done()
