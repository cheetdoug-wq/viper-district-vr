class_name Player
extends CharacterBody3D
const MT := preload("res://scripts/paint.gd")
const Gear := preload("res://scripts/gear.gd")
# You: room-scale body, movement, climbing, holsters, health and your own visible arms.
var origin: XROrigin3D
var cam: XRCamera3D
var L: Hand
var R: Hand
var col: CollisionShape3D
var cap: CapsuleShape3D
var body: Body
var hp := 100.0
var armor := 0.0
var alive := true
var car = null
var line = null  # the fast rope you are on
var torso := 0.0  # yaw of the chest
var torso_t := 0.0
var slots: Array = []
var last_gun := "Handgun"
var kit := {}  # holster number -> the weapon that lives there
var blood_t := 0.0
var mags := {"Handgun": 5, "Smg": 0, "Rifle": 0, "Ak": 0, "Pump": 0, "Shotgun": 0, "Revolver": 0, "Taser": 3}
var endless := false
var duck := 0.0
var ducked := false
var turned := false
var jumped := false
var sprint := false
var step_d := 0.0
var foot_ := 0
var hurt_t := 0.0
var regen := 0.0
var overlay: MeshInstance3D
var over_m: ShaderMaterial
var fade := 1.0
var fade_to := 0.0
var white := 0.0
var speed_v := 0.0
var red := 0.0
var red_dir := 0.0
var torch := false
var torch_mesh: MeshInstance3D
var climbers: Array = []
var fly := Vector3.ZERO
var head_y := 1.7
var frozen := false
var god := false
var air_t := 0.0
var walk_ph := 0.0
var seat_fix := Transform3D()
var arm_len := {}

func _ready() -> void:
	G.player = self
	process_physics_priority = -10
	collision_layer = 16
	collision_mask = 1 | 8 | 32 | 128
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.3
	safe_margin = 0.02
	origin = XROrigin3D.new()
	add_child(origin)
	cam = XRCamera3D.new()
	cam.near = 0.04
	cam.far = 260.0
	origin.add_child(cam)
	cam.position = Vector3(0, 1.68, 0)
	col = CollisionShape3D.new()
	cap = CapsuleShape3D.new()
	cap.radius = 0.2
	cap.height = 1.5
	col.shape = cap
	col.position.y = 0.75
	add_child(col)
	for s in 2:
		var gn := XRController3D.new()
		gn.tracker = "left_hand" if s == 0 else "right_hand"
		gn.pose = "grip"
		origin.add_child(gn)
		var an := XRController3D.new()
		an.tracker = gn.tracker
		an.pose = "aim"
		origin.add_child(an)
		gn.position = Vector3(-0.2 if s == 0 else 0.2, 1.1, -0.35)
		an.position = gn.position
		var h := Hand.new()
		h.grip_node = gn
		h.aim_node = an
		add_child(h)
		h.setup(self, s)
		if s == 0:
			L = h
		else:
			R = h
	L.other = R
	R.other = L
	body = Body.new().setup("officer", {"acc": 1 | 16})
	body.top_level = true
	add_child(body)
	body.mask.x &= ~6
	body.mask.w = 1 | 16
	body.push()
	body.wear(G.save.look)
	Gear.dress(body, G.save.look, false)
	body.play("none_idle", 0.0)
	for m in body.meshes:
		m.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
		m.lod_bias = 6.0  # simplified hands get holes and spikes
	# right hip, left hip, right back, left back, chest left, chest right, ammo at the back of the belt, left and right
	for d in [["hip", 0.215, 0.545, 0.0], ["hip", -0.215, 0.545, 0.0], ["back", 0.17, 0.90, 0.13], ["back", -0.17, 0.90, 0.13], ["chest", -0.10, 0.765, -0.13], ["chest", 0.10, 0.765, -0.13], ["belt", -0.14, 0.565, 0.16], ["belt", 0.14, 0.565, 0.16]]:
		slots.append({"i": slots.size(), "t": d[0], "at": Vector3(d[1], d[2], d[3]), "item": null})
	overlay = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	overlay.mesh = q
	overlay.position = Vector3(0, 0, -0.12)
	over_m = ShaderMaterial.new()
	over_m.shader = load("res://shaders/overlay.gdshader")
	over_m.render_priority = 100
	overlay.material_override = over_m
	overlay.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
	cam.add_child(overlay)
	torch_mesh = MT.inst(G.mesh("Flashlight:body"))
	torch_mesh.top_level = true
	add_child(torch_mesh)
	torch_mesh.scale = Vector3.ONE * 0.7

# ---- where things are
func eye() -> Vector3:
	return cam.global_position
func feet() -> Vector3:
	return global_position
func chest() -> Vector3:
	return eye() - Vector3.UP * 0.36
func center() -> Vector3:
	return chest()
func platform_vel() -> Vector3:
	return car.point_vel(eye()) if car else (velocity if climbers.is_empty() else Vector3.ZERO)
func spin_vel() -> Vector3:
	return car.angular_velocity if car else Vector3.ZERO
func head_yaw() -> float:
	var f := -cam.global_basis.z
	if absf(f.y) > 0.9:
		f = cam.global_basis.y * -signf(f.y)
	return atan2(-f.x, -f.z)
func torso_xf() -> Transform3D:
	var e := eye()
	var b := Basis(Vector3.UP, torso)
	var ln := cam.global_basis * Vector3(0, -0.10, 0.09)
	var c := e + Vector3(ln.x, 0, ln.z)
	var fy: float = car.global_position.y - 0.4 if car else global_position.y
	return Transform3D(b, Vector3(c.x, fy, c.z))
func stand() -> float:
	return clampf(eye().y - global_position.y, 0.6, 2.2) if not car else float(G.opts.eye)
func slot_pos(s: Dictionary) -> Vector3:
	var t := torso_xf()
	var H := stand()
	var a: Vector3 = s.at
	if s.t in ["hip", "belt"]:  # where your own hands hang
		a.y += float(G.opts.hip) - 0.545
		if s.t == "belt" and int(G.opts.get("pouch", 0)) == 1:  # in front, as it used to be
			a = Vector3(signf(a.x) * 0.115, a.y, -0.16)
		a.x += signf(a.x) * (float(G.opts.hip_w) - 0.215) * (1.0 if s.t == "hip" else 0.4)
	if car:
		return eye() + t.basis * Vector3(a.x, (a.y - 1.0) * 1.62, a.z)
	return t.origin + t.basis * Vector3(a.x, a.y * H, a.z)
# the holsters on the belt you can see: right hip, and the open carrier on the left. Muzzle down, sights forward, grip to the rear.
const IN_BELT := [Vector3(-0.2084, 1.02, -0.011), Vector3(0.1964, 1.062, -0.026)]
func belt_xf(s: Dictionary) -> Transform3D:
	var b: int = Body.ids.Hips
	var t: Transform3D = body.skel.global_transform * body.skel.get_bone_global_pose(b) * (Body.rest.Hips as Transform3D).affine_inverse()
	t *= Transform3D(Basis(Vector3(0, -0.995, 0.0995), Vector3(0, 0.0995, 0.995), Vector3(-1, 0, 0)), IN_BELT[0 if s.at.x > 0 else 1])
	return t.orthonormalized()
# where a hand meets what hangs there: the grip you see
func slot_grip(s: Dictionary) -> Vector3:
	var it = s.item
	var gun: bool = is_instance_valid(it) and it is Gun and (it as Gun).is_inside_tree()
	if s.t == "hip" and not car and not gun:
		return belt_xf(s) * (Data.GUNS.Handgun.palm as Vector3)
	if gun:
		return (it as Gun).global_transform * ((it as Gun).D.palm as Vector3)
	return slot_pos(s)
# the grip itself or the spot you calibrated, whichever is nearer
func slot_dist(s: Dictionary, p: Vector3) -> float:
	return minf(slot_pos(s).distance_to(p), slot_grip(s).distance_to(p))
func ammo_at() -> String:
	return "behind your hip" if int(G.opts.get("pouch", 0)) == 0 else "the front of your belt"
func slot_at(p: Vector3) -> Array:
	var best := []
	var bd := 0.185
	for s in slots:
		var d := slot_dist(s, p) * (0.85 if s.t in ["back", "belt"] else 1.0)
		if d < bd and (s.item or s.t == "belt"):
			bd = d
			best = [s, d]
	return best
func take_from(s: Dictionary, h: Hand) -> bool:
	var tucked: bool = s.t == "belt" and s.item and is_instance_valid(s.item) and s.item.id == "BreachCharge" and h.other.item is Gun and (endless or mags.get(h.other.item.id, 0) > 0)  # you want a mag, not the door charge
	if s.item and is_instance_valid(s.item) and not tucked:
		var it: Item = s.item
		s.item = null
		it.slot = null
		it.freeze = false
		it.visible = true
		it.collision_layer = 128 if it.big else 2
		it.collision_mask = it.get_meta("mask", 1 | 2 | 32 | 64 | 128)
		if car or not (it is Gun) or slot_grip({"t": s.t, "at": s.at, "i": s.i, "item": it}).distance_to(h.palm_goal().origin) > 0.3:
			it.global_transform = h.palm_goal() * it.offer(h.palm_goal(), h)[2].affine_inverse()
		h.take(it)  # a gun slides out of the holster into the hand
		G.play("holster", h.palm_goal().origin, 0.7)
		G.game.event("drew")
		return true
	if s.t != "belt":
		return false
	var g := last_gun
	if h.other.item is Gun:
		g = h.other.item.id
	if mags.get(g, 0) <= 0 and not endless:
		G.game.toast("No %s left" % ({"shell": "shells", "clip": "clips", "round": "rounds", "g40": "grenades", "belt": "boxes", "ball": "cartridges"}[Data.GUNS[g].get("feed", "shell")] if Data.loose(g) else "rockets" if g == "Rpg" else "bolts" if g == "Crossbow" else "tanks" if g == "Flamer" else "mags"))
		G.play("dry", h.palm_goal().origin, 0.5)
		return false
	if not endless:
		mags[g] -= 1
	var k := "shell" if Data.loose(g) else "loader" if Data.wheel(g) else "mag"
	var it := Item.make(k, g)
	if k == "mag":
		var T := Data.tuned(g, G.save.fit.get(g, {}))
		it.rounds = T.mag
		if T.get("ext", false):
			it.stretch()
		if g == "Taser":
			it.rounds = 1
	it.life = 45.0
	G.world.add_child(it)
	var gb := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
	var xf: Transform3D = it.offer(h.palm_goal(), h)[2] if k == "mag" or h.mag_palm(it.ammo_mesh()) != Vector3.INF else Transform3D(gb.inverse(), Vector3.ZERO)
	it.global_transform = h.palm_goal() * xf.affine_inverse()
	h.take(it, "free", xf)
	G.play("holster", h.palm_goal().origin, 0.5, 1.3)
	G.game.event("belt")
	return true
func try_holster(it: Item, h: Hand) -> void:
	var p := h.palm_goal().origin
	var near := slots.duplicate()
	near.sort_custom(func(a, b): return slot_dist(a, p) < slot_dist(b, p))
	for s in near:
		if slot_dist(s, p) > (0.24 if s.t == "back" else 0.20):
			continue
		if s.t == "belt":
			if it.kind in ["mag", "shell", "loader"] and it.rounds > 0:
				mags[it.id] = mags.get(it.id, 0) + 1
				it.queue_free()
				G.play("holster", p, 0.6, 1.3)
				return
			continue
		if s.item:
			continue
		var ok := false
		match s.t:
			"hip":
				ok = (it is Gun and it.D.holster == "hip") or (it.kind == "melee" and it.id in ["Baton", "Knife", "Kukri", "Tomahawk", "Karambit"]) or it.kind == "nade"
			"back":
				ok = (it is Gun and it.D.mass > 2.0) or (it.kind == "melee" and it.id not in ["Knife", "Kukri", "Karambit"])
			"chest":
				ok = it.kind == "nade" or (it.kind == "pickup" and it.mass < 1.5 and it.half.length() < 0.16) or it.id == "Knife"
		if ok and it is Gun and G.game.mode == "hub" and not G.game.owns(it.id):
			G.game.toast("Not yours yet: $%d. The gunsmith's screen in the armoury sells it." % it.D.price)
			G.play("dry", p, 0.5)
			return
		if ok:
			stow(it, s)
			h.buzz(0.6, 0.06)
			G.play("holster", p, 0.8)
			return
func stow(it: Item, s: Dictionary) -> void:
	it.life = 0.0
	s.item = it
	it.slot = s
	it.freeze = true
	it.collision_layer = 0
	it.set_meta("mask", it.collision_mask if it.collision_mask else it.get_meta("mask", 0))
	it.collision_mask = 0
	it.free_home = false
	it.throw_t = 0
	if it is Gun:
		it.set_open(false)
	if it.kind in ["gun", "melee"]:
		for k in kit.keys():
			if kit[k].item == it:
				kit.erase(k)
		kit[s.i] = {"kind": it.kind, "id": it.id, "item": it}
		it.home_slot = s.i
		it.lost_t = 0.0
	G.game.event("holstered")
# whatever you own finds its way home: dropped, thrown, fallen off the map or destroyed
func tick_kit(dt: float) -> void:
	for k in kit.keys():
		var e: Dictionary = kit[k]
		if not is_instance_valid(e.item) or (e.item as Item).is_queued_for_deletion():
			var n: Item = Item.make(e.kind, e.id)
			G.world.add_child(n)
			e.item = n
			n.lost_t = 99.0
		var it: Item = e.item
		if it.slot != null or it.held():
			it.lost_t = 0.0
			continue
		it.lost_t += dt
		var d := it.global_position.distance_to(global_position)
		var gone: bool = it.lost_t > 90.0 or it.global_position.y < -12.0 or d > 25.0
		if gone or (G.opts.weapon_back and it.lost_t > (0.8 if d > 5.0 else 2.2)):
			recall(it, int(k))
func recall(it: Item, k: int) -> bool:
	var to = null
	if slots[k].item == null:
		to = slots[k]
	else:
		for s in slots:
			if s.item == null and s.t != "belt" and G.game.fits(it, s):
				to = s
				break
	if to == null:
		kit.erase(k)
		it.home_slot = null
		it.lost_t = 0.0
		return false
	it.linear_velocity = Vector3.ZERO
	it.angular_velocity = Vector3.ZERO
	stow(it, to)
	place_slots()
	G.play("holster", slot_grip(to), 0.6, 1.1)
	G.game.hint("back", "Dropped weapons snap back to their holster after a moment.")
	return true
# messy work: blood on the gloves and whatever they hold
func bloody(h: Hand, k: float) -> void:
	var b: Vector3 = Body.rest[("Right" if h.side == 1 else "Left") + "Hand"].origin
	var f: Vector3 = Body.rest[("Right" if h.side == 1 else "Left") + "HandMiddle1"].origin - b
	if body.hits.size() >= 8:
		body.hits.pop_front()
	var c := b + f * randf_range(-0.5, 1.5) + Vector3(randf_range(-0.03, 0.03), 0, randf_range(-0.03, 0.03))
	body.hits.append(Vector4(c.x, c.y, c.z, 0.022 + 0.035 * k * randf_range(0.5, 1.0)))
	body.push()
	blood_t = 14.0
	if h.item is Item and is_instance_valid(h.item):
		h.item.smear(k * 0.45)
func add_mags(n: int) -> void:
	var any := false
	for s in slots:
		if s.item is Gun:
			mags[s.item.id] = mags.get(s.item.id, 0) + n
			any = true
	for h in [L, R]:
		if h.item is Gun and h.part == "grip":
			mags[h.item.id] = mags.get(h.item.id, 0) + n
			any = true
	if not any:
		mags.Handgun += n
	G.ui("ui_ok")
	G.game.toast("Ammo for everything you carry")

# ---- movement
func _physics_process(dt: float) -> void:
	L.read()
	R.read()
	if frozen:
		L.stick = Vector2.ZERO
		R.stick = Vector2.ZERO
	head_y = cam.position.y
	if car:
		drive_seat(dt)
	else:
		walk(dt)
	var hy := head_yaw()
	var dy := wrapf(hy - torso, -PI, PI)
	torso_t = lerpf(torso_t, 1.0 if absf(dy) > 0.6 or velocity.length() > 0.5 else 0.0, 0.1)
	torso = wrapf(torso + dy * (1.0 - exp(-(2.0 + 9.0 * torso_t) * dt)), -PI, PI) if absf(dy) < 1.4 else hy
	L.tick(dt)
	R.tick(dt)
	place_slots()
	tick_kit(dt)
	buttons(dt)
	blood_t -= dt
	if blood_t < 0.0 and body.hits.size():
		blood_t = 4.0
		body.hits.pop_front()
		body.push()
	regen += dt
	if alive and regen > 5.0 and hp < 60.0:
		hp = minf(60.0, hp + dt * 6.0)
	if alive and hp < 28.0 and fmod(regen, 0.9) < dt:
		G.ui("thud0", 0.35)

func walk(dt: float) -> void:
	if line:
		if is_instance_valid(line):
			line.slide(self, dt)
			return
		line = null
		col.disabled = false
	# follow the real head: slide the capsule under it, then pull the room back by whatever the walls refused
	var e := cam.global_position
	var want := Vector3(e.x - global_position.x, 0, e.z - global_position.z)
	var H := clampf(cam.position.y + origin.position.y, 0.55, 2.2)
	cap.height = maxf(0.45, H - 0.12)
	col.position.y = cap.height * 0.5
	if want.length() > 0.001:
		var before := global_position
		move_and_collide(want.limit_length(0.4), false, 0.01)
		var got := global_position - before
		origin.global_position -= got
		var miss := Vector2(cam.global_position.x - global_position.x, cam.global_position.z - global_position.z).length()
		if miss > 0.45:
			origin.global_position -= Vector3(cam.global_position.x - global_position.x, 0, cam.global_position.z - global_position.z)
	# turning
	var tx := R.stick.x if not G.opts.left else L.stick.x
	var mv := L.stick if not G.opts.left else R.stick
	var ty := R.stick.y if not G.opts.left else L.stick.y
	if G.opts.turn == 0:
		if absf(tx) > 0.7 and not turned:
			turned = true
			turn(-signf(tx) * deg_to_rad(G.opts.snap))
		elif absf(tx) < 0.4:
			turned = false
	elif absf(tx) > 0.15:
		turn(-tx * deg_to_rad(G.opts.turn_speed) * dt / G.slow)
	if ty > 0.75 and absf(tx) < 0.5:
		if not jumped and is_on_floor():
			velocity.y = 4.6
			jumped = true
			G.play("step", global_position, 0.5)
	elif ty < -0.75 and absf(tx) < 0.5:
		if not jumped:
			jumped = true
			ducked = not ducked
	elif absf(ty) < 0.4:
		jumped = false
	duck = move_toward(duck, 0.55 if ducked else 0.0, dt * 3.0)
	origin.position.y = -duck + float(G.opts.height)
	if climbers.size():
		climb(dt)
		return
	if mv.length() < 0.15:
		mv = Vector2.ZERO
		sprint = false
	if L.pressed("stick"):
		sprint = true
	var sp := (5.2 if sprint else 3.1) * float(Gear.speed()) * (0.55 if ducked or H < 1.15 else 1.0) * (0.0 if not alive else 1.0)
	var yb := Basis(Vector3.UP, head_yaw())
	var w := yb * Vector3(mv.x, 0, -mv.y) * sp
	var k := 1.0 - exp(-(11.0 if is_on_floor() else 2.0) * dt)
	velocity.x = lerpf(velocity.x, w.x, k)
	velocity.z = lerpf(velocity.z, w.z, k)
	if not is_on_floor():
		velocity.y -= 13.0 * dt
		air_t += dt
	else:
		if air_t > 0.35:
			G.play("thud", global_position, 0.4)
		if air_t > 0.95 and not god:
			damage((air_t - 0.95) * 110.0, global_position)
		air_t = 0.0
	var hv := Vector3(velocity.x, 0, velocity.z)
	var vy := velocity.y
	move_and_slide()
	# climb small steps
	if hv.length() > 0.3 and is_on_wall() and (is_on_floor() or vy <= 0.1):
		var m := hv.normalized() * 0.12
		var up := Transform3D(global_basis, global_position + Vector3.UP * 0.42)
		if not test_move(global_transform, Vector3.UP * 0.42) and not test_move(up, m):
			var kc := KinematicCollision3D.new()
			if test_move(up.translated(m), Vector3.DOWN * 0.42, kc):
				var y := up.origin.y + kc.get_travel().y
				if y > global_position.y + 0.02:
					global_position = Vector3(global_position.x + m.x * 0.4, y + 0.005, global_position.z + m.z * 0.4)
					velocity.y = 0
					velocity.x = hv.x
					velocity.z = hv.z
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b = c.get_collider()
		if b is RigidBody3D and not b.freeze and b.mass < 60 and not (b is Car):
			b.sleeping = false
			b.apply_impulse(-c.get_normal() * minf(2.0, hv.length()) * minf(b.mass, 12.0) * 0.18, c.get_position() - b.global_position)
	speed_v = Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		step_d += speed_v * dt
		if step_d > (1.05 if sprint else 0.8):
			step_d = 0
			G.play("step", global_position, 0.5 if sprint else 0.28, 1.0, 2.5)
			foot_ = 1 - foot_
			G.fx.step(1, feet(), cam.global_rotation.y + PI, foot_)
			if sprint:
				G.world.noise(global_position, 9)
	if global_position.y < -15.0:
		teleport(G.world.safe_spot(), torso)
func turn(a: float) -> void:
	var c := cam.global_position
	origin.global_transform = Transform3D(Basis(), c) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis(), -c) * origin.global_transform
	torso = wrapf(torso + a, -PI, PI)
	L.hist.clear()
	R.hist.clear()
func teleport(p: Vector3, yaw: float) -> void:
	velocity = Vector3.ZERO
	global_position = p
	turn(wrapf(yaw - head_yaw(), -PI, PI))
	var e := cam.global_position
	origin.global_position -= Vector3(e.x - p.x, 0, e.z - p.z)
	torso = yaw
	air_t = 0
	for h in [L, R]:
		h.body.global_transform = h.palm_goal()
		if h.item is Item and h.item.held():
			h.item.global_transform = h.item.target()
	place_slots()
func start_climb(h: Hand) -> void:
	climbers.erase(h)
	climbers.push_front(h)
	velocity = Vector3.ZERO
	ducked = false
func end_climb(v: Vector3, at: Vector3) -> void:
	if line:
		return
	for h in climbers.duplicate():
		if not h.climb_on:
			climbers.erase(h)
	if climbers.is_empty():
		velocity = (-v * 1.05).limit_length(5.5)
		air_t = 0.0
		# haul yourself over the edge when you're most of the way up
		if chest().y > at.y - 0.05 and global_position.y < at.y:
			var f := Basis(Vector3.UP, head_yaw()) * Vector3(0, 0, -0.45)
			var t := Vector3(at.x, 0, at.z) + f * 0.6
			var h: Dictionary = G.world.ray(Vector3(t.x, at.y + 0.5, t.z), Vector3(t.x, at.y - 0.4, t.z), 1 | 128)
			if h:
				var g := Transform3D(global_basis, h.position + Vector3.UP * 0.03)
				if not test_move(g, Vector3.UP * 0.01):
					vault(g.origin)
func vault(p: Vector3) -> void:
	var tw := create_tween()
	frozen = true
	tw.tween_property(self, "global_position", Vector3(global_position.x, p.y + 0.02, global_position.z), 0.16)
	tw.tween_property(self, "global_position", p, 0.14)
	tw.tween_callback(func(): frozen = false; velocity = Vector3.ZERO)
func climb(_dt: float) -> void:
	var h: Hand = climbers[0]
	velocity = Vector3.ZERO
	var d := h.anchor - h.palm_goal().origin
	move_and_collide(d.limit_length(0.5))
	if h.anchor.distance_to(h.palm_goal().origin) > 0.45:
		h.release()

func buttons(_dt: float) -> void:
	if L.pressed("menu") or (not (L.item is Gun) and L.pressed("b")):
		G.game.toggle_menu()
	if L.pressed("a") and not (L.item is Gun):
		shout()
	if R.pressed("b") and not (R.item is Gun):
		toggle_torch()
	if R.pressed("a") and not (R.item is Gun) and not car and not line and is_on_floor():
		velocity.y = 4.6
	if R.pressed("stick"):
		G.game.toggle_slow()
func shout() -> void:
	if G.gap.get("shout", -9.0) > G.now - 1.3:
		return
	G.gap["shout"] = G.now
	var L_ := ["drop", "hands", "ground"]
	G.play("v_officer_%s_%d" % [L_.pick_random(), randi() % 2], eye() - cam.global_basis.z * 0.3, 1.1)
	G.world.shout(eye(), -cam.global_basis.z)
	G.game.sic(eye(), -cam.global_basis.z)
	G.game.event("shout")
func toggle_torch() -> void:
	torch = not torch
	G.play("dry", eye(), 0.6)

func drive_seat(dt: float) -> void:
	car.seat(self)
	speed_v = car.linear_velocity.length() * 0.3
	if L.pressed("stick"):
		recentre_seat()
func recentre_seat() -> void:
	seat_fix = Transform3D(Basis(Vector3.UP, -atan2(-(-cam.transform.basis.z).x, -(-cam.transform.basis.z).z)), Vector3.ZERO)
	seat_fix.origin = -(seat_fix.basis * cam.position)

func place_slots() -> void:
	var t := torso_xf()
	for s in slots:
		var it = s.item
		if it == null:
			continue
		if not is_instance_valid(it):
			s.item = null
			continue
		var p := slot_pos(s)
		var r: Basis
		var gb := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
		match s.t:
			"hip":
				if car:
					r = t.basis * Basis(Vector3.RIGHT, -1.35) * gb
				else:
					var bx := belt_xf(s)
					r = bx.basis
					p = bx.origin
			"back":
				r = t.basis * Basis(Vector3(0, 0, 1), signf(s.at.x) * -0.45) * Basis(Vector3.RIGHT, -1.45) * Basis(Vector3.UP, PI) * gb
				p += t.basis * Vector3(0, -0.10, 0.03)
			_:
				r = t.basis
		if it.kind == "melee" and s.t == "hip":
			r = t.basis * Basis(Vector3.RIGHT, -1.4) * gb
			if not car:
				p = belt_xf(s) * Vector3(-0.03, 0, 0)
		if it.kind == "melee" and s.t == "back" and it.id != "Baton":
			r = t.basis * Basis(Vector3(0, 0, 1), 0.3 + PI)
			p.y += 0.15
		it.global_transform = Transform3D(r, p)

# ---- your own arms and body
func _process(dt: float) -> void:
	var t := torso_xf()
	var show_all: bool = G.opts.body and not car
	var want := 0x1fff & ~6 if show_all else (1 << 3) | (1 << 4) | (1 << 5) | (1 << 6) | (1 << 7) | (1 << 8)
	if body.mask.x != want:
		body.mask.x = want
		body.mask.w = (1 | 16) if show_all else 0
		Gear.bare(body, show_all)
		body.push()
	var st := stand()
	var full := float(G.opts.eye)
	var sc := clampf(full / 1.66, 0.76, 1.24)
	body.scale = Vector3.ONE * sc
	body.global_transform = Transform3D(Basis(Vector3.UP, torso + PI).scaled(Vector3.ONE * sc), Vector3(t.origin.x, eye().y - 1.66 * sc if car else global_position.y, t.origin.z) + t.basis * Vector3(0, 0, 0.06))
	var v := t.basis.inverse() * velocity
	var sp := Vector2(v.x, v.z).length()
	var low := clampf((full - st) / 0.55, 0.0, 1.0) if not car else 0.0
	if car:
		body.play("none_idle")
	elif low > 0.45 and sp < 0.4:
		body.play("pistol_crouch", 0.2)
	else:
		body.play("none_run" if sp > 3.8 else "none_walk" if sp > 0.3 else "none_idle")
	body.advance(dt, (sp / 1.5 if sp < 3.8 else sp / 4.4) * (-1.0 if v.z > 0.3 else 1.0) if sp > 0.3 else 1.0)
	if not car:  # keep the neck under the camera when you lean or crouch
		var hip: Vector3 = body.skel.get_bone_pose_position(0)
		var drop := clampf(full - st, -0.1, 0.9) / sc
		body.skel.set_bone_pose_position(0, Vector3(hip.x, maxf(0.35, 0.94 - drop * 0.85), hip.z))
		if drop > 0.12:
			legs(drop)
	learn_height(dt)
	place_slots()  # the belt has moved with the body
	for h in [L, R]:
		arm(h)
		h.finger_pose(body.skel, dt)
	# torch
	torch_mesh.visible = torch
	var gl: Gun = null
	for h in [L, R]:
		if h.item is Gun and h.part == "grip" and h.item.lamp != Vector3.ZERO and h.item.light_on in [1, 2]:
			gl = h.item
	if gl:
		var o: Vector3 = gl.to_global(gl.lamp)
		var f: Vector3 = gl.global_basis.x.normalized()
		RenderingServer.global_shader_parameter_set("g_torch_p", Vector4(o.x, o.y, o.z, 3.2))
		RenderingServer.global_shader_parameter_set("g_torch_d", Vector4(f.x, f.y, f.z, 0))
	elif torch:
		var g: Transform3D = Transform3D(cam.global_basis, eye() + cam.global_basis * Vector3(0.13, 0.03, 0.02))
		torch_mesh.global_transform = Transform3D(g.basis * Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT) * 0.7, g.origin)
		var f := -g.basis.z
		var o := g.origin + f * 0.15
		RenderingServer.global_shader_parameter_set("g_torch_p", Vector4(o.x, o.y, o.z, 2.6))
		RenderingServer.global_shader_parameter_set("g_torch_d", Vector4(f.x, f.y, f.z, 0))
	else:
		if car and car.driver == self:  # headlights
			var hl: Vector3 = car.to_global(Vector3(2.3, 0.75, 0))
			var hd: Vector3 = (car.global_basis.x - car.global_basis.y * 0.09).normalized()
			RenderingServer.global_shader_parameter_set("g_torch_p", Vector4(hl.x, hl.y, hl.z, 3.6))
			RenderingServer.global_shader_parameter_set("g_torch_d", Vector4(hd.x, hd.y, hd.z, 0))
		else:
			RenderingServer.global_shader_parameter_set("g_torch_p", Vector4.ZERO)
	# overlay: fades, damage, tunnel vision
	fade = move_toward(fade, fade_to, dt / G.slow * 2.6)
	red = maxf(0.0, red - dt * 1.5)
	white = maxf(0.0, white - dt * 0.42)
	var vg := 0.0
	if G.opts.vignette:
		vg = clampf((speed_v - 1.5) / 3.5, 0.0, 1.0) * 0.55 if not car else 0.0
		if G.opts.turn == 1 and absf(R.stick.x) > 0.15:
			vg = maxf(vg, 0.6)
	if G.world and G.world.dark_eyes:
		vg = maxf(vg, 0.40)
	var inside := 0.0
	if not car:
		var w: Dictionary = G.world.ray(Vector3(global_position.x, eye().y, global_position.z), eye(), 1) if G.world else {}
		if w:
			inside = 1.0
	var low_hp := clampf(1.0 - hp / 35.0, 0.0, 1.0) * 0.5 if alive else 1.0
	overlay.visible = fade > 0.01 or red > 0.01 or white > 0.01 or vg > 0.02 or inside > 0 or low_hp > 0.01
	if overlay.visible:
		over_m.set_shader_parameter("fade", maxf(fade, inside))
		over_m.set_shader_parameter("red", maxf(red, low_hp))
		over_m.set_shader_parameter("dir", red_dir - (head_yaw()))
		over_m.set_shader_parameter("white", minf(1.0, white))
		over_m.set_shader_parameter("vig", vg)

func legs(drop: float) -> void:
	for s in ["Left", "Right"]:
		var a := asin(clampf(drop * 0.95, 0.0, 0.96))
		body.twist(s + "UpLeg", Quaternion(Vector3.RIGHT, -a))
		body.twist(s + "Leg", Quaternion(Vector3.RIGHT, a * 1.75))
		body.twist(s + "Foot", Quaternion(Vector3.RIGHT, -a * 0.75))
# until you calibrate, your height is the tallest you have stood
var seen_eye := 0.0
var seen_t := 0.0
func learn_height(dt: float) -> void:
	if G.opts.fitted or car or not is_inside_tree() or float(G.opts.height) != 0.0:
		return
	var y := cam.position.y
	if y < 1.25 or y > 2.05:
		return
	seen_t += dt
	seen_eye = maxf(seen_eye - dt * 0.0004, y)
	if seen_t > 3.0:
		G.opts.eye = lerpf(G.opts.eye, seen_eye, 1.0 - exp(-dt * 2.0))
# two-bone reach; the shoulder gives a little when the hand is further than the arm
func arm(h: Hand) -> void:
	var s := "Right" if h.side == 1 else "Left"
	var sk := body.skel
	var a: int = Body.ids[s + "Arm"]
	var f: int = Body.ids[s + "ForeArm"]
	var hd: int = Body.ids[s + "Hand"]
	var inv := sk.global_transform.affine_inverse()
	var goal := inv * h.bone_goal()
	goal.basis = goal.basis.orthonormalized()
	var RS := Body.rest
	var ak := float(G.opts.arm)
	var l1: float = RS[s + "Arm"].origin.distance_to(RS[s + "ForeArm"].origin) * ak
	var l2: float = RS[s + "ForeArm"].origin.distance_to(RS[s + "Hand"].origin) * ak
	sk.set_bone_pose_position(f, sk.get_bone_rest(f).origin * ak)
	sk.set_bone_pose_position(hd, sk.get_bone_rest(hd).origin * ak)
	sk.set_bone_pose_scale(hd, Vector3.ONE * (float(G.opts.hand_s) / body.scale.x))  # hands keep their real size whatever your height
	sk.set_bone_pose_position(a, sk.get_bone_rest(a).origin)
	var pg := sk.get_bone_global_pose(sk.get_bone_parent(a))
	var sh := pg * sk.get_bone_rest(a).origin
	var d := goal.origin - sh
	var L_ := d.length()
	var mx := (l1 + l2) * 0.985
	if L_ > mx:
		sh += d * ((L_ - mx) / L_)
		sk.set_bone_pose_position(a, pg.affine_inverse() * sh)
		d = goal.origin - sh
		L_ = d.length()
	L_ = maxf(L_, 0.08)
	var dir := d / L_
	var x := (l1 * l1 - l2 * l2 + L_ * L_) / (2.0 * L_)
	var r := sqrt(maxf(0.0, l1 * l1 - x * x))
	var sx := -1.0 if h.side == 1 else 1.0
	# elbows hang down, out, and swing with the wrist
	var pole := Vector3(sx * 0.55, -1.0, -0.35) + goal.basis * (Hand.frame(s + "Hand").x * 0.0)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var el := sh + dir * x + pole * r
	var ra: Transform3D = RS[s + "Arm"]
	var rf: Transform3D = RS[s + "ForeArm"]
	var rh: Transform3D = RS[s + "Hand"]
	var rp := Vector3(0, 0, -1)
	var q1 := look(el - sh, pole) * look(rf.origin - ra.origin, rp).inverse() * ra.basis
	var fb := look(goal.origin - el, pole) * look(rh.origin - rf.origin, rp).inverse() * rf.basis
	# share the wrist's twist with the forearm
	var dh := goal.basis * rh.basis.inverse()
	var df := fb * rf.basis.inverse()
	var tw := (dh * df.inverse()).get_rotation_quaternion()
	var ax := (goal.origin - el).normalized()
	var an := 2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(ax), tw.w)
	fb = Basis(ax, wrapf(an, -PI, PI) * 0.55) * fb
	sk.set_bone_pose_rotation(a, (pg.basis.inverse() * q1).get_rotation_quaternion())
	sk.set_bone_pose_rotation(f, (q1.inverse() * fb).get_rotation_quaternion())
	sk.set_bone_pose_rotation(hd, (fb.inverse() * goal.basis).get_rotation_quaternion())
static func look(d: Vector3, p: Vector3) -> Basis:
	var a := d.normalized()
	var b := p - a * p.dot(a)
	b = b.normalized() if b.length() > 0.001 else a.cross(Vector3(0.3, 0.2, 1)).normalized()
	return Basis(a, b, a.cross(b))

# ---- health
func damage(d: float, from: Vector3, soft := false) -> void:
	if not alive or god or G.game.mode == "menu":
		return
	d *= [0.5, 0.8, 1.25][clampi(int(G.opts.diff), 0, 2)]
	if soft and Gear.has("face", "F_Gas"):
		d *= 0.5
	if armor > 0 and not soft:
		var a := minf(armor, d * 0.65)
		armor -= a
		d -= a
	hp -= d
	regen = 0.0
	red = minf(1.0, red + 0.25 + d * 0.02)
	var v := from - eye()
	red_dir = atan2(-v.x, -v.z)
	if not soft:
		G.play("hit", chest(), 0.9)
		L.buzz(0.7, 0.1)
		R.buzz(0.7, 0.1)
	if hp <= 0.0:
		hp = 0
		alive = false
		G.game.player_down()
func heal(n: float) -> bool:
	if hp >= 99.5:
		G.game.toast("You're already at full health")
		return false
	hp = minf(100.0, hp + n)
	G.ui("heal")
	return true
func add_armor(n: float) -> bool:
	if armor >= max_armor():
		G.game.toast("Vest is full")
		return false
	else:
		armor = minf(max_armor(), armor + n)
		G.ui("heal")
		return true
func max_armor() -> float:
	return 60.0 + 30.0 * float(G.save.armor) + Gear.plates()
func blind(dist: float) -> void:
	white = clampf(2.4 - dist * 0.2, 0.4, 2.2) * (0.45 if Gear.dims_flash() else 1.0)
func revive() -> void:
	hp = 100.0
	alive = true
	armor = maxf(0.0, 30.0 * float(G.save.armor) + Gear.plates())
	red = 0
	white = 0
	ducked = false
func recentre() -> void:
	if car:
		recentre_seat()
	else:
		teleport(global_position, torso)
