extends SceneTree
# Turns the converted model data into engine resources (run once, before export).
var RAW := ""
var bin: PackedByteArray
func _init() -> void:
	RAW = OS.get_cmdline_user_args()[0] + "/"
	var what: String = OS.get_cmdline_user_args()[1]
	if what == "people":
		var j := js("people")
		var o := {}
		for n in j.meshes:
			if n.ends_with("!"):
				continue
			o[n] = {"mesh": light(j.meshes[n], 0.92), "gore": light(j.meshes[n + "!"], 0.28), "wound": j.who[n].wound}
		keep("people", o)
	elif what == "heli":
		var j := js("heli")
		var o := {"tail": v3(j.tail)}
		for n in j.meshes:
			o[n] = mesh(j.meshes[n], true)
		keep("heli", o)
	elif what == "grips":  # only how the hands hold things
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "clips.json"))
		c.erase("clips")
		keep("clips", c)
	elif what == "guns":  # only the guns and the hands on them
		var o: Dictionary = load("res://gen/models.res").d.duplicate()
		var j := js("guns")
		o.guns = {"meta": j.meta}
		for n in j.meshes:
			o.guns[n] = {"mesh": mesh(j.meshes[n], true), "half": v3(j.meshes[n].get("half", [0, 0, 0]))}
		keep("models", o)
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "clips.json"))
		c.erase("clips")
		keep("clips", c)
	elif what == "gear":  # things to wear and new parts for the guns
		var o: Dictionary = load("res://gen/models.res").d.duplicate()
		o.guns = o.guns.duplicate()
		for pack in ["gear", "gore"]:
			var j := js(pack)
			for n in j.meshes:
				o.guns[n] = {"mesh": mesh(j.meshes[n], true), "half": Vector3.ZERO}
		keep("models", o)
	elif what == "cars":  # new cars on top of the ones that are there
		var o: Dictionary = load("res://gen/models.res").d.duplicate()
		o.cars = o.cars.duplicate()
		o.cars.meta = o.cars.meta.duplicate()
		for pack in ["cars2", "cars3", "cars4"]:
			var j := js(pack)
			for n in j.meta:
				o.cars.meta[n] = j.meta[n]
				o.cars.erase("CarD_" + n)
			for n in j.meshes:
				o.cars[n] = {"mesh": mesh(j.meshes[n], true), "half": Vector3.ZERO}
		keep("models", o)
	elif what == "models":
		var o := {}
		for k in ["guns", "cars", "pickups"]:
			var j := js(k)
			o[k] = {"meta": j.get("meta", {})}
			for n in j.meshes:
				o[k][n] = {"mesh": mesh(j.meshes[n], true), "half": v3(j.meshes[n].get("half", [0, 0, 0]))}
		for k in ["officer", "criminal"]:
			var j := js(k)
			var g := ["Gore", "Wounds"]
			var d: Dictionary = j.meshes.body
			o[k] = {"mesh": light(only(d, g, false), 0.74 if k == "criminal" else 0.8), "gore": light(only(d, g), 0.35), "joints": j.joints, "ibm": j.ibm.map(func(m): return xf(m)), "wound": j.wound}
			if k == "officer":
				o.vest = light(only(d, ["Gear"]), 0.45)
		keep("models", o)
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "clips.json"))
		print(error_string(ResourceSaver.save(anims(c), "res://gen/anims.res", ResourceSaver.FLAG_COMPRESS)))
		c.erase("clips")
		keep("clips", c)
		var am := OpenXRActionMap.new()
		am.create_default_action_sets()
		ResourceSaver.save(am, "res://openxr_action_map.tres")
		var b := AudioBusLayout.new()
		ResourceSaver.save(b, "res://bus.tres")
	else:
		var j := js("map_" + what)
		var o := {"static": [], "props": [], "protos": {}, "doors": j.doors, "door_mesh": {}}
		for n in j.meshes:
			var m := mesh(j.meshes[n], n[0] != "S")
			if n[0] == "S":
				o.static.append(m)
			elif n[0] == "Q":
				o.props.append(m)
			elif n[0] == "D":
				o.door_mesh[n.substr(2)] = m
			else:
				o.protos[n] = {"mesh": m, "half": v3(j.meshes[n].half), "kind": j.meshes[n].kind}
		for k in ["cars", "dyn", "picks", "ramps", "spawn", "lights", "nav"]:
			o[k] = j[k]
		o.vol = {"o": v3(j.vol.o), "cell": j.vol.cell, "dim": v3(j.vol.dim), "scale": j.vol.scale}
		if j.vol.has("sun"):
			o.vol["sun_d"] = v3(j.vol.sun.d)
			o.vol["sun_c"] = v3(j.vol.sun.c)
		for k in ["va", "vb"]:
			o.vol[k] = FileAccess.get_file_as_bytes(RAW + "map_" + what + "." + k)
		var bx := PackedFloat32Array()
		for b in j.box:
			bx.append_array(PackedFloat32Array(b))
		o.box = bx
		var nv := FileAccess.get_file_as_bytes(RAW + "map_" + what + ".nav")
		var nn := PackedInt32Array()
		for i in nv.size() / 2:
			nn.append(nv.decode_u16(i * 2))
		# walkable cells and which neighbours each one connects to
		var at := {}
		var nc := nn.size() / 3
		var step := 2 if what in ["Hub", "Downtown"] else 1
		var P := PackedVector3Array()
		var E := PackedInt32Array()
		var zc: float = j.nav.c
		for i in nc:
			var a := nn[i * 3]
			var b := nn[i * 3 + 1]
			if a % step or b % step:
				continue
			var k := Vector2i(a, b)
			if not at.has(k):
				at[k] = []
			at[k].append(P.size())
			P.append(Vector3(j.nav.x0 + (a + 0.5) * zc, (nn[i * 3 + 2] - 20000) / 1000.0, j.nav.z0 + (b + 0.5) * zc))
		var full := {}  # every cell, also those the coarse maps skip
		for i in nc:
			var fk := Vector2i(nn[i * 3], nn[i * 3 + 1])
			if not full.has(fk):
				full[fk] = []
			full[fk].append((nn[i * 3 + 2] - 20000) / 1000.0)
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
		o.cells = P
		o.links = E
		print("cells ", P.size(), " links ", E.size() / 2)
		keep("map_" + what, o)
	quit()
func keep(n: String, d: Dictionary) -> void:
	var r: Resource = load("res://scripts/bag.gd").new()
	r.d = d
	print(n, " ", error_string(ResourceSaver.save(r, "res://gen/" + n + ".res", ResourceSaver.FLAG_COMPRESS)))
func js(n: String) -> Dictionary:
	bin = FileAccess.get_file_as_bytes(RAW + n + ".bin")
	return JSON.parse_string(FileAccess.get_file_as_string(RAW + n + ".json"))
func v3(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])
func xf(m) -> Transform3D:
	return Transform3D(Basis(Vector3(m[0], m[4], m[8]), Vector3(m[1], m[5], m[9]), Vector3(m[2], m[6], m[10])), Vector3(m[3], m[7], m[11]))
func f32(r) -> PackedFloat32Array:
	return bin.slice(int(r[0]), int(r[0] + r[1])).to_float32_array()
func i32(r) -> PackedInt32Array:
	return bin.slice(int(r[0]), int(r[0] + r[1])).to_int32_array()
func vec3(r) -> PackedVector3Array:
	return bin.slice(int(r[0]), int(r[0] + r[1])).to_vector3_array()
const KEEP := ["WaterDeep", "LightRed", "LightBlue"]
var flat := {}
func merge_flat(surfs: Array) -> Array:
	# all plain-coloured parts become one surface: colour in the vertex, rough/metal in the uv
	if flat.is_empty():
		flat = JSON.parse_string(FileAccess.get_file_as_string("res://gen/mats.json"))
		flat.merge(load("res://scripts/paint.gd").EXTRA)
	var out := []
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for s in surfs:
		if not flat.has(s.mat) or flat[s.mat][5] < 1 or s.mat in KEEP:
			out.append(s)
			continue
		var f: Array = flat[s.mat]
		var b := v.size()
		var sv := vec3(s.v)
		v.append_array(sv)
		n.append_array(vec3(s.n))
		for i in i32(s.i):
			ix.append(i + b)
		var col := Color(sqrt(minf(f[0], 1)), sqrt(minf(f[1], 1)), sqrt(minf(f[2], 1)), clampf(f[6] * 0.42 / 8.0, 0, 1))
		for i in sv.size():
			c.append(col)
			uv.append(Vector2(f[3], f[4]))
	if v.size():
		out.append({"mat": "VC", "raw": [v, n, ix, c, uv]})
	return out
func mesh(d: Dictionary, lod := false, dd := false) -> ArrayMesh:
	var im := ImporterMesh.new()
	var names := []
	for s in (merge_flat(d.surfs)):
		names.append(s.mat)
		if s.has("raw"):
			var r := []
			r.resize(Mesh.ARRAY_MAX)
			r[Mesh.ARRAY_VERTEX] = s.raw[0]
			r[Mesh.ARRAY_NORMAL] = s.raw[1]
			r[Mesh.ARRAY_INDEX] = s.raw[2]
			r[Mesh.ARRAY_COLOR] = s.raw[3]
			r[Mesh.ARRAY_TEX_UV] = s.raw[4]
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, null, s.mat)
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = vec3(s.v)
		a[Mesh.ARRAY_NORMAL] = vec3(s.n)
		a[Mesh.ARRAY_INDEX] = i32(s.i)
		var fl := 0
		if s.has("uv"):
			a[Mesh.ARRAY_TEX_UV] = bin.slice(int(s.uv[0]), int(s.uv[0] + s.uv[1])).to_vector2_array()
		if s.has("c0"):
			a[Mesh.ARRAY_CUSTOM0] = f32(s.c0)
			fl |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if s.has("bones"):
			a[Mesh.ARRAY_BONES] = i32(s.bones)
			a[Mesh.ARRAY_WEIGHTS] = f32(s.weights)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, s.mat, fl)
	if lod:
		im.generate_lods(40, 60, [])
	var m := im.get_mesh()
	for i in m.get_surface_count():
		m.surface_set_name(i, names[i])
	return m
# a lighter copy: only the vertices a simplified version uses, so skinning costs less too
func light(d: Dictionary, keep_k: float) -> ArrayMesh:
	var im := ImporterMesh.new()
	var names := []
	for s in d.surfs:
		var one := ImporterMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = vec3(s.v)
		a[Mesh.ARRAY_NORMAL] = vec3(s.n)
		a[Mesh.ARRAY_TEX_UV] = bin.slice(int(s.uv[0]), int(s.uv[0] + s.uv[1])).to_vector2_array()
		a[Mesh.ARRAY_CUSTOM0] = f32(s.c0)
		a[Mesh.ARRAY_BONES] = i32(s.bones)
		a[Mesh.ARRAY_WEIGHTS] = f32(s.weights)
		a[Mesh.ARRAY_INDEX] = i32(s.i)
		var fl := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		one.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, s.mat, fl)
		one.generate_lods(40, 60, [])
		var want: float = a[Mesh.ARRAY_INDEX].size() * keep_k
		var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for l in one.get_surface_lod_count(0):
			var li := one.get_surface_lod_indices(0, l)
			if absf(li.size() - want) < absf(best.size() - want) and not s.mat.begins_with("Glove"):
				best = li
		a = one.get_surface_arrays(0)
		var mp := {}
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		var V := PackedVector3Array()
		var N := PackedVector3Array()
		var U := PackedVector2Array()
		var C := PackedFloat32Array()
		var B := PackedInt32Array()
		var W := PackedFloat32Array()
		var I := PackedInt32Array()
		var nw: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		# every triangle belongs to one body part only, so a part can vanish without stretching its neighbours
		var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var parts := {}
		for q in best.size():
			var t0 := q / 3 * 3
			var sa := c0[best[t0] * 4 + 3]
			var sb := c0[best[t0 + 1] * 4 + 3]
			var sc := c0[best[t0 + 2] * 4 + 3]
			var sg := sb if sb == sc else sa
			var src := best[q]
			var i := Vector2i(src, int(sg))
			if not mp.has(i):
				mp[i] = V.size()
				V.append(a[0][src])
				N.append(a[1][src])
				U.append(a[Mesh.ARRAY_TEX_UV][src])
				for k in 3:
					C.append(c0[src * 4 + k])
				C.append(sg)
				for k in nw:
					B.append(a[Mesh.ARRAY_BONES][src * nw + k])
					W.append(a[Mesh.ARRAY_WEIGHTS][src * nw + k])
			I.append(mp[i])
			if not parts.has(sg):
				parts[sg] = PackedInt32Array()
			parts[sg].append(mp[i])
		o[0] = V
		o[1] = N
		o[Mesh.ARRAY_TEX_UV] = U
		o[Mesh.ARRAY_CUSTOM0] = C
		o[Mesh.ARRAY_BONES] = B
		o[Mesh.ARRAY_WEIGHTS] = W
		o[Mesh.ARRAY_INDEX] = I
		var lods := {}
		for lv in [[0.009, 0.42], [0.032, 0.16]]:
			var all := PackedInt32Array()
			for g in parts:
				var pi: PackedInt32Array = parts[g]
				var pick := pi
				if pi.size() > 60:
					var tmp := ImporterMesh.new()
					var oo := o.duplicate()
					oo[Mesh.ARRAY_INDEX] = pi
					tmp.add_surface(Mesh.PRIMITIVE_TRIANGLES, oo, [], {}, null, "x", fl)
					tmp.generate_lods(40, 60, [])
					for l in tmp.get_surface_lod_count(0):
						var li := tmp.get_surface_lod_indices(0, l)
						if absf(li.size() - pi.size() * lv[1]) < absf(pick.size() - pi.size() * lv[1]):
							pick = li
				all.append_array(pick)
			if all.size() < (I.size() if lods.is_empty() else lods.values()[-1].size()) * 0.9:
				lods[lv[0]] = all
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, o, [], lods, null, s.mat, fl)
		names.append(s.mat)
		for k in lods:
			print("    lod ", k, " ", lods[k].size() / 3)
		print("  ", s.mat, " ", i32(s.i).size() / 3, " > ", I.size() / 3, " v", V.size())
	var m := im.get_mesh()
	for i in m.get_surface_count():
		m.surface_set_name(i, names[i])
	return m
func anims(c: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for n in c.clips:
		var an := Animation.new()
		var fr: Array = c.clips[n]
		var loop: bool = fr.size() == 16
		an.length = 1.0
		an.loop_mode = Animation.LOOP_LINEAR if fr.size() < 17 else Animation.LOOP_NONE
		var L: float = 16.0
		var t := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(t, "Skel:Hips")
		for i in fr.size():
			an.position_track_insert_key(t, i / L, v3(fr[i].h))
		if loop:
			an.position_track_insert_key(t, 1.0, v3(fr[0].h))
		for b in c.names.size():
			t = an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(t, "Skel:" + c.names[b])
			var q0 := qq(fr[0].q[b])
			var same := true
			for i in fr.size():
				if absf(qq(fr[i].q[b]).dot(q0)) < 0.999995:
					same = false
					break
			for i in (1 if same else fr.size()):
				an.rotation_track_insert_key(t, i / L, qq(fr[i].q[b]))
			if loop and not same:
				an.rotation_track_insert_key(t, 1.0, q0)
		lib.add_animation(n.replace(".", "_"), an)
	return lib
func qq(q) -> Quaternion:
	return Quaternion(q[0], q[1], q[2], q[3]).normalized()
func only(d: Dictionary, names: Array, yes := true) -> Dictionary:
	return {"surfs": d.surfs.filter(func(s): return (s.mat in names) == yes)}
