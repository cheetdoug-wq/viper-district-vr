extends Node3D
# Rex, the police dog. Walks at your heel, goes for whoever you shout at when they won't give up, and likes being petted.
const MT := preload("res://scripts/paint.gd")
const LEGS := [["shoulder.L", "front_thigh.L", "front_shin.L", "front_foot.L"], ["shoulder.R", "front_thigh.R", "front_shin.R", "front_foot.R"], ["thigh.L", "shin.L", "foot.L", "toe.L"], ["thigh.R", "shin.R", "foot.R", "toe.R"]]
var skel: Skeleton3D
var B := {}
var rest := {}
var yaw := 0.0
var vel := Vector3.ZERO
var path: PackedVector3Array = []
var pi_ := 0
var state := "heel"  # heel, go, bite, sit
var prey: NPC = null
var t := 0.0
var ph := 0.0
var think := 0.0
var wait := 0.0
var bite_t := 0.0
var idle := 0.0
var sit := 0.0
var look := Vector2.ZERO
var leap := 0.0
var stuck := 0.0
var love := 0.0
var bark_t := 3.0
var lost := 0.0
var yard := false  # off duty: stays where it is
var air: Node3D = null  # sits on the helicopter's floor
var inside := false  # in the back of your car

func setup() -> Node3D:
	var m: ArrayMesh = load("res://gen/dog.res")
	skel = Skeleton3D.new()
	var L: Array = m.get_meta("bones")
	var sk := Skin.new()
	for b in L:
		skel.add_bone(b[0])
	for i in L.size():
		var at := Vector3(L[i][2], L[i][3], L[i][4])
		var p: int = L[i][1]
		if p >= 0:
			skel.set_bone_parent(i, p)
		var o := at - (Vector3(L[p][2], L[p][3], L[p][4]) if p >= 0 else Vector3.ZERO)
		skel.set_bone_rest(i, Transform3D(Basis(), o))
		skel.set_bone_pose_position(i, o)
		B[L[i][0]] = i
		rest[L[i][0]] = o
		sk.add_bind(i, Transform3D(Basis(), -at))
	add_child(skel)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.skin = sk
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-0.6, -0.2, -0.9), Vector3(1.2, 1.6, 1.9))
	mi.set_surface_override_material(0, MT.get_mat("Dog", true))
	var v := MT.plain(Color(0.014, 0.017, 0.026))
	v.set_shader_parameter("rough", 0.85)
	mi.set_surface_override_material(1, v)
	skel.add_child(mi)
	mi.skeleton = mi.get_path_to(skel)
	for s in [-1.0, 1.0]:
		var a := BoneAttachment3D.new()
		a.bone_name = "spine.007"
		skel.add_child(a)
		for q in [["POLICE", 0.045, 30], ["K9", -0.015, 46]]:
			var l := Label3D.new()
			l.text = q[0]
			l.font_size = q[2]
			l.pixel_size = 0.0015
			l.modulate = Color(0.86, 0.87, 0.90)
			l.shaded = false
			l.double_sided = false
			l.outline_size = 0
			l.position = Vector3(s * 0.1475, q[1] - 0.075, -0.01)
			l.rotation = Vector3(0, s * PI / 2, 0)
			a.add_child(l)
	return self
func r(n: String, x: float, y := 0.0, z := 0.0) -> void:
	skel.set_bone_pose_rotation(B[n], Quaternion.from_euler(Vector3(x, y, z)))
func head() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(B["spine.012"]).origin
# ---- how it moves
func pose(dt: float) -> void:
	var v := Vector2(vel.x, vel.z).length()
	var run := smoothstep(2.6, 4.6, v)
	var go := smoothstep(0.05, 0.7, v)
	ph = fmod(ph + dt * (v / lerpf(0.62, 1.75, run)) * TAU if v > 0.05 else ph, TAU * 8.0)
	sit = move_toward(sit, 1.0 if state == "sit" and go < 0.05 else 0.0, dt * 2.6)
	var s := smoothstep(0.0, 1.0, sit)
	var breath := sin(t * (9.0 if v > 1.0 or idle < 6.0 else 3.2)) * 0.5 + 0.5
	# trot: diagonal pairs. gallop: both fronts, then both hinds, with the back folding in between
	var off := [0.0, PI, lerpf(PI, PI * 1.05, run), lerpf(0.0, PI * 1.25, run)]
	off[1] = lerpf(PI, 0.55, run)
	var flex := sin(ph) * run * 0.30
	var bob := absf(sin(ph)) * go * lerpf(0.018, 0.0, run) + sin(ph + 1.0) * run * 0.045
	var hop := sin(clampf(leap / 0.42, 0.0, 1.0) * PI) if leap > 0.0 else 0.0
	skel.set_bone_pose_position(0, rest["GLTF_created_0"] + Vector3(0, bob - 0.17 * s + hop * 0.30, -0.05 * s))
	r("GLTF_created_0", -0.62 * s - hop * 0.55 + sin(ph) * run * 0.10)
	r("spine.004", flex)
	r("spine.006", -flex * 0.8)
	r("spine.007", -flex * 0.6 + breath * 0.008)
	for i in 4:
		var a: float = ph + off[i]
		var sw := -sin(a) * go * lerpf(0.42, 0.78, run)
		var lift := maxf(0.0, cos(a)) * go
		var L: Array = LEGS[i]
		if i < 2:
			r(L[0], sw * 0.45 + 0.30 * s - hop * 0.7)
			r(L[1], sw * 0.65 + 0.32 * s - hop * 0.6)
			r(L[2], lift * lerpf(0.75, 1.15, run) + hop * 0.5)
			r(L[3], lift * 0.6)
		else:
			r(L[0], sw - 0.75 * s + hop * 1.0)
			r(L[1], lift * lerpf(0.55, 0.9, run) + 1.25 * s)
			r(L[2], -lift * lerpf(0.5, 0.95, run) - 1.12 * s)
			r(L[3], lift * 0.7 + 1.24 * s)
	var nod := (sin(ph * 2.0) * 0.05 * go) + breath * 0.015
	var up := 0.50 * s + (0.25 * run)
	var bob2 := sin(t * 21.0) * 0.18 if state == "bite" and bite_t > 0.0 else 0.0  # shakes what it has got
	r("spine.009", look.y * 0.35 + up * 0.5 + nod + (0.5 if state == "bite" else 0.0), look.x * 0.35 + bob2)
	r("spine.010", look.y * 0.3 + up * 0.3 + (0.35 if state == "bite" else 0.0), look.x * 0.35 + bob2)
	r("spine.012", look.y * 0.4 + nod, look.x * 0.4 + bob2, sin(t * 0.7) * 0.05 + 0.32 * love)
	skel.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
func watch(p: Vector3, dt: float) -> void:
	var d := (Basis(Vector3.UP, -yaw)) * (p - head())
	var a := Vector2(clampf(atan2(d.x, d.z), -1.3, 1.3), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.8, 0.8))
	if absf(atan2(d.x, d.z)) > 2.3:
		a = Vector2.ZERO
	look = look.lerp(a, 1.0 - exp(-5.0 * dt))
# ---- walking
func go(to: Vector3) -> void:
	path = G.world.find_path(global_position, to)
	pi_ = 0
func walk(dt: float, top: float, stop := 0.3) -> void:
	var w := Vector3.ZERO
	var W = G.world
	if pi_ < path.size():
		while pi_ < path.size() - 1 and W.walk_clear(global_position, path[pi_ + 1]):
			pi_ += 1
			if pi_ % 3 == 0:
				break
		var d: Vector3 = (path[pi_] - global_position) * Vector3(1, 0, 1)
		if d.length() < stop:
			pi_ += 1
		else:
			w = d.normalized() * top
		stuck = stuck + dt if vel.length() < 0.25 else 0.0
	vel = vel.lerp(w, 1.0 - exp(-(5.0 if w != Vector3.ZERO else 9.0) * dt))
	if vel.length() < 0.04:
		vel = Vector3.ZERO
		return
	yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-9.0 * dt))
	var n := global_position + vel * dt
	var g: float = W.floor_at(n, global_position.y)
	if g < -900.0:
		for q in [Vector3(n.x, n.y, global_position.z), Vector3(global_position.x, n.y, n.z)]:
			g = W.floor_at(q, global_position.y)
			if g > -900.0:
				n = q
				break
		if g < -900.0:
			vel *= 0.3
			return
	n.y = lerpf(global_position.y, g, 1.0 - exp(-16.0 * dt))
	global_position = n
	for d in W.doors:
		if d.global_position.distance_squared_to(global_position) < 2.2 and absf(d.a) < d.lim * 0.7 and d.held == null and not d.locked:
			d.shove(global_position, 5.0)
# ---- orders
# you shouted at them and they didn't listen
func send(n: NPC) -> void:
	if yard or state in ["go", "bite"] or not n.hostile():
		return
	prey = n
	state = "go"
	think = 0.0
	stuck = 0.0
	wait = 0.0
	G.play("bark", head(), 1.3, 1.0, 9.0)
	G.game.hint("dog", "That's Rex. Shout with X at somebody who won't give up and the dog brings them down.")
func home() -> void:
	prey = null
	state = "heel"
	path = []
	think = 0.0
func _physics_process(dt: float) -> void:
	t += dt
	leap = maxf(0.0, leap - dt)
	love = maxf(0.0, love - dt * 0.5)
	bark_t -= dt
	var P: Player = G.player
	if P == null:
		return
	if air:
		if not is_instance_valid(air):
			queue_free()
			return
		global_position = air.to_global(Vector3(0.0, 1.49, 0.50))
		yaw = air.global_rotation.y + 0.35
		state = "sit"
		vel = Vector3.ZERO
		watch(P.eye(), dt)
		pose(dt)
		return
	if state in ["heel", "sit"] and not yard:  # you drive: Rex hops in the back, and out again with you
		if P.car is Car:
			inside = true
			visible = false
			global_position = P.car.global_position
			return
		if inside:
			inside = false
			if P.car == null:
				global_position = G.world.near_spot(P.feet(), 1.3)
				yaw = P.torso + PI
	visible = global_position.distance_to(P.eye()) < 60.0 and P.car == null or yard
	petting(dt)
	match state:
		"heel", "sit":
			heel(dt)
		"go":
			hunt(dt)
		"bite":
			hang_on(dt)
	pose(dt)
func petting(dt: float) -> void:
	if state in ["go", "bite"]:
		return
	for h in [G.player.L, G.player.R]:
		var p: Vector3 = h.palm_goal().origin
		if p.distance_to(head()) < 0.24 or p.distance_to(global_position + Vector3.UP * 0.62) < 0.28:
			if h.empty():
				h.buzz(0.12, 0.02)
				if love <= 0.0:
					G.game.event("pet")
					G.play("bark1", head(), 0.35, 1.25, 3.0, 4.0)
				love = minf(1.0, love + dt * 3.0)
				idle = 0.0
func heel(dt: float) -> void:
	var P: Player = G.player
	var far := global_position.distance_to(P.feet())
	think -= dt
	if yard:
		vel = Vector3.ZERO
		state = "sit"
	else:
		if think <= 0.0:
			think = 0.25
			var at: Vector3 = P.feet() + Basis(Vector3.UP, P.torso) * Vector3(-0.85, 0, 0.35)
			if far > 2.1 or P.velocity.length() > 0.6 and far > 1.2:
				go(G.world.near_spot(at, 0.3))
			if far > 5.0 and (stuck > 2.0 or far > 26.0 or path.is_empty()):  # shut out or left behind: catches up where you can't see it
				lost += 0.25
				if lost > 3.0:
					for i in 14:
						var q: Vector3 = G.world.near_spot(P.feet() + Basis(Vector3.UP, P.torso + randf_range(-1.0, 1.0)) * Vector3(0, 0, randf_range(1.5, 4.0)), 0.8)
						if absf(q.y - P.feet().y) < 0.6 and not P.cam.is_position_in_frustum(q + Vector3.UP * 0.4):
							global_position = q
							vel = Vector3.ZERO
							lost = 0.0
							stuck = 0.0
							break
			else:
				lost = 0.0
			# somebody comes at you with a blade: no need to ask
			for n in G.world.people:
				if n.hostile() and not n.dummy and n.state == "fight" and not Data.GUNS.has(n.gun) and n.global_position.distance_to(P.feet()) < 5.5 and wait <= 0.0:
					send(n)
					return
		wait -= dt
		walk(dt, 6.6 if far > 6.0 else 4.2 if far > 3.0 else 1.9)
		if vel.length() < 0.1:
			idle += dt
			state = "sit" if idle > 1.6 else "heel"
		else:
			idle = 0.0
			state = "heel"
	var see: NPC = null  # growls at whoever is behind the next door
	var bd := 11.0
	if not yard:
		for n in G.world.people:
			if n.hostile() and not n.dummy:
				var d := global_position.distance_to(n.global_position)
				if d < bd and absf(n.global_position.y - global_position.y) < 1.5:
					bd = d
					see = n
	if see:
		watch(see.center(), dt)
		if bark_t < 0.0 and vel.length() < 0.5:
			bark_t = randf_range(5.0, 9.0)
			G.play("growl", head(), 0.8, 1.0, 3.5)
	else:
		watch(P.eye() if far < 4.0 else head() + Basis(Vector3.UP, yaw) * Vector3(0, 0, 3), dt)
func hunt(dt: float) -> void:
	if not is_instance_valid(prey) or not prey.hostile() or prey.body.ragged:
		home()
		return
	wait += dt
	var d := prey.global_position - global_position
	var l := Vector2(d.x, d.z).length()
	think -= dt
	if think <= 0.0:
		think = 0.22
		go(prey.global_position)
	if stuck > 1.6 or wait > 14.0 or path.is_empty() and l > 1.6:
		wait = 4.0
		home()
		return
	walk(dt, 7.8, 0.35)
	watch(prey.center(), dt)
	if bark_t < 0.0:
		bark_t = randf_range(0.7, 1.4)
		G.play("bark", head(), 1.2, 1.0, 9.0)
	if l < 1.35 and absf(d.y) < 1.2:
		state = "bite"
		bite_t = 2.3
		leap = 0.42
		var f := (d * Vector3(1, 0, 1)).normalized()
		vel = f * 3.0
		G.play("growl", head(), 1.3, 1.15, 6.0)
		G.play("flesh", prey.center(), 0.8)
		var n := prey
		n.alarm(G.player.feet())
		var boss: bool = n.K.get("boss", false)
		n.hit({"p": n.body.at("RightForeArm"), "seg": 0, "bone": "RightForeArm", "d": f, "dmg": 14.0, "melee": true, "blade": true, "mine": true})
		if is_instance_valid(n) and n.alive and not n.body.ragged:
			if n.gun != "" and (not boss or randf() < 0.5):
				n.drop_gun()
			n.knock(f * 3.4 + Vector3.UP * 0.8, n.body.at("Spine2"), 1.1 if boss else 2.4)
		G.game.event("bite")
func hang_on(dt: float) -> void:
	bite_t -= dt
	if not is_instance_valid(prey):
		home()
		return
	var at: Vector3 = prey.body.at("RightForeArm") if prey.body.ragged else prey.global_position
	var d := (at - global_position) * Vector3(1, 0, 1)
	vel = Vector3.ZERO
	if leap <= 0.0 and d.length() > 0.62:
		var n := global_position + d.normalized() * dt * 2.4
		var g: float = G.world.floor_at(n, global_position.y)
		if g > -900.0:
			global_position = Vector3(n.x, g, n.z)
	yaw = lerp_angle(yaw, atan2(d.x, d.z), 1.0 - exp(-8.0 * dt))
	look = look.lerp(Vector2(0, 0.55), 1.0 - exp(-8.0 * dt))
	if bark_t < 0.0:
		bark_t = 1.1
		G.play("growl", head(), 1.0, 1.1, 5.0)
	if bite_t <= 0.0 and not prey.body.ragged:
		if prey.alive and prey.hostile() and (not prey.K.get("boss", false) or prey.hp < prey.max_hp * 0.4) and randf() < 0.9:
			prey.give_up()
			prey.fake_t = -1.0
			G.game.toast("Rex got one. Cuff them.")
		wait = 5.0
		home()
	elif bite_t < -4.0:
		home()
