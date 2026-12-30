extends Node3D
# Weather around the player (rain or snow that stays out from under roofs, thunder), and fires that belong to the place.
const MT := preload("res://scripts/paint.gd")
const CELL := 0.5
var kind := ""
var mats: Array = []
var nodes: Array = []
var went := Vector3.ZERO
var clock := 0.0
var wind := Vector3.ZERO
var outside: AudioStreamPlayer
var cover := 0.0  # 1 = a roof over your head
var look_t := 0.0
var roof: PackedFloat32Array
var o := Vector2.ZERO
var nx := 0
var nz := 0
var ready_ := false
var bolt_t := 14.0
var flash_t := 0.0
var rumble := -1.0
var near := 0.0
var base := Vector3.ZERO  # the sky as it is between two flashes

func setup(M: Dictionary) -> void:
	top_level = true
	kind = M.get("sky_fall", "")
	base = M.sky
	for f in M.get("fires", []):
		var n := Node3D.new()
		add_child(n)
		n.position = f[0]
		var w: float = f[1] * (f[2] if f.size() > 2 else 0.8)
		for i in 3:
			var q: MeshInstance3D = G.fx.tongue_of(w * [1.0, 0.7, 0.8][i], f[1] * [1.0, 1.25, 0.75][i], -0.35 if f[1] > 2.0 else 0.0)
			q.position = Vector3(0, 0, [0.0, -0.18, 0.2][i] * w)
			n.add_child(q)
		var a := AudioStreamPlayer3D.new()
		a.stream = G.looped(G.stream("hearth" if f[1] < 2.0 else "flame"))
		a.unit_size = 2.2 * f[1]
		a.max_distance = 26.0 * f[1]
		a.volume_db = 4.0 if f[1] < 2.0 else -6.0
		n.add_child(a)
		a.play()
	if kind == "":
		return
	outside = AudioStreamPlayer.new()
	outside.stream = G.looped(G.stream("rain" if kind == "rain" else "storm"))
	outside.volume_db = -40.0
	add_child(outside)
	outside.play()
	wind = Vector3(-2.6, -10.5, 1.1) if kind == "rain" else Vector3(-1.5, -1.15, 0.7)
	await scan()
	if not is_inside_tree():
		return
	var img := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, roof.to_byte_array())
	var tx := ImageTexture.create_from_image(img)
	if kind == "rain":
		flock(0, 1300, Vector2(0.0085, 0.46), Vector3(0.95, 1.05, 1.2), 0.55, Vector3(13, 8, 13), tx)
		flock(2, 220, Vector2(0.085, 0.0), Vector3(1.0, 1.1, 1.2), 0.50, Vector3(12, 1, 12), tx)
	else:
		flock(1, 1700, Vector2(0.027, 0.027), Vector3(1.3, 1.3, 1.35), 0.95, Vector3(14, 8, 14), tx)
	ready_ = true
# how high the first thing over each spot is
func scan() -> void:
	var a := Vector2(1e9, 1e9)
	var b := -a
	for c in G.world.cells:
		a = a.min(Vector2(c.x, c.z))
		b = b.max(Vector2(c.x, c.z))
	a -= Vector2(5, 5)
	b += Vector2(5, 5)
	o = a
	nx = int(ceil((b.x - a.x) / CELL))
	nz = int(ceil((b.y - a.y) / CELL))
	roof = PackedFloat32Array()
	roof.resize(nx * nz)
	var sp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	for j in nz:
		for i in nx:
			var p := Vector3(a.x + (i + 0.5) * CELL, 45.0, a.y + (j + 0.5) * CELL)
			q.from = p
			q.to = p - Vector3(0, 75, 0)
			var h := sp.intersect_ray(q)
			roof[j * nx + i] = h.position.y if h else -90.0
		if j % 14 == 13:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			sp = get_world_3d().direct_space_state
func roof_at(p: Vector3) -> float:
	var i := int((p.x - o.x) / CELL)
	var j := int((p.z - o.y) / CELL)
	return roof[j * nx + i] if i >= 0 and j >= 0 and i < nx and j < nz else -90.0
func flock(k: int, n: int, sz: Vector2, col: Vector3, dense: float, bx: Vector3, tx: Texture2D) -> void:
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = MT.shader("fall")
	for q in [["kind", k], ["size", sz], ["col", col], ["dense", dense], ["box", bx], ["fall", wind], ["roof", tx], ["org", o], ["span", Vector2(nx, nz) * CELL]]:
		m.set_shader_parameter(q[0], q[1])
	MT.track(m)
	qm.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 200, 400))
	add_child(mi)
	mats.append([m, bx, k])
	nodes.append([mi, n])
func _process(dt: float) -> void:
	if G.player == null:
		return
	var e: Vector3 = G.player.eye()
	look_t -= dt
	if look_t <= 0.0:
		look_t = 0.3
		if ready_:
			cover = 1.0 if roof_at(e) > e.y else 0.0
			for q in nodes:  # when the headset is short of breath the shower thins out
				var mm: MultiMesh = q[0].multimesh
				mm.visible_instance_count = int(q[1] * [1.0, 0.7, 0.45][clampi(int(G.game.eco), 0, 2)])
	if not ready_:
		return
	clock = fmod(clock + dt, 600.0)
	went += wind * dt
	near = lerpf(near, cover, 1.0 - exp(-3.0 * dt))
	outside.volume_db = linear_to_db(lerpf(0.62, 0.16, near) * float(G.opts.get("master", 1.0)) + 0.0001)
	for q in mats:
		var bx: Vector3 = q[1]
		var w := went
		q[0].set_shader_parameter("went", Vector3(w.x, w.y, w.z))
		q[0].set_shader_parameter("at", e)
		q[0].set_shader_parameter("now", clock)
	if absf(went.y) > 4000.0:
		went = Vector3.ZERO
	if kind == "rain":
		storm(dt)
func storm(dt: float) -> void:
	bolt_t -= dt
	if bolt_t <= 0.0:
		bolt_t = randf_range(16.0, 42.0)
		flash_t = 0.5
		rumble = randf_range(0.5, 2.6)
	if flash_t > 0.0:
		flash_t -= dt
		var k := 0.0 if flash_t <= 0.0 else (1.0 if flash_t > 0.40 or flash_t < 0.30 and flash_t > 0.2 else 0.25) * flash_t * 2.0
		RenderingServer.global_shader_parameter_set("g_sky", base + Vector3(1.5, 1.7, 2.2) * k)
	if rumble > 0.0:
		rumble -= dt
		if rumble <= 0.0:
			G.ui("thunder0" if randf() < 0.4 else "thunder1", 0.5)
func _exit_tree() -> void:
	if flash_t > 0.0:
		RenderingServer.global_shader_parameter_set("g_sky", base)
