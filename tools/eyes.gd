extends SceneTree
func _init() -> void:
	var r = load("res://gen/models.res")
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE: print(p.name)
	var M = r.get("d") if r.get("d") else r.get("data")
	look(r)
	quit()
func look(r) -> void:
	for k in r.get_meta_list(): dig(r.get_meta(k), k, 0)
	for p in r.get_property_list():
		var v = r.get(p.name)
		if v is Dictionary: dig(v, p.name, 0)
func dig(v, n, d) -> void:
	if d > 5: return
	if v is ArrayMesh:
		if "crim" in n: print(n); scan(v)
	elif v is Dictionary:
		for k in v: dig(v[k], n + "/" + str(k), d + 1)
	elif v is Array and v.size() < 20:
		for i in v.size(): dig(v[i], n + "/" + str(i), d + 1)
func scan(m: ArrayMesh) -> void:
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "Extras":
			var a := m.surface_get_arrays(i)
			for s in [-1, 1]:
				var b := AABB()
				var n := 0
				var near := Vector3.ZERO
				var bd := 9.0
				for k in a[0].size():
					var u: Vector2 = a[4][k]
					if u.x > 0.74 and u.y < 0.2 and signf(a[0][k].x) == s and a[0][k].y > 1.5:
						b = AABB(a[0][k], Vector3.ZERO) if n == 0 else b.expand(a[0][k])
						n += 1
						var d := u.distance_to(Vector2(1728 / 2048.0, 192 / 2048.0))
						if d < bd:
							bd = d
							near = a[0][k]
				print(s, " n ", n, " box ", b, " pupil ", near)
