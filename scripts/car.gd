class_name Car
extends RigidBody3D
const MT := preload("res://scripts/paint.gd")
# A drivable car: ray suspension, tyres that can slide, a steering wheel you turn with your hands, engine sound, siren, damage.
var kind := "SedanRed"
var police := false
var badge := false  # belongs to the police whatever it looks like
var van := false
var wheels: Array = []
var steer := 0.0
var wheel_a := 0.0
var wheel_node: Node3D
var wc: Vector3  # steering wheel centre
var ax: Vector3
var driver = null  # Player, or "ai"
var hp := 420.0
var dead := false
var hold := {}  # hand -> angle on the rim
var throttle := 0.0
var brake := 0.0
var rpm := 0.0
var eng: Array = []
var siren_on := false
var siren_snd: AudioStreamPlayer3D
var skid: AudioStreamPlayer3D
var seat_at: Vector3
var lights: MeshInstance3D
var siren_t := 0.0
var last_v := Vector3.ZERO
var gear := 0
var reversing := false
var run_gap := {}
var route: Array = []
var back_t := 0.0
var dodge_t := 0.0
var dodge := 1.0
var ri := 0
var smoke_t := 0.0
var home: Transform3D
var flip_t := 0.0
var dash: Label3D
var stuck_t := 0.0
var M: Dictionary
var lo := Vector3.ZERO
var hi := Vector3.ZERO
var rim_r := 0.17
var door: Node3D  # the driver's door swings when you get in or out
var door_t := 0.0
var stall := false  # breaks down instead of blowing up
var floor_hp := 0.0  # cannot be worn down below this
var crew: Body  # somebody at the wheel
var pace := 15.0
# mass kg, health, push, top speed m/s, deep engine note
const SPEC := {"Police": [1500.0, 520.0, 10.4, 31.0, true], "PoliceSUV": [2100.0, 700.0, 10.2, 30.0, true], "Muscle": [1550.0, 460.0, 11.2, 32.0, true], "Coupe": [1250.0, 380.0, 10.2, 31.0, false], "GWagon": [2300.0, 640.0, 9.0, 27.0, true], "SedanBlack": [1300.0, 420.0, 8.6, 27.0, false], "Classic": [1450.0, 480.0, 9.8, 29.0, true], "Taxi": [1600.0, 520.0, 8.4, 27.0, true], "Import": [950.0, 330.0, 8.6, 27.0, false], "Luxury": [1650.0, 520.0, 8.8, 28.0, true], "Lowrider": [1100.0, 380.0, 11.8, 32.0, true], "Saloon": [1700.0, 480.0, 9.8, 31.0, true], "Skyline": [1350.0, 400.0, 11.4, 33.0, false], "Turbo": [1250.0, 380.0, 11.6, 33.5, false]}
var push := 7.8
var top_v := 27.0
var deep := false
# the PIT: nose behind their back wheel, steer in, and the back comes round
var pit_t := 0.0
var pit_w := 0.0
var pits := 0  # how many it takes; 0 = by weight
var pitted_n := 0
var full := 0.0
var pit_by: Car
var tail_of: Car  # a patrol car chasing this one
var trail: Array = []
var band := false  # keeps within reach of the player and swerves at them
var swipe := 0.0
var swipe_t := 2.0
var look_t := 0.0
var side := 0.0  # going round something in the road
var lead: Car  # keeps its distance to this one

func setup(k: String) -> Car:
	kind = k
	police = badge or k in ["Police", "PoliceSUV", "Swat", "Classic"]
	van = k in ["Van", "Swat", "Ambulance"]
	var C: Dictionary = G.models.cars
	M = C.meta[k]
	lo = Gun.vv(M.lo)
	hi = Gun.vv(M.hi)
	var m := MT.inst(C["Car_" + k].mesh)
	add_child(m)
	lights = m
	for i in m.mesh.get_surface_count():
		var sn: String = (m.mesh as ArrayMesh).surface_get_name(i)
		if sn in ["LightRed", "LightBlue"]:
			var q := MT.get_mat(sn).duplicate()
			q.set_shader_parameter("glow", 0.12)
			m.set_surface_override_material(i, MT.track(q))
			m.set_meta(sn, q)
	if C.has("CarIn_" + k) and C["CarIn_" + k].mesh.get_surface_count() > 0:
		var c := MT.inst(C["CarIn_" + k].mesh)
		add_child(c)
		c.visibility_range_end = 14.0
	if M.hinge != null:
		door = Node3D.new()
		add_child(door)
		door.position = Gun.vv(M.hinge)
		door.add_child(MT.inst(C["CarD_" + k].mesh))
	wc = Gun.vv(M.wc)
	ax = Gun.vv(M.wa).normalized()
	rim_r = M.wr_
	seat_at = Vector3(wc.x - 0.50, minf(wc.y + 0.34, float(M.roof) - 0.16), wc.z)
	if k == "SedanRed":
		seat_at += Vector3(0.12, -0.05, 0)
	wheel_node = Node3D.new()
	add_child(wheel_node)
	wheel_node.position = wc
	var sw := MT.inst(C["CarS_" + k].mesh)
	wheel_node.add_child(sw)
	sw.name = "W"
	for w in [["F", -1], ["F", 1], ["R", -1], ["R", 1]]:
		var q: Array = M.wf if w[0] == "F" else M.wr
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(q[0], q[1], q[2] * w[1])
		var mi := MT.inst(C["CarW" + w[0] + "_" + k].mesh)
		n.add_child(mi)
		mi.visibility_range_end = 60.0
		if w[1] < 0:
			mi.rotation.y = PI
		wheels.append({"n": n, "mi": mi, "at": Vector3(q[0], q[3] + 0.30, q[2] * w[1]), "r": q[3], "spin": 0.0, "front": w[0] == "F", "c": 0.0, "on": false})
	var wide: float = absf(M.wf[2]) + 0.14
	var len_ := hi.x - lo.x
	var mid := (hi.x + lo.x) * 0.5
	var belt := wc.y + 0.02 if not van else minf(wc.y, 1.25)
	var a := BoxShape3D.new()
	a.size = Vector3(len_ - 0.15, belt - 0.32, wide * 2.0)
	shape(a, Vector3(mid, (belt + 0.32) * 0.5, 0))
	var top := BoxShape3D.new()
	var back := lo.x + 0.15 if van or k in ["Wagon", "PoliceSUV", "GWagon"] else seat_at.x - 1.35 if not k in ["Pickup", "SedanRed"] else seat_at.x - 0.55
	var front := wc.x + (0.35 if not van else 0.45)
	top.size = Vector3(front - back, float(M.roof) - belt, wide * (1.65 if not van else 1.9))
	shape(top, Vector3((front + back) * 0.5, (float(M.roof) + belt) * 0.5, 0))
	push = 7.0 if van else 7.8
	mass = {"Swat": 4200.0, "Ambulance": 2400.0, "Van": 1900.0, "Pickup": 1600.0}.get(k, 1300.0)
	hp = {"Swat": 1500.0, "Van": 560.0, "Ambulance": 620.0}.get(k, 420.0)
	if SPEC.has(k):
		var q: Array = SPEC[k]
		mass = q[0]
		hp = q[1]
		push = q[2]
		top_v = q[3]
		deep = q[4]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.05, 0.45 if van else 0.40 if k in ["PoliceSUV", "GWagon"] else 0.36, 0)
	collision_layer = 32
	collision_mask = 1 | 2 | 32 | 64 | 128
	linear_damp = 0.03
	angular_damp = 0.7
	contact_monitor = true
	max_contacts_reported = 3
	body_entered.connect(crash)
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.25
	physics_material_override = pm
	if police and not van:
		kit()
	dash = Label3D.new()
	dash.pixel_size = 0.0007
	dash.font_size = 40
	dash.modulate = Color(0.6, 0.95, 1)
	dash.position = wc + Vector3(0.10, 0.20, 0)
	dash.rotation = Vector3(-0.35, -PI / 2, 0)
	dash.visible = false
	add_child(dash)
	return self
# another colour for the bodywork; lettering and chrome stay
func respray(i: int) -> void:
	if i <= 0 or i >= Data.CARPAINT.size():
		return
	var key := "spray%d" % i
	if not MT.cache.has(key):
		var m := MT.get_mat("PaintBlack").duplicate()
		var c: Color = Data.CARPAINT[i][1]
		m.set_shader_parameter("color", Vector3(c.r, c.g, c.b))
		MT.cache[key] = MT.track(m)
	for mi in find_children("*", "MeshInstance3D", true, false):
		var am := mi.mesh as ArrayMesh
		if am:
			for s in am.get_surface_count():
				if am.surface_get_name(s).begins_with("Paint"):
					mi.set_surface_override_material(s, MT.cache[key])
# a flat piece of the dashboard picture, facing the driver
static func card(px: Rect2, w: float, h: float, curve := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := Rect2(px.position / 1024.0, px.size / 1024.0)
	for i in 8:
		for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var x: float = (i + c[0]) / 8.0
			st.set_uv(Vector2(u.position.x + u.size.x * x, u.position.y + u.size.y * c[1]))
			st.set_normal(Vector3(-1, 0, 0))
			st.add_vertex(Vector3(-curve * absf(x - 0.5) * absf(x - 0.5) * 4.0, (0.5 - c[1]) * h, (x - 0.5) * w))
	return st.commit()
static var cards := {}
func pic(id: String, px: Rect2, w: float, h: float, lit: float, par: Node3D, at: Vector3, tilt := 0.0) -> MeshInstance3D:
	if not cards.has(id):
		cards[id] = card(px, w, h, 0.01 if id == "dials" else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cards[id]
	var key := "dash" + id
	if not MT.cache.has(key):
		var m := MT.get_mat("V_Dash", true).duplicate()
		m.set_shader_parameter("glow", lit)
		MT.cache[key] = MT.track(m)
	mi.material_override = MT.cache[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	mi.position = at
	mi.rotation.z = tilt
	return mi
func slab(par: Node3D, size: Vector3, at: Vector3, mat := "GunDark", tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = MT.get_mat(mat, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	mi.position = at
	mi.rotation.z = tilt
	return mi
# dials with moving needles, made the first time somebody sits down
var dial_s: Node3D
var dial_r: Node3D
func cluster() -> void:
	if dial_s:
		return
	var n := Node3D.new()
	add_child(n)
	n.position = wc + Vector3(0.175, 0.075, 0)
	n.rotation.z = -0.30
	slab(n, Vector3(0.05, 0.128, 0.325), Vector3(0.036, 0, 0))
	slab(n, Vector3(0.10, 0.012, 0.335), Vector3(-0.008, 0.069, 0), "GunDark", 0.10)
	pic("dials", Rect2(0, 0, 1024, 384), 0.306, 0.115, 0.55, n, Vector3.ZERO)
	for q in [[(215.0 / 1024.0 - 0.5) * 0.306, 0], [(809.0 / 1024.0 - 0.5) * 0.306, 1]]:
		var p := Node3D.new()
		n.add_child(p)
		p.position = Vector3(-0.0075, (0.5 - 196.0 / 384.0) * 0.115, q[0])
		p.rotation.x = deg_to_rad(-135.0)
		var h := slab(p, Vector3(0.001, 0.040, 0.0026), Vector3(0, 0.016, 0), "LightTail")
		h.material_override = MT.plain(Color(0.9, 0.09, 0.03), 0.8)
		slab(p, Vector3(0.004, 0.010, 0.010), Vector3.ZERO, "MetalDark")
		if q[1] == 0:
			dial_s = p
		else:
			dial_r = p
# what makes it a police car inside: laptop on its arm, radio and siren box, the cage
func kit() -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(wc.x - 0.02, wc.y - 0.10, wc.z + 0.40)
	n.rotation.y = 0.35
	slab(n, Vector3(0.21, 0.022, 0.30), Vector3.ZERO)
	pic("keys", Rect2(0, 800, 640, 224), 0.28, 0.12, 0.0, n, Vector3(-0.012, 0.0125, 0), -PI / 2)
	slab(n, Vector3(0.014, 0.205, 0.30), Vector3(0.128, 0.105, 0), "GunDark", -0.30)
	pic("screen", Rect2(0, 400, 640, 400), 0.282, 0.180, 0.95, n, Vector3(0.1195, 0.105, 0), -0.30)
	slab(n, Vector3(0.03, 0.26, 0.03), Vector3(0.04, -0.14, 0), "MetalDark")
	var b := Node3D.new()
	add_child(b)
	b.position = Vector3(wc.x + 0.10, wc.y - 0.245, 0.03)
	slab(b, Vector3(0.10, 0.20, 0.20), Vector3(0.052, 0, 0), "GunDark", -0.35)
	pic("radio", Rect2(640, 400, 384, 400), 0.19, 0.19, 0.35, b, Vector3(0.001, -0.002, 0), -0.35)
	var g := Node3D.new()
	add_child(g)
	g.position = Vector3(seat_at.x - 0.52, 0, 0)
	var y0 := seat_at.y - 0.45
	var y1 := float(M.roof) - 0.09
	var half: float = absf(M.wf[2]) - 0.17
	for z in [-half, 0.0, half]:
		slab(g, Vector3(0.025, y1 - y0, 0.025), Vector3(0, (y0 + y1) * 0.5, z), "MetalDark")
	for y in [y0, seat_at.y - 0.08, y1]:
		slab(g, Vector3(0.025, 0.025, half * 2.0), Vector3(0, y, 0), "MetalDark")
	slab(g, Vector3(0.012, 0.40, half * 2.0), Vector3(0, y0 + 0.19, 0), "GunDark")
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(half * 2.0, y1 - seat_at.y + 0.08)
	pm.orientation = PlaneMesh.FACE_X
	q.mesh = pm
	q.material_override = MT.get_mat("ChainLink")
	g.add_child(q)
	q.position = Vector3(0, (seat_at.y - 0.08 + y1) * 0.5, 0)
	for m in find_children("*", "MeshInstance3D", true, false):
		if n.is_ancestor_of(m) or b.is_ancestor_of(m) or g.is_ancestor_of(m):
			m.visibility_range_end = 9.0
func shape(s: Shape3D, p: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = p
	add_child(c)
func wake() -> void:
	if freeze:
		freeze = false
		sleeping = false
func point_vel(p: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(p - global_transform * center_of_mass)
func speed() -> float:
	return linear_velocity.dot(global_basis.x)

# ---- getting in and out
func near_door(p: Vector3) -> bool:
	var l := to_local(p)
	return not dead and driver == null and l.x > seat_at.x - 0.75 and l.x < seat_at.x + 1.2 and l.y > 0.3 and l.y < 2.2 and l.z > lo.z - 0.45 and l.z < wc.z - 0.15
func enter(P: Player) -> void:
	if driver != null or dead:
		return
	driver = P
	door_t = 1.0
	P.car = self
	wake()
	P.velocity = Vector3.ZERO
	P.col.disabled = true
	P.climbers.clear()
	P.recentre_seat()
	seat_player(P)
	cluster()
	add_collision_exception_with(P)
	P.turn(0)
	for h in [P.L, P.R]:
		h.climb_on = false
		if h.item is Item:
			h.item.add_collision_exception_with(self)
	if hum:
		hum.queue_free()
		hum = null
	for i in 3:
		var a := AudioStreamPlayer3D.new()
		a.stream = G.looped(G.stream((["v8_lo", "v8_mid", "v8_hi"] if deep else ["eng_lo", "eng_mid", "eng_hi"])[i]))
		a.volume_db = -60
		a.unit_size = 6
		add_child(a)
		a.position = Vector3(1.4, 0.8, 0)
		a.play()
		eng.append(a)
	G.play("slide_fwd", global_position, 0.8, 0.5)
	G.game.event("drive")
	G.game.hint("drive", "Grab the wheel and steer. Right trigger gas, left trigger brake. A gets you out, B is the %s." % ("siren" if police else "horn"))
func leave() -> void:
	var P: Player = driver
	if not (P is Player):
		return
	for h in hold.keys():
		h.release()
	driver = null
	door_t = 1.6
	P.car = null
	P.col.disabled = false
	dash.visible = false
	for a in eng:
		a.queue_free()
	eng.clear()
	throttle = 0
	brake = 1
	remove_collision_exception_with(P)
	for s in [Vector3(seat_at.x, 0.5, lo.z - 0.75), Vector3(seat_at.x, 0.5, hi.z + 0.75), Vector3(lo.x - 0.6, 0.5, 0), Vector3(hi.x + 0.7, 0.5, 0)]:
		var p := to_global(s)
		var h: Dictionary = G.world.ray(p + Vector3.UP * 1.0, p + Vector3.DOWN * 2.5, 1 | 128)
		var g: Vector3 = h.position if h else p
		var q := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.22
		c.height = 1.4
		q.shape = c
		q.transform.origin = g + Vector3.UP * 0.85
		q.collision_mask = 1 | 32 | 128
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			P.origin.global_transform = Transform3D(Basis(Vector3.UP, P.head_yaw() - atan2(-(-P.cam.transform.basis.z).x, -(-P.cam.transform.basis.z).z)), P.origin.global_position)
			P.teleport(g + Vector3.UP * 0.02, P.head_yaw())
			G.play("slide_fwd", global_position, 0.8, 0.5)
			return
	P.teleport(global_position + Vector3.UP * 2.2, P.head_yaw())
func seat_player(P: Player) -> void:
	# keep the head at the driver's eye point; the room turns with the car
	var s := global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, -PI / 2), seat_at)
	P.global_position = s.origin - Vector3.UP * 0.8
	P.global_rotation = Vector3.ZERO
	P.origin.global_transform = s * P.seat_fix
	P.velocity = Vector3.ZERO

# ---- the steering wheel. angle grows clockwise as the driver sees it
func rim(a: float) -> Vector3:
	var side := Vector3(0, 0, 1)
	var up := ax.cross(side).normalized()
	if up.y < 0:
		up = -up
	return wc + (side * sin(a) + up * cos(a)) * (rim_r + 0.004)
func angle_of(p: Vector3) -> float:
	var side := Vector3(0, 0, 1)
	var up := ax.cross(side).normalized()
	if up.y < 0:
		up = -up
	var d := p - wc
	return atan2(d.dot(side), d.dot(up))
func grab(h: Hand) -> bool:
	var p := to_local(h.palm_goal().origin)
	if p.distance_to(wc) < 0.34:
		h.wheel = self
		hold[h] = [angle_of(p), angle_of(p) - wheel_a]
		h.buzz(0.5, 0.04)
		return true
	return false
func unhold(h: Hand) -> void:
	hold.erase(h)
func hand_xf(h: Hand) -> Transform3D:
	return Transform3D(h.palm_goal().basis, to_global(rim(wheel_a + hold[h][1]) if hold.has(h) else wc))

func controls(dt: float) -> void:
	var P: Player = driver
	var g := func(h: Hand) -> float: return 0.0 if h.item is Gun else h.trig
	throttle = maxf(g.call(P.R), maxf(0.0, P.L.stick.y))
	brake = maxf(g.call(P.L), maxf(0.0, -P.L.stick.y))
	if hold.size():
		var s := 0.0
		for h in hold:
			var a := angle_of(to_local(h.palm_goal().origin))
			s += wrapf(a - hold[h][0], -PI, PI)
			hold[h][0] = a
		wheel_a = clampf(wheel_a + s / hold.size(), -2.4, 2.4)
	elif absf(P.L.stick.x) > 0.12:
		wheel_a = lerpf(wheel_a, P.L.stick.x * 1.9, 1.0 - exp(-6.0 * dt))
	else:
		wheel_a = lerpf(wheel_a, 0.0, 1.0 - exp(-(2.0 + absf(speed()) * 0.35) * dt))
	for h in [P.L, P.R]:
		if h.item is Gun:
			continue
		if h.pressed("a"):
			leave()
			return
	if P.R.pressed("b") and not (P.R.item is Gun):
		if police:
			siren_on = not siren_on
		else:
			G.play("bell", global_position, 1.0, 0.35, 9.0)

# a patrol car follows the exact line the runner took
func follow_trail() -> bool:
	if not is_instance_valid(tail_of) or tail_of.dead:
		if absf(speed()) < 1.0 and not has_meta("out"):
			set_meta("out", true)
			G.game.unit_stopped(self)
		throttle = 0.0
		brake = 1.0
		return false
	var c := tail_of.global_position
	if trail.is_empty() or (trail[-1] as Vector3).distance_to(c) > 3.0:
		trail.append(c)
	while trail.size() > 2 and to_local(trail[0]).x < 5.0:
		trail.pop_front()
	route = trail
	ri = mini(1, trail.size() - 1)
	return true
func drive_ai(dt: float) -> void:
	if tail_of != null or has_meta("unit"):
		if not follow_trail():
			return
	if route.is_empty():
		return
	var t: Vector3 = route[ri]
	var l := to_local(t)
	if Vector2(l.x, l.z).length() < 9.0 and tail_of == null:
		ri = (ri + 1) % route.size()
	look_t -= dt
	if look_t <= 0.0:  # a wreck or a parked car in the way: go round it
		look_t = 0.12
		side = 0.0
		if speed() > 3.0:
			for z in [-0.7, 0.7]:
				var o := to_global(Vector3(hi.x + 0.3, 0.75, z))
				var h: Dictionary = G.world.ray(o, o + global_basis.x * (8.0 + speed() * 0.7), 32, [get_rid()])
				if h and h.collider is Car and h.collider.speed() < speed() - 3.0 and h.collider != pit_by and not h.collider.driver is Player:
					side = -3.4 if to_local(h.collider.global_position).z > -0.4 else 3.0
					break
	if side != 0.0:
		l = Vector3(minf(l.x, 11.0), 0, clampf(l.z, -1.5, 1.5) + side)
	var an := atan2(l.z, l.x)
	wheel_a = lerpf(wheel_a, clampf(an * 3.2, -2.3, 2.3), 1.0 - exp(-7.0 * dt))
	var fast := pace
	if tail_of:
		fast = clampf(tail_of.speed() + (tail_of.global_position.distance_to(global_position) - 13.0) * 0.6, 0.0, 26.0)
	elif is_instance_valid(lead) and not lead.dead and to_local(lead.global_position).x > 0.0:
		fast = clampf(lead.speed() + (lead.global_position.distance_to(global_position) - 13.0) * 0.6, 3.0, pace * 1.2)
	elif band and G.player.car is Car:
		var pc: Car = G.player.car
		var gap := pc.global_position.distance_to(global_position)
		fast = pace * clampf(1.22 - gap * 0.007, 0.70, 1.15)
		swipe_t -= dt
		var q := to_local(pc.global_position)
		if swipe_t < 0.0 and absf(q.x) < 3.2 and absf(q.z) < 4.2 and speed() > 7.0:  # leans on you when you come alongside
			swipe_t = randf_range(2.5, 5.0)
			swipe = 0.55 * signf(q.z)
	var want := fast if absf(an) < 0.3 else minf(fast, 8.5 if not band else 10.0)
	throttle = 0.85 if speed() < want else 0.0
	brake = 0.5 if speed() > want + 4 else 0.0
	if back_t > 0.0:  # reversing out of a jam, nose swinging toward the road
		back_t -= dt
		throttle = 0
		brake = 1.0
		wheel_a = -2.2 * dodge
		if back_t <= 0.0:
			dodge_t = 1.6
		return
	if dodge_t > 0.0:  # then around whatever it hit
		dodge_t -= dt
		wheel_a = 2.0 * dodge
		throttle = 0.6
		brake = 0.0
		return
	if absf(swipe) > 0.02:
		wheel_a += swipe * 1.2
		swipe = move_toward(swipe, 0.0, dt)
	# a runaway shoving somebody along in front of it is stuck as well
	stuck_t = stuck_t + dt * (1.0 if absf(speed()) < 0.8 else 0.5) if absf(speed()) < (3.0 if band and G.game.patrol else 0.8) and want > 2.0 else 0.0
	if stuck_t > 1.2:
		stuck_t = 0.0
		back_t = 2.0
		dodge = -dodge

# ---- somebody else's car in the traffic: slides along the lane without any physics until something hits it
const AVE := [-90.0, 0.0, 90.0]
const STR := [-70.0, 0.0, 70.0]
var roam := false
var from_ := Vector2i.ZERO
var to_ := Vector2i.ZERO
var way: Array = []  # behind us, then ahead of us
var rv := 0.0
var cruise := 9.0
var over_ := 0.0  # moved over to the right (or, below zero, round something)
var over_to := 0.0
var halt := false  # has been told to pull over
var parked := false  # and has
var wait_t := 0.0
var pass_t := 0.0
var eye_t := 0.0
var gap_ := 99.0
var by_what: Node3D
var far_t := 0.0
var road_y := 0.0
static func corner(q: Vector2i) -> Vector3:
	return Vector3(AVE[q.x], 0, STR[q.y])
func start_roam(a: Vector2i, b: Vector2i, k: float) -> void:
	roam = true
	from_ = a
	to_ = b
	driver = "civ"
	freeze = true
	way = []
	leg()
	var A: Vector3 = way[0]
	var B: Vector3 = way[1]
	var f := (B - A).normalized()
	var p := A.lerp(B, k)
	road_y = global_position.y
	var h: Dictionary = G.world.ray(p + Vector3.UP * 2.0, p + Vector3.DOWN * 3.0)
	if h:
		road_y = h.position.y + 0.03
	global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.z, f.x)), Vector3(p.x, road_y, p.z))
	home = global_transform
	rv = cruise
func leg() -> void:
	var f := (corner(to_) - corner(from_)).normalized()
	var r := Vector3(-f.z, 0, f.x) * 1.7
	way.append(corner(from_) + f * 11.0 + r)
	way.append(corner(to_) - f * 11.0 + r)
func next_leg() -> void:
	var d := to_ - from_
	var L := []
	for e in [d, d, Vector2i(-d.y, d.x), Vector2i(d.y, -d.x)]:
		var q: Vector2i = to_ + e
		if q.x >= 0 and q.x < 3 and q.y >= 0 and q.y < 3:
			L.append(q)
	from_ = to_
	to_ = L.pick_random()
	leg()
# the piece of street it is on right now (the list is planned a few corners ahead)
func street_now() -> Array:
	var near := func(p: Vector3) -> Vector2i:
		var b := Vector2i.ZERO
		for x in 3:
			for z in 3:
				if corner(Vector2i(x, z)).distance_to(p) < corner(b).distance_to(p):
					b = Vector2i(x, z)
		return b
	while way.size() < 4:
		next_leg()
	var i := 0 if near.call(way[0]) != near.call(way[1]) else 1
	return [near.call(way[i]), near.call(way[i + 1])]
func turn_back() -> void:
	var q := street_now()
	from_ = q[1]
	to_ = q[0]
	var f := (corner(to_) - corner(from_)).normalized()
	var r := Vector3(-f.z, 0, f.x) * 1.7
	way = [global_position * Vector3(1, 0, 1), Geometry3D.get_closest_point_to_segment_uncapped(global_position * Vector3(1, 0, 1), corner(from_) + r, corner(to_) + r) + f * 7.0, corner(to_) - f * 11.0 + r]
	wait_t = 0.0
	over_ = 0.0
	over_to = 0.0
func look_ahead() -> void:
	gap_ = 99.0
	by_what = null
	var far := 7.0 + rv * 1.3
	var W = G.world
	var mid := over_to - over_
	for c in W.cars:
		if c == self or c.global_position.distance_squared_to(global_position) > 900.0:
			continue
		if c.roam and c.by_what == self and c.get_instance_id() > get_instance_id():  # we are both waiting: I go first
			continue
		for x in [c.lo.x + 0.8, 0.0, c.hi.x - 0.8]:
			var q := to_local(c.to_global(Vector3(x, 0.5, 0)))
			if q.x > 0.5 and q.x < far + 3.0 and absf(q.z - mid) < 1.95:
				var g := q.x - hi.x - 1.0
				if g < gap_:
					gap_ = g
					by_what = c
	var L := []
	for n in W.people:
		if n.alive and n.state != "seated":
			L.append(n)
	if G.player.car == null:
		L.append(G.player)
	for n in L:
		var q := to_local(n.global_position)
		if q.x > 0.5 and q.x < far + 2.0 and absf(q.z - mid) < 1.35 and absf(q.y) < 1.5:
			var g := q.x - hi.x - 1.1
			if g < gap_:
				gap_ = g
				by_what = n
func roam_tick(dt: float) -> void:
	var pd := global_position.distance_to(G.player.global_position)
	if pd > 70.0:
		far_t += dt
		if (Engine.get_physics_frames() + get_index()) % 3 != 0:
			return
		dt = far_t
	far_t = 0.0
	if parked:
		rv = 0.0
		if hum:
			hum.queue_free()
			hum = null
		return
	eye_t -= dt
	if eye_t <= 0.0:
		eye_t = 0.13
		look_ahead()
	while way.size() < 4:
		next_leg()
	var A: Vector3 = way[0]
	var B: Vector3 = way[1]
	var here := global_position * Vector3(1, 0, 1)
	var seg := (B - A)
	var ln := maxf(seg.length(), 0.01)
	var f := seg / ln
	var s := (here - A).dot(f)
	if s > ln - 0.5:
		way.pop_front()
		return
	over_ = move_toward(over_, over_to, dt * minf(1.6, rv * 0.35))
	var ahead := 3.5 + rv * 0.45
	var aim: Vector3
	if s + ahead < ln:
		aim = A + f * (s + ahead)
	else:
		aim = B + (way[2] - B).normalized() * (s + ahead - ln)
	aim += Vector3(-f.z, 0, f.x) * over_
	var d := aim - here
	var turn := wrapf(atan2(-d.z, d.x) - global_rotation.y, -PI, PI)
	var want := cruise
	var bend := f.angle_to((way[2] as Vector3) - B)
	if bend > 0.4 and ln - s < 16.0 or absf(turn) > 0.35:
		want = 4.6
	if gap_ < 90.0:
		want = minf(want, maxf(0.0, gap_ - 0.7) * 0.9)
	if not halt:  # sirens, or somebody running from them: over to the side
		var room := false
		for c in G.game.patrol.loud:
			var q := to_local(c.global_position)
			if q.length() < 48.0 and absf(q.z) < 12.0 and (q.x < 4.0 or c.global_basis.x.dot(global_basis.x) < -0.5):
				room = c.speed() > 5.0
		if room:
			over_to = 1.6
			pass_t = 1.5
			want = minf(want, 3.0 if ln - s > 6.0 else want)
			wait_t = 0.0
	if halt:
		over_to = 1.5
		if ln > 40.0 and s > 5.0 and ln - s > 9.0:
			want = minf(want, 3.0 if over_ < 1.3 else 0.0)
		else:
			want = minf(want, 5.5)
		if want == 0.0 and rv < 0.05:
			parked = true
			G.play("dry", global_position, 0.4, 0.5)
			return
	rv = move_toward(rv, want, dt * (2.6 if want > rv else 7.0))
	# stuck behind something that is not going anywhere
	wait_t = wait_t + dt if rv < 0.3 and not halt else 0.0
	pass_t -= dt
	if pass_t < 0.0 and not halt and over_to != 0.0:
		over_to = 0.0
	if wait_t > 3.0 and by_what is Car and (by_what.parked or by_what.freeze and not by_what.roam or by_what.dead) and ln - s > 22.0:
		over_to = -3.3
		pass_t = 6.5
	if wait_t > 9.0:
		if by_what == G.player and pd < 8.0:
			G.play("bell", global_position, 0.8, 0.35, 8.0)
			wait_t = 5.0
		else:
			turn_back()
			return
	turn = clampf(turn * 3.0, -1.0, 1.0) * maxf(rv, 0.0) / 4.2 if rv > 0.05 else 0.0
	steer = lerpf(steer, clampf(-turn * 2.6 / maxf(rv, 1.0), -0.6, 0.6), 1.0 - exp(-8.0 * dt))
	var y := global_rotation.y + turn * dt
	var b := Basis(Vector3.UP, y)
	var p := global_position + b.x * rv * dt
	p.y = road_y
	global_transform = Transform3D(b, p)
	if pd < 45.0:
		for w in wheels:
			w.spin += rv / w.r * dt
			w.n.rotation = Vector3(0, -steer if w.front else 0.0, 0)
			(w.mi as Node3D).rotation = Vector3(0, PI if w.at.z < 0 else 0.0, (w.spin if w.at.z < 0 else -w.spin))
	if pd < 28.0:
		rpm = clampf(0.12 + rv / 27.0 * 0.75, 0.0, 1.0)
		throttle = 0.2
		sound(dt, 0.0, 0.0)
	elif hum:
		hum.queue_free()
		hum = null
# out of the traffic and into the real world
func break_loose() -> void:
	if not roam:
		return
	roam = false
	halt = false
	parked = false
	wake()
	linear_velocity = global_basis.x * rv

func _physics_process(dt: float) -> void:
	last_v = linear_velocity
	if freeze:
		if roam:
			roam_tick(dt)
		return
	if driver is Player:
		controls(dt)
	elif driver != null:
		drive_ai(dt)
	else:
		throttle = 0
		brake = 0.6
	if dead:
		throttle = 0
	if pit_t > 0.0:
		pit_tick(dt)
	elif driver != null and police and not dead:
		pit_try()
	var v := speed()
	var up := global_basis.y
	reversing = brake > 0.1 and v < 1.0 and driver != null
	var power := push * mass * throttle * clampf(1.0 - v / top_v, 0.0, 1.0)
	if reversing:
		power = -5.0 * mass * brake * clampf(1.0 + v / 9.0, 0.0, 1.0)
	steer = lerpf(steer, clampf(wheel_a / 2.2, -1, 1) * lerpf(0.58, 0.16, clampf(absf(v) / 24.0, 0, 1)), 1.0 - exp(-12.0 * dt))
	var ss := get_world_3d().direct_space_state
	var slip := 0.0
	var ng := 0
	for w in wheels:
		var o := global_transform * (w.at as Vector3)
		var reach: float = 0.30 + w.r + 0.12
		var q := PhysicsRayQueryParameters3D.create(o, o - up * reach, 1 | 128)
		q.exclude = [get_rid()]
		var h := ss.intersect_ray(q)
		w.on = false
		var d := reach
		if h and h.normal.dot(up) > 0.3:
			w.on = true
			ng += 1
			d = o.distance_to(h.position)
			var c: float = clampf(1.0 - (d - w.r + 0.02) / 0.40, 0.0, 1.0)
			var pv := point_vel(h.position)
			var load_ := maxf(0.0, c * mass * 21.0 - pv.dot(up) * mass * 1.25)
			load_ = minf(load_, mass * 14.0)
			var r: Vector3 = o - global_position
			apply_force(h.normal * load_, r)
			var f := global_basis.x
			if w.front:
				f = f.rotated(up, -steer)
			f = (f - h.normal * f.dot(h.normal)).normalized()
			var s: Vector3 = f.cross(h.normal).normalized()
			var vs := pv.dot(s)
			var vf := pv.dot(f)
			var lat := clampf(-vs / dt * mass * 0.25 * 0.35, -load_ * 1.15, load_ * 1.15)
			if pit_t > 0.0:  # the tyres have let go
				lat *= 0.10
			slip = maxf(slip, absf(vs))
			var lon := power * 0.25
			if brake > 0.05 and not reversing:
				lon -= signf(vf) * minf(absf(vf) / dt * mass * 0.25, brake * mass * 2.6)
			elif throttle < 0.05:
				lon -= vf * mass * 0.06
			var tot := Vector2(lat, lon)
			tot = tot.limit_length(load_ * 1.2)
			apply_force(s * tot.x + f * tot.y, h.position + up * 0.22 - global_position)
			w.spin += vf / w.r * dt
		w.c = lerpf(w.c, d - w.r, 0.5)
		w.n.position.y = w.at.y - w.c + 0.0
		w.n.rotation = Vector3(0, -steer if w.front else 0.0, 0)
		(w.mi as Node3D).rotation = Vector3(0, PI if w.at.z < 0 else 0.0, (w.spin if w.at.z < 0 else -w.spin))
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.42)
	if ng == 0:
		apply_torque(Vector3(0, 0, 0))
	flip_t = flip_t + dt if up.y < 0.35 and linear_velocity.length() < 1.5 else 0.0
	if flip_t > 2.0:
		flip_t = 0
		global_transform = Transform3D(Basis(Vector3.UP, atan2(-global_basis.x.z, global_basis.x.x)), global_position + Vector3.UP * 0.9)
		angular_velocity = Vector3.ZERO
	rpm = lerpf(rpm, clampf(0.12 + absf(v) / 27.0 * 0.75 + throttle * 0.2, 0, 1), 1.0 - exp(-5.0 * dt))
	sound(dt, slip, v)
	run_over(v)
	if driver == null and linear_velocity.length() < 0.08 and angular_velocity.length() < 0.05 and ng >= 3 and not dead:
		freeze = true
	if hp < 130 and not dead or stall and (dead or hp < minf(360.0, full * 0.4)):
		smoke_t -= dt
		if smoke_t < 0:
			smoke_t = 0.25
			G.fx.emit("boomsmoke" if hp < 50 else "puff", to_global(Vector3(hi.x - 0.7, wc.y + 0.1, 0)), Vector3.UP, 1.4)
# ---- the PIT
func pit_try() -> void:
	if speed() < 5.5:
		return
	for b in get_colliding_bodies():
		if not (b is Car):
			continue
		var o: Car = b
		if o.dead or o.police or o.driver == null or o.driver is Player or o.pit_t > 0.0 or o.speed() < 4.0:
			continue
		var f := global_basis.x
		if f.dot(o.global_basis.x) < 0.72:
			continue
		var n := o.to_local(to_global(Vector3(hi.x, 0.5, 0)))  # my nose, seen from their car
		var m := o.to_local(global_position)
		var len_ := o.hi.x - o.lo.x
		var s := signf(m.z)
		if absf(m.z) < 0.45 or n.x > o.lo.x + len_ * 0.52 or n.x < o.lo.x - 0.7:
			continue
		var in_ := -s * (linear_velocity - o.linear_velocity).dot(o.global_basis.z)  # how hard it is being pushed across
		var turn := -s * steer
		if in_ > 0.35 or turn > 0.05:
			o.pitted(s, self)
			return
func pitted(s: float, by: Car) -> void:
	full = maxf(full, hp)
	pit_by = by
	pit_t = 2.3
	pit_w = -s * randf_range(2.4, 3.0)
	pitted_n += 1
	throttle = 0.0
	G.play("pit", global_position, 1.3, 1.0, 10.0)
	for i in 4:
		G.fx.emit("puff", (wheels[i].n as Node3D).global_position, Vector3.UP, 1.5)
	apply_central_impulse(global_basis.z * -s * mass * 1.6)
	G.game.pit(self, by)
func pit_tick(dt: float) -> void:
	pit_t -= dt
	throttle = 0.0
	brake = 0.12
	var k := clampf(pit_t / 0.9, 0.0, 1.0)
	angular_velocity.y = lerpf(angular_velocity.y, pit_w * k, 1.0 - exp(-7.0 * dt))
	if randf() < dt * 16.0:
		G.fx.emit("puff", (wheels[randi() % 4].n as Node3D).global_position, Vector3.UP, 1.2)
	if pit_t <= 0.0 and not dead:
		var need := pits if pits > 0 else 1 if mass < 1600.0 else 2
		pit_by = null
		stuck_t = 0.0
		if pitted_n >= need:
			floor_hp = 0.0
			stall = true
		damaged(full * (2.0 if pitted_n >= need else 0.8 / need), global_position)
# somebody visible at the wheel
func seat_crew(who: String) -> void:
	if crew:
		crew.queue_free()
		crew = null
	if who == "":
		return
	crew = Body.new().setup("criminal", {"who": who}, true)
	add_child(crew)
	crew.sit(Vector3(seat_at.x + 0.02, seat_at.y - 0.04, seat_at.z), PI / 2)
func seat(P: Player) -> void:
	seat_player(P)

var hum: AudioStreamPlayer3D  # one engine note for cars other people drive
func sound(_dt: float, slip: float, v: float) -> void:
	if driver != null and not driver is Player:
		if hum == null:
			hum = AudioStreamPlayer3D.new()
			hum.stream = G.looped(G.stream("v8_mid" if deep else "eng_mid"))
			hum.unit_size = 7.0
			add_child(hum)
			hum.position = Vector3(1.4, 0.7, 0)
			hum.play()
		hum.volume_db = linear_to_db(0.25 + throttle * 0.3)
		hum.pitch_scale = clampf(0.6 + rpm * 0.9, 0.4, 2.0) * lerpf(0.6, 1.0, G.slow)
	elif hum:
		hum.queue_free()
		hum = null
	if driver is Player and eng.size() == 3:
		for i in 3:
			var c := [0.05, 0.42, 0.85][i] as float
			var a := clampf(1.0 - absf(rpm - c) / 0.44, 0.0, 1.0)
			(eng[i] as AudioStreamPlayer3D).volume_db = linear_to_db(maxf(0.0005, a * (0.5 + throttle * 0.4)))
			eng[i].pitch_scale = clampf((0.75 + rpm * 0.9) / (0.75 + c * 0.9), 0.5, 2.0) * lerpf(0.6, 1.0, G.slow)
		if dial_s:
			dial_s.rotation.x = deg_to_rad(-135.0 + 270.0 * clampf(absf(v) * 3.6 / 220.0, 0.0, 1.0))
			dial_r.rotation.x = deg_to_rad(-135.0 + 270.0 * clampf(0.09 + rpm * 0.80, 0.0, 1.0))
	if slip > 3.0 and absf(v) > 3.0:
		if skid == null:
			skid = AudioStreamPlayer3D.new()
			skid.stream = G.looped(G.stream("skid"))
			skid.unit_size = 5
			add_child(skid)
		if not skid.playing:
			skid.play()
		skid.volume_db = linear_to_db(clampf((slip - 3.0) * 0.14, 0.01, 0.6))
		if randf() < 0.2:
			G.fx.emit("puff", wheels[2].n.global_position, Vector3.UP)
	elif skid and skid.playing:
		skid.stop()
func _process(dt: float) -> void:
	wheel_node.transform = Transform3D(Basis(ax, -wheel_a), wc)
	if door and (door_t > 0.0 or door.rotation.y != 0.0):
		door_t -= dt
		door.rotation.y = move_toward(door.rotation.y, -1.05 if door_t > 0.45 else 0.0, dt * 3.4)
	if driver is Player:
		seat_player(driver)
	if police:
		if siren_on != (siren_snd != null):
			if siren_on:
				siren_snd = AudioStreamPlayer3D.new()
				siren_snd.stream = G.looped(G.stream("siren"))
				siren_snd.unit_size = 9
				siren_snd.volume_db = -9
				add_child(siren_snd)
				siren_snd.play()
			else:
				siren_snd.queue_free()
				siren_snd = null
				RenderingServer.global_shader_parameter_set("g_siren", Vector4.ZERO)
				for k in ["LightRed", "LightBlue"]:
					if lights.has_meta(k):
						lights.get_meta(k).set_shader_parameter("glow", 0.12)
		if siren_on:
			siren_t += dt
			var r := fmod(siren_t, 0.7) < 0.35
			for k in ["LightRed", "LightBlue"]:
				if lights.has_meta(k):
					lights.get_meta(k).set_shader_parameter("glow", 6.0 if (k == "LightRed") == r else 0.1)
		if siren_on:
			var p := to_global(Vector3(-0.2, hi.y + (0.5 if not driver is Player else 5.0), 0))
			RenderingServer.global_shader_parameter_set("g_siren", Vector4(p.x, p.y, p.z, 26.0 if fmod(siren_t, 0.7) < 0.35 else -30.0))

func run_over(v: float) -> void:
	var sp := linear_velocity.length()
	if sp < 2.6:
		return
	for n in G.world.people:
		if police and not driver is Player or n.team == "cop" and n.ride == null and not driver is Player:
			continue
		if n.kind == "driver" and not driver is Player:  # their own wreck rolling on doesn't end the chase
			continue
		if n.ride == self or n.body.ragged or run_gap.get(n, -9.0) > G.now - 0.8:
			continue
		var l := to_local(n.global_position)
		if absf(l.z) > hi.z + 0.25 or l.x > hi.x + 0.3 or l.x < lo.x - 0.3 or absf(l.y) > 1.6:
			continue
		run_gap[n] = G.now
		var d := linear_velocity.normalized()
		n.hit({"p": n.global_position + Vector3.UP * 0.7 - d * 0.2, "seg": [0, 9, 11].pick_random(), "bone": "Hips", "d": (d + Vector3.UP * 0.35).normalized(), "dmg": sp * sp * 1.15, "melee": true, "car": true, "heavy": true, "mine": driver is Player, "force": sp * 26.0})
		linear_velocity *= 0.95
		G.play("crash", n.global_position, 0.6, 1.2)
		if driver is Player:
			for h in [driver.L, driver.R]:
				h.buzz(1.0, 0.15)
func crash(o: Node) -> void:
	var dv := (linear_velocity - last_v).length()
	if o is Car and (o as Car).roam and last_v.length() > 2.0:
		G.game.patrol.bumped(o, self)
	if o is Car and (o as Car).freeze and last_v.length() > 2.0:
		o.wake()
		o.apply_central_impulse(last_v * mass * 0.35)
	if dv < 2.0:
		return
	G.play("crash", global_position, clampf(dv * 0.12, 0.2, 1.3), 1.0, 9.0, 0.15)
	if dv > 3:
		damaged(dv * dv * (0.6 if police else 1.3), global_position)  # push bars
	if o is Car and dv > 2.5:
		(o as Car).damaged(dv * 11.0, global_position)
	if driver is Player:
		for h in [driver.L, driver.R]:
			h.buzz(clampf(dv * 0.15, 0.3, 1), 0.2)
	if driver is Player and dv > 7.0:
		driver.damage((dv - 7.0) * 4.0, global_position + last_v)
	for i in 3:
		G.fx.emit("spark", global_position + global_basis.x * signf(speed()) * 2.1 + Vector3.UP * 0.6, -last_v)
func damaged(d: float, _at: Vector3) -> void:
	if dead:
		return
	if roam and G.game.patrol:
		G.game.patrol.bumped(self, null)
	full = maxf(full, hp)
	hp = maxf(hp - d, floor_hp)
	if hp <= 0.0 and stall:
		dead = true
		var who = driver
		driver = null
		brake = 1.0
		seat_crew("")
		G.play("crash", global_position, 0.9, 0.7, 9.0)
		G.fx.emit("boomsmoke", to_global(Vector3(hi.x - 0.7, wc.y + 0.1, 0)), Vector3.UP, 2.0)
		G.game.car_down(self, who)
		return
	if hp <= 0.0:
		seat_crew("")
		dead = true
		var ai = driver
		if driver is Player:
			var P: Player = driver
			leave()
			P.damage(45, global_position)
		driver = null
		siren_on = false
		wake()
		G.fx.explode(global_position + Vector3.UP * 0.6, 6.5, 190)
		apply_central_impulse(Vector3.UP * mass * 4.5)
		apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * mass * 1.6)
		for mi in find_children("*", "MeshInstance3D", true, false):  # burnt out: charred skin, no glass
			for c in mi.mesh.get_surface_count():
				var sn: String = (mi.mesh as ArrayMesh).surface_get_name(c)
				mi.set_surface_override_material(c, MT.get_mat("Burnt", true) if sn != "CarGlass" else MT.get_mat("Nothing"))
		G.game.car_down(self, ai)
