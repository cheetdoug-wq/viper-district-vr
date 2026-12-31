class_name Item
extends RigidBody3D
const MT := preload("res://scripts/paint.gd")
# Anything that can be picked up. Held items chase the hand with real velocity, so they bump into walls, have weight and can be thrown.
var kind := "prop"  # prop pickup mag shell loader melee nade gun gib
var id := ""
var label := ""
var half := Vector3.ONE * 0.05
var rounds := 0
var hands: Array = []  # hands on this item
var slot = null  # holster it sits in
var used := false
var off_body := 0.0
var stuck_to: Door
var arm_t := -1.0  # grenade fuse
var big := false
var hp := 60.0
var throw_t := 0.0
var last_v := Vector3.ZERO
var hit_gap := 0.0
var gib_body: Body
var free_home := false  # comes back to its place (yard racks)
var home: Transform3D
var goal := false  # mission objective
var spin := Vector3.ZERO
var ring_ok := true
var life := 0.0
var snap_k := 0.0  # pull toward a socket (magazine near its well)
var snap_xf := Transform3D()
var home_slot = null  # holster this weapon belongs to: it comes back there when dropped
var lost_t := 0.0

static func make(k: String, i: String) -> Item:
	var it: Item
	if k == "gun":
		it = Gun.new()
		it.id = i
		it.kind = "gun"
		it.label = Data.GUNS[i].label
		it.build()
		return it
	it = Item.new()
	it.kind = k
	it.id = i
	it._build()
	return it

func _build() -> void:
	var mesh: ArrayMesh
	var m := 0.4
	match kind:
		"mag":
			mesh = G.mesh(id + ":mag")
			half = mesh.get_aabb().size * 0.5
			label = Data.GUNS[id].label + " magazine"
			m = 0.3
		"shell":
			var fk: String = Data.GUNS.get(id, {}).get("feed", "shell")
			mesh = G.mesh("Ammo:" + fk)
			half = {"g40": Vector3(0.05, 0.021, 0.021), "ball": Vector3(0.03, 0.009, 0.009), "clip": Vector3(0.04, 0.032, 0.012), "belt": Vector3(0.09, 0.07, 0.05)}.get(fk, Vector3(0.04, 0.012, 0.012))
			label = {"g40": "40 mm grenade", "clip": "Clip", "round": "Rounds", "belt": "Ammo box", "ball": "Cartridge"}.get(fk, "Shells")
			m = {"g40": 0.25, "belt": 2.0}.get(fk, 0.08)
			rounds = {"g40": 1, "ball": 1, "clip": 5, "belt": 300}.get(fk, 2)
		"loader":
			mesh = G.mesh("Ammo:loader")
			half = Vector3(0.03, 0.02, 0.02)
			label = "Speedloader"
			m = 0.15
			rounds = 6
		"melee":
			mesh = G.mesh(id + ":body")
			var bb := mesh.get_aabb()
			half = bb.size * 0.5
			label = Data.MELEE[id].label
			m = Data.MELEE[id].mass
		"pickup", "nade":
			mesh = G.models.pickups[id].mesh
			half = G.models.pickups[id].half
			label = Data.PICKUPS[id].label
			m = Data.PICKUPS[id].get("mass", 0.5)
		"tool":
			mesh = G.mesh(id + ":body")
			half = mesh.get_aabb().size * 0.5
			label = id
			m = 0.4
	if mesh:
		var mi := MT.inst(mesh)
		add_child(mi)
		mi.name = "Vis"
		if kind == "mag" and not Gun.stock and G.save.fit.has(id):
			Gun.Deco.spray({"mag": self}, G.save.fit[id])
		if kind == "shell" and rounds == 2:
			var b := MT.inst(mesh)
			add_child(b)
			b.position = Vector3(0, 0, 0.026)
			b.name = "Vis2"
	if id == "Chainsaw" and kind == "melee":
		saw = load("res://scripts/saw.gd").new()
		add_child(saw)
		saw.setup(self)
	var c := mesh.get_aabb().get_center() if mesh else Vector3.ZERO
	if kind in ["melee", "tool", "mag"]:
		pass
	else:
		c = Vector3.ZERO
	_shape(half.max(Vector3.ONE * 0.008), c if kind in ["melee", "tool", "mag"] else Vector3.ZERO)
	_phys(m)

func stretch() -> void:  # an extended magazine
	Gun.longer(find_children("*", "MeshInstance3D", true, false)[0], id)
func prop(mesh: Mesh, h: Vector3, what: String) -> Item:
	kind = "prop"
	id = what
	label = what
	half = h
	add_child(MT.inst(mesh))
	_shape(h, Vector3.ZERO)
	var v := h.x * h.y * h.z * 8.0
	big = maxf(h.x, maxf(h.y, h.z)) > 0.24
	var dens := {"Crate": 60.0, "GasCan": 200.0}
	var m := clampf(v * float(dens.get(what, 130.0)), 0.4, 45.0)
	_phys(m)
	hp = 40.0 + m * 4.0
	can_sleep = true
	sleeping = true
	return self
func _shape(h: Vector3, c: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = h * 2.0
	cs.shape = b
	cs.position = c
	cs.name = "Shape"
	add_child(cs)
func _phys(m: float) -> void:
	mass = m
	collision_layer = 128 if big else 2
	collision_mask = 1 | 2 | 32 | 64 | 128
	continuous_cd = m < 6.0
	contact_monitor = true
	max_contacts_reported = 2
	linear_damp = 0.05
	angular_damp = 0.6
	var pm := PhysicsMaterial.new()
	pm.friction = 0.75
	pm.bounce = 0.12
	physics_material_override = pm
	body_entered.connect(_bump)

func _bump(o: Node) -> void:
	var v := last_v.length()
	if v < 1.0 or freeze:
		return
	var n := "drop"
	if kind == "gun" or id in ["Crowbar", "GoldBar", "Toolbox", "GasCan"]:
		n = "clang"
	elif id in ["Crate", "Bat", "OfficeChair"]:
		n = "wood"
	elif big or kind == "gib":
		n = "thud"
	elif kind in ["mag", "loader"]:
		n = "magt"
	G.play(n, global_position, clampf(v * 0.13 * (0.6 + minf(1.0, mass)), 0.12, 0.9), 1.0 if mass > 1.5 else 1.25, 3.0, 0.05)
	for h in hands:
		h.buzz(clampf(v * 0.09, 0.1, 0.8), 0.03)
	if kind == "gib" and v > 1.5 and G.opts.gore:
		G.fx.blood(global_position, Vector3.DOWN, 0.2)
	if id == "Molotov" and arm_t >= 0 and hands.is_empty() and v > 2.0:
		burst_open()
	if v > 4.0 and kind in ["prop", "pickup"]:
		damaged((v - 4.0) * 5.0, global_position)
	if v * mass > 3.0:
		G.world.noise(global_position, 7)

func ammo_mesh() -> String:
	return "Ammo:" + (Data.GUNS.get(id, {}).get("feed", "shell") if kind == "shell" else kind)
# ---- hands
func held() -> bool:
	return hands.size() > 0
func main():
	return hands[0] if hands.size() else null
# where a hand would take hold: [distance, part, palm transform in item space]
func offer(p: Transform3D, hand) -> Array:
	var l := global_transform.affine_inverse() * p
	var c: Vector3 = $Shape.position
	if kind == "melee":
		var on := Vector3(0, 0, 0) if id == "Baton" else Vector3(-0.035, -0.004, 0) if id == "Chainsaw" else Vector3(-0.045, {"Knife": -0.045, "Kukri": -0.03}.get(id, -0.02), 0)
		var d := l.origin.distance_to(on)
		var up := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
		if held() or d > 0.16:
			var q := l.origin.clamp(c - half, c + half)
			return [q.distance_to(l.origin), "free", Transform3D(l.basis.orthonormalized(), q)]
		if id == "Chainsaw":  # the hand lies along the top handle
			up = up * Basis(Vector3(0, 0, 1), 0.62)
		return [d * 0.6, "grip", Transform3D(up.inverse(), on)]
	if kind == "mag":
		# always taken by the low end, right way up, so it lines up with the well
		var lo: Vector3 = -Gun.vv(G.models.guns.meta[id].dir) * minf(half.y * 0.55, 0.05) if id != "Taser" else Vector3.ZERO
		var mp: Vector3 = hand.mag_palm(id) if hand is Hand else Vector3.INF
		return [l.origin.distance_to(l.origin.clamp(c - half, c + half)), "free", Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT).inverse(), mp if mp != Vector3.INF else lo)]
	if kind in ["shell", "loader"] and hand is Hand and hand.mag_palm(ammo_mesh()) != Vector3.INF:
		return [l.origin.distance_to(l.origin.clamp(c - half, c + half)), "free", Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT).inverse(), hand.mag_palm(ammo_mesh()))]
	var s := l.origin.clamp(c - half, c + half)
	return [s.distance_to(l.origin), "free", Transform3D(l.basis.orthonormalized(), s)]
func grabbed(h, _part: String) -> void:
	hands.append(h)
	freeze = false
	sleeping = false
	gravity_scale = 0.0 if mass < 8.0 or kind == "gun" else 0.6
	collision_layer = 128 if big else 2
	add_collision_exception_with(G.player)
	used = true
	if slot:
		slot.item = null
		slot = null
	if goal:
		G.game.objective_item(self)
	if goal and kind == "pickup" and held():
		return
	if arm_t < 0 and kind == "nade":
		G.game.hint("nade", "Trigger pulls the pin. Then throw it.")
	elif kind == "pickup":
		var d: Dictionary = Data.PICKUPS[id]
		if d.has("heal") or d.has("armor") or d.has("ammo") or d.has("cash"):
			G.game.hint("use", "Squeeze the trigger to use what you're holding.")
func released(h) -> void:
	hands.erase(h)
	if hands.is_empty():
		gravity_scale = 1.0
		var v: Vector3 = h.throw_vel()
		linear_velocity = v
		angular_velocity = h.throw_spin()
		throw_t = 1.2
		off_body = 0.35
# blood on the thing itself
var gore_k := 0.0
var gore_m: Array = []
func smear(k: float) -> void:
	if gore_m.is_empty():
		for mi in find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh:
				for i in mi.mesh.get_surface_count():
					var m = mi.get_surface_override_material(i)
					if m is ShaderMaterial and m.shader.resource_path.ends_with("tex2.gdshader"):
						var c: ShaderMaterial = m.duplicate()
						mi.set_surface_override_material(i, MT.track(c))
						gore_m.append(c)
	gore_k = minf(1.0, gore_k + k)
	for m in gore_m:
		m.set_shader_parameter("gore", gore_k)
func let_go() -> void:
	for h in hands.duplicate():
		h.release()

# where the hands want this item to be
func target() -> Transform3D:
	var a = hands[0]
	var t: Transform3D = a.palm_goal() * a.on_item.affine_inverse()
	if hands.size() > 1:
		var b = hands[1]
		var pa: Vector3 = a.palm_goal().origin
		var pb: Vector3 = b.palm_goal().origin
		var la: Vector3 = a.on_item.origin
		var lb: Vector3 = b.on_item.origin
		var want := pb - pa
		var have := t.basis * (lb - la)
		if want.length() > 0.04 and have.length() > 0.04:
			var q := Quaternion(have.normalized(), want.normalized())
			var bs := Basis(q) * t.basis
			if kind != "gun" and kind != "melee":  # share the twist between both hands
				var t2: Transform3D = b.palm_goal() * b.on_item.affine_inverse()
				var h2 := t2.basis * (lb - la)
				if h2.length() > 0.04:
					bs = bs.orthonormalized().slerp((Basis(Quaternion(h2.normalized(), want.normalized())) * t2.basis).orthonormalized(), 0.5)
			t = Transform3D(bs, (pa + pb) * 0.5 - bs * ((la + lb) * 0.5))
	return t
func drive(t: Transform3D, dt: float) -> void:
	var k := clampf(1.12 - mass * 0.085 / maxf(1.0, hands.size() * 1.6), 0.45 if kind == "gun" else 0.10, 1.0)
	var dp := t.origin - global_position
	if dp.length() > 1.6:
		global_transform = t
		linear_velocity = Vector3.ZERO
		return
	linear_velocity = (dp / dt * k).limit_length(16.0 if mass < 8 or kind == "gun" else 5.0) + G.player.platform_vel() * (1.0 if k > 0.9 else k)
	var q := (t.basis.orthonormalized() * global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if q.w < 0:
		q = -q
	var an := q.get_angle()
	if an > 0.0005:
		angular_velocity = (q.get_axis() * an / dt * k).limit_length(34.0 if mass < 8 or kind == "gun" else 9.0)
	else:
		angular_velocity = Vector3.ZERO

func _physics_process(dt: float) -> void:
	if off_body > 0.0:
		off_body -= dt
		if off_body <= 0.0 and hands.is_empty():
			remove_collision_exception_with(G.player)
	last_v = linear_velocity
	hit_gap -= dt
	throw_t -= dt
	if held():
		var t := target()
		if snap_k > 0.0:
			t = t.orthonormalized().interpolate_with(snap_xf.orthonormalized(), snap_k)
			snap_k = maxf(0.0, snap_k - dt * 6.0)
		drive(t, dt)
		swing(dt)
	elif throw_t > 0.0:
		flying()
	if arm_t >= 0.0 and id != "Molotov":
		arm_t += dt
		if id == "BreachCharge" and fmod(arm_t, 0.5) < dt:
			G.play("beep", global_position, 0.8, 1.0 + arm_t * 0.12)
		if arm_t > (3.2 if Data.PICKUPS[id].nade != "smoke" else 1.6):
			burst_open()
	if id == "BreachCharge" and hands.is_empty() and slot == null and stuck_to == null and not freeze:
		for d in G.world.doors:
			if d.global_position.distance_squared_to(global_position) < 6.0 and d.touch(global_position, 0.22):
				stick(d)
				break
	if life > 0.0 and hands.is_empty() and slot == null:
		life -= dt
		if life <= 0.0:
			queue_free()
	if global_position.y < -14:
		if free_home:
			global_transform = home
			linear_velocity = Vector3.ZERO
	elif global_position.y < -40:
		queue_free()

# ---- hitting people with it
var saw: Node3D
func swing(_dt: float) -> void:
	if hit_gap > 0.0 or kind == "mag" or (saw and saw.rev > 0.3):
		return
	var M: Dictionary = Data.MELEE.get(id, {})
	var tip := Vector3(half.x, 0, 0)
	var base := Vector3.ZERO
	if kind == "melee":
		tip = M.tip
		base = M.base
	elif kind == "gun":
		tip = Data.GUNS[id].muzzle
		base = Vector3(0, 0.02, 0)
	var a := global_transform * base
	var b := global_transform * tip
	var v = linear_velocity - G.player.platform_vel() + angular_velocity.cross(b - global_position)
	var sp = v.length()
	if sp < (1.4 if M.get("blade", false) else 2.4):
		return
	for n in G.world.people:
		if n.global_position.distance_squared_to(b) > 5.0:
			continue
		var h: Dictionary = n.body.ray(a, b, 0.03 if kind == "melee" else 0.05)
		if h.is_empty():
			continue
		hit_gap = 0.28
		var dm: float = (M.dmg * clampf(sp / 5.0, 0.35, 1.7)) if M else clampf(mass, 0.5, 5.0) * sp * 1.7
		var blade: bool = M.get("blade", false)
		n.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": v.normalized(), "dmg": dm, "melee": true, "blade": blade, "stun": M.get("stun", false), "heavy": sp * mass > 7.0, "mine": true})
		G.play("flesh" if blade else "hit", h.p, 1.0)
		if blade:
			G.play("whoosh", h.p, 0.4)
		for q in hands:
			q.buzz(0.9, 0.08)
		return
	if sp > 5.0:
		G.play("whoosh", b, 0.35, 1.0, 3.0, 0.3)
	for t in G.world.targets:
		if t.touch(b, sp):
			hit_gap = 0.3
			return
func flying() -> void:
	var v := linear_velocity
	if v.length() < 3.5 or kind in ["mag", "shell", "loader"]:
		return
	for n in G.world.people:
		if n.global_position.distance_squared_to(global_position) > 4.0:
			continue
		var h: Dictionary = n.body.ray(global_position, global_position + v * 0.03, 0.05)
		if h.is_empty():
			continue
		var M: Dictionary = Data.MELEE.get(id, {})
		var blade: bool = M.get("blade", false)
		throw_t = 0.0
		n.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": v.normalized(), "dmg": (55.0 if blade else clampf(mass * v.length() * 1.6, 4.0, 90.0)), "melee": true, "blade": blade, "heavy": mass * v.length() > 9.0, "stun": mass * v.length() > 3.0, "mine": true})
		G.play("flesh" if blade else "hit", h.p, 1.0)
		linear_velocity *= -0.15
		if id == "Molotov" and arm_t >= 0:
			burst_open()
		return

# ---- using it
static var hot: Array = []  # lit things people run away from
func ignite() -> void:
	hot.append(self)
	if hot.size() > 8:
		hot.pop_front()
	arm_t = 0.0
	set_physics_process(true)
	if id == "Molotov":
		var f := G.fx.bursts.boom[0] as CPUParticles3D
		var p := CPUParticles3D.new()
		p.mesh = f.mesh
		p.amount = 6
		p.lifetime = 0.35
		p.scale_amount_min = 0.08
		p.scale_amount_max = 0.16
		p.gravity = Vector3(0, 1.6, 0)
		p.color = Color(1, 0.5, 0.15, 0.8)
		p.position = Vector3(0, half.y, 0)
		add_child(p)
func trigger(h, on: bool) -> void:
	if saw:
		saw.squeeze(on)
		return
	if not on:
		return
	if kind == "nade":
		if arm_t < 0:
			ignite()
			G.play("dry", global_position, 0.8)
			h.buzz(0.6, 0.05)
		return
	if kind != "pickup":
		return
	var d: Dictionary = Data.PICKUPS[id]
	var P = G.player
	var ok := false
	if d.has("heal"):
		ok = P.heal(d.heal)
		if ok and d.has("slow"):
			G.game.slowmo(d.slow)
	elif d.has("armor"):
		ok = P.add_armor(d.armor)
	elif d.has("ammo"):
		P.add_mags(d.ammo)
		ok = true
	elif d.has("cash"):
		G.cash(d.cash, d.label)
		ok = true
	if ok:
		h.buzz(0.5, 0.1)
		if goal:
			G.game.objective_item(self)
		let_go()
		queue_free()
func button(_h, _which: int) -> void:
	pass
func damaged(d: float, _at: Vector3) -> void:
	hp -= d
	if hp <= 0.0 and not is_queued_for_deletion():
		if kind == "nade" or Data.PICKUPS.get(id, {}).get("boom", false):
			burst_open()
			return
		if id in ["Crate", "TV", "Computer"]:
			G.fx.emit("dust", global_position)
			G.fx.emit("glass" if id != "Crate" else "dust", global_position)
			G.play("glass" if id != "Crate" else "wood", global_position, 1.0)
			let_go()
			queue_free()
func stick(d: Door) -> void:
	stuck_to = d
	freeze = true
	collision_layer = 0
	var l := d.to_local(global_position)
	var wide: bool = d.half.x > d.half.z
	var side := signf(l.z - d.ctr.z if wide else l.x - d.ctr.x)
	var n: Vector3 = (Vector3(0, 0, side) if wide else Vector3(side, 0, 0))
	l = l.clamp(d.ctr - d.half, d.ctr + d.half)
	if wide:
		l.z = d.ctr.z + side * (d.half.z + half.y)
	else:
		l.x = d.ctr.x + side * (d.half.x + half.y)
	global_transform = Transform3D(d.global_basis.orthonormalized() * Basis(Quaternion(Vector3.UP, n)), d.to_global(l))
	reparent(d)
	G.play("mag_in", global_position, 1.0)
	G.game.toast("Charge set. Get clear!")
	arm_t = maxf(arm_t, 0.0)
	set_physics_process(true)
func burst_open() -> void:
	if is_queued_for_deletion():
		return
	var p := global_position
	let_go()
	var w: String = Data.PICKUPS[id].get("nade", "frag")
	queue_free()
	match w:
		"frag":
			G.fx.explode(p, 6.0, 170.0)
		"breach":
			G.fx.explode(p, 2.4, 80.0)
			for d in G.world.doors:
				if d.global_position.distance_to(p) < 2.2:
					d.gap = 0.0
					d.bash(G.player.chest(), 9.0)
		"flash":
			G.play("flashbang", p, 1.3, 1.0, 12.0)
			G.fx.flash = 1.0
			RenderingServer.global_shader_parameter_set("g_flash", Vector4(p.x, p.y + 0.5, p.z, 40))
			G.world.noise(p, 30)
			for n in G.world.people:
				if n.alive and n.center().distance_to(p) < 9.0 and G.world.clear(p + Vector3.UP * 0.2, n.eye()):
					n.stun(4.5)
			if G.player.eye().distance_to(p) < 9.0 and G.world.clear(p + Vector3.UP * 0.2, G.player.eye()):
				G.player.blind(G.player.eye().distance_to(p))
		"smoke":
			G.fx.smoke(p)
			G.play("taser", p, 0.5, 0.6)
		"molotov":
			G.fx.fire(p)

static func gib(b: Body, seg: int, t := 0.0) -> Item:
	# a severed piece: its own little body frozen in the pose it came off in
	var it := Item.new()
	it.kind = "gib"
	it.id = "gib"
	it.label = "Severed head" if seg == 1 else "Severed limb"
	var pv: Transform3D = b.bone(Body.PIVOT[seg]).orthonormalized()
	if t > 0.0:
		pv.origin = pv.origin.lerp(b.at(Body.ENDS[seg]), t)
	var bones: Dictionary = {1: ["Head", "", 0.10], 2: ["Head", "", 0.08], 3: ["LeftArm", "LeftHand", 0.05], 4: ["LeftForeArm", "LeftHand", 0.05], 5: ["LeftHand", "LeftHandMiddle2", 0.04], 6: ["RightArm", "RightHand", 0.05], 7: ["RightForeArm", "RightHand", 0.05], 8: ["RightHand", "RightHandMiddle2", 0.04], 9: ["LeftUpLeg", "LeftFoot", 0.07], 10: ["LeftLeg", "LeftFoot", 0.06], 11: ["RightUpLeg", "RightFoot", 0.07], 12: ["RightLeg", "RightFoot", 0.06]}
	var B: Array = bones[seg]
	var e: Vector3 = pv.affine_inverse() * (b.at(B[1]) if B[1] != "" else pv * (Body.rest.Head.basis.inverse() * Vector3(0, 0.12, 0.01)))
	G.world.add_child(it)
	it.global_transform = pv
	var xf := b.global_transform
	if b.get_parent():
		b.get_parent().remove_child(b)
	b.top_level = false
	it.add_child(b)
	b.transform = pv.affine_inverse() * xf
	it.gib_body = b
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var c := CapsuleShape3D.new()
	c.radius = B[2]
	c.height = maxf(e.length() + B[2] * 1.4, B[2] * 2.01)
	cs.shape = c
	cs.transform = Transform3D(Basis(Quaternion(Vector3.UP, e.normalized())), e * 0.5) if e.length() > 0.01 else Transform3D()
	it.add_child(cs)
	it.half = Vector3.ONE * B[2] + e.abs() * 0.4
	it._phys(4.0 if seg < 3 else 3.0)
	it.life = 60.0
	return it
