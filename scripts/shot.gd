extends Node3D
const MT := preload("res://scripts/paint.gd")
# A rocket or a 40 mm grenade on its way.
var vel := Vector3.ZERO
var what := "rocket"
var t := 0.0
var puff := 0.0
var from: Node

static func go(gun: Node3D, o: Vector3, d: Vector3, kind: String) -> void:
	var s = load("res://scripts/shot.gd").new()
	s.what = kind
	s.from = gun
	G.world.add_child(s)
	s.global_position = o
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	s.global_basis = Basis(d, up, d.cross(up)).orthonormalized()
	s.vel = d * (38.0 if kind == "rocket" else 62.0)
	var mi = MT.inst(G.mesh(gun.id + ":mag" if kind == "rocket" else "Ammo:g40"))
	s.add_child(mi)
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
