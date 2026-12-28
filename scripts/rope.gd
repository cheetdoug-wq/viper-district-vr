extends Node3D
# The fast rope under the helicopter: officers slide down it, and so do you. Hold it and go, triggers brake.
const MT := preload("res://scripts/paint.gd")
const SEG := 22
var heli
var foot := Vector3.INF  # where the end lies
var floor_y := 0.0
var fall := 0.0  # 0 rolled up .. 1 on the ground
var gone := false
var mm: MultiMesh
var rider = null  # Player on the rope
var hands: Array = []
var feet := Vector3.ZERO
var off := Vector3.ZERO
var v := 0.0
var in_t := 0.0
var swung := false
var off_to := Vector3.ZERO
var men: Array = []  # [npc, y, speed]
var hiss: AudioStreamPlayer3D
var sway := Vector3.ZERO

func setup(h, ground: float) -> Node3D:
	heli = h
	floor_y = ground
	top_level = true
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var c := CylinderMesh.new()
	c.top_radius = 0.019
	c.bottom_radius = 0.019
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	c.material = MT.get_mat("RopeGreen")
	mm.mesh = c
	mm.instance_count = SEG + 4
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	add_child(i)
	hiss = AudioStreamPlayer3D.new()
	hiss.stream = G.looped(G.stream("rope"))
	hiss.unit_size = 4.0
	hiss.volume_db = -60.0
	add_child(hiss)
	return self
func top() -> Vector3:
	return heli.to_global(heli.ROPE_AT)
func low() -> float:
	return lerpf(top().y - 0.6, floor_y + 0.03, fall * fall)
# the rope at a height
func at(y: float) -> Vector3:
	var a := top()
	var s := clampf((a.y - y) / maxf(0.1, a.y - floor_y), 0.0, 1.0)
	return Vector3(lerpf(a.x, foot.x, s), y, lerpf(a.z, foot.z, s)) + sway * sin(s * PI)
func ready_() -> bool:
	return fall >= 1.0 and not gone
func busy() -> bool:
	return not gone and (rider != null or men.size() > 0)
func near(p: Vector3) -> bool:
	return ready_() and p.y > floor_y + 0.2 and p.distance_to(at(p.y)) < 0.30

func send(kind: String, post: int) -> void:
	var n: NPC = G.world.spawn_npc(kind, at(top().y - 1.9), heli.yaw + PI / 2)
	n.post = post
	n.on_rope = self
	if n.gun_vis:
		n.gun_vis.visible = false
	n.state = "alert"
	men.append([n, top().y - 1.9, 0.6])
	G.play("rope_grab", top(), 0.8)

func mount(P: Player, h = null) -> void:
	if rider or not ready_():
		return
	var y := P.head_yaw()
	var eye := P.eye()
	if P.car:
		P.car.rider = null
		P.car = null
	P.origin.global_transform = Transform3D(Basis(Vector3.UP, y - atan2(-(-P.cam.transform.basis.z).x, -(-P.cam.transform.basis.z).z)), P.origin.global_position)
	P.origin.global_position += eye - P.eye()
	rider = P
	swung = false
	P.line = self
	P.velocity = Vector3.ZERO
	feet = P.global_position
	feet.y = eye.y - clampf(P.cam.position.y + P.origin.position.y, 1.1, 2.0)
	# hang beside the rope, never on the side of the cabin
	var out_: Vector3 = heli.global_basis.z
	out_.y = 0.0
	out_ = out_.normalized()
	off = -(Basis(Vector3.UP, y) * Vector3(0, 0, -0.30))
	if off.dot(out_) < 0.0:
		off -= out_ * off.dot(out_)
		off = off.normalized() * 0.30 if off.length() > 0.05 else heli.global_basis.x * 0.30
	v = 0.0
	in_t = 0.0
	if h:
		hold(h)
	G.play("rope_grab", eye, 1.0)
	G.game.event("rope")
	if not hiss.playing:
		hiss.play()
func hold(h) -> void:
	hands.append(h)
	h.climb_on = true
	h.anchor = at(h.palm_goal().origin.y)
	h.buzz(0.7, 0.06)
	G.play("rope_grab", h.anchor, 0.7)
# called instead of walking while you are on it
func slide(P: Player, dt: float) -> void:
	in_t = minf(1.0, in_t + dt * 3.0)
	hands = hands.filter(func(q): return q.climb_on)
	if not swung and P.eye().y < heli.pos.y - 0.3:  # clear of the skids: swing round so it hangs in front of you
		swung = true
		off_to = -(Basis(Vector3.UP, P.head_yaw()) * Vector3(0, 0, -0.32))
	if swung:
		off = off.lerp(off_to, 1.0 - exp(-2.2 * dt))
	var left := feet.y - floor_y
	var br := maxf(P.L.trig, P.R.trig)
	var want := lerpf(5.6 if hands.size() else 6.6, 1.0, br) * clampf(left / 2.4, 0.42, 1.0)
	v = move_toward(v, want, dt * (9.0 if want > v else 14.0))
	feet.y -= v * dt * smoothstep(0.15, 0.8, in_t)
	var r := at(feet.y + 1.4)
	var to := Vector3(r.x + off.x, feet.y, r.z + off.z)
	var e := P.eye()
	var k := 1.0 - exp(-7.0 * dt)
	var fx := lerpf(e.x, to.x, k)
	var fz := lerpf(e.z, to.z, k)
	# the head goes where the rope takes it; the body hangs under it
	var o := P.origin.global_position
	P.global_position = Vector3(fx, feet.y, fz)
	P.origin.global_position = Vector3(o.x + fx - e.x, feet.y - P.duck + float(G.opts.height), o.z + fz - e.z)
	P.velocity = Vector3.ZERO
	P.air_t = 0.0
	P.speed_v = v * 0.5
	for h in hands:
		h.anchor = at(clampf(h.palm_goal().origin.y, floor_y + 0.1, top().y - 0.1))
		if randf() < dt * 30.0:
			h.buzz(0.15 + v * 0.05, 0.02)
	hiss.global_position = r
	hiss.volume_db = linear_to_db(clampf(v * 0.13, 0.001, 0.8))
	hiss.pitch_scale = clampf(0.6 + v * 0.09, 0.5, 1.4)
	if left < 0.04:
		land(P)
func land(P: Player) -> void:
	rider = null
	P.line = null
	P.col.disabled = false
	for h in hands:
		h.climb_on = false
	hands.clear()
	var s: Vector3 = G.world.near_spot(Vector3(feet.x, floor_y, feet.z), 0.5)
	var e := P.eye()
	if Vector2(s.x - e.x, s.z - e.z).length() < 1.6:
		P.teleport(Vector3(e.x, s.y + 0.03, e.z) if G.world.cell(Vector3(e.x, s.y, e.z), s.y) >= 0 else s + Vector3.UP * 0.03, P.head_yaw())
	else:
		P.teleport(s + Vector3.UP * 0.03, P.head_yaw())
	P.velocity = Vector3.ZERO
	hiss.stop()
	G.play("thud", feet, 0.7)
	for h in [P.L, P.R]:
		h.buzz(0.8, 0.08)
	G.game.roped()
func let_fall() -> void:
	gone = true
	G.play("rope_drop", Vector3(foot.x, floor_y, foot.z), 0.8)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(heli):
		queue_free()
		return
	var a := top()
	if foot == Vector3.INF:
		foot = Vector3(a.x, 0, a.z)
	foot = foot.lerp(Vector3(a.x, 0, a.z), 1.0 - exp(-1.6 * dt))
	sway = Vector3(sin(G.now * 1.7) * 0.10, 0, cos(G.now * 1.3) * 0.08) * (0.4 if rider else 1.0)
	if not gone:
		fall = minf(1.0, fall + dt / 0.9)
	var i := 0
	for q in men.duplicate():
		var n = q[0]
		if not is_instance_valid(n) or not n.alive or n.on_rope == null:
			men.erase(q)
			continue
		q[2] = move_toward(q[2], 5.2 if q[1] - floor_y > 1.8 else 2.4, dt * 8.0)
		q[1] -= q[2] * dt
		var r := at(q[1] + 1.4)
		n.global_position = Vector3(r.x, q[1], r.z) - n.fwd() * 0.36
		n.yaw += dt * 0.25
		if q[1] <= floor_y + 0.03:
			men.erase(q)
			n.on_rope = null
			n.global_position = G.world.near_spot(Vector3(r.x, floor_y, r.z), 0.6)
			if n.gun_vis:
				n.gun_vis.visible = true
			G.play("thud", n.global_position, 0.5, 1.1)
			n.home = n.global_position
			n.go(G.world.near_spot(n.global_position + Vector3(cos(n.post * 2.1), 0, sin(n.post * 2.1)) * 3.0, 0.8), 4.0)
			n.radio("moving" if n.post % 2 else "clear", 3.0)
	draw()
	if gone:
		fall -= dt * 0.8
		if fall <= 0.0:
			queue_free()
func draw() -> void:
	var a := top()
	var y1 := low()
	var pts := PackedVector3Array()
	for i in SEG + 1:
		var y := lerpf(a.y, y1, float(i) / SEG)
		if gone:  # cut loose: it drops past the hook
			y = lerpf(floor_y + 0.03, y, clampf(fall, 0.0, 1.0))
		pts.append(at(y))
	var c := pts[SEG]
	for i in 4:  # what is left over lies on the ground
		pts.append(c + Vector3(cos(i * 1.4) * 0.22 * (i + 1) * 0.6, 0.0, sin(i * 1.4) * 0.22 * (i + 1) * 0.6) * (1.0 if fall >= 1.0 or gone else 0.05))
	for i in SEG + 4:
		var p := pts[i]
		var d := pts[i + 1] - p
		var l := maxf(d.length(), 0.001)
		var u := d / l
		var x := (Vector3.RIGHT if absf(u.x) < 0.9 else Vector3.UP).cross(u).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, u * l * 1.02, x.cross(u)), (p + pts[i + 1]) * 0.5))
