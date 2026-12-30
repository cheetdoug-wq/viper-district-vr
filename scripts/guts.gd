extends MeshInstance3D
# a length of gut hanging out of somebody: a rope of points that drags, coils up on the floor and goes to sleep
const MT := preload("res://scripts/paint.gd")
const N := 15
var body: Body
var bone := "Spine"
var off := Vector3.ZERO  # where it comes out, in the bone's own space
var P := PackedVector3Array()
var Q := PackedVector3Array()
var seg := 0.075
var still := 0.0
var low := -99.0
var look_t := 0.0
var last := Vector3.INF
var am := ArrayMesh.new()
static var awake: Array = []  # only a few move at the same time
static var IX := PackedInt32Array()
static var usec := 0
var lag := 0.0
var odd := false

func start(b: Body, bn: String, at: Vector3, out: Vector3, l: float) -> void:
	body = b
	bone = bn
	off = at
	seg = l / (N - 1)
	top_level = true
	b.add_child(self)
	global_transform = Transform3D.IDENTITY
	mesh = am
	material_override = MT.get_mat("V_Guts", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 22.0
	var a := root()
	for i in N:
		P.append(a + out * (0.012 * i) + Vector3(randf_range(-0.03, 0.03), -0.010 * i, randf_range(-0.03, 0.03)))
		Q.append(P[i] - out * randf_range(0.004, 0.016) - Vector3(randf_range(-0.004, 0.004), 0.0, randf_range(-0.004, 0.004)))
func root() -> Vector3:
	return body.bone(bone) * off
func _process(dt: float) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var a := root()
	if still > 1.2 and a.distance_squared_to(last) < 0.0002:
		return
	odd = not odd
	lag += dt
	if odd:
		return
	dt = lag
	lag = 0.0
	awake = awake.filter(func(q): return is_instance_valid(q) and q.still <= 1.2)
	if not self in awake:
		if awake.size() > 3:
			awake[0].still = 2.0
		awake.append(self)
	var t0 := Time.get_ticks_usec()
	if last != Vector3.INF and a.distance_squared_to(last) >= 0.0002:
		still = 0.0
	last = a
	dt = clampf(dt, 0.004, 0.034)
	look_t -= dt
	if look_t <= 0.0:
		look_t = 0.25
		var m := P[N / 2]
		var h: Dictionary = G.world.ray(m + Vector3.UP * 0.25, m + Vector3.DOWN * 2.2, 1)
		low = h.position.y + 0.013 if h else -99.0
	var most := 0.0
	for i in range(1, N):
		var p := P[i]
		var v := (p - Q[i]) * 0.94
		if p.y <= low + 0.002:
			v.x *= 0.5
			v.z *= 0.5
		Q[i] = p
		P[i] = p + v + Vector3(0, -9.8 * dt * dt, 0)
	for k in 5:
		P[0] = a
		for i in N - 1:
			var d := P[i + 1] - P[i]
			var l := maxf(0.0001, d.length())
			var e := d * ((l - seg) / l)
			if i == 0:
				P[1] -= e
			else:
				P[i] += e * 0.5
				P[i + 1] -= e * 0.5
		for i in range(2, N):  # it has some body to it: no sharp folds
			var d := P[i] - P[i - 2]
			var l := maxf(0.0001, d.length())
			if l < seg * 1.05:
				var e := d * ((seg * 1.05 - l) / l * 0.35)
				P[i] += e
				if i > 2:
					P[i - 2] -= e
		for i in range(1, N):
			if P[i].y < low:
				P[i].y = low
	for i in range(1, N):
		most = maxf(most, P[i].distance_squared_to(Q[i]))
	still = still + dt if most < 0.0000016 else 0.0
	draw()
	usec += Time.get_ticks_usec() - t0
func draw() -> void:
	var V := PackedVector3Array()
	var M := PackedVector3Array()
	var U := PackedVector2Array()
	var R := (N - 1) * 2 + 1
	var X := Vector3.RIGHT
	for r in R:
		var t := r / 2.0
		var i := mini(int(t), N - 2)
		var f := t - i
		var a := P[maxi(0, i - 1)]
		var b := P[i]
		var c := P[i + 1]
		var d := P[mini(N - 1, i + 2)]
		var p := 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f)
		var y := (c - b).normalized()
		X = (X - y * X.dot(y)).normalized()
		if X.length_squared() < 0.5:
			X = y.cross(Vector3.FORWARD).normalized()
		var Z := X.cross(y)
		var w := 0.0125 * (1.0 + 0.17 * sin(r * 2.6) + 0.12 * sin(r * 1.1 + 1.0))
		if r == R - 1:
			w *= 0.35
		for k in 7:
			var g := TAU * k / 6.0
			var n := X * cos(g) + Z * sin(g)
			V.append(p + n * w)
			M.append(n)
			U.append(Vector2(k / 6.0, r * 0.14))
	if IX.is_empty():
		for r in R - 1:
			for k in 6:
				var q := r * 7 + k
				IX.append_array([q, q + 1, q + 7, q + 1, q + 8, q + 7])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_NORMAL] = M
	A[Mesh.ARRAY_TEX_UV] = U
	A[Mesh.ARRAY_INDEX] = IX
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
