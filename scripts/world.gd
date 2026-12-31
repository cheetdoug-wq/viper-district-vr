extends Node3D
const MT := preload("res://scripts/paint.gd")
const Gear := preload("res://scripts/gear.gd")
# The loaded map: geometry, collision, walking paths, doors, loose things, people, cars, and every ray and bullet.
var people: Array = []
var doors: Array = []
var cars: Array = []
var usables: Array = []
var targets: Array = []
var data: Dictionary
var name_ := ""
var star: AStar3D
var cells: PackedVector3Array
var grid := {}
var step := 0.4
var nav0 := Vector2.ZERO
var spawn_at := Vector3.ZERO
var spawn_yaw := 0.0
var env: WorldEnvironment
var air: Node3D  # weather and fires that belong to the place
var sky_m: ShaderMaterial
var tick_n := 0
var cell_map := {}
var statics: Node3D
var vis := {}  # worked out ahead of time: which pieces of the map can be seen from which floor
var vis_at := -2
var vis_t := 0
var extra: Node3D

func _ready() -> void:
	G.world = self
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var s := Sky.new()
	sky_m = ShaderMaterial.new()
	sky_m.shader = load("res://shaders/sky.gdshader")
	s.sky_material = sky_m
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	add_child(env)
func wipe() -> void:
	for n in get_children():
		if n != env and not n.has_meta("keep"):
			remove_child(n)
			n.queue_free()
	people.clear()
	doors.clear()
	cars.clear()
	usables.clear()
	targets.clear()
	G.fx.clear()
	RenderingServer.global_shader_parameter_set("g_siren", Vector4.ZERO)
func load_map(n: String) -> void:
	wipe()
	name_ = n
	data = load("res://gen/map_%s.res" % n).d
	var M: Dictionary = Data.MAPS[n]
	MT.set_volume(data.vol)
	var tree := get_tree()
	await tree.process_frame
	for k in [["g_sky", M.sky], ["g_low", M.low], ["g_fog", Vector4(M.fog.x, M.fog.y, M.fog.z, maxf(M.fog_d, 0.00001) * (-1.0 if dark_eyes else 1.0))], ["g_power", M.power], ["g_wet", M.get("wet", 0.0)]]:
		RenderingServer.global_shader_parameter_set(k[0], k[1])
	var bk: Array = Data.BACK.get(n, [])
	sky_m.set_shader_parameter("city", 1.0 if bk.size() else 0.0)
	if bk.size():
		sky_m.set_shader_parameter("pano", load("res://tex/Pano_%s.png" % bk[0]))
		sky_m.set_shader_parameter("clouds", load("res://tex/Cloud_%s.png" % bk[1]))
		sky_m.set_shader_parameter("span", Vector2(-32, 12) if bk[0] == "high" else Vector2(-6, 24))
		sky_m.set_shader_parameter("turn", 0.75 - atan2(M.sun.x, -M.sun.z) / TAU - 0.5)  # its bright side towards our sun
		sky_m.set_shader_parameter("night", bk[2])
		sky_m.set_shader_parameter("deep", bk[3])
		sky_m.set_shader_parameter("land", bk[4] if bk.size() > 4 else Vector3.ONE)
	sky_m.set_shader_parameter("moon", M.sun)
	sky_m.set_shader_parameter("moon_c", M.sun_c)
	bits.clear()
	statics = Node3D.new()
	add_child(statics)
	for m in data.static:
		statics.add_child(MT.inst(m, false))
	for m in data.get("props", []):
		var pi := MT.inst(m, false)
		statics.add_child(pi)
		pi.visibility_range_end = 42.0
		bits.append(pi)
		pi.lod_bias = 0.6
	load_vis(n)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	add_child(sb)
	var B: PackedFloat32Array = data.box
	for i in B.size() / 7:
		var o := i * 7
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(B[o + 3], B[o + 4], B[o + 5]) * 2.0
		cs.shape = b
		cs.transform = Transform3D(Basis(Vector3.UP, B[o + 6]), Vector3(B[o], B[o + 1], B[o + 2]))
		sb.add_child(cs)
	for r in data.ramps:
		var pts := PackedVector3Array()
		for p in r:
			pts.append(Vector3(p[0], p[1], p[2]))
		var cs := CollisionShape3D.new()
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		cs.shape = c
		sb.add_child(cs)
	await tree.process_frame
	for d in data.doors:
		var dd := Door.new().setup(d, data.door_mesh[d.n])
		add_child(dd)
		doors.append(dd)
	for d in data.dyn:
		var P: Dictionary = data.protos[d[0]]
		var it := Item.new().prop(P.mesh, P.half, P.kind)
		add_child(it)
		it.global_transform = Transform3D(Basis(Vector3.UP, d[4]), Vector3(d[1], d[2] + 0.01, d[3]))
	for p in data.picks:
		spawn_pick(p[0], Vector3(p[1], p[2], p[3]), p[4])
	var mine := -1  # the cruiser next to where you start is your own
	var md := 40.0
	for i in data.cars.size():
		var q: Array = data.cars[i]
		var e := Vector3(q[1], q[2], q[3]).distance_to(Gun.vv(data.spawn.police[0]))
		if q[0] == "Police" and e < md:
			md = e
			mine = i
	for ci in data.cars.size():
		var c: Array = data.cars[ci]
		var k: String = "ride" if ci == mine else c[0]
		if k.begins_with("Sedan"):  # a street full of different cars, the same ones every time
			var pool := ["SedanGreen", "Wagon", "SedanSilver", "Pickup", "SedanRed", "SedanBlack", "Coupe", "SedanSilver", "Muscle", "GWagon", "Taxi", "Import", "Luxury", "Saloon", "Taxi", "Import", "Skyline", "Turbo", "Luxury", "Lowrider"]
			k = pool[absi(int(c[1] * 7.0 + c[3] * 3.0) + n.length()) % pool.size()]
		var car := spawn_car(k, Vector3(c[1], c[2] + 0.03, c[3]), c[4])
		if c[0] != k and k != "ride" and k != "Taxi":
			car.respray([0, 1, 2, 3, 4, 5, 6, 10, 11, 13, 0, 16, 2, 3, 1, 12][absi(int(c[1] * 5.0 + c[3] * 11.0)) % 16])
	await tree.process_frame
	cells = data.cells
	var L: PackedInt32Array = data.links
	star = AStar3D.new()
	star.reserve_space(cells.size())
	step = data.nav.c * (2.0 if n in ["Hub", "Downtown"] else 1.0)
	nav0 = Vector2(data.nav.x0, data.nav.z0)
	grid = {}
	for i in cells.size():
		star.add_point(i, cells[i])
		var k := key(cells[i])
		if grid.has(k):
			grid[k].append(i)
		else:
			grid[k] = [i]
		if i % 9000 == 8999:
			await tree.process_frame
	for i in L.size() / 2:
		star.connect_points(L[i * 2], L[i * 2 + 1])
		if i % 26000 == 25999:
			await tree.process_frame
	var s: Array = data.spawn.police[0]
	spawn_at = Vector3(s[0], s[1], s[2])
	spawn_yaw = float(s[3])
	extra = Node3D.new()
	add_child(extra)
	air = null
	if M.has("sky_fall") or M.has("fires"):
		air = load("res://scripts/air.gd").new()
		add_child(air)
		air.setup(M)
func spawn_pick(n: String, at: Vector3, y := 0.0) -> Item:
	var k := "pickup"
	if Data.PICKUPS.get(n, {}).has("nade"):
		k = "nade"
	var it := Item.make(k, n)
	add_child(it)
	it.global_transform = Transform3D(Basis(Vector3.UP, y), at + Vector3.UP * (it.half.y + 0.01))
	it.sleeping = true
	return it
# night vision: the sign on the fog tells every shader to turn the picture up and green
var dark_eyes := false
func see_dark(on: bool) -> void:
	if on == dark_eyes:
		return
	dark_eyes = on
	var M: Dictionary = Data.MAPS[name_]
	RenderingServer.global_shader_parameter_set("g_fog", Vector4(M.fog.x, M.fog.y, M.fog.z, maxf(M.fog_d, 0.00001) * (-1.0 if on else 1.0)))
	G.ui("beep" if on else "ui_back", 0.4)
# "ride" is the cruiser you picked for yourself
func spawn_car(k: String, at: Vector3, y: float) -> Car:
	var c := Car.new()
	if k == "ride":
		k = Gear.ride()
		c.badge = true
	c.setup(k)
	add_child(c)
	if c.badge:
		c.respray(int(G.save.look.get("ridec", 0)))
	c.global_transform = Transform3D(Basis(Vector3.UP, y), at)
	c.home = c.global_transform
	cars.append(c)
	return c
func spawn_npc(k: String, at: Vector3, y := 0.0) -> NPC:
	var n := NPC.new()
	add_child(n)
	n.setup(k, at, y)
	people.append(n)
	return n
var bits: Array = []  # small things nobody misses from far away
func remove_npc(n: NPC) -> void:
	people.erase(n)
	n.gone = true
	n.queue_free()

# ---- rays
func ray(a: Vector3, b: Vector3, mask := 1, ex: Array = []) -> Dictionary:
	if a.distance_squared_to(b) < 0.000001:
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	if ex.size():
		q.exclude = ex
	return get_world_3d().direct_space_state.intersect_ray(q)
func open_yaw(at: Vector3, y: float) -> float:
	# stand facing the open side, not a wall
	var e := at + Vector3.UP * 1.5
	var best := y
	var bd := 0.0
	for k in [0.0, PI, PI / 2, -PI / 2]:
		var f := Vector3(sin(y + k), 0, cos(y + k))
		var h := ray(e, e + f * 12.0, 1 | 32 | 128)
		var d: float = 12.0 if h.is_empty() else e.distance_to(h.position)
		if d > bd + 1.5:
			bd = d
			best = y + k
	return best
func clear(a: Vector3, b: Vector3, ex: Array = []) -> bool:
	return ray(a, b, 1 | 32 | 128, ex).is_empty()
func items_near(p: Vector3, r: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform.origin = p
	q.collision_mask = 2 | 128
	var out := []
	for h in get_world_3d().direct_space_state.intersect_shape(q, 24):
		if h.collider is Item and not out.has(h.collider):
			out.append(h.collider)
	return out
# first thing along a line: wall, prop, car, person or the player
func bullet(o: Vector3, d: Vector3, far: float, who, fat := 0.0, skip: Array = []) -> Dictionary:
	var ex: Array = []
	if G.player.car and who == null:
		ex.append(G.player.car.get_rid())
	var h := ray(o, o + d * far, 1 | 2 | 32 | 128, ex)
	var L: float = o.distance_to(h.position) if h else far
	var out := {"p": o + d * L, "l": L}
	if h:
		out.n = h.normal
		out.obj = h.collider
	for n in people:
		if n == who or n in skip:
			continue
		var c: Vector3 = n.center() if not n.body.ragged else n.body.rag.Hips.global_position if n.body.rag.has("Hips") else n.global_position
		var t := clampf((c - o).dot(d), 0.0, L)
		if (o + d * t).distance_squared_to(c) > 1.5:
			continue
		var r: Dictionary = n.body.ray(o, o + d * L, fat)
		if r and r.t < out.l:
			out = {"p": r.p, "l": r.t, "npc": n, "seg": r.seg, "bone": r.bone}
			L = r.t
	if who == null:
		for g in targets:
			var t: float = g.ray(o, d)
			if t >= 0 and t < out.l:
				out = {"p": o + d * t, "l": t, "target": g}
				L = t
	else:
		var P: Player = G.player
		var pr := Geometry3D.get_closest_points_between_segments(o, o + d * L, P.feet() + Vector3.UP * 0.2 if not P.car else P.chest() - Vector3.UP * 0.3, P.eye())
		if pr[0].distance_to(pr[1]) < 0.19:
			var t := o.distance_to(pr[0])
			if t < out.l:
				out = {"p": pr[0], "l": t, "player": true, "head": pr[1].distance_to(P.eye()) < 0.12}
	return out
func fire(o: Vector3, d: Vector3, gun: String, who, T := {}) -> void:
	var D: Dictionary = T if T else Data.GUNS[gun]
	var am: String = D.get("ammo", "")
	var n: int = D.get("pellets", 1)
	var groups := {}
	var right := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.98 else Vector3.RIGHT
	var up := right.cross(d)
	for i in n:
		var a := randf() * TAU
		var r: float = sqrt(randf()) * D.spread
		var e := (d + right * cos(a) * r + up * sin(a) * r).normalized()
		var from := o
		var pw := 1.0
		var skip: Array = []
		var end := o + e * 90.0
		for pass_ in 3:
			var h := bullet(from, e, 160.0, who, 0.0, skip)
			end = h.p
			if h.has("npc"):
				var k = h.npc
				if k.guard_vis:
					var sp: Vector3 = k.shield_hit(from, e)
					if sp != Vector3.INF:
						k.shield_dent(sp, D.dmg * pw * (1.8 if D.get("pen", false) else 1.0))
						G.fx.impact(sp, -e, n > 1)
						end = sp
						break
				if not groups.has(k):
					groups[k] = []
				h.dist = o.distance_to(h.p)
				h.pw = pw
				h.d = e
				groups[k].append(h)
				if D.get("pen", false) and pw > 0.4:
					skip.append(k)
					from = h.p
					pw *= 0.5
					continue
			elif h.has("player"):
				if not (who is NPC and who.team == "cop"):
					G.player.damage(D.dmg * (0.30 if n == 1 else 0.36) * ((0.9 if Gear.hard_hat() else 1.5) if h.head else 1.0), o)
			elif h.has("target"):
				h.target.hit(o)
			elif h.has("obj"):
				var b = h.obj
				if i % 2 == 0:
					G.fx.impact(h.p, h.n, n > 1)
				if b is Item:
					b.sleeping = false
					if not b.freeze:
						b.apply_impulse(e * minf(4.0, D.dmg * 0.05), h.p - b.global_position)
					b.damaged(D.dmg * (0.2 if am == "less" else 1.0) * pw, h.p)
				elif b is Car:
					b.damaged(D.dmg * (0.45 if am == "ap" else 0.02 if am == "less" else 0.22) * pw, h.p)
					G.play("tink", h.p, 0.6, 1.0, 4.0, 0.04)
				elif b is Door:
					if b.locked:
						b.shot(h.p, n, from)
					b.shove(from, 0.8)
			break
		if i % 3 == 0:
			G.fx.tracer(o, end, Data.TRACE.get(D.get("trace", ""), Color(0, 0, 0, 0)))
		if i == 0 and am != "less" and (who == null or who is Player or (who is NPC and who.team == "cop")):
			for k in people:
				if k.team == "crim" and k.alive and k.state in ["guard", "alert", "fight"]:
					var q: Vector3 = k.center()
					if Geometry3D.get_closest_point_to_segment(q, o, end).distance_squared_to(q) < 1.0 and not (groups.has(k)):
						k.near_miss(o)
		if who != null and i == 0:
			var P: Vector3 = G.player.eye()
			var c := Geometry3D.get_closest_point_to_segment(P, o, end)
			if c.distance_to(P) < 1.1 and c.distance_to(P) > 0.2:
				G.play("whiz", c, 0.75, 1.0, 2.5, 0.05)
	for k in groups:
		var L: Array = groups[k]
		var fo := 1.0
		var ds: float = L[0].dist
		var f: Array = D.get("fall", [1.2, 130.0, 0.6, 1.0])
		fo = clampf(f[0] - ds / f[1], f[2], f[3])
		for h in L:
			k.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": h.d, "dmg": (2.0 if am == "less" else D.dmg * h.pw * fo * (0.45 if who != null else 1.0)), "gun": gun, "pellets": L.size(), "dist": ds, "mine": who == null, "ammo": am, "melee": am == "less"})
		if am == "less" and is_instance_valid(k):
			k.rubber(L.size(), D.dmg * fo)
		elif am == "fire" and ds < 9.0 and is_instance_valid(k):
			k.light_up(3.5)

# ---- sound people react to
func noise(at: Vector3, r: float) -> void:
	for n in people:
		if n.alive and n.global_position.distance_to(at) < r * (1.0 if absf(n.global_position.y - at.y) < 2.5 else 0.6):
			n.alarm(at)
func alarm(from: Vector3, at: Vector3) -> void:
	for n in people:
		if n.alive and n.global_position.distance_to(from) < 14.0:
			n.last = at
			n.alarm(at)
# the others saw that; the last one standing thinks hardest
func shake(who: NPC, by: float) -> void:
	var L := people.filter(func(n): return n != who and n.hostile())
	for n in L:
		if n.global_position.distance_to(who.global_position) < 18.0:
			n.shaken(by + (0.35 if L.size() == 1 else 0.08 if L.size() < 4 else 0.0))
func shout(from: Vector3, dir: Vector3) -> void:
	for n in people:
		n.heard_shout(from, dir)

# ---- walking
func key(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - nav0.x) / step + 0.25), floori((p.z - nav0.y) / step + 0.25))
func cell(p: Vector3, y: float, dy := 0.75) -> int:
	var b := -1
	var bd := dy
	for i in grid.get(key(p), []):
		var d := absf(cells[i].y - y)
		if d < bd:
			bd = d
			b = i
	return b
func floor_at(p: Vector3, y: float) -> float:
	var c := cell(p, y)
	return cells[c].y if c >= 0 else -999.0
func walk_clear(a: Vector3, b: Vector3) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var l := d.length()
	if l > 7.0:
		return false
	var n := int(l / 0.3) + 1
	var y := a.y
	var s := Vector3(-d.y, 0, d.x).normalized() * 0.2
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var c := cell(p, y, 0.4)
		if c < 0:
			return false
		y = cells[c].y
		if cell(p + s, y, 0.4) < 0 or cell(p - s, y, 0.4) < 0:
			return false
	return absf(y - b.y) < 0.6
func find_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	if star == null or cells.is_empty():
		return PackedVector3Array()
	var i := cell(a, a.y)
	var j := cell(b, b.y)
	if i < 0:
		i = star.get_closest_point(a)
	if j < 0:
		j = star.get_closest_point(b)
	return star.get_point_path(i, j, true)
func near_spot(p: Vector3, r: float) -> Vector3:
	for i in 12:
		var q := p + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var c := cell(q, p.y)
		if c >= 0:
			return cells[c]
	if star and cells.size():  # nothing right there: the closest spot people can stand on
		var c := star.get_closest_point(p)
		if c >= 0 and cells[c].distance_to(p) < 4.0:
			return cells[c]
	return p
func far_spot(p: Vector3, from: Vector3) -> Vector3:
	var b := p
	var bd := 0.0
	for i in 14:
		var c := cells[randi() % cells.size()]
		var d := c.distance_to(from) - c.distance_to(p) * 0.5
		if d > bd:
			bd = d
			b = c
	return b
func safe_spot() -> Vector3:
	var c := cells[star.get_closest_point(G.player.global_position)] if star else spawn_at
	return c + Vector3.UP * 0.05
func load_vis(n: String) -> void:
	vis = {}
	vis_at = -2
	var f := "res://gen/vis_%s.json" % n
	if not FileAccess.file_exists(f):
		return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
	if int(j.m) != statics.get_child_count():  # made for another version of this map
		return
	var ix := {}
	for i in int(j.n):
		ix[Vector3i(int(j.at[i * 3]), int(j.at[i * 3 + 1]), int(j.at[i * 3 + 2]))] = i
	vis = {"w": float(j.w), "ix": ix, "see": Marshalls.base64_to_raw(j.see), "sb": (int(j.m) + 7) / 8, "far": Marshalls.base64_to_raw(j.far), "fb": (int(j.n) + 7) / 8}
# the piece of floor a point belongs to, or -1
func block(p: Vector3) -> int:
	var w: float = vis.w
	var k := Vector3i(floori(p.x / w), roundi(p.y / 1.5), floori(p.z / w))
	for d in [Vector3i.ZERO, Vector3i(0, -1, 0), Vector3i(0, 1, 0)]:
		if vis.ix.has(k + d):
			return vis.ix[k + d]
	for d in [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]:
		if vis.ix.has(k + d):
			return vis.ix[k + d]
	return -1
func can_see(a: int, b: int) -> bool:
	return a < 0 or b < 0 or (vis.far[a * vis.fb + (b >> 3)] >> (b & 7)) & 1 == 1
# leave out whatever is behind walls
func cull() -> void:
	if vis.is_empty() or statics == null:
		return
	var P: Player = G.player
	var e := P.eye()
	var at := block(Vector3(e.x, P.global_position.y, e.z)) if G.opts.get("cull", true) else -1
	if at != vis_at:
		vis_at = at
		var c := statics.get_children()
		for i in c.size():
			c[i].visible = at < 0 or (vis.see[at * vis.sb + (i >> 3)] >> (i & 7)) & 1 == 1
	vis_t += 1
	for i in people.size():
		if (i + vis_t) % 4 == 0:
			var n: NPC = people[i]
			n.body.visible = n.visible_d < 4.0 or can_see(at, block(n.global_position))
	if vis_t % 9 == 0:
		for it in get_children():
			if it is Item and it.kind == "prop":
				var small: float = maxf(it.half.x, maxf(it.half.y, it.half.z))
				it.visible = it.held() or it.global_position.distance_to(e) < clampf(small * 90.0, 18.0, 400.0) * [1.0, 0.75, 0.55][G.game.eco] and can_see(at, block(Vector3(it.global_position.x, it.global_position.y - it.half.y, it.global_position.z)))
func _physics_process(_dt: float) -> void:
	tick_n += 1
	if G.player == null:
		return
	cull()
	if tick_n % 3 == 0 and not G.player.car:
		for d in doors:
			if d.held == null and d.global_position.distance_squared_to(G.player.global_position) < 7.0:
				d.push_check(G.player)
	if tick_n % 72 == 0:
		var dead := people.filter(func(n): return not n.alive)
		if dead.size() > 9:
			for n in dead:
				if n.visible_d > 6.0 or true:
					if n.global_position.distance_to(G.player.global_position) > 7.0:
						remove_npc(n)
						break
