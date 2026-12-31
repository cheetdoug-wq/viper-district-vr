extends Node3D
const MT := preload("res://scripts/paint.gd")
# Blood, bullet holes, sparks, smoke, tracers, muzzle flash and casings. Everything is pooled.
var decals := {}
var bursts := {}
var bi := {}
var tracers: Array = []
var ti := 0
var flash := 0.0
var flash_node: MeshInstance3D
var cases: Array = []
var ci := 0
var fires: Array = []
var smokes: Array = []
var shake := 0.0
var blood_mat: ShaderMaterial
var print_mat: ShaderMaterial
var clock := 0.0
var meat: Array = []
var mi_ := 0

static func blob_tex(kind: String, sz := 128) -> ImageTexture:
	var im := Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	var rn := RandomNumberGenerator.new()
	rn.seed = hash(kind)
	var c := sz * 0.5
	var B := []
	if kind == "blood" or kind == "pool":
		B.append(Vector3(0, 0, 0.42 if kind == "blood" else 0.72))
		for i in (46 if kind == "blood" else 12):
			var a := rn.randf() * TAU
			var r := rn.randf_range(0.25, 0.92) if kind == "blood" else rn.randf_range(0.3, 0.6)
			B.append(Vector3(cos(a) * r, sin(a) * r, rn.randf_range(0.03, 0.15) * (1.25 - r) * 1.4 if kind == "blood" else rn.randf_range(0.2, 0.34)))
	for y in sz:
		for x in sz:
			var p := Vector2(x + 0.5 - c, y + 0.5 - c) / c
			var col := Color(1, 1, 1, 0)
			var l := p.length()
			match kind:
				"blood", "pool":
					var f := 0.0
					for b in B:
						var q: float = b.z * b.z / maxf(0.00001, p.distance_squared_to(Vector2(b.x, b.y)))
						f += q * q * q
					var e := smoothstep(0.75, 1.25, f)
					col = Color(0.20, 0.004, 0.006).lerp(Color(0.10, 0.002, 0.003), smoothstep(1.0, 4.0, f))
					col.a = e * 0.95 * smoothstep(1.0, 0.9, l)
				"hole":
					col = Color(0.01, 0.01, 0.01).lerp(Color(0.30, 0.29, 0.27), smoothstep(0.24, 0.42, l))
					col.a = smoothstep(0.95, 0.35, l + 0.16 * sin(atan2(p.y, p.x) * 7.0))
				"soft":
					col.a = pow(maxf(0.0, 1.0 - l), 1.6)
				"scorch":
					col = Color(0.01, 0.01, 0.01, pow(maxf(0.0, 1.0 - l), 0.7) * 0.9)
				"flash":
					var a := atan2(p.y, p.x)
					var r := 0.32 + 0.6 * pow(absf(cos(a * 2.5 + 0.4)), 5.0)
					col = Color(1, 0.72, 0.35).lerp(Color(1, 1, 0.9), smoothstep(0.35, 0.0, l))
					col.a = pow(maxf(0.0, 1.0 - l / r), 1.1)
				"ring":
					col.a = smoothstep(0.62, 0.72, l) * smoothstep(0.98, 0.86, l) + smoothstep(0.24, 0.14, l) * 0.9
			im.set_pixel(x, y, col)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _ready() -> void:
	for d in [["blood", 420], ["print", 90], ["hole", 130], ["scorch", 10]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not d[0] in ["blood", "print"]
		mm.use_custom_data = d[0] in ["blood", "print"]
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		mm.mesh = q
		mm.instance_count = d[1]
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		if d[0] == "print":
			m.shader = load("res://shaders/blood.gdshader")
			m.set_shader_parameter("tex", load("res://tex/BloodPrint.png"))
			print_mat = MT.track(m)
		elif d[0] == "blood":
			m.shader = load("res://shaders/blood.gdshader")
			m.set_shader_parameter("tex", load("res://tex/Blood.png"))
			blood_mat = MT.track(m)
		else:
			m.shader = load("res://shaders/mark.gdshader")
			m.set_shader_parameter("tex", blob_tex(d[0]))
		m.render_priority = 2
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
		add_child(mi)
		decals[d[0]] = [mm, 0]
	burst("spray", 9, 34, 0.8, Color(0.17, 0.002, 0.004), 0.016, 9.8, 3.4, 24, "blood")
	burst("jet", 9, 14, 0.7, Color(0.20, 0.002, 0.004), 0.018, 9.8, 2.7, 7, "blood")
	burst("mist", 8, 12, 0.5, Color(0.26, 0.006, 0.006, 0.42), 0.13, 1.4, 1.6, 34, "soft")
	burst("chunks", 4, 26, 1.1, Color(0.16, 0.004, 0.006), 0.026, 9.8, 4.2, 65, "blood")
	burst("spark", 8, 12, 0.28, Color(1.0, 0.72, 0.3), 0.011, 6.0, 4.5, 34, "soft")
	burst("dust", 8, 8, 0.7, Color(0.42, 0.40, 0.37, 0.38), 0.09, -0.2, 0.8, 40, "soft")
	burst("glass", 3, 22, 0.8, Color(0.6, 0.75, 0.8, 0.7), 0.02, 9.8, 2.4, 55, "soft")
	burst("puff", 5, 5, 0.5, Color(0.6, 0.6, 0.6, 0.20), 0.05, -0.6, 0.7, 12, "soft")
	burst("boom", 2, 34, 0.55, Color(1.0, 0.55, 0.16), 0.5, -1.0, 7.0, 180, "soft")
	burst("boomsmoke", 2, 26, 2.6, Color(0.05, 0.05, 0.05, 0.55), 0.8, -0.8, 3.0, 180, "soft")
	for i in 14:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.008, 0.008, 1.0)
		t.mesh = b
		t.material_override = MT.glow(Color(1, 0.82, 0.45, 0.75))
		t.visible = false
		add_child(t)
		tracers.append([t, 0.0])
	flash_node = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.24, 0.24)
	flash_node.mesh = fq
	var fm := MT.glow(Color(1, 1, 1), blob_tex("flash"))
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_node.material_override = fm
	flash_node.visible = false
	add_child(flash_node)
	_make_meat()
	for i in 34:
		var rb := RigidBody3D.new()
		rb.mass = 0.02
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.freeze = true
		rb.visible = false
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.022, 0.012, 0.012)
		cs.shape = bx
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		rb.add_child(mi)
		rb.contact_monitor = true
		rb.max_contacts_reported = 1
		var hit := func(_b): if rb.linear_velocity.length() > 0.7: G.play("case", rb.global_position, 0.35, 1.0, 1.6)
		rb.body_entered.connect(hit)
		add_child(rb)
		cases.append([rb, mi, 0.0])

func burst(n: String, copies: int, amount: int, life: float, col: Color, size: float, grav: float, speed: float, spread: float, tx: String) -> void:
	var L := []
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var m := MT.glow(Color.WHITE, blob_tex(tx if tx == "soft" else "soft"))
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	qm.material = m
	if n in ["spark", "boom"]:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var dm := SphereMesh.new()  # flying drops: small beads stretched along their path
	dm.radius = size * 0.32
	dm.height = size * 2.6
	dm.radial_segments = 5
	dm.rings = 3
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.vertex_color_use_as_albedo = true
	dm.material = bm
	for i in copies:
		var p := CPUParticles3D.new()
		p.mesh = dm if tx == "blood" else qm
		p.particle_flag_align_y = tx == "blood"
		p.amount = amount
		p.lifetime = life
		p.one_shot = true
		p.explosiveness = 0.95
		p.emitting = false
		p.gravity = Vector3(0, -grav, 0)
		p.initial_velocity_min = speed * 0.25
		p.initial_velocity_max = speed
		p.spread = spread
		p.direction = Vector3(0, 0, -1)
		p.color = col
		p.local_coords = false
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.7
		p.damping_min = 0.4
		p.damping_max = 1.0
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0 if n not in ["spray", "chunks", "jet"] else 1.0))
		p.color_ramp = g
		if n in ["mist", "dust", "puff", "boom", "boomsmoke"]:
			var c := Curve.new()
			c.max_value = 3.0
			c.add_point(Vector2(0, 0.6))
			c.add_point(Vector2(1, 2.6))
			p.scale_amount_curve = c
		add_child(p)
		L.append(p)
	bursts[n] = L
	bi[n] = 0

func emit(n: String, at: Vector3, dir := Vector3.UP, k := 1.0) -> void:
	if not at.is_finite():
		return
	var L: Array = bursts[n]
	bi[n] = (bi[n] + 1) % L.size()
	var p: CPUParticles3D = L[bi[n]]
	p.global_position = at
	if dir.length_squared() > 0.0001:
		p.global_basis = Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT)
	p.speed_scale = k
	p.restart()
	p.emitting = true

func decal(n: String, at: Vector3, nrm: Vector3, size: float, col := Color.WHITE) -> void:
	var D: Array = decals[n]
	var mm: MultiMesh = D[0]
	var i: int = D[1] % mm.instance_count
	D[1] += 1
	mm.visible_instance_count = mini(D[1], mm.instance_count)
	var b := Basis.looking_at(-nrm, Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT)
	b = b * Basis(Vector3(0, 0, 1), randf() * TAU)
	mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * size), at + nrm * (0.006 + (i % 7) * 0.0007)))
	mm.set_instance_color(i, col)
func clear() -> void:
	pools.clear()
	soles.clear()
	for k in decals:
		decals[k][1] = 0
		decals[k][0].visible_instance_count = 0
	for c in cases + meat:
		c[0].freeze = true
		c[0].visible = false
	for f in fires + smokes:
		if is_instance_valid(f):
			f.queue_free()
	fires.clear()
	smokes.clear()
	flash = 0.0

func stop_all() -> void:
	for n in bursts:
		for p in bursts[n]:
			p.speed_scale = 1.0
			p.restart()
			p.emitting = false
	flash = 0.0
	flash_node.visible = false
	RenderingServer.global_shader_parameter_set("g_flash", Vector4.ZERO)

# paint one splat. way = the direction it was thrown in
func splat(at: Vector3, nrm: Vector3, size: float, kind := 0, way := Vector3.ZERO, spread := 0.0, tall := 1.0, set_ := "blood", thick := 1.0) -> void:
	var D: Array = decals[set_]
	var mm: MultiMesh = D[0]
	var i: int = D[1] % mm.instance_count
	D[1] += 1
	mm.visible_instance_count = mini(D[1], mm.instance_count)
	var y := way.slide(nrm)
	if y.length() < 0.05:
		y = (Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).slide(nrm).rotated(nrm, randf() * TAU)
	y = y.normalized()
	var b := Basis(y.cross(nrm), y, nrm)
	mm.set_instance_transform(i, Transform3D(Basis(b.x * size * (1.0 if randf() < 0.5 or set_ == "print" else -1.0), b.y * size * tall, b.z), at + nrm * (0.006 + (i % 11) * 0.0006)))
	mm.set_instance_custom_data(i, Color(kind, clock, spread, thick))
# throw blood through the air and see what it lands on
func fling(at: Vector3, d: Vector3, size: float, far := 3.4) -> void:
	var h: Dictionary = G.world.ray(at, at + d * far, 1)
	if h.is_empty() or (h.collider is RigidBody3D and not (h.collider as RigidBody3D).freeze):
		return
	var l: float = at.distance_to(h.position)
	var sz := size * (0.65 + l * 0.35)
	var graze := absf(d.dot(h.normal))
	var wall: bool = absf(h.normal.y) < 0.5
	if graze < 0.72:
		splat(h.position + d.slide(h.normal).normalized() * sz * 0.3, h.normal, sz * 1.25, 3 + randi() % 3, d, 0.12, clampf(1.0 / (graze + 0.35), 0.9, 1.7))
	else:
		splat(h.position, h.normal, sz, randi() % 3, Vector3.ZERO, 0.10)
	if wall and size > 0.42 and randf() < 0.75:  # and it runs
		var L := sz * randf_range(0.8, 1.5)
		splat(h.position + Vector3.DOWN * (L * 0.46 - sz * 0.06), h.normal, L, 6, Vector3.UP, randf_range(4.0, 10.0))
var pools: Array = []
var soles := {}  # who has wet shoes, and for how many more steps
func step(id: int, at: Vector3, yaw: float, foot: int) -> void:
	if G.opts.gore < 2:
		return
	for q in pools:
		if absf(q[0].y - at.y) < 0.5 and Vector2(q[0].x - at.x, q[0].z - at.z).length() < q[1] * 0.40 * clampf((clock - q[2]) / q[3], 0.2, 1.0):
			if not soles.has(id):
				G.play("squish", at, 0.4, 0.8, 2.0, 0.1)
			soles[id] = 11
			break
	var n: int = soles.get(id, 0)
	if n <= 0:
		return
	soles[id] = n - 1
	if n == 1:
		soles.erase(id)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var h: Dictionary = G.world.ray(at + Vector3.UP * 0.4 + f.rotated(Vector3.UP, PI / 2) * (0.085 if foot == 0 else -0.085), at + Vector3.DOWN * 0.5, 1)
	if h and h.normal.y > 0.7:
		splat(h.position, h.normal, 0.31, foot, f, 0.02, 1.0, "print", n / 11.0)
func pool(at: Vector3, nrm: Vector3, size: float, secs := 14.0) -> void:
	pools.append([at, size, clock, secs])
	if pools.size() > 14:
		pools.pop_front()
	splat(at, nrm, size, 7, Vector3.ZERO, secs)

func blood(at: Vector3, dir: Vector3, k := 1.0, through := false) -> void:
	if G.opts.gore == 0:
		emit("puff", at, dir)
		return
	emit("mist", at, dir)
	if k > 0.3:
		emit("spray", at, -dir if through else dir, randf_range(0.8, 1.1))
	if G.opts.gore == 1:
		fling(at, (dir + Vector3(0, -0.3, 0)).normalized(), 0.3)
		return
	if through:  # out the back and onto whatever is behind
		var o := at + dir * 0.24
		emit("spray", o, dir, 1.25)
		emit("mist", o, dir, 1.2)
		fling(o, (dir + Vector3(0, -0.06, 0)).normalized(), 0.5 + k * 0.45, 4.5)
		if k > 0.9:
			gobs(o, dir, 2 + int(k * 2.0))
	for i in int(1 + k * 2.6):
		fling(at, (dir + Vector3(randf_range(-0.5, 0.5), randf_range(-0.95, 0.2), randf_range(-0.5, 0.5))).normalized(), randf_range(0.22, 0.5) * (0.7 + k * 0.5))
	splash_player(at, k)
func gib_splash(at: Vector3) -> void:
	if G.opts.gore < 2:
		return
	emit("chunks", at, Vector3.UP, 1.25)
	emit("spray", at, Vector3.UP, 1.5)
	emit("mist", at, Vector3.UP)
	emit("mist", at + Vector3.UP * 0.1, Vector3.UP, 0.7)
	G.play("gore", at, 1.2)
	gobs(at, Vector3.UP * 0.6, 15)
	for i in 14:
		fling(at, Vector3(randf_range(-1, 1), randf_range(-1, 0.35), randf_range(-1, 1)).normalized(), randf_range(0.4, 0.95))
	splash_player(at, 2.0)
# standing close gets you messy
func splash_player(at: Vector3, k: float) -> void:
	var P: Player = G.player
	if P == null or G.opts.gore < 2:
		return
	for h in [P.L, P.R]:
		var d: float = h.palm_goal().origin.distance_to(at)
		if d < 1.1 + k * 0.4 and randf() < 1.2 - d * 0.6:
			P.bloody(h, clampf(k * 0.6, 0.3, 1.0))
# lumps of meat: real little bodies that stick a mark where they land
const BITS := ["Meat0", "Meat1", "Skin0", "Meat2", "Bone0", "Meat3", "Meat4", "Skin1", "Bone1", "Meat0", "Meat2", "Bone2"]
func _make_meat() -> void:
	for i in 44:
		var rb := RigidBody3D.new()
		rb.mass = 0.04
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.freeze = true
		rb.visible = false
		rb.linear_damp = 0.2
		rb.angular_damp = 6.0
		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = 0.012
		cs.shape = ss
		rb.add_child(cs)
		var mi := MT.inst(G.mesh("Gore:" + (BITS[i % 12] if i < 36 else ["Brain0", "Brain1", "Brain2", "Brain0", "Brain1", "Brain2", "Eye", "Eye"][i - 36])))
		mi.visibility_range_end = 26.0
		rb.add_child(mi)
		rb.contact_monitor = true
		rb.max_contacts_reported = 1
		add_child(rb)
		var e := [rb, 0.0, false]
		rb.body_entered.connect(_landed.bind(e))
		meat.append(e)
func _landed(_b, e: Array) -> void:
	if e[2]:
		return
	e[2] = true
	var p: Vector3 = e[0].global_position
	var h: Dictionary = G.world.ray(p + Vector3.UP * 0.1, p + Vector3.DOWN * 0.3, 1)
	if h:
		splat(h.position, h.normal, randf_range(0.14, 0.3), randi() % 3, Vector3.ZERO, 0.1)
	G.play("squish", p, 0.35, 1.2, 2.0, 0.05)
var br_ := 0
func gobs(at: Vector3, dir: Vector3, n: int, brain := false) -> void:
	for i in n:
		mi_ = (mi_ + 1) % 36
		br_ = (br_ + 1) % 8
		var e: Array = meat[36 + br_ if brain else mi_]
		var rb: RigidBody3D = e[0]
		e[1] = 40.0
		e[2] = false
		rb.freeze = false
		rb.visible = true
		rb.global_transform = Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), at + Vector3(randf_range(-0.06, 0.06), randf_range(-0.05, 0.05), randf_range(-0.06, 0.06)))
		rb.scale = Vector3.ONE
		(rb.get_child(1) as MeshInstance3D).scale = Vector3.ONE * (randf_range(0.7, 1.0) if brain else randf_range(0.45, 1.05))
		rb.linear_velocity = dir * randf_range(1.2, 4.0) + Vector3(randf_range(-1.4, 1.4), randf_range(0.2, 2.6), randf_range(-1.4, 1.4))
		rb.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
func impact(at: Vector3, n: Vector3, big := false) -> void:
	decal("hole", at, n, 0.07 if big else 0.05)
	emit("dust", at, n)
	if randf() < 0.5:
		emit("spark", at, n)
	if randf() < 0.16:
		G.play("ricochet", at, 0.5, 1.0, 3.0, 0.1)
	else:
		G.play("chip", at, 0.5, 1.0, 3.0, 0.03)
var streaks := {}  # one glow per colour
func tracer(a: Vector3, b: Vector3, c := Color(0, 0, 0, 0)) -> void:
	var d := b - a
	var l := d.length()
	if l < 1.0:
		return
	ti = (ti + 1) % tracers.size()
	var t: Array = tracers[ti]
	var L := minf(l * 0.7, 7.0)
	t[0].global_transform = Transform3D(Basis.looking_at(d / l, Vector3.UP if absf(d.y / l) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(1, 1, L)), a + d / l * minf(l - L * 0.5, L * 0.5 + randf() * maxf(0.0, l - L)))
	if not streaks.has(c):
		streaks[c] = MT.glow(Color(c.r, c.g, c.b, 0.9) if c.a > 0.0 else Color(1, 0.82, 0.45, 0.75))
	t[0].material_override = streaks[c]
	t[0].visible = true
	t[1] = 0.10 if c.a > 0.0 else 0.045
func muzzle(at: Vector3, dir: Vector3, k := 1.0) -> void:
	flash = 1.0 * k
	flash_node.global_position = at + dir * 0.05
	flash_node.visible = true
	flash_node.scale = Vector3.ONE * randf_range(0.8, 1.25) * k
	RenderingServer.global_shader_parameter_set("g_flash", Vector4(at.x + dir.x * 0.2, at.y + dir.y * 0.2 + 0.05, at.z + dir.z * 0.2, 2.6 * k))
	emit("puff", at + dir * 0.06, dir)
func casing(kind: String, xf: Transform3D, vel: Vector3) -> void:
	ci = (ci + 1) % cases.size()
	var c: Array = cases[ci]
	var rb: RigidBody3D = c[0]
	var mi: MeshInstance3D = c[1]
	if c.size() < 4 or c[3] != kind:
		mi.mesh = G.mesh("Ammo:" + kind)
		MT.dress(mi, true)
		if c.size() < 4:
			c.append(kind)
		else:
			c[3] = kind
	rb.freeze = false
	rb.visible = true
	rb.global_transform = xf.orthonormalized()
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
	c[2] = 5.0

func explode(at: Vector3, r: float, dmg: float, who = null) -> void:
	emit("boom", at + Vector3.UP * 0.3, Vector3.UP)
	emit("boomsmoke", at + Vector3.UP * 0.4, Vector3.UP)
	emit("spark", at + Vector3.UP * 0.2, Vector3.UP)
	G.play("explosion", at, 1.4, 1.0, 14.0)
	flash = 1.0
	RenderingServer.global_shader_parameter_set("g_flash", Vector4(at.x, at.y + 0.6, at.z, 26.0))
	shake = 1.0
	var h: Dictionary = G.world.ray(at + Vector3.UP * 0.4, at + Vector3.DOWN * 1.5, 1)
	if h:
		decal("scorch", h.position, h.normal, r * 0.75)
	G.world.noise(at, 60)
	for a in G.world.people.duplicate():
		var c: Vector3 = a.center()
		var d := c.distance_to(at)
		if d < r and (d < 1.2 or not G.world.ray(at + Vector3.UP * 0.3, c, 1)):
			a.blast(at, dmg * (1.0 - d / r * 0.8), 9.0 * (1.0 - d / r))
	for d in G.world.doors:
		if d.locked and d.global_position.distance_to(at) < r * 0.6:
			d.bash(at, 9.0)
	var pd: float = G.player.chest().distance_to(at)
	if pd < r and not G.world.ray(at + Vector3.UP * 0.3, G.player.chest(), 1):
		G.player.damage(dmg * 0.55 * (1.0 - pd / r), at)
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform.origin = at
	q.collision_mask = 2 | 32 | 64 | 128
	for k in get_world_3d().direct_space_state.intersect_shape(q, 48):
		var b = k.collider
		if b is RigidBody3D and not b.freeze:
			var d: Vector3 = b.global_position - at
			var l := maxf(0.4, d.length())
			b.sleeping = false
			b.apply_central_impulse((d / l + Vector3.UP * 0.6) * minf(b.mass, 40.0) * 8.0 * (1.0 - minf(1.0, l / r)))
			if b.has_method("damaged"):
				b.damaged(dmg * (1.0 - minf(1, l / r)), at)

func flame(n: int, r := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = (bursts.boom[0] as CPUParticles3D).mesh
	p.amount = n
	p.lifetime = 0.7
	p.gravity = Vector3(0, 2.2, 0)
	p.initial_velocity_max = 0.5
	p.spread = 40
	p.direction = Vector3.UP
	p.color = Color(1.0, 0.45, 0.10, 0.7)
	p.scale_amount_min = 0.4 if r == 0.0 else 0.2
	p.scale_amount_max = 1.0 if r == 0.0 else 0.5
	if r > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(r, 0.4, r)
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.4, 1))
	c.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = c
	return p
# burning shot: a tongue of sparks out of the barrel
var tongue: CPUParticles3D
func dragon(at: Vector3, d: Vector3) -> void:
	if tongue == null:
		tongue = flame(26)
		tongue.one_shot = true
		tongue.explosiveness = 0.85
		tongue.lifetime = 0.5
		tongue.spread = 7
		tongue.gravity = Vector3(0, -1.5, 0)
		tongue.initial_velocity_min = 6.0
		tongue.initial_velocity_max = 17.0
		tongue.scale_amount_min = 0.12
		tongue.scale_amount_max = 0.5
		tongue.emitting = false
		add_child(tongue)
	tongue.global_position = at
	tongue.direction = d
	tongue.restart()
	G.play("whoosh", at, 1.0, 0.7, 6.0)
# one card of living flame
var tongue_m: ShaderMaterial
var tongue_q: QuadMesh
func tongue_of(w: float, h: float, lean := 0.0) -> MeshInstance3D:
	if tongue_m == null:
		tongue_m = ShaderMaterial.new()
		tongue_m.shader = MT.shader("flame")
		tongue_q = QuadMesh.new()
	var q := MeshInstance3D.new()
	q.mesh = tongue_q
	q.material_override = tongue_m
	q.scale = Vector3(w, h, 1.0 + lean)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.custom_aabb = AABB(Vector3(-1.6, -0.2, -3), Vector3(3.2, 1.5, 6))
	return q
func fire(at: Vector3, r := 1.6, life := 9.0, soft := false) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	for i in 3 if soft else 6:
		var q := tongue_of(randf_range(0.45, 0.75) * minf(1.3, r), randf_range(0.6, 1.15) * minf(1.3, r))
		q.position = Vector3(randf_range(-r, r), 0.0, randf_range(-r, r)) * (0.35 if soft else 0.6)
		n.add_child(q)
	n.set_meta("r", r)
	n.set_meta("t", life)
	fires.append(n)
	if not soft:
		G.play("glass", at, 1.0)
	decal("scorch", at + Vector3.UP * 0.01, Vector3.UP, r * 2.2)
func smoke(at: Vector3, life := 14.0) -> void:
	var p := CPUParticles3D.new()
	p.mesh = (bursts.boomsmoke[0] as CPUParticles3D).mesh
	p.amount = 26
	p.lifetime = 5.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_max = 1.1
	p.initial_velocity_min = 0.3
	p.damping_max = 0.6
	p.spread = 90
	p.direction = Vector3.UP
	p.color = Color(0.55, 0.56, 0.58, 0.42)
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.8
	add_child(p)
	p.global_position = at + Vector3.UP * 0.2
	p.set_meta("t", life)
	smokes.append(p)
# is the line between two points blocked by smoke?
func smoked(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		var c: Vector3 = s.global_position + Vector3.UP * 0.8
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < 2.0:
			return true
	return false

func _process(dt: float) -> void:
	clock += dt
	blood_mat.set_shader_parameter("now", clock)
	print_mat.set_shader_parameter("now", clock)
	for e in meat:
		if e[1] > 0.0:
			e[1] -= dt
			if e[1] < 36.0 and not e[0].freeze:
				e[0].freeze = true
			if e[1] <= 0.0:
				e[0].visible = false
	if flash > 0.0:
		flash -= dt * 16.0
		if flash < 0.4:
			flash_node.visible = false
		if flash <= 0.0:
			RenderingServer.global_shader_parameter_set("g_flash", Vector4.ZERO)
	shake = maxf(0.0, shake - dt * 2.0)
	for t in tracers:
		if t[1] > 0.0:
			t[1] -= dt
			if t[1] <= 0.0:
				t[0].visible = false
	for c in cases:
		if c[2] > 0.0:
			c[2] -= dt
			if c[2] <= 0.0:
				c[0].freeze = true
	for f in fires.duplicate():
		var t: float = f.get_meta("t") - dt
		f.set_meta("t", t)
		var r: float = f.get_meta("r")
		if t <= 0:
			fires.erase(f)
			f.queue_free()
			continue
		if t < 1.2:  # dies down instead of blinking out
			f.scale = Vector3(1, maxf(0.05, t / 1.2), 1)
		if randf() < dt * 6.0:
			flash = 0.35
			RenderingServer.global_shader_parameter_set("g_flash", Vector4(f.global_position.x, f.global_position.y + 0.7, f.global_position.z, 2.2))
		for a in G.world.people:
			if a.alive and a.global_position.distance_to(f.global_position) < r:
				a.burn(dt)
		if G.player.feet().distance_to(f.global_position) < r:
			G.player.damage(14 * dt, f.global_position, true)
	for s in smokes.duplicate():
		var t: float = s.get_meta("t") - dt
		s.set_meta("t", t)
		if t < 4.0:
			s.emitting = false
		if t < 0:
			smokes.erase(s)
			s.queue_free()
