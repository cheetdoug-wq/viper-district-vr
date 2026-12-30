extends Node3D
# The flamethrower's flame: a stream of fire that lights up whatever it washes over.
const FAR := 8.5
var gun: Node3D
var on := 0.0
var tick := 0.0
var lay := 0.0
var core: CPUParticles3D
var snd: AudioStreamPlayer3D

func setup(g: Node3D) -> void:
	gun = g
	setup_flame(g.D.muzzle)
func setup_flame(at: Vector3) -> void:
	position = at
	core = G.fx.flame(56)
	core.lifetime = 0.62
	core.local_coords = false
	core.direction = Vector3.RIGHT
	core.spread = 5.0
	core.gravity = Vector3(0, 1.0, 0)
	core.initial_velocity_min = 11.0
	core.initial_velocity_max = 15.0
	core.scale_amount_min = 0.35
	core.scale_amount_max = 1.35
	var c := Curve.new()
	c.add_point(Vector2(0, 0.10))
	c.add_point(Vector2(0.35, 0.55))
	c.add_point(Vector2(0.8, 1.0))
	c.add_point(Vector2(1, 0.3))
	core.scale_amount_curve = c
	core.emitting = false
	add_child(core)
	snd = AudioStreamPlayer3D.new()
	snd.stream = G.looped(G.stream("flame"))
	snd.unit_size = 7.0
	add_child(snd)
# in somebody else's hands
var foe: NPC
func serve(n: NPC, at: Vector3) -> void:
	foe = n
	setup_flame(at)
func push() -> void:
	if on <= 0.0:
		G.play("whoosh", global_position, 1.0, 0.8, 6.0)
		snd.play()
	on = 0.14
	core.emitting = true
func _physics_process(dt: float) -> void:
	if on <= 0.0:
		return
	on -= dt
	if on <= 0.0:
		core.emitting = false
		snd.stop()
		return
	tick -= dt
	lay -= dt
	if tick > 0.0:
		return
	tick = 0.1
	var o := global_position
	var d := global_basis.x.normalized()
	G.world.noise(o, 22)
	G.fx.flash = 0.5
	RenderingServer.global_shader_parameter_set("g_flash", Vector4(o.x + d.x * 2.0, o.y + d.y * 2.0, o.z + d.z * 2.0, 3.0))
	var h: Dictionary = G.world.ray(o - d * 0.4, o + d * FAR, 1 | 32 | 128)
	var L: float = o.distance_to(h.position) if h else FAR
	if foe:  # it is you they are cooking
		if not is_instance_valid(foe) or not foe.alive:
			return
		var P: Player = G.player
		var tp: Vector3 = (foe.foe_chest() - o).normalized()
		d = (d + tp * 2.0).normalized()
		core.global_basis = Basis(d, Vector3.UP.cross(d).normalized().cross(d) * -1.0, Vector3.UP.cross(d).normalized() * -1.0) if absf(d.y) < 0.95 else core.global_basis
		var c2: Vector3 = P.chest()
		var k2 := (c2 - o).dot(d)
		if k2 > 0.2 and k2 < L and (o + d * k2).distance_to(c2) < 0.4 + k2 * 0.10 and G.world.clear(o, c2):
			P.damage(3.2, o, true)
			G.play("hit", c2, 0.4, 0.7, 3.0, 0.5)
		for n in G.world.people.duplicate():
			var q: Vector3 = n.center()
			var k3 := (q - o).dot(d)
			if n.team != "crim" and n.alive and k3 > 0.2 and k3 < L and (o + d * k3).distance_to(q) < 0.4 + k3 * 0.10 and G.world.clear(o, q):
				n.hit({"p": q, "seg": 0, "bone": "Spine2", "d": d, "dmg": 3.0, "melee": true})
		if h and lay <= 0.0 and G.fx.fires.size() < 6:
			lay = 0.6
			G.fx.fire(h.position + h.normal * 0.12, 0.7, 3.5, true)
		return
	for n in G.world.people.duplicate():
		var c: Vector3 = n.center()
		var k := (c - o).dot(d)
		if k < 0.2 or k > L + 0.5:
			continue
		if (o + d * k).distance_to(c) > 0.42 + k * 0.10 or not G.world.clear(o, c):
			continue
		if not n.alive:
			n.body.par("burn", 0.9)
		elif n.team == "crim" and not n.dummy:
			n.light_up(4.0)
			n.burn(0.16)
		else:
			n.hit({"p": c, "seg": 0, "bone": "Spine2", "d": d, "dmg": 5.0, "melee": true, "mine": true})
	if h and lay <= 0.0 and G.fx.fires.size() < 12:
		var at: Vector3 = h.position + h.normal * 0.12
		for f in G.fx.fires:
			if f.global_position.distance_to(at) < 0.9:
				return
		lay = 0.3
		G.fx.fire(at, 0.8, 5.5, true)
	elif not h and lay <= 0.0:
		lay = 0.3
