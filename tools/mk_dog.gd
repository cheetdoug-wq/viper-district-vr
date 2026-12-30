extends SceneTree
# packs the police dog: fur + vest in one skinned mesh, the bones in its metadata
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var m := ArrayMesh.new()
	for k in 2:
		var p := "" if k == 0 else "v"
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var V: Array = d[p + "v"]
		for i in V.size() / 3:
			v.append(Vector3(V[i * 3], V[i * 3 + 1], V[i * 3 + 2]))
			n.append(Vector3(d[p + "n"][i * 3], d[p + "n"][i * 3 + 1], d[p + "n"][i * 3 + 2]))
		A[Mesh.ARRAY_VERTEX] = v
		A[Mesh.ARRAY_NORMAL] = n
		var u := PackedVector2Array()
		for i in v.size():
			u.append(Vector2(d.u[i * 2], d.u[i * 2 + 1]) if k == 0 else Vector2(v[i].z, v[i].y) * 3.0)
		A[Mesh.ARRAY_TEX_UV] = u
		A[Mesh.ARRAY_BONES] = PackedInt32Array(d[p + "j"])
		A[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d[p + "w"])
		A[Mesh.ARRAY_INDEX] = PackedInt32Array(d[p + "i"])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		m.surface_set_name(k, ["Dog", "DogVest"][k])
	m.set_meta("bones", d.bones)
	print(ResourceSaver.save(m, "res://gen/dog.res", ResourceSaver.FLAG_COMPRESS))
	quit()
