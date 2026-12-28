class_name Heli
extends AnimatableBody3D
const MT := preload("res://scripts/paint.gd")
# The police helicopter. You ride in the open right-hand door; the pilot follows the chase, then sets you down.
var rider = null  # Player
var driver = null  # nobody but the pilot flies it
var linear_velocity := Vector3.ZERO
var angular_velocity := Vector3.ZERO
var state := "follow"  # follow, bring, land, down, away
var chase: Car = null
var trail: PackedVector3Array = []
var pos := Vector3.ZERO
var yaw := 0.0
var tilt := Vector2.ZERO
var pad := Vector3.ZERO
var rotor: Node3D
var tail: Node3D
var disc: MeshInstance3D
var snd: AudioStreamPlayer3D
var spin := 1.0
var t := 0.0
var down_t := 0.0
var seat_at := Vector3(0.74, 2.12, 0.86)
const ROPE_AT := Vector3(0.72, 2.74, 1.36)  # the arm above the door
var rope  # scripts/rope.gd
var circle := Vector3.INF  # state "circle": round and round this spot
var ring_r := 24.0
var ring_h := 17.0
var ring_a := 0.0
var ring_v := 6.5
var stops: Array = []  # state "fly": where to go next, the last one is where it hovers
var evac := false  # waits on the ground for you
var mates: Array = []  # officers sitting inside: [body, kind]
var pilot: Body
var glass: MeshInstance3D

func setup() -> Heli:
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	var H: Dictionary = load("res://gen/heli.res").d
	add_child(MT.inst(H.Heli))
	add_child(MT.inst(H.HeliIn))
	glass = MT.inst(H.HeliGlass)
	add_child(glass)
	rotor = Node3D.new()
	add_child(rotor)
	rotor.add_child(MT.inst(H.HeliRotor))
	tail = Node3D.new()
	add_child(tail)
	tail.position = H.tail
	tail.add_child(MT.inst(H.HeliTail))
	disc = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(11.9, 11.9)
	disc.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _disc_tex()
	m.albedo_color = Color(0.05, 0.05, 0.06, 0.5)
	disc.material_override = m
	disc.rotation.x = -PI / 2
	disc.position.y = 3.62
	add_child(disc)
	for b in [[Vector3(3.6, 0.95, 1.7), Vector3(0.7, 0.52, 0)], [Vector3(1.6, 1.9, 1.9), Vector3(-1.0, 1.95, 0)], [Vector3(1.7, 1.5, 1.7), Vector3(2.6, 1.7, 0)], [Vector3(6.2, 0.7, 0.7), Vector3(-5.0, 2.1, 0)], [Vector3(3.6, 0.5, 1.6), Vector3(0.6, 3.05, 0)], [Vector3(1.6, 1.7, 0.7), Vector3(0.7, 1.9, -0.55)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b[0]
		c.shape = s
		c.position = b[1]
		add_child(c)
	pilot = Body.new().setup("criminal", {"who": "Pilot_Male_01"}, true)
	add_child(pilot)
	snd = AudioStreamPlayer3D.new()
	snd.stream = G.looped(G.stream("rotor"))
	snd.unit_size = 9
	snd.volume_db = -9
	add_child(snd)
	snd.position = Vector3(0, 3.4, 0)
	return self
static var disc_tex: ImageTexture
static func _disc_tex() -> ImageTexture:
	if disc_tex:
		return disc_tex
	var im := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var p := Vector2(x - 63.5, y - 63.5) / 64.0
			var l := p.length()
			im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - l) * 20.0, 0, 1) * (0.55 + 0.45 * smoothstep(0.86, 0.9, l)) * smoothstep(0.05, 0.2, l) * 0.42))
	im.generate_mipmaps()
	disc_tex = ImageTexture.create_from_image(im)
	return disc_tex
func _ready() -> void:
	snd.play()
	pose_pilot()
func pose_pilot() -> void:
	pilot.sit(Vector3(2.02, 2.13, -0.42), PI / 2)

# ---- the same few things a car offers whoever sits in it
func point_vel(p: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(p - global_position)
func seat(P: Player) -> void:
	var s := global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), seat_at)
	P.global_position = s.origin - Vector3.UP * 0.8
	P.global_rotation = Vector3.ZERO
	P.origin.global_transform = s * P.seat_fix
	P.velocity = Vector3.ZERO
func grab(h: Hand) -> bool:
	if rope and is_instance_valid(rope) and rider and rope.near(h.palm_goal().origin):
		rope.mount(rider, h)
		return true
	return false
# officers on the bench across from the door
func seat_mates(kinds: Array) -> void:
	for i in mini(kinds.size(), 2):
		var b: Body = Body.new().setup("criminal", NPC.dress(kinds[i]), true)
		add_child(b)
		b.sit([Vector3(-0.18, 2.14, -0.42), Vector3(1.02, 2.14, -0.42)][i], [PI / 2, -PI / 2][i])
		mates.append([b, kinds[i]])
func drop_rope(ground: float) -> void:
	rope = load("res://scripts/rope.gd").new().setup(self, ground)
	add_child(rope)
	G.play("rope_drop", to_global(ROPE_AT), 0.9)
	rope_t = 0.0
var rope_t := 0.0
var sent := 0
func rope_tick(dt: float) -> void:
	if rope == null or not is_instance_valid(rope):
		return
	rope_t += dt
	if sent < mates.size() and rope_t > 1.3 + sent * 1.5:
		mates[sent][0].visible = false
		rope.send(mates[sent][1], sent)
		sent += 1
	if rider and rope.ready_() and rope_t > 0.6:
		for h in [rider.L, rider.R]:
			if h.pressed("a") and not (h.item is Gun):
				rope.mount(rider)
				return
	if state == "hover" and rider == null and sent >= mates.size() and not rope.busy() and not rope.gone:
		rope.let_fall()
		away()
func unhold(_h: Hand) -> void:
	pass
func board(P: Player) -> void:
	rider = P
	P.car = self
	P.col.disabled = true
	P.velocity = Vector3.ZERO
	P.climbers.clear()
	P.recentre_seat()
	seat(P)
	P.turn(0)
func leave() -> void:
	if rider == null or state != "down":
		return
	var P: Player = rider
	rider = null
	P.car = null
	P.col.disabled = false
	var p := to_global(Vector3(0.75, 0.0, 2.3))
	var y := P.head_yaw()
	P.origin.global_transform = Transform3D(Basis(Vector3.UP, y - atan2(-(-P.cam.transform.basis.z).x, -(-P.cam.transform.basis.z).z)), P.origin.global_position)
	P.teleport(Vector3(p.x, pad.y + 0.03, p.z), y)
	collision_layer = 1
	G.game.heli_left()

# ---- flying
func start(c: Car) -> void:
	chase = c
	var f := c.global_basis.x
	pos = c.global_position - f * 17.0 + Vector3.UP * 14.0
	trail = [c.global_position - f * 17.0, c.global_position]
	yaw = want_yaw()
	global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
func want_yaw() -> float:
	# the right-hand door looks past the car; the nose stays 55 degrees off to the left of it
	var d := chase.global_position - pos
	return atan2(-d.z, d.x) + 0.96 if Vector2(d.x, d.z).length() > 2.0 else yaw
var gap := 17.0  # how far behind the chase, and how high
var hang := 13.0
var face_to := Vector3.INF
func fly_to(list: Array, look_ := Vector3.INF) -> void:
	stops = list
	face_to = look_
	state = "fly"
# the arm with the rope goes over the spot, not the middle of the cabin
func hang_at(p: Vector3) -> Vector3:
	var o := Basis(Vector3.UP, yaw) * Vector3(ROPE_AT.x, 0, ROPE_AT.z)
	return Vector3(p.x - o.x, p.y, p.z - o.z)
func circle_at(c: Vector3, r: float, h: float, v := 6.5) -> void:
	circle = c
	ring_r = r
	ring_h = h
	ring_v = v
	ring_a = atan2(pos.z - c.z, pos.x - c.x)
	state = "circle"
# a clear street to come in over: straight above the spot
func away(from := Vector3.INF) -> void:
	pad = pos if from == Vector3.INF else from
	state = "up"
func park() -> void:
	state = "wait"
	visible = false
	snd.stop()
# back for you: comes in from wherever it is, or from the edge of the map
func pick_up(at: Vector3) -> void:
	if state == "wait":
		pos = at + Vector3(70, 30, 60)
		yaw = atan2(60.0, -70.0)
		linear_velocity = Vector3.ZERO
		global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	visible = true
	if not snd.playing:
		snd.play()
	rope = null
	evac = true
	step_t = 0.0
	bring_down(at)
var step_t := 0.0  # how long you have been standing in the door
# the officers who are still up climb in with you
func load_mates() -> void:
	var i := 0
	for n in G.world.people.duplicate():
		if n.team == "cop" and n.alive and n.ride == null and i < 2:
			if i >= mates.size():
				var b: Body = Body.new().setup("criminal", n.body.look, true)
				add_child(b)
				b.sit([Vector3(-0.18, 2.14, -0.42), Vector3(1.02, 2.14, -0.42)][i], [PI / 2, -PI / 2][i])
				mates.append([b, n.kind])
			mates[i][0].visible = true
			i += 1
			G.world.remove_npc(n)
func door_spot() -> Vector3:
	return to_global(Vector3(0.75, 0.0, 1.7))
func bring_down(at: Vector3) -> void:
	pad = at
	state = "bring"
func roofs(p: Vector3) -> float:
	# how high the houses under p and just ahead go
	var top := 0.0
	for o in [Vector3.ZERO, Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7), Vector3(0, 0, -7)]:
		var h: Dictionary = G.world.ray(p + o + Vector3.UP * 60.0, p + o + Vector3.DOWN * 60.0, 1, [get_rid()])
		if h:
			top = maxf(top, h.position.y)
	return top
var roof := 0.0
var roof_t := 0.0
var room := Vector3.ZERO  # away from walls the rotor gets close to
var room_t := 0.0
var shove := Vector3.ZERO
var goal0 := Vector3.INF
var ease_v := Vector3.ZERO
func _physics_process(dt: float) -> void:
	if state == "wait":  # out of sight until it is called back
		return
	t += dt
	var goal := pos
	var top_v := 21.0
	var wy := yaw
	roof_t -= dt
	match state:
		"follow", "away":
			if chase == null or not is_instance_valid(chase):
				goal = pos + global_basis.x * 24.0 + Vector3.UP * 2.0  # home it goes
				if rider == null and pos.distance_to(G.player.global_position) > 170.0:
					if G.game.needs_heli():
						park()
					else:
						queue_free()
					return
			else:
				var c := chase.global_position
				if trail.is_empty() or trail[trail.size() - 1].distance_to(c) > 2.0:
					trail.append(c)
				# stay a few houses behind, over the street it drove down
				var back := gap if state == "follow" else 26.0
				var left := back
				var p := c
				var i := trail.size() - 1
				while i >= 0:
					var d := p.distance_to(trail[i])
					if d >= left:
						p = p.lerp(trail[i], left / maxf(d, 0.01))
						break
					left -= d
					p = trail[i]
					i -= 1
				if i > 4:
					trail = trail.slice(i - 3)
				room_t -= dt
				if room_t <= 0.0:
					room_t = 0.12
					room = Vector3.ZERO
					var q := pos + Vector3.UP * 3.6 + linear_velocity * 0.35
					for a in 8:
						var o := Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8))
						var h: Dictionary = G.world.ray(q, q + o * 9.6, 1, [get_rid()])
						if h:
							room -= o * maxf(0.0, 8.8 - q.distance_to(h.position))
				shove = shove.lerp((room * 1.6).limit_length(6.0), 1.0 - exp(-4.0 * dt))
				goal = Vector3(p.x, hang if state == "follow" else 27.0, p.z) + shove
				wy = want_yaw()
		"fly":  # over the roofs to the next stop, then hang there
			var last_ := stops.size() == 1
			var to: Vector3 = stops[0] - pos
			var flat := Vector3(to.x, 0, to.z)
			if roof_t <= 0.0:
				roof_t = 0.3
				roof = maxf(roofs(pos), roofs(pos + flat.limit_length(12.0)))
			var tip = hang_at(stops[0]) if last_ and flat.length() < 14.0 else stops[0]
			to = tip - pos
			goal = Vector3(tip.x, maxf(tip.y, roof + 5.0) if flat.length() > 3.0 else tip.y, tip.z)
			if pos.y < roof + 4.0 and flat.length() > 3.0:
				goal = Vector3(pos.x, goal.y, pos.z)
			top_v = 17.0 if not last_ or flat.length() > 16.0 else 9.0
			if flat.length() > 7.0:
				wy = atan2(-to.z, to.x)
			elif last_ and face_to != Vector3.INF:  # door towards it
				wy = atan2(-(face_to - pos).z, (face_to - pos).x) + PI / 2
			if not last_ and flat.length() < 9.0:
				stops.pop_front()
			elif last_ and to.length() < 0.8 and linear_velocity.length() < 0.8:
				state = "hover"
				G.game.heli_hover()
		"hover":
			rope_tick(dt)
			goal = hang_at(stops[0])
			top_v = 3.0
			if face_to != Vector3.INF:
				wy = atan2(-(face_to - pos).z, (face_to - pos).x) + PI / 2
		"circle":  # the door side always looks in
			ring_a += ring_v / ring_r * dt
			goal = Vector3(circle.x + cos(ring_a) * ring_r, circle.y + ring_h, circle.z + sin(ring_a) * ring_r)
			if roof_t <= 0.0:
				roof_t = 0.3
				roof = roofs(goal)
			goal.y = maxf(goal.y, roof + 5.0)
			top_v = 14.0
			wy = atan2(-(circle - pos).z, (circle - pos).x) + PI / 2 - 0.12
		"bring":
			var to := pad - pos
			to.y = 0
			if roof_t <= 0.0:
				roof_t = 0.3
				roof = maxf(roofs(pos), roofs(pos + to.limit_length(14.0)))
			goal = Vector3(pad.x, maxf(16.0, roof + 9.0), pad.z)
			if pos.y < roof + 5.0:
				goal = Vector3(pos.x, goal.y, pos.z)
			top_v = clampf(to.length() * 0.75, 4.0, 21.0)
			if to.length() < 1.2 and Vector2(linear_velocity.x, linear_velocity.z).length() < 2.5:
				state = "land"
			elif to.length() > 8.0:
				wy = atan2(-to.z, to.x)
		"land":
			goal = Vector3(pad.x, pad.y, pad.z)
			top_v = clampf((pos.y - pad.y) * 0.9 + 0.6, 0.6, 5.0)
			var off := Vector2(pad.x - pos.x, pad.z - pos.z).length()
			if off > 0.8 and pos.y > pad.y + 0.6:  # over the spot first, then down
				goal.y = pos.y
				top_v = 5.0
			if pos.y < 9.0 and randf() < dt * 14.0:
				var a := randf() * TAU
				G.fx.emit("dust", Vector3(pos.x + cos(a) * 5.0, pad.y + 0.1, pos.z + sin(a) * 5.0), Vector3(cos(a), 0.15, sin(a)), 1.0)
			if pos.y < pad.y + 0.05:
				pos.y = pad.y
				state = "down"
				down_t = 0
				linear_velocity = Vector3.ZERO
				G.play("thud", pos, 1.0, 0.7)
				if evac:
					collision_layer = 1
				G.game.heli_landed()
		"down":
			goal = pos
			down_t += dt
			if evac:
				var P: Player = G.player
				var d := P.global_position - door_spot()
				var near := rider == null and P.alive and P.car == null and P.line == null and Vector2(d.x, d.z).length() < 2.1 and absf(d.y) < 1.6
				step_t = step_t + dt if near else 0.0
				var pull: bool = near and [P.L, P.R].any(func(h): return h.pressed("a") and not (h.item is Gun) or h.closed and h.empty() and h.palm_goal().origin.distance_to(to_global(Vector3(0.72, 1.8, 0.95))) < 1.1)
				if pull or step_t > 0.7:  # walk up to the door, guns and all, and you're in
					collision_layer = 0
					board(P)
					evac = false
					state = "up"
					G.game.aboard()
			elif rider:
				for h in [rider.L, rider.R]:
					if h.pressed("a") and not (h.item is Gun) or down_t > 6.0:
						leave()
						break
			elif G.player.global_position.distance_to(pos) > 11.0:
				collision_layer = 0
				state = "up"
		"up":
			goal = pad + Vector3.UP * 30.0
			top_v = 6.0
			if pos.y > 24.0:
				state = "away"
				trail = [Vector3(pos.x, 0, pos.z)]
	var was := linear_velocity
	if state != "down":
		var lead := Vector3.ZERO
		if state in ["follow", "away", "circle"]:  # match the speed of the spot it is holding on to
			lead = (goal - goal0) / maxf(dt, 0.0001) if goal0 != Vector3.INF else Vector3.ZERO
			ease_v = ease_v.lerp(lead.limit_length(22.0), 1.0 - exp(-5.0 * dt))
			lead = ease_v
			goal0 = goal
		var v := ((goal - pos) * 1.1 + lead).limit_length(top_v)
		var acc := 9.0 if state != "land" else 4.0
		linear_velocity = linear_velocity.move_toward(v, acc * dt)
		pos += linear_velocity * dt
	var y0 := yaw
	yaw += clampf(wrapf(wy - yaw, -PI, PI) * 1.4, -0.75, 0.75) * dt
	angular_velocity = Vector3.UP * wrapf(yaw - y0, -PI, PI) / maxf(dt, 0.0001)
	var b := Basis(Vector3.UP, yaw)
	var a_ := b.inverse() * ((linear_velocity - was) / maxf(dt, 0.0001))
	var lv := b.inverse() * linear_velocity
	var k := 0.0 if state == "down" else 1.0
	tilt = tilt.lerp(Vector2(clampf(lv.x * 0.004 + a_.x * 0.006, -0.08, 0.08), clampf(lv.z * 0.004 + a_.z * 0.006, -0.08, 0.08)) * k, 1.0 - exp(-1.6 * dt))
	var bob := Vector3(sin(t * 0.9) * 0.05, sin(t * 1.3) * 0.07, cos(t * 0.7) * 0.05) * k
	global_transform = Transform3D(b * Basis(Vector3(0, 0, 1), -tilt.x) * Basis(Vector3.RIGHT, tilt.y), pos + bob)
func _process(dt: float) -> void:
	if state == "wait":
		return
	if rider:
		seat(rider)
	glass.visible = rider == null  # nobody sees it from the inside, and see-through things are slow
	rotor.rotation.y += dt * 31.0
	tail.rotation.z += dt * 47.0
	snd.pitch_scale = clampf(1.0 + linear_velocity.length() * 0.004, 0.5, 1.5) * lerpf(0.55, 1.0, G.slow)
	snd.volume_db = -13.0 if rider else -7.0
