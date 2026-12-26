extends SceneTree
# only redo which floor cells connect:  -s tools/relink.gd -- <raw dir> <map> ...
func _init() -> void:
	var A := OS.get_cmdline_user_args()
	var RAW: String = A[0] + "/"
	for i in range(1, A.size()):
		var what: String = A[i]
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "map_" + what + ".json"))
		var nv := FileAccess.get_file_as_bytes(RAW + "map_" + what + ".nav")
		var nn := PackedInt32Array()
		for ii in nv.size() / 2:
			nn.append(nv.decode_u16(ii * 2))
		# walkable cells and which neighbours each one connects to
		var at := {}
		var nc := nn.size() / 3
		var step := 2 if what in ["Hub", "Downtown"] else 1
		var P := PackedVector3Array()
		var E := PackedInt32Array()
		var zc: float = j.nav.c
		for ii in nc:
			var a := nn[ii * 3]
			var b := nn[ii * 3 + 1]
			if a % step or b % step:
				continue
			var k := Vector2i(a, b)
			if not at.has(k):
				at[k] = []
			at[k].append(P.size())
			P.append(Vector3(j.nav.x0 + (a + 0.5) * zc, (nn[ii * 3 + 2] - 20000) / 1000.0, j.nav.z0 + (b + 0.5) * zc))
		var full := {}  # every cell, also those the coarse maps skip
		for ii in nc:
			var fk := Vector2i(nn[ii * 3], nn[ii * 3 + 1])
			if not full.has(fk):
				full[fk] = []
			full[fk].append((nn[ii * 3 + 2] - 20000) / 1000.0)
		var rise := func(k: Vector2i, h: float) -> float:  # the floor right next to one at height h, a stair step up or down at most
			var best := INF
			for y in full.get(k, []):
				if absf(y - h) < 0.46 and absf(y - h) < absf(best - h):
					best = y
			return best
		var nb := func(k: Vector2i, h: float) -> int:
			var best := -1
			for q in at.get(k, []):
				if absf(P[q].y - h) < 0.46 and (best < 0 or absf(P[q].y - h) < absf(P[best].y - h)):
					best = q
			return best
		var hop := func(k: Vector2i, d: Vector2i, h: float) -> int:
			if step == 1:
				return nb.call(k + d, h)
			var y: float = rise.call(k + d / step, h)  # walk through the skipped cell, that is how steep a stair may be
			return nb.call(k + d, y) if y < INF else -1
		for k in at:
			for q in at[k]:
				var r: int = hop.call(k, Vector2i(step, 0), P[q].y)
				var d: int = hop.call(k, Vector2i(0, step), P[q].y)
				if r >= 0:
					E.append_array([q, r])
				if d >= 0:
					E.append_array([q, d])
				if r >= 0 and d >= 0:
					var x: int = hop.call(k + Vector2i(step, 0), Vector2i(0, step), P[r].y)
					if x >= 0 and x == hop.call(k + Vector2i(0, step), Vector2i(step, 0), P[d].y):
						E.append_array([q, x])
						if true:
							E.append_array([r, d])
		var f := "res://gen/map_" + what + ".res"
		var R: Resource = load(f)
		var D = R.d
		print(what, " cells same ", D.cells == P, " links ", D.links.size() / 2, " > ", E.size() / 2)
		if D.cells == P:
			D.links = E
			print("save ", ResourceSaver.save(R, f, ResourceSaver.FLAG_COMPRESS))
	quit()
