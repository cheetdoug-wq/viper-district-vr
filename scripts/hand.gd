class_name Hand
extends Node3D
const MT := preload("res://scripts/paint.gd")
const Gear := preload("res://scripts/gear.gd")
# One VR hand. Empty hands are solid; holding ones stick to what they hold. Palm frame: -Z where you point, +Y up, +X right.
var side := 1  # 0 left, 1 right
var P: Player
var grip_node: Node3D  # controller poses
var aim_node: Node3D
var other: Hand
# inputs (filled from the controller, or by the tests)
var trig := 0.0
var squeeze := 0.0
var stick := Vector2.ZERO
var btn := {"a": false, "b": false, "stick": false, "menu": false}
var was := {"a": false, "b": false, "stick": false, "menu": false}
var prev := {"a": false, "b": false, "stick": false, "menu": false}
var sim := false
var item = null  # Item, or null
var part := ""
var on_item := Transform3D()  # palm in item space
var limb: RigidBody3D  # ragdoll part
var limb_at := Vector3.ZERO
var npc = null  # living person held
var door = null
var wheel = null
var climb_on := false
var anchor := Vector3.ZERO
var pulling: Item
var body: RigidBody3D
var closed := false
var trig_on := false
var slide_start := 0.0
var hist: Array = []
var ring: MeshInstance3D
var aim_item: Item
var look_t := 0
var punch_gap := 0.0
var fingers: Array = []
var pose := "open"
var cuff_t := 0.0
var ui_on := false
var near_slot := -1
var K := Transform3D()  # palm frame -> hand bone
var solid_wait := 0.0

func setup(p: Player, s: int) -> void:
	P = p
	side = s
	body = RigidBody3D.new()
	body.gravity_scale = 0
	body.mass = 1.6
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 8 | 32 | 64 | 128
	body.continuous_cd = true
	body.can_sleep = false
	body.linear_damp = 0
	body.angular_damp = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.055, 0.09, 0.13)
	cs.shape = b
	cs.position = Vector3(0, 0, -0.02)
	body.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	body.physics_material_override = pm
	body.set_meta("hand", self)
	G.game.add_child(body)
	ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.032, 0.032)
	ring.mesh = q
	var m := MT.glow(Color(0.45, 0.9, 1.0, 0.85), load("res://scripts/fx.gd").blob_tex("ring", 64), true)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ring.material_override = m
	ring.visible = false
	ring.top_level = true
	add_child(ring)
	Body.prepare()
	var gb := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
	var gun_in_palm := Transform3D(gb, -(gb * Vector3(-0.0368, -0.0276, -0.0152)))  # where the open hand sits on the controller
	var R := Body.rest
	var sk: Transform3D = R.RightHand.affine_inverse() * R.Socket_RightHand
	K = gun_in_palm * sk.affine_inverse()
	if side == 0:  # mirror the right hand
		var fr := frame("RightHand")
		var fl := frame("LeftHand")
		var w = K.basis * R.RightHand.basis.inverse() * fr
		w = Basis(mir(w.x), mir(w.y), mir(w.z))
		w = Basis(w.x, w.y, w.x.cross(w.y))
		K = Transform3D(w * fl.inverse() * R.LeftHand.basis, mir(K.origin))
	for i in 15:
		fingers.append(null)
static func mir(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)
# finger direction, palm side, across (rest pose)
static func frame(h: String) -> Basis:
	var R := Body.rest
	var f: Vector3 = (R[h + "Middle1"].origin - R[h].origin).normalized()
	var a: Vector3 = R[h + "Index1"].origin - R[h + "Pinky1"].origin
	var n := (a.cross(f) if h == "LeftHand" else f.cross(a)).normalized()
	return Basis(f, n, f.cross(n))

# ---- poses
func palm_goal() -> Transform3D:
	var b := aim_node.global_basis.orthonormalized() * Basis(Vector3.UP, deg_to_rad(-G.opts.gun_yaw * side)) * Basis(Vector3.RIGHT, deg_to_rad(G.opts.gun_angle))
	return Transform3D(b, grip_node.global_position + b * Vector3(0, G.opts.hand_u * 0.01, -G.opts.hand_f * 0.01))
func palm_now() -> Transform3D:
	if item and is_instance_valid(item):
		var t: Transform3D = item.global_transform * on_item
		if part == "insert":  # the hand stays on the magazine while it slides up the well
			return (item as Gun).mag_xf() * (item as Gun).ins_grip
		if part == "mag":
			t = (item as Gun).mag_xf() * Transform3D(on_item.basis, on_item.origin - (item as Gun).mag_home)
		if part in ["slide", "mag"] or (part == "fore" and side == 1):
			t.basis = palm_goal().basis
		return t
	if limb and is_instance_valid(limb):
		return Transform3D(palm_goal().basis, limb.to_global(limb_at))
	if climb_on:
		return Transform3D(palm_goal().basis, anchor)
	if wheel:
		return wheel.hand_xf(self)
	if door:
		return Transform3D(palm_goal().basis, door.handle_at(self))
	if solid_wait > 0.0:
		return palm_goal()
	return body.global_transform
# where the hand bone goes
static func xf_of(d: Dictionary) -> Transform3D:
	return Transform3D(Basis(Quaternion(d.q[0], d.q[1], d.q[2], d.q[3]).normalized()), Vector3(d.p[0], d.p[1], d.p[2]))
# the fitted hold for this hand on this gun, or empty
func hold_of() -> Dictionary:
	if item and is_instance_valid(item):  # a magazine, loose or in the gun, a shell or a speedloader
		var mk: String = item.id if item is Gun and part in ["mag", "insert"] or item is Item and item.kind == "mag" else item.ammo_mesh() if item is Item and item.kind in ["shell", "loader"] else ""
		if mk != "":
			return mag_hold(mk, side)
	if not (item is Gun) or not part in ["grip", "fore"]:
		return {}
	var g: Dictionary = G.clips.grips.get(item.id, {})
	var m := "m" if (part == "grip") != (side == 1) else ""  # the other way round for left-handers
	var k := m + ("rh" if part == "grip" else "lh")
	if part == "fore" and on_grip():
		g = G.clips.grips[item.fit.under]
	if not g.has(k):
		return {}
	return {"xf": xf_of(g[k]), "f": g[m + ("rf" if part == "grip" else "lf")]}
static func mag_hold(id: String, sd: int) -> Dictionary:
	var g: Dictionary = G.clips.grips.get(id, {})
	var m := "m" if sd == 1 else ""
	return {"xf": xf_of(g[m + "mg"]), "f": g[m + "mgf"]} if g.has(m + "mg") else {}
# where the palm goes on a magazine, as a point in the magazine's own space
func mag_palm(id: String) -> Vector3:
	var q := mag_hold(id, side)
	return (q.xf * K.affine_inverse()).origin if q.size() else Vector3.INF
func on_grip() -> bool:
	return item.grip_on and on_item.origin.distance_to(item.D.under - Vector3(0, 0.043, 0)) < 0.004
func bone_goal() -> Transform3D:
	var q := hold_of()
	if q.size():
		var t: Transform3D = q.xf
		if item is Gun and part in ["mag", "insert"]:
			var gn: Gun = item
			if gn.D.has("grip_mag"):  # the grip swallows most of it: the hand slides down to the floor plate
				var out_: float = gn.pull_x if part == "mag" else (1.0 - gn.ins_s) * float(gn.meta.travel)
				t.origin -= Gun.vv(gn.meta.dir) * clampf(0.052 - out_, 0.0, 0.038)
			return gn.mag_xf() * t
		if part == "fore":
			if on_grip():
				t.origin += item.D.under
			elif item.D.has("run"):
				t.origin.x += on_item.origin.x - item.D.fore.x
		return item.global_transform * t
	var o := palm_now() * K
	if reach_k > 0.0 and reach_gun and is_instance_valid(reach_gun) and reach_gun.slot:
		o = o.orthonormalized().interpolate_with(reach_gun.global_transform * xf_of(G.clips.grips[reach_gun.id]["rh" if side == 1 else "mrh"]), reach_k)
	return o
# an empty hand closes round the grip in the holster before you squeeze
var reach_gun: Gun
var reach_k := 0.0
func reach(dt: float) -> void:
	var k := 0.0
	if empty() and not P.car and not closed:
		var p := palm_goal()
		for s in P.slots:
			if s.t == "hip" and is_instance_valid(s.item) and s.item is Gun and s.item.is_inside_tree():
				var d: float = P.slot_grip(s).distance_to(p.origin)
				var v := smoothstep(0.13, 0.05, d) * smoothstep(-0.1, 0.5, (s.item as Gun).global_basis.x.normalized().dot(-p.basis.z))
				if v > k:
					k = v
					reach_gun = s.item
	elif item and item == reach_gun:
		reach_k = 0.0
		return
	reach_k = lerpf(reach_k, k, 1.0 - exp(-18.0 * dt))
	if reach_k < 0.01:
		reach_k = 0.0
func buzz(a: float, t: float) -> void:
	if grip_node is XRController3D and not sim:
		grip_node.trigger_haptic_pulse("haptic", 0.0, clampf(a, 0, 1), t, 0.0)
func pressed(b: String) -> bool:
	return btn[b] and not was[b]
func empty() -> bool:
	return item == null and limb == null and npc == null and door == null and wheel == null and not climb_on
func throw_vel() -> Vector3:
	if hist.size() < 3:
		return P.platform_vel()
	var a: Array = hist[0]
	var b: Array = hist[-1]
	var v: Vector3 = (b[0] - a[0]) / maxf(0.001, b[2] - a[2])
	return v * (1.25 if v.length() > 1.5 else 1.0) + P.platform_vel()
func throw_spin() -> Vector3:
	if hist.size() < 3:
		return Vector3.ZERO
	var a: Array = hist[0]
	var b: Array = hist[-1]
	var q: Quaternion = (b[1] as Quaternion) * (a[1] as Quaternion).inverse()
	if q.w < 0:
		q = -q
	return q.get_axis() * minf(q.get_angle() / maxf(0.001, b[2] - a[2]), 18.0) if q.get_angle() > 0.01 else Vector3.ZERO

func read() -> void:
	was = prev
	if not sim and grip_node is XRController3D:
		var c: XRController3D = grip_node
		trig = c.get_float("trigger")
		squeeze = c.get_float("grip")
		stick = c.get_vector2("primary")
		btn = {"a": c.is_button_pressed("ax_button"), "b": c.is_button_pressed("by_button"), "stick": c.is_button_pressed("primary_click"), "menu": c.is_button_pressed("menu_button")}
	prev = btn.duplicate()

var at_ammo := false
func tick(dt: float) -> void:
	var g := palm_goal()
	hist.append([P.origin.global_transform.affine_inverse() * g.origin, g.basis.get_rotation_quaternion(), G.now / G.slow])
	if hist.size() > 6:
		hist.pop_front()
	for i in hist.size():
		if i == 0:
			pass
	if not closed and empty() and P.alive:  # a nudge when your hand is on the ammo you can't see
		var sl := P.slot_at(g.origin)
		var on_ammo: bool = sl.size() > 0 and sl[0].t == "belt"
		if on_ammo and not at_ammo:
			buzz(0.35, 0.03)
		at_ammo = on_ammo
	var on := squeeze > (0.35 if closed else 0.6)
	if on and not closed:
		closed = true
		if G.opts.grip_toggle and not empty():
			release()
		else:
			try_grab()
	elif not on and closed:
		closed = false
		pulling = null
		if not G.opts.grip_toggle or not (item is Gun and part == "grip"):
			release()
	var t_on := trig > (0.3 if trig_on else 0.55)
	if t_on != trig_on:
		trig_on = t_on
		if item and is_instance_valid(item) and not ui_on:
			item.trigger(self, t_on)
	if item and not is_instance_valid(item):
		item = null
		part = ""
	if limb and not is_instance_valid(limb):
		limb = null
	if npc and (not is_instance_valid(npc) or npc.held_by != self):
		npc = null
	for k in [["a", 0], ["b", 1]]:
		if pressed(k[0]) and item is Item:
			item.button(self, k[1])
	drive(dt)
	punch_gap -= dt
	solid_wait -= dt
	reach(dt)
	if limb:
		drag_limb(dt)
	if npc:
		if trig_on and trig > 0.9:
			pass
	if pulling:
		pull(dt)
	if closed and empty() and not pulling:
		cuffing(dt)
	else:
		cuff_t = 0.0
	look_t = (look_t + 1) % 4
	if look_t == side * 2:
		look_around()

func drive(dt: float) -> void:
	var g := palm_goal()
	var free := empty() and solid_wait <= 0.0 and P.car == null
	body.collision_layer = 4 if free else 0
	body.collision_mask = (1 | 2 | 8 | 32 | 64 | 128) if free else 0
	if not free or P.car:
		body.global_transform = g
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		if not free:
			return
	var dp := g.origin - body.global_position
	if dp.length() > 0.7:
		body.global_transform = g
		body.linear_velocity = Vector3.ZERO
		return
	body.linear_velocity = (dp / dt * 0.95).limit_length(18.0) + P.platform_vel()
	var q := (g.basis * body.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if q.w < 0:
		q = -q
	body.angular_velocity = (q.get_axis() * q.get_angle() / dt * 0.9).limit_length(30.0) if q.get_angle() > 0.001 else Vector3.ZERO
	# fists and shoves
	var v := throw_vel() - P.platform_vel()
	var sp := v.length() / 1.25
	if sp > 2.3 and punch_gap <= 0.0:
		for n in G.world.people:
			if n.global_position.distance_squared_to(g.origin) > 4.5:
				continue
			var h: Dictionary = n.body.ray(body.global_position, body.global_position + v.normalized() * 0.10, 0.07)
			if h.is_empty():
				continue
			if n.cuffable() and not n.body.ragged and sp < 4.5:
				continue  # reaching out to cuff someone is not a punch
			punch_gap = 0.3
			var fist := squeeze > 0.5
			buzz(0.9, 0.07)
			G.play("hit", h.p, 0.9)
			n.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": v.normalized(), "dmg": (7.0 if fist else 2.0) * sp * 0.6 * (1.7 if h.seg in [1, 2] and fist else 1.0), "melee": true, "fist": true, "stun": sp > 3.4, "heavy": not fist and sp > 3.2 or sp > 5.5, "mine": true})
			return
		for t in G.world.targets:
			if t.touch(g.origin, sp):
				punch_gap = 0.3
				buzz(0.7, 0.05)
				return

# ---- grabbing
func best_offer(p: Transform3D, reach := 0.15) -> Array:
	var b := [reach, null, "", Transform3D()]
	for it in G.world.items_near(p.origin, 0.9):
		if it == item or (it.slot != null) or it.is_queued_for_deletion() or it.freeze and it.slot == null and not it.free_home:
			continue
		if it.held() and it.main() != null and it.main().P != P:
			continue
		var o: Array = it.offer(p, self)
		var d: float = o[0] - (0.02 if it is Gun else 0.0)
		if d < b[0]:
			b = [d, it, o[1], o[2]]
	return b
func try_grab() -> void:
	for b in G.game.bombs:  # cutting a charge beats picking up whatever lies next to it
		if palm_goal().origin.distance_to(b.global_position + Vector3.UP * 0.1) < 0.33:
			return
	if not empty():
		return
	var p := palm_goal()
	if Gear.has("head", "H_Nvg") and p.origin.distance_to(P.eye() + P.cam.global_basis * Vector3(0, 0.07, -0.09)) < 0.15:
		G.world.see_dark(not G.world.dark_eyes)
		buzz(0.6, 0.05)
		G.play("magt", p.origin, 0.5, 1.4)
		return
	if P.line:
		if P.line.near(p.origin):
			P.line.hold(self)
		return
	if P.car:
		if P.car.grab(self):
			return
	var o := best_offer(p)
	var s := P.slot_at(p.origin)
	var first: bool = s.size() > 0 and o[1] != null and o[0] > 0.06 and not (o[1] as Item).held()
	if s.size() and o[1] is Gun and (o[1] as Gun).held() and s[0].t == "belt":  # the gun in your other hand is close to the belt: take what you reach for
		first = s[1] < o[0] + (0.08 if (o[1] as Gun).mag_n <= 0 else 0.03) and not (o[1] as Gun).is_open or (o[1] as Gun).is_open and o[2] == "shut"
	if o[1] == null or first:
		if s.size() and P.take_from(s[0], self):
			return
	if o[1]:
		take(o[1], o[2], o[3])
		return
	if G.game.patrol and G.game.patrol.grab(self, p.origin):
		return
	# people
	for n in G.world.people:
		if n.global_position.distance_squared_to(p.origin) > 6.0:
			continue
		if n.body.ragged:
			var bl: RigidBody3D = null
			var bd := 0.24
			for r in Body.RAG:
				if not n.body.rag.has(r[0]):
					continue
				var rb: RigidBody3D = n.body.rag[r[0]]
				var e: Vector3 = n.body.at(r[1])
				var q := Geometry3D.get_closest_point_to_segment(p.origin, rb.global_position, e)
				var d = q.distance_to(p.origin) - r[2]
				if d < bd:
					bd = d
					bl = rb
					limb_at = rb.to_local(q)
			if bl:
				limb = bl
				n.touched = true
				buzz(0.6, 0.05)
				G.play("grab", p.origin, 0.8)
				return
		elif n.alive and n.cuffable():
			if n.body.nearest(p.origin, 0.25).size():
				return  # held grip arrests
		elif n.alive and n.body.nearest(p.origin, 0.13).size():
			npc = n
			n.seize(self)
			buzz(0.8, 0.08)
			G.play("grab", p.origin, 1.0)
			return
	for c in G.world.cars:
		if c.near_door(p.origin):
			c.enter(P)
			buzz(0.7, 0.1)
			return
	for d in G.world.doors:
		if d.can_hold(p.origin):
			door = d
			d.hold(self)
			buzz(0.5, 0.04)
			return
	for u in G.world.usables:
		if u.global_position.distance_to(p.origin) < u.get_meta("r", 0.2):
			u.get_meta("use").call(self)
			return
	if try_climb(p.origin):
		return
	if G.opts.pull and aim_item and is_instance_valid(aim_item):
		pulling = aim_item
		pulling.freeze = false
		pulling.sleeping = false
		buzz(0.4, 0.05)
		G.play("whoosh", p.origin, 0.4, 1.4)
func take(it: Item, pt := "grip", xf = null) -> void:
	if item:
		return
	if xf == null:
		var o := it.offer(palm_goal(), self)
		xf = o[3 - 1] if o.size() > 2 else Transform3D()
		pt = o[1]
	item = it
	part = pt
	on_item = xf
	pulling = null
	ring.visible = false
	it.grabbed(self, pt)
	if item == it:
		buzz(0.45, 0.04)
		if not (it is Gun):
			G.play("grab", it.global_position, 0.6)
	P.torso_t = 0.0
func release() -> void:
	solid_wait = 0.25
	if item and is_instance_valid(item):
		var it = item
		var pt := part
		item = null
		part = ""
		it.released(self)
		if it.hands.is_empty() and pt not in ["slide", "insert", "mag"]:
			P.try_holster(it, self)
	item = null
	part = ""
	if limb and is_instance_valid(limb):
		limb.linear_velocity = throw_vel() * 0.8
	limb = null
	if npc:
		npc.let_go(throw_vel())
		npc = null
	if door:
		door.unhold(self)
		door = null
	if wheel:
		wheel.unhold(self)
		wheel = null
	if climb_on:
		climb_on = false
		P.end_climb(throw_vel() - P.platform_vel(), anchor)
func drag_limb(dt: float) -> void:
	var at := limb.to_global(limb_at)
	var g := palm_goal().origin
	var d := g - at
	if d.length() > 1.4:
		release()
		return
	var v := (d / dt * 0.42).limit_length(7.0) + P.platform_vel()
	var r := at - limb.global_position
	var cur := limb.linear_velocity + limb.angular_velocity.cross(r)
	limb.sleeping = false
	limb.apply_impulse((v - cur) * limb.mass * 0.75, r)
	var b: Body = limb.get_meta("body")
	b.set_meta("asleep", false)
	b.set_meta("still", 0.0)
	if b.owner_npc:
		b.owner_npc.dragged = 0.5
func pull(dt: float) -> void:
	if not is_instance_valid(pulling) or pulling.held():
		pulling = null
		return
	var p := palm_goal()
	var d := p.origin - pulling.global_position
	var L := d.length()
	var o: Array = pulling.offer(p, self)
	if L < 0.28 or o[0] < 0.16:
		var it := pulling
		pulling = null
		if it.slot:
			return
	else:
		pulling.sleeping = false
		pulling.linear_velocity = pulling.linear_velocity.lerp(d / L * minf(11.0, 2.5 + L * 5.0) + Vector3.UP * 0.4 + P.platform_vel(), 1.0 - exp(-14.0 * dt))
		return
	take(best_near(p), "", null)
func best_near(p: Transform3D) -> Item:
	var o := best_offer(p, 0.45)
	return o[1] if o[1] else null
func try_climb(p: Vector3) -> bool:
	# anything with a top edge at hand height: ledges, rungs, rails, crates, car roofs
	for off in [Vector3.ZERO, -palm_goal().basis.z * 0.09, palm_goal().basis.x * (-0.07 if side == 1 else 0.07), -palm_goal().basis.y * 0.05]:
		var a: Vector3 = p + off
		var h: Dictionary = G.world.ray(a + Vector3.UP * 0.17, a - Vector3.UP * 0.13, 1 | 128 | 32)
		if h and h.normal.y > 0.7 and h.position.y > P.global_position.y + 0.45:
			anchor = p
			climb_on = true
			P.start_climb(self)
			buzz(0.7, 0.05)
			G.play("grab", p, 0.9)
			return true
	return false
func cuffing(dt: float) -> void:
	for n in G.world.people:
		if n.alive and n.cuffable() and n.global_position.distance_squared_to(palm_goal().origin) < 4.0 and n.body.nearest(palm_goal().origin, 0.28).size():
			cuff_t += dt
			buzz(0.2, 0.02)
			if cuff_t > 0.45:
				cuff_t = -1.0
				n.cuff()
				buzz(1.0, 0.15)
			return
	cuff_t = 0.0
func look_around() -> void:
	ring.visible = false
	aim_item = null
	if not empty() or P.car:
		return
	var p := palm_goal()
	var o := best_offer(p)
	var s := P.slot_at(p.origin)
	if s.size() and near_slot != s[0].i:
		buzz(0.15, 0.02)
	near_slot = s[0].i if s.size() else -1
	if o[1]:
		ring.global_position = (o[1] as Item).global_transform * (o[3] as Transform3D).origin
		ring.scale = Vector3.ONE * 0.8
		ring.visible = true
		return
	if s.size():
		if is_instance_valid(s[0].item) and s[0].item is Gun:
			ring.global_position = P.slot_grip(s[0])
			ring.scale = Vector3.ONE * 0.8
			ring.visible = true
		return
	if not G.opts.pull:
		return
	var f := -p.basis.z
	var bs := 0.0
	for it in G.world.items_near(p.origin + f * 2.2, 3.0):
		if it.held() or it.slot or it.mass > 6.0 or (it.freeze and not it.free_home):
			continue
		var d: Vector3 = it.global_position - p.origin
		var L := d.length()
		if L > 5.0 or L < 0.2:
			continue
		var c := d.dot(f) / L
		if c < 0.965:
			continue
		var sc := c * 10.0 - L * 0.05
		if sc > bs:
			bs = sc
			aim_item = it
	if aim_item and not G.world.clear(p.origin, aim_item.global_position + Vector3.UP * 0.05):
		aim_item = null
	if aim_item:
		ring.global_position = aim_item.global_position
		ring.scale = Vector3.ONE * (1.0 + aim_item.global_position.distance_to(p.origin) * 0.5)
		ring.visible = true

# ---- fingers: rest rotations blended toward a fist, a gun grip or a trigger pull
func finger_pose(sk: Skeleton3D, dt: float) -> void:
	var pre := "RightHand" if side == 1 else "LeftHand"
	var list = null
	var curl := lerpf(0.18, 1.0, clampf(squeeze, 0, 1))
	var idx := lerpf(0.15, 1.0, trig)
	var fitted := hold_of()
	if fitted.size():
		list = fitted.f
	elif item is Gun and part == "grip":
		curl = 0.80
		idx = 0.35 + 0.35 * trig
	elif item and is_instance_valid(item) and part != "insert":
		curl = clampf(1.0 - minf(item.half.x, minf(item.half.y, item.half.z)) * 7.0, 0.35, 0.95)
		idx = lerpf(curl * 0.9, 1.0, trig * 0.4)
	elif reach_k > 0.0:
		curl = lerpf(curl, 0.72, reach_k)
		idx = lerpf(idx, 0.2, reach_k)
	elif limb or npc or climb_on or wheel or door:
		curl = 0.75
		idx = 0.75
	elif pose == "point" or ui_on:
		curl = 0.9
		idx = 0.0
	var k := 1.0 - exp(-20.0 * dt)
	var i := 0
	var sg := 1.0 if side == 1 else -1.0
	for f in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		for j in 3:
			var id: int = Body.ids[pre + f + str(j + 1)]
			var q: Quaternion
			if list:
				q = Quaternion(list[i][0], list[i][1], list[i][2], list[i][3]).normalized()
				if f == "Index" and part == "grip":
					q = q * Quaternion(Vector3(0, 0, 1), sg * (trig * 0.22))
			else:
				var c := (idx if f == "Index" else curl)
				q = sk.get_bone_rest(id).basis.get_rotation_quaternion()
				if f == "Thumb":
					q = q * Quaternion(Vector3(0, 0, 1), sg * c * 0.35)
				else:
					q = q * Quaternion(Vector3(0, 0, 1), sg * c * [1.15, 1.35, 0.9][j])
			if fingers[i] == null:
				fingers[i] = q
			fingers[i] = (fingers[i] as Quaternion).slerp(q, k)
			sk.set_bone_pose_rotation(id, fingers[i])
			i += 1
func ui_on_button(p) -> bool:
	var g := palm_goal()
	var a: Array = p.aim(g.origin, -g.basis.z)
	return a.size() and (a[0] as Vector2).y > 670.0
