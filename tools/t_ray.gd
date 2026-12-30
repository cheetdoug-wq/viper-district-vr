extends Rig
func _ready() -> void:
	await boot()
	for y in [1.2, 1.7, 2.4, 2.9]:
		var o := ""
		var z := -21.0
		while z < -5.0:
			var h: Dictionary = G.world.ray(Vector3(14, y, z), Vector3(26, y, z), 1)
			o += "%.1f:%.2f " % [z, h.position.x if h else 99.0]
			z += 1.0
		print("== y", y, " ", o)
	done()
