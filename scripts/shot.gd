extends Node3D
const MT := preload("res://scripts/paint.gd")
# A rocket, a 40 mm grenade or a crossbow bolt on its way.
var vel := Vector3.ZERO
var what := "rocket"
var t := 0.0
var puff := 0.0
var from: Node
var nose := 0.0

static func go(gun: Node3D, o: Vector3, d: Vector3, kind: String) -> void:
	var s = load("res://scripts/shot.gd").new()
	s.what = kind
	s.from = gun
	G.world.add_child(s)
	s.global_position = o
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	s.global_basis = Basis(d, up, d.cross(up)).orthonormalized()
	s.vel = d * {"rocket": 38.0, "bolt": 82.0}.get(kind, 62.0)
	var mi = MT.inst(G.mesh(gun.id + ":mag" if kind != "g40" else "Ammo:g40"))
	s.add_child(mi)
	if kind == "bolt":
		s.nose = mi.mesh.get_aabb().end.x
	if kind == "rocket":  # the blast out of the back
		var b: Vector3 = gun.global_transform * Vector3(-0.45, gun.D.muzzle.y, 0)
		G.fx.emit("boomsmoke", b, -d)
		G.fx.muzzle(b, -d, 2.0)
		for n in G.world.people:
			var v: Vector3 = n.center() - b
			if n.alive and v.length() < 2.2 and v.normalized().dot(-d) > 0.8:
				n.blast(b, 60.0, 5.0)

func _physics_process(dt: float) -> void:
	t += dt
	if what == "bolt":
		arrow(dt)
		return
	var p := global_position
	vel.y -= (2.2 if what == "rocket" else 9.8) * dt
	if what == "rocket" and t < 0.8:
		vel += vel.normalized() * 60.0 * dt
	var step := vel * dt
	var h: Dictionary = G.world.bullet(p, step.normalized(), step.length(), null, 0.05)
	if h.has("n") or h.has("obj") or h.has("npc") or h.has("target"):
		if h.has("npc") and h.npc.alive:  # a direct hit
			h.npc.blast(h.p - step.normalized() * 0.3, 260.0, 12.0)
		boom(h.p - step.normalized() * 0.15)
		return
	global_position = p + step
	var d := vel.normalized()
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	global_basis = Basis(d, up, d.cross(up)).orthonormalized()
	puff -= dt
	if puff <= 0.0:
		puff = 0.035
		G.fx.emit("dust" if what != "rocket" else "boomsmoke" if int(t * 28.0) % 4 == 0 else "dust", p, -d)
	if t > 6.0 or global_position.y < -60.0:
		queue_free()
func boom(at: Vector3) -> void:
	if what == "rocket":
		G.fx.explode(at, 7.5, 320.0)
	else:
		G.fx.explode(at, 5.0, 190.0)
	queue_free()

# ---- the crossbow
var hung: RigidBody3D  # somebody on their way to the wall
func arrow(dt: float) -> void:
	if hung:
		drag(dt)
		return
	vel.y -= 3.5 * dt
	var d := vel.normalized()
	var tip := global_position + d * nose
	var h: Dictionary = G.world.bullet(tip - d * 0.25, d, vel.length() * dt + 0.25, null, 0.015)
	if h.has("npc"):
		var n = h.npc
		if n.guard_vis:
			var sp: Vector3 = n.shield_hit(tip - d * 0.25, d)
			if sp != Vector3.INF:
				n.shield_dent(sp, 40.0)
				land(sp, d, null)
				return
		var was: bool = n.alive
		n.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": d, "dmg": 190.0, "gun": "", "pellets": 1, "dist": 2.0, "mine": true, "ammo": "", "melee": false})
		G.play("xbow_hit", h.p, 1.0)
		if is_instance_valid(n) and not n.gone:
			stick(n.body, h.bone, h.p + d * 0.10, d)
			var rb: RigidBody3D = n.body.rag.get(h.bone, n.body.rag.get("Spine1")) if n.body.rag.size() else null
			if was and not n.alive and rb and is_instance_valid(rb):
				hung = rb
				t = 0.0
				visible = false
				vel = d
				n.body.set_meta("asleep", false)
				return
		queue_free()
		return
	if h.has("target"):
		h.target.hit(from.global_position if is_instance_valid(from) else tip)
	if h.has("obj") or h.has("target"):
		var o = h.get("obj")
		if o is Item:
			o.sleeping = false
			if not o.freeze:
				o.apply_impulse(d * 2.5, h.p - o.global_position)
			o.damaged(60.0, h.p)
		elif o is Car:
			o.damaged(30.0, h.p)
		elif o is Door:
			if o.locked:
				o.shot(h.p, 1, tip)
		land(h.p, d, o if o is Node3D else null)
		return
	global_position += vel * dt
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	global_basis = Basis(d, up, d.cross(up)).orthonormalized()
	if t > 5.0:
		queue_free()
# left in a wall: pull it out and use it again
func land(p: Vector3, d: Vector3, o) -> void:
	G.play("xbow_hit", p, 1.0, 1.15)
	G.world.noise(p, 6)
	if o is Item or o is Car or o is Door:
		var mi = MT.inst(G.mesh("Crossbow:mag"))
		o.add_child(mi)
		mi.global_transform = lay(p + d * 0.05, d)
		get_tree().create_timer(25.0).timeout.connect(func(): if is_instance_valid(mi): mi.queue_free())
	else:
		G.fx.emit("dust", p, -d, 0.5)
		var m := Item.make("mag", "Crossbow")
		m.rounds = 1
		G.world.add_child(m)
		m.global_transform = lay(p + d * 0.05, d)
		m.freeze = true
		m.free_home = true
		m.home = m.global_transform
		m.life = 60.0
	queue_free()
func lay(p: Vector3, d: Vector3) -> Transform3D:
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	return Transform3D(Basis(d, up, d.cross(up)).orthonormalized(), p - d * nose)
func stick(b: Body, bn: String, p: Vector3, d: Vector3) -> void:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bn if b.skel.find_bone(bn) >= 0 else "Spine1"
	b.skel.add_child(ba)
	var mi = MT.inst(G.mesh("Crossbow:mag"))
	ba.add_child(mi)
	mi.transform = b.bone(ba.bone_name).affine_inverse() * lay(p, d)
# whoever it killed flies back with it, and hangs there if there is a wall
func drag(_dt: float) -> void:
	if not is_instance_valid(hung) or t > 0.55:
		queue_free()
		return
	hung.sleeping = false
	hung.linear_velocity = vel * 8.5 + Vector3.UP * 0.6
	var r: Dictionary = G.world.ray(hung.global_position, hung.global_position + vel * 0.30, 1)
	if r and absf(r.normal.y) < 0.5:
		var j := PinJoint3D.new()
		hung.add_child(j)
		j.global_position = r.position - vel * 0.12
		j.node_a = j.get_path_to(hung)
		hung.linear_velocity = Vector3.ZERO
		G.play("xbow_hit", r.position, 1.1, 0.85)
		G.fx.blood(r.position - vel * 0.1, vel, 1.2)
		G.game.event("pinned")
		queue_free()
