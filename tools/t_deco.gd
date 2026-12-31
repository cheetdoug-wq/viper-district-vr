extends Rig
const MT := preload("res://scripts/paint.gd")
# guns with finishes, stickers, engraving and counters, seen from both sides
func _ready() -> void:
	await boot()
	var T := [["Handgun", {"paint": 28, "paint_s": 34, "stick": "2", "engrave": "1", "count": "on", "shine": "satin"}], ["Rifle", {"paint": 29, "stick": "10", "engrave": "4", "count": "on"}], ["Ak47", {"paint": 45, "paint_m": 8, "engrave": "6", "stick": "3", "count": "on", "shine": "worn"}],
		["Eagle", {"paint": 23, "shine": "mirror", "engrave": "2", "stick": "6", "count": "on"}], ["Acr", {"paint": 37, "paint_m": 24, "stick": "9", "count": "on", "engrave": "9"}], ["Pump", {"paint": 35, "stick": "12", "engrave": "12", "count": "on"}],
		["P320", {"paint": 39, "paint_s": 1, "stick": "7", "engrave": "8", "count": "on"}], ["Peacemaker", {"paint": 32, "paint_s": 8, "shine": "mirror", "stick": "1", "engrave": "2"}], ["Mcx", {"paint": 43, "paint_m": 42, "count": "on", "stick": "13", "engrave": "14", "shine": "spark"}],
		["Quad", {"paint": 31, "stick": "15", "engrave": "3", "count": "on"}], ["Uzi", {"paint": 40, "stick": "5", "count": "on", "engrave": "10"}], ["Garand", {"shine": "mirror", "stick": "14", "count": "on", "engrave": "5"}]]
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.1
	cam.make_current()
	P.body.visible = false
	for w in G.world.get_children():
		if w is Item:
			w.visible = false
	G.save.gunkills = {"Rifle": 127, "Handgun": 42, "Acr": 1893}
	for i in T.size():
		for k in 2:
			G.save.fit[T[i][0]] = T[i][1]
			var g := Item.make("gun", T[i][0])
			G.world.add_child(g)
			g.freeze = true
			var big: float = 0.75 / (g.half.x * 2.0 + 0.1)
			g.global_transform = Transform3D(Basis(Vector3.UP, PI * k).scaled(Vector3.ONE * big), Vector3(-0.0 + (k * 2 - 1) * 0.72 + (0.36 if i % 2 else -0.36) * 1.0 , 2.75 - (i / 2) * 0.33, -9.0)) * Transform3D(Basis(), -g.get_node("Shape").position)
	cam.look_at_from_position(Vector3(0, 1.92, -6.0), Vector3(0, 1.92, -9.0))
	await wait(5)
	await shot("deco")
	done()
