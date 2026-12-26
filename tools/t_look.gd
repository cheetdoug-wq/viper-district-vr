extends Rig
var cam: Camera3D
func cam_at(p: Vector3, t: Vector3, f := 45.0) -> void:
	cam.fov = f
	cam.look_at_from_position(p, t)
	cam.current = true
func _ready() -> void:
	await boot()
	var c := Vector3(-2, 0.02, 7.0)
	P.teleport(c, PI)
	await wait(6)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	await wait(4)
	cam_at(P.eye() + fwd() * 2.3 + right() * 0.9, P.chest())
	await shot("look0")
	# draw the pistol
	var s = P.slots[0]
	await move(R, P.slot_pos(s), fwd())
	await grip(R, true)
	print("drew ", R.item, " part ", R.part)
	await move(R, P.eye() + fwd() * 0.5 + right() * 0.05 - Vector3.UP * 0.12, fwd())
	await wait(20)
	cam_at(R.palm_now().origin + right() * 0.42 + fwd() * 0.12 + Vector3.UP * 0.12, R.palm_now().origin + fwd() * 0.05, 40)
	await shot("look1")
	await move(L, R.item.global_transform * Vector3(-0.06, 0.05, 0.0), fwd())
	cam_at(P.eye() - Vector3.UP * 0.0, P.eye() + fwd() + Vector3.DOWN * 0.45, 75)
	await shot("look2")
	# people
	var kinds := ["thug", "gunman", "bruiser", "boss", "civ"]
	var i := 0
	for k in Data.KINDS:
		var n: NPC = G.world.spawn_npc(k, c + fwd() * 3.0 + right() * (i * 0.9 - 2.4), 0.0)
		n.dummy = true
		i += 1
	await wait(30)
	cam_at(c + Vector3(0.2, 1.5, -1.5), c + fwd() * 3.0 + Vector3.UP * 0.95, 60)
	await shot("look3")
	var n: NPC = G.world.people[-2]
	cam_at(n.eye() + n.fwd() * 0.9 + Vector3(0.2, 0.05, 0), n.eye() - Vector3.UP * 0.1, 40)
	await shot("look4")
	done()
