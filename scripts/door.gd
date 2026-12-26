class_name Door
extends AnimatableBody3D
const MT := preload("res://scripts/paint.gd")
# A swinging door you can push, pull by the edge, kick open or shoulder through.
var a := 0.0
var v := 0.0
var base := 0.0
var lim := 1.6
var w := 0.9
var h := 2.1
var held = null
var way := 1.0
var half: Vector3
var ctr: Vector3
var by_npc := 0.0
var locked := false
var lock_hp := 1.0
var gap := 0.0
func setup(d: Dictionary, mesh: ArrayMesh) -> Door:
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	var mi := MT.inst(mesh, false)
	mi.scale = Vector3.ONE * float(d.s)
	add_child(mi)
	var bb := mesh.get_aabb()
	half = bb.size * 0.5 * float(d.s)
	ctr = bb.get_center() * float(d.s)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = (half * 2.0).max(Vector3.ONE * 0.05) - Vector3(0.04, 0.02, 0.0)
	cs.shape = b
	cs.position = ctr
	add_child(cs)
	position = Vector3(d.p[0], d.p[1], d.p[2])
	base = d.a
	w = maxf(half.x, half.z) * 2.0
	h = half.y * 2.0
	rotation.y = base
	way = signf(ctr.x) if absf(ctr.x) > absf(ctr.z) else signf(ctr.z)
	set_physics_process(false)
	return self
func tip() -> Vector3:
	return to_global(Vector3(ctr.x * 1.85, clampf(ctr.y, 0.9, 1.05), ctr.z * 1.85))
func can_hold(p: Vector3) -> bool:
	var l := to_local(p)
	var c := l.clamp(ctr - half, ctr + half)
	return c.distance_to(l) < 0.13 and Vector2(l.x, l.z).length() > w * 0.45
func hold(hd) -> void:
	held = hd
	if locked:
		rattle()
	hd.set_meta("door_l", to_local(hd.palm_goal().origin).clamp(ctr - half, ctr + half))
	set_physics_process(true)
	G.play("dry", tip(), 0.5, 0.6)
func unhold(_h) -> void:
	held = null
func handle_at(hd) -> Vector3:
	return to_global(hd.get_meta("door_l"))
func shove(from: Vector3, k: float) -> void:
	if locked:
		return
	var l := to_local(from)
	var s := signf(l.z if half.x > half.z else l.x)
	if s == 0:
		s = 1
	v = (s if half.x > half.z else -s) * way * k
	set_physics_process(true)
# ---- breaching
func rattle() -> void:
	G.play("wood", tip(), 0.5, 1.5, 4.0, 0.3)
	G.game.hint("locked", "Locked. Hit it hard with your fists or run into it, shoot the lock off, or stick a breach charge on it.")
func unlock() -> void:
	locked = false
# somebody or something hits the door from p; k = how much of the lock that takes
func bash(from: Vector3, k: float) -> void:
	if not locked or gap > G.now:
		return
	gap = G.now + 0.28
	lock_hp -= k
	G.play("crash" if k > 0.8 else "wood", tip(), 1.0, 0.8, 7.0)
	G.fx.emit("dust", tip(), Vector3.UP, 0.6)
	G.world.noise(tip(), 11.0)
	if lock_hp > 0.0:
		return
	locked = false
	shove(from, 9.0)
	G.play("crash", tip(), 1.2, 0.9, 9.0)
	for i in 4:
		G.fx.emit("dust", to_global(ctr + Vector3(half.x * randf_range(-1, 1), half.y * randf_range(-1, 1), half.z * randf_range(-1, 1))), Vector3.UP)
	G.game.breached(self, from)
# rounds into the lock: a shotgun takes it off, a pistol needs a few
func shot(at: Vector3, pellets: int, from: Vector3) -> void:
	if locked and at.distance_to(tip()) < 0.42:
		gap = 0.0
		bash(from, 0.22 if pellets > 1 else 0.3)
func _physics_process(dt: float) -> void:
	if locked:
		v = 0.0
		a = 0.0
		rotation.y = base + sin(G.now * 40.0) * (0.006 if held else 0.0)
		if held and Vector2(held.palm_goal().origin.x - handle_at(held).x, held.palm_goal().origin.z - handle_at(held).z).length() > 0.3:
			rattle()
			held.release()
		if held == null:
			rotation.y = base
			set_physics_process(false)
		return
	if held:
		var q: Vector3 = held.palm_goal().origin - global_position
		var l: Vector3 = held.get_meta("door_l")
		var want := wrapf(atan2(-q.z, q.x) - atan2(-l.z, l.x) - base, -PI, PI)
		var na := clampf(want, -lim, lim)
		v = (na - a) / dt
		v = clampf(v, -9, 9)
		a += v * dt
		if Vector2(q.x, q.z).distance_to(Vector2((handle_at(held) - global_position).x, (handle_at(held) - global_position).z)) > 0.45:
			held.release()
	else:
		a += v * dt
		v *= exp(-2.6 * dt)
	if absf(a) > lim:
		a = signf(a) * lim
		if absf(v) > 1.5:
			G.play("wood", tip(), 0.6)
	if absf(a) > lim - 0.001:
		v = 0
	rotation.y = base + a
	if held == null and absf(v) < 0.02:
		v = 0
		set_physics_process(false)
# called a few times a second for doors near people
func push_check(P: Player) -> void:
	if locked:
		if P.velocity.length() > 3.1 and touch(P.chest(), 0.42):
			bash(P.chest(), 0.55)
		for hd in [P.L, P.R]:
			if hd.door == self:
				continue
			var q: Vector3 = hd.palm_goal().origin
			var sp: float = (hd.throw_vel() as Vector3).length()
			if hd.item is Item and hd.item.kind == "melee":
				q = hd.item.to_global(Data.MELEE[hd.item.id].tip)
				sp *= 1.6
			if sp > 2.0 and touch(q, 0.20):
				hd.buzz(1.0, 0.1)
				bash(P.chest(), clampf(sp * 0.13, 0.3, 0.7))
		return
	for p in [P.chest(), P.L.palm_goal().origin, P.R.palm_goal().origin]:
		var l := to_local(p)
		var thin := l.z if half.x > half.z else l.x
		var along := (l.x if half.x > half.z else l.z) * way
		if absf(thin) < 0.27 and along > 0.12 and along < w + 0.1 and l.y > ctr.y - half.y and l.y < ctr.y + half.y:
			shove(p, 1.9 if P.velocity.length() < 4 else 4.5)
			return
func touch(p: Vector3, r: float) -> bool:
	var l := to_local(p)
	return l.clamp(ctr - half, ctr + half).distance_to(l) < r
