class_name Car
extends RigidBody3D
const MT := preload("res://scripts/paint.gd")
# A drivable car: ray suspension, tyres that can slide, a steering wheel you turn with your hands, engine sound, siren, damage.
var kind := "SedanRed"
var police := false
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

func setup(k: String) -> Car:
	kind = k
	police = k in ["Police", "Swat"]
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
	var back := lo.x + 0.15 if van or k == "Wagon" else seat_at.x - 1.35 if not k in ["Pickup", "SedanRed"] else seat_at.x - 0.55
	var front := wc.x + (0.35 if not van else 0.45)
	top.size = Vector3(front - back, float(M.roof) - belt, wide * (1.65 if not van else 1.9))
	shape(top, Vector3((front + back) * 0.5, (float(M.roof) + belt) * 0.5, 0))
	mass = {"Swat": 4200.0, "Ambulance": 2400.0, "Van": 1900.0, "Pickup": 1600.0}.get(k, 1300.0)
	hp = {"Swat": 1500.0, "Van": 560.0, "Ambulance": 620.0}.get(k, 420.0)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.05, 0.36 if not van else 0.45, 0)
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
	dash = Label3D.new()
	dash.pixel_size = 0.0007
	dash.font_size = 40
	dash.modulate = Color(0.6, 0.95, 1)
	dash.position = wc + Vector3(0.10, 0.20, 0)
	dash.rotation = Vector3(-0.35, -PI / 2, 0)
	dash.visible = false
	add_child(dash)
	return self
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
	dash.visible = true
	add_collision_exception_with(P)
	P.turn(0)
	for h in [P.L, P.R]:
		h.climb_on = false
		if h.item is Item:
			h.item.add_collision_exception_with(self)
	for i in 3:
		var a := AudioStreamPlayer3D.new()
		a.stream = G.looped(G.stream(["eng_lo", "eng_mid", "eng_hi"][i]))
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

func drive_ai(dt: float) -> void:
	if route.is_empty():
		return
	var t: Vector3 = route[ri]
	var l := to_local(t)
	if Vector2(l.x, l.z).length() < 9.0:
		ri = (ri + 1) % route.size()
	var an := atan2(l.z, l.x)
	wheel_a = lerpf(wheel_a, clampf(an * 3.2, -2.3, 2.3), 1.0 - exp(-7.0 * dt))
	var want := pace if absf(an) < 0.3 else 8.5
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
	stuck_t = stuck_t + dt if absf(speed()) < 0.8 else 0.0
	if stuck_t > 1.2:
		stuck_t = 0.0
		back_t = 2.0
		dodge = -dodge

func _physics_process(dt: float) -> void:
	last_v = linear_velocity
	if freeze:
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
	var v := speed()
	var up := global_basis.y
	reversing = brake > 0.1 and v < 1.0 and driver != null
	var top := 27.0
	var power := (9.5 if police else 8.6 if kind == "SedanBlack" else 7.0 if van else 7.8) * mass * throttle * clampf(1.0 - v / top, 0.0, 1.0)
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
	if hp < 130 and not dead or stall and (dead or hp < 360):
		smoke_t -= dt
		if smoke_t < 0:
			smoke_t = 0.25
			G.fx.emit("boomsmoke" if hp < 50 else "puff", to_global(Vector3(hi.x - 0.7, wc.y + 0.1, 0)), Vector3.UP, 1.4)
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

func sound(_dt: float, slip: float, v: float) -> void:
	if driver is Player and eng.size() == 3:
		for i in 3:
			var c := [0.05, 0.42, 0.85][i] as float
			var a := clampf(1.0 - absf(rpm - c) / 0.44, 0.0, 1.0)
			(eng[i] as AudioStreamPlayer3D).volume_db = linear_to_db(maxf(0.0005, a * (0.5 + throttle * 0.4)))
			eng[i].pitch_scale = clampf((0.75 + rpm * 0.9) / (0.75 + c * 0.9), 0.5, 2.0) * lerpf(0.6, 1.0, G.slow)
		dash.text = "%d km/h" % int(absf(v) * 3.6)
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
	if o is Car and (o as Car).freeze and last_v.length() > 2.0:
		o.wake()
		o.apply_central_impulse(last_v * mass * 0.35)
	if dv < 2.0:
		return
	G.play("crash", global_position, clampf(dv * 0.12, 0.2, 1.3), 1.0, 9.0, 0.15)
	if dv > 3:
		damaged(dv * dv * 1.3, global_position)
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
