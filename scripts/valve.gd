extends Node3D
# A gas valve that leaks until somebody screws it shut: take the wheel and turn it.
const MT := preload("res://scripts/paint.gd")
const HUB := 1.02  # height of the wheel
const NEED := 9.0  # about one and a half turns
var turn := 0.0
var wheel: Node3D
var steam: CPUParticles3D
var snd: AudioStreamPlayer3D
var l: Label3D
var on := {}
var squeak := 0.0
var shut := false

func bit(par: Node3D, m: Mesh, c: Color, p: Vector3, r := Vector3.ZERO, rough := 0.5) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mt := MT.plain(c)
	mt.set_shader_parameter("rough", rough)
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	mi.rotation = r
	par.add_child(mi)
func cyl(r: float, h: float, n := 14) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = n
	m.rings = 0
	return m
func ring(a: float, b: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = a
	m.outer_radius = b
	m.rings = 28
	m.ring_segments = 8
	return m
func setup() -> Node3D:
	var steel := Color(0.16, 0.17, 0.18)
	var red := Color(0.42, 0.022, 0.014)
	bit(self, cyl(0.17, 0.03, 18), steel, Vector3(0, 0.015, 0))
	bit(self, cyl(0.085, 0.70), Color(0.34, 0.24, 0.02), Vector3(0, 0.36, 0))
	bit(self, cyl(0.135, 0.035, 18), steel, Vector3(0, 0.55, 0))
	bit(self, cyl(0.135, 0.035, 18), steel, Vector3(0, 0.60, 0))
	bit(self, cyl(0.10, 0.17), Color(0.34, 0.24, 0.02), Vector3(0, 0.72, 0))
	bit(self, cyl(0.05, 0.30), Color(0.34, 0.24, 0.02), Vector3(0.12, 0.72, 0), Vector3(0, 0, PI / 2))
	bit(self, cyl(0.075, 0.03), steel, Vector3(0.27, 0.72, 0), Vector3(0, 0, PI / 2))
	for i in 6:
		bit(self, cyl(0.014, 0.10, 6), steel, Vector3(cos(i * TAU / 6) * 0.115, 0.575, sin(i * TAU / 6) * 0.115))
	bit(self, cyl(0.018, 0.24, 8), Color(0.42, 0.42, 0.43), Vector3(0, 0.91, 0), Vector3.ZERO, 0.25)
	wheel = Node3D.new()
	wheel.position.y = HUB
	add_child(wheel)
	bit(wheel, ring(0.145, 0.178), red, Vector3.ZERO)
	bit(wheel, cyl(0.034, 0.05), red, Vector3.ZERO)
	for i in 3:
		bit(wheel, cyl(0.012, 0.31, 6), red, Vector3.ZERO, Vector3(PI / 2, i * PI / 3, 0))
	steam = CPUParticles3D.new()
	steam.mesh = (G.fx.bursts.boomsmoke[0] as CPUParticles3D).mesh
	steam.amount = 26
	steam.lifetime = 0.9
	steam.direction = Vector3(1, 0.55, 0)
	steam.spread = 9.0
	steam.gravity = Vector3(0, 1.6, 0)
	steam.initial_velocity_min = 3.0
	steam.initial_velocity_max = 4.4
	steam.damping_min = 2.0
	steam.damping_max = 3.0
	steam.scale_amount_min = 0.25
	steam.scale_amount_max = 0.5
	var c := Curve.new()
	c.add_point(Vector2(0, 0.12))
	c.add_point(Vector2(1, 1))
	steam.scale_amount_curve = c
	steam.color = Color(0.82, 0.85, 0.88, 0.20)
	steam.position = Vector3(0.29, 0.72, 0)
	add_child(steam)
	snd = AudioStreamPlayer3D.new()
	snd.stream = G.looped(G.stream("steam"))
	snd.unit_size = 3.5
	snd.max_distance = 45.0
	snd.position.y = 0.8
	add_child(snd)
	snd.play.call_deferred()
	l = Label3D.new()
	l.font_size = 60
	l.pixel_size = 0.0012
	l.modulate = Color(1.0, 0.72, 0.2)
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 1.36
	add_child(l)
	return self
# is this hand on the wheel?
func near(p: Vector3) -> bool:
	var q := to_local(p) - Vector3(0, HUB, 0)
	return absf(q.y) < 0.17 and Vector2(q.x, q.z).length() < 0.33
func _physics_process(dt: float) -> void:
	squeak -= dt
	if shut:
		return
	for h in [G.player.L, G.player.R]:
		var x: Transform3D = h.palm_goal()
		if not (h.closed and h.empty() and near(x.origin)):
			on.erase(h)
			continue
		var q := to_local(x.origin)
		var a := atan2(q.z, q.x)
		var far := Vector2(q.x, q.z).length()
		var f: Vector3 = global_basis.inverse() * x.basis.x  # turning the wrist over the hub counts too
		var b := atan2(f.z, f.x)
		if not on.has(h):
			on[h] = {"a": a, "b": b, "s": 0.0, "top": 0.0}
			h.buzz(0.4, 0.04)
			continue
		var s: Dictionary = on[h]
		var d := wrapf(a - s.a, -PI, PI) if far > 0.07 else wrapf(b - s.b, -PI, PI)
		s.a = a
		s.b = b
		if absf(d) > 0.9:
			continue
		s.s += d
		wheel.rotate_y(-d)
		var gain: float = absf(s.s) - s.top
		if gain > 0.0:
			s.top = absf(s.s)
			turn += gain
			if gain > 0.004:
				h.buzz(0.18 + 0.3 * turn / NEED, 0.02)
				if squeak <= 0.0:
					squeak = 0.42
					G.play("valve", wheel.global_position, 0.8, 1.0 + 0.25 * turn / NEED, 3.0)
	var k := clampf(turn / NEED, 0.0, 1.0)
	steam.speed_scale = 1.0 - 0.45 * k
	steam.color.a = 0.20 * (1.0 - k * 0.8)
	snd.volume_db = linear_to_db(1.0 - k * 0.85)
	snd.pitch_scale = 1.0 + 0.5 * k
	if k >= 1.0:
		shut = true
		steam.emitting = false
		snd.stop()
		l.text = "Shut"
		l.modulate = Color(0.4, 1.0, 0.5)
		G.play("clang", global_position + Vector3.UP, 0.7, 0.8)
		G.game.valve_shut(self)
	else:
		l.text = "%d%%" % int(k * 100) if on.size() else "Turn"
