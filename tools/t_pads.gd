extends Rig
# where the rotor has the most room to come down on a map. MAP = name
func _ready() -> void:
	await boot()
	await game.load_place(OS.get_environment("MAP"), "free")
	await wait(5)
	var W = G.world
	var L := []
	for c in range(0, W.cells.size(), 5):
		var q: Vector3 = W.cells[c]
		if not W.ray(q + Vector3.UP * 0.6, q + Vector3.UP * 40.0, 1).is_empty():
			continue
		var low := 12.0
		var high := 12.0
		for k in 24:
			var w := k * TAU / 24
			for y in [1.0, 2.2, 3.8, 6.0, 10.0]:
				var r: Dictionary = W.ray(q + Vector3.UP * y, q + Vector3(cos(w) * 12, y, sin(w) * 12), 1)
				var d: float = q.distance_to(r.position - Vector3.UP * y) if r else 12.0
				if y < 3.0:
					low = minf(low, d)
				else:
					high = minf(high, d)
		L.append([snappedf(minf(high, low + 4.0), 0.1), q.snappedf(0.1), snappedf(low, 0.1), snappedf(high, 0.1)])
	L.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(7, L.size()):
		print("== ", L[i])
	done()
