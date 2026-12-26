extends Rig
# suspects holding every gun
func _ready() -> void:
	await boot()
	P.teleport(Vector3(-1, 0.02, -10.0), 0.0)
	await wait(6)
	var L2 := []
	for g in Data.GUNS:
		var n: NPC = G.world.spawn_npc("gunman", Vector3(-1, 0.02, -10.0) - fwd() * 0.0 + right() * ((L2.size() % 4) * 0.8 - 1.2) + fwd() * (1.2 if L2.size() < 4 else -1.2), 0.0)
		n.arm(g)
		n.dummy = true
		n.body.play(n.anim_class() + "_aim", 0.0)
		L2.append(n)
	await wait(30)
	var c := Camera3D.new()
	c.fov = 48
	add_child(c)
	c.make_current()
	for k in ceili(L2.size() / 4.0):
		for q in 4:
			pass
		for q in L2.size():
			L2[q].visible = q / 4 == k
		var m: Vector3 = (L2[k * 4].global_position + L2[mini(k * 4 + 3, L2.size() - 1)].global_position) * 0.5 + Vector3.UP * 1.25
		var f: Vector3 = L2[k * 4].fwd()
		c.global_position = m + f * 2.6 + Vector3.UP * 0.2
		c.look_at(m)
		await shot("carry%d" % k)
	done()
