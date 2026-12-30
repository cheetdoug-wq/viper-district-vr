class_name Body
extends Node3D
const MT := preload("res://scripts/paint.gd")
# One person's body: skeleton, clothes, animation, hit zones, wounds, dismemberment and ragdoll. Faces +Z, feet at the origin.
const TREE := {1: [1, 2], 2: [2], 3: [3, 4, 5], 4: [4, 5], 5: [5], 6: [6, 7, 8], 7: [7, 8], 8: [8], 9: [9, 10], 10: [10], 11: [11, 12], 12: [12]}
const PIVOT := {1: "Head", 2: "Head", 3: "LeftArm", 4: "LeftForeArm", 5: "LeftHand", 6: "RightArm", 7: "RightForeArm", 8: "RightHand", 9: "LeftUpLeg", 10: "LeftLeg", 11: "RightUpLeg", 12: "RightLeg"}
# bone, end bone, radius, body part
# bone, end bone, radius, part; the last two move the ends, as seen on somebody standing straight (x = their left, z = forward)
const ZONES := [["Head", "", 0.108, 1, Vector3(0, 0.02, 0.015), Vector3(0, 0.105, 0.02)], ["Neck", "Head", 0.07, 1], ["Spine2", "Neck", 0.165, 0], ["Spine", "Spine2", 0.155, 0], ["Hips", "Spine", 0.150, 0],
	["Hips", "Spine2", 0.125, 0, Vector3(0.075, -0.04, 0), Vector3(0.065, 0, 0)], ["Hips", "Spine2", 0.125, 0, Vector3(-0.075, -0.04, 0), Vector3(-0.065, 0, 0)],
	["LeftFoot", "", 0.050, 10, Vector3(0, -0.035, -0.03), Vector3(0.015, -0.055, 0.17)], ["RightFoot", "", 0.050, 12, Vector3(0, -0.035, -0.03), Vector3(-0.015, -0.055, 0.17)],
	 ["LeftArm", "LeftForeArm", 0.07, 3], ["LeftForeArm", "LeftHand", 0.058, 4], ["RightArm", "RightForeArm", 0.07, 6], ["RightForeArm", "RightHand", 0.058, 7], ["LeftUpLeg", "LeftLeg", 0.095, 9], ["LeftLeg", "LeftFoot", 0.075, 10], ["RightUpLeg", "RightLeg", 0.095, 11], ["RightLeg", "RightFoot", 0.075, 12]]
# ragdoll: bone, end bone, radius, mass, parent, joint (c = ball, h = hinge), swing, twist / hinge range, parts it dies with
const RAG := [["Hips", "Spine1", 0.13, 14.0, "", "", 0, 0, 0], ["Spine1", "Neck", 0.15, 20.0, "Hips", "c", 32, 22, 0], ["Neck", "Head", 0.10, 5.0, "Spine1", "c", 42, 38, 1], ["LeftArm", "LeftForeArm", 0.055, 2.6, "Spine1", "c", 85, 40, 3], ["LeftForeArm", "LeftHand", 0.045, 2.0, "LeftArm", "h", -5, 140, 4], ["RightArm", "RightForeArm", 0.055, 2.6, "Spine1", "c", 85, 40, 6], ["RightForeArm", "RightHand", 0.045, 2.0, "RightArm", "h", -5, 140, 7], ["LeftUpLeg", "LeftLeg", 0.075, 7.5, "Hips", "c", 62, 22, 9], ["LeftLeg", "LeftFoot", 0.055, 4.5, "LeftUpLeg", "h", -2, 135, 10], ["RightUpLeg", "RightLeg", 0.075, 7.5, "Hips", "c", 62, 22, 11], ["RightLeg", "RightFoot", 0.055, 4.5, "RightUpLeg", "h", -2, 135, 12]]
const SPURT := {1: "Neck", 2: "Head", 3: "LeftArm", 4: "LeftForeArm", 5: "LeftHand", 6: "RightArm", 7: "RightForeArm", 8: "RightHand", 9: "LeftUpLeg", 10: "LeftLeg", 11: "RightUpLeg", 12: "RightLeg"}
static var skins := {}
static var rest := {}  # global rest transforms by bone name
static var ids := {}
var src := {}
var kind := "criminal"
var look := {}
var skel: Skeleton3D
var ap: AnimationPlayer
var mats: Array[ShaderMaterial] = []
var meshes: Array[MeshInstance3D] = []
var gore: MeshInstance3D
var mask := Vector4i(0x1fff, 0, 0, 0)
var wounds := 0
var hits: Array[Vector4] = []
var clip := ""
var rag: Dictionary = {}  # bone name -> RigidBody3D while limp
var ragged := false
var spurts: Array = []
var owner_npc = null
var cuts: Array = []  # limbs lost part way along: {seg, t, k (1 = this body keeps the near half), cap}
var fade_from: Array = []
var fade := 0.0

static func prepare() -> void:
	if ids.size():
		return
	var c: Dictionary = G.clips
	var gl := []
	for i in c.names.size():
		var q: Array = c.rq[i]
		var p: Array = c.rl[i]
		var t := Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()), Vector3(p[0], p[1], p[2]))
		var pa := int(c.parent[i])
		gl.append(t if pa < 0 else gl[pa] * t)
		ids[c.names[i]] = i
		rest[c.names[i]] = gl[i]
	for k in ["officer", "criminal"]:
		var s := Skin.new()
		var m: Dictionary = G.models[k]
		for i in m.joints.size():
			s.add_bind(ids[m.joints[i]], m.ibm[i])
		skins[k] = s
	var a := Skin.new()
	for i in c.names.size():
		a.add_bind(i, gl[i].affine_inverse())
	skins["person"] = a

static func make_skeleton() -> Skeleton3D:
	prepare()
	var s := Skeleton3D.new()
	s.name = "Skel"
	var c: Dictionary = G.clips
	for i in c.names.size():
		s.add_bone(c.names[i])
		if c.parent[i] >= 0:
			s.set_bone_parent(i, int(c.parent[i]))
		var q: Array = c.rq[i]
		var p: Array = c.rl[i]
		s.set_bone_rest(i, Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()), Vector3(p[0], p[1], p[2])))
	s.reset_bone_poses()
	return s

func setup(k: String, lk := {}, anim := true) -> Body:
	kind = k
	look = lk
	skel = make_skeleton()
	add_child(skel)
	var who: String = lk.get("who", "")
	mask.w = lk.get("acc", (1 | 2 | 16) if k == "officer" else 0) if who == "" else 0
	src = G.people[who] if who != "" else G.models[k]
	_mesh(k if who == "" else "person", src.mesh, 0)
	gore = _mesh(k if who == "" else "person", src.gore, 0)
	gore.visible = false
	if lk.get("vest", false) and k == "criminal" and who == "":
		var v := _mesh("officer", G.models.vest, 1)
		for i in v.mesh.get_surface_count():
			v.get_surface_override_material(i).set_shader_parameter("mask", Vector4i(0, 0, 0, 16))
	if anim:
		ap = AnimationPlayer.new()
		ap.add_animation_library("", G.anims)
		add_child(ap)
		ap.root_node = ap.get_path_to(self)
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.deterministic = false
	scale = Vector3.ONE * float(lk.get("scale", 1.0))
	push()
	return self

func _mesh(k: String, m: ArrayMesh, extra: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.skin = skins[k]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.1, -0.6, -1.1), Vector3(2.2, 2.9, 2.2))
	mi.lod_bias = 0.55
	for i in m.get_surface_count():
		var n := m.surface_get_name(i)
		var sm := ShaderMaterial.new()
		sm.shader = MT.shader("char")
		if k == "person" and n in ["Body", "Hair"]:
			var w: String = "P_" + look.who
			sm.set_shader_parameter("tex_c", MT.tex(w + ("_c" if n == "Body" else "_h")))
			sm.set_shader_parameter("tex_n", MT.tex(w + "_n") if n == "Body" else MT.blank)
			sm.set_shader_parameter("cut", n == "Hair")
			sm.set_shader_parameter("kind", 4 if n == "Body" else 5)
			sm.set_shader_parameter("top", look.get("tint", Vector3.ONE))
			sm.set_shader_parameter("bot", look.get("legs", Vector3.ONE))
			sm.set_shader_parameter("suit", look.get("suit", Vector3(-1, -1, -1)))
			sm.set_shader_parameter("veil", int(look.get("veil", 0)))
			sm.set_shader_parameter("veil_c", look.get("veil_c", Vector3(0.012, 0.012, 0.014)))
			mi.set_surface_override_material(i, sm)
			MT.track(sm)
			mats.append(sm)
			continue
		var pre := "O_" if k != "criminal" or n in ["Gore", "Wounds"] else "C_"
		sm.set_shader_parameter("tex_c", MT.tex(pre + n + "_c"))
		var nn := MT.tex(pre + n.replace("GloveL", "Glove") + "_n")
		sm.set_shader_parameter("tex_n", nn if nn else MT.blank)
		sm.set_shader_parameter("cut", n in ["Extras", "Wounds"])
		sm.set_shader_parameter("shut", n.begins_with("Glove"))
		if n == "Uniform" and k == "criminal":
			sm.set_shader_parameter("kind", 1)
			sm.set_shader_parameter("top", look.get("top", Vector3.ONE))
			sm.set_shader_parameter("bot", look.get("bottom", Vector3.ONE))
		elif n == "Extras" and k == "criminal":
			sm.set_shader_parameter("kind", 3)
		elif n == "Gore":
			sm.set_shader_parameter("kind", 6)
			sm.set_shader_parameter("top", Vector3(0.50, 0.36, 0.36))
		elif n == "Skin":
			sm.set_shader_parameter("kind", 2)
			sm.set_shader_parameter("top", look.get("skin", Vector3.ONE))
		mi.set_surface_override_material(i, sm)
		MT.track(sm)
		if not extra:
			mats.append(sm)
	skel.add_child(mi)
	meshes.append(mi)
	mi.skeleton = mi.get_path_to(skel)
	return mi

func push() -> void:
	for m in mats:
		m.set_shader_parameter("mask", mask)
		m.set_shader_parameter("wounds", wounds)
		m.set_shader_parameter("hits", hits)
		m.set_shader_parameter("hit_n", hits.size())
		if cuts.size():
			var pl := []
			var sg := []
			for c in cuts.slice(-4):
				var L := limb_line(c.seg)
				pl.append(Vector4(L[1].x, L[1].y, L[1].z, L[1].dot(L[0] + L[1] * L[2] * c.t)) * c.k)
				sg.append(c.seg)
			m.set_shader_parameter("cutp", pl)
			m.set_shader_parameter("cuts", PackedInt32Array(sg))
		m.set_shader_parameter("cut_n", mini(4, cuts.size()))
	gore.visible = mask.y != 0 or mask.z != 0 or wounds != 0
# the player's own colours
func wear(l: Dictionary) -> void:
	for mi in meshes:
		for i in mi.mesh.get_surface_count():
			var n = mi.mesh.surface_get_name(i)
			var m: ShaderMaterial = mi.get_surface_override_material(i)
			var k: String = {"Uniform": "uni", "Gear": "vest", "Glove": "glove", "GloveL": "glove", "Skin": "skin"}.get(n, "")
			if k == "":
				continue
			var L: Array = Data.LOOK[k][1]
			var c = L[clampi(int(l.get(k, 0)), 0, L.size() - 1)][1]
			if k == "skin":
				m.set_shader_parameter("top", Vector3.ONE if c == null else Vector3(c.r, c.g, c.b))
			else:
				m.set_shader_parameter("dye", Vector4.ZERO if c == null else Vector4(c.r, c.g, c.b, {"uni": 0.0104, "vest": 0.0158, "glove": 0.0512}[k]))
func par(n: String, v) -> void:
	for m in mats:
		m.set_shader_parameter(n, v)

# ---- animation
func play(n: String, blend := 0.22, from := -1.0) -> void:
	if clip == n and from < 0:
		return
	var ph := fmod(ap.current_animation_position, 1.0) if ap.current_animation != "" else 0.0
	var both: bool = G.anims.get_animation(n).loop_mode != 0
	clip = n
	ap.play(n, blend)
	ap.seek(from if from >= 0 else ph if both else 0.0)
func advance(dt: float, speed := 1.0) -> void:
	ap.speed_scale = speed
	ap.advance(dt)
	if fade > 0.0:
		fade = maxf(0.0, fade - dt / 0.85)
		var k := smoothstep(0.0, 1.0, fade)
		for i in fade_from.size() - 1:
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(fade_from[i + 1], k))
		skel.set_bone_pose_position(0, skel.get_bone_pose_position(0).lerp(fade_from[0], k))
# turn a bone (and what hangs off it) by a rotation given in model space
func twist(n: String, r: Quaternion) -> void:
	var i: int = ids[n]
	var p := skel.get_bone_parent(i)
	var g := skel.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	skel.set_bone_pose_rotation(i, (g.inverse() * r * g * skel.get_bone_pose_rotation(i)).normalized())
# sat down with the hands out in front, eyes at a spot in the parent's space
func sit(eyes: Vector3, turn: float) -> void:
	basis = Basis(Vector3.UP, turn).scaled(scale)
	play("none_idle", 0.0)
	advance(0.01)
	for s in ["Left", "Right"]:
		twist(s + "UpLeg", Quaternion(Vector3.RIGHT, -1.45))
		twist(s + "Leg", Quaternion(Vector3.RIGHT, 1.25))
		twist(s + "Arm", Quaternion(Vector3.RIGHT, -0.75))
		twist(s + "ForeArm", Quaternion(Vector3.RIGHT, -0.7))
	position = eyes - basis * (skel.transform * (skel.get_bone_global_pose(ids["Head"]).origin + Vector3(0, 0.08, 0.06)))
func aim(yaw: float, pitch: float) -> void:
	if absf(yaw) + absf(pitch) < 0.004:
		return
	var q := Quaternion(Vector3.UP, yaw / 3.0) * Quaternion(Vector3.RIGHT, pitch / 3.0)
	for n in ["Spine", "Spine1", "Spine2"]:
		twist(n, q)
func bone(n: String) -> Transform3D:
	return skel.global_transform * skel.get_bone_global_pose(ids[n])
func at(n: String) -> Vector3:
	return bone(n).origin

# ---- hits. nearest zone along a segment; fat = extra radius
func ray(a: Vector3, b: Vector3, fat := 0.0) -> Dictionary:
	var best := {}
	var bt := 1e9
	var L := a.distance_to(b)
	if L < 0.001:
		return best
	var d := (b - a) / L
	var sc := scale.x
	for z in ZONES:
		if z[3] > 0 and (not (mask.x & (1 << z[3])) or cuts.size() and beyond(z[3], b)):
			continue
		var t := bone(z[0])
		var p := t.origin
		var e: Vector3 = at(z[1]) if z[1] != "" else p
		if z.size() > 4:
			var tb: Basis = t.basis * rest[z[0]].basis.inverse()
			e += tb * (z[5] as Vector3)
			p += tb * (z[4] as Vector3)
		var r: float = z[2] * sc + fat
		var pr := Geometry3D.get_closest_points_between_segments(a, b, p, e)
		var dist := pr[0].distance_to(pr[1])
		if dist > r:
			continue
		var tt := maxf(0.0, (pr[0] - a).dot(d) - sqrt(r * r - dist * dist))
		if tt < bt:
			bt = tt
			best = {"t": tt, "p": a + d * tt, "seg": z[3], "bone": z[0]}
		if best.get("bone") == "Head" and z[0] == "Head" and (mask.x & 4) and best.p.y > p.y + 0.09:
			best.seg = 2
	return best
func nearest(p: Vector3, reach := 0.2) -> Dictionary:
	var best := {}
	var bd := reach
	for z in ZONES:
		if z[3] > 0 and not (mask.x & (1 << z[3])) or z.size() > 4 and z[0] != "Head":
			continue
		var a := at(z[0])
		var e := at(z[1]) if z[1] != "" else a + Vector3.UP * 0.15
		var q := Geometry3D.get_closest_point_to_segment(p, a, e)
		var d = q.distance_to(p) - z[2]
		if d < bd:
			bd = d
			best = {"seg": z[3], "bone": z[0], "p": q, "d": d}
	return best
func bleed(p: Vector3, bn: String, r: float) -> void:
	if G.opts.gore == 0:
		return
	var l: Vector3 = rest[bn] * (bone(bn).affine_inverse() * p)
	if hits.size() >= 8:
		hits.pop_front()
	hits.append(Vector4(l.x, l.y, l.z, r * 0.45))
	soak.append([hits.back(), r * randf_range(0.95, 1.35)])
	if G.opts.gore == 2:  # open the closest modelled wound
		var bw := -1
		var bd := 0.13
		var W: Dictionary = src.wound
		for k in W:
			var d := Vector3(W[k][0], W[k][1], W[k][2]).distance_to(l)
			if d < bd and not (wounds >> int(k)) & 1:
				bd = d
				bw = int(k)
		if bw >= 0:
			wounds |= 1 << bw
	push()

var soak: Array = []  # stains that are still spreading: [the hit, how big it gets]
var soak_t := 0.0
func tick_soak(dt: float) -> void:
	if soak.is_empty():
		return
	soak_t -= dt
	if soak_t > 0.0:
		return
	soak_t = 0.16
	for q in soak.duplicate():
		var i := hits.find(q[0])
		if i < 0 or q[0].w >= q[1]:
			soak.erase(q)
			continue
		hits[i].w = minf(q[1], hits[i].w + 0.004 + (q[1] - hits[i].w) * 0.045)
		q[0] = hits[i]
	push()
# ---- losing parts. returns the loose piece's body (or null)
func has(seg: int) -> bool:
	return (mask.x & (1 << seg)) != 0
# a limb part in the rest pose: start, direction, length
const ENDS := {3: "LeftForeArm", 4: "LeftHand", 6: "RightForeArm", 7: "RightHand", 9: "LeftLeg", 10: "LeftFoot", 11: "RightLeg", 12: "RightFoot"}
static func limb_line(seg: int) -> Array:
	var a: Vector3 = rest[PIVOT[seg]].origin
	var b: Vector3 = rest[ENDS[seg]].origin
	return [a, (b - a).normalized(), a.distance_to(b)]
func along(seg: int, p: Vector3) -> float:
	var a := at(PIVOT[seg])
	var b := at(ENDS[seg])
	return (p - a).dot(b - a) / maxf(0.0001, a.distance_squared_to(b))
func beyond(seg: int, p: Vector3) -> bool:
	for c in cuts:
		if c.seg == seg and along(seg, p) * c.k > c.t * c.k + 0.08:
			return true
	return false
# torn meat with the bone showing; one unit across the limb, y points out of the wound
func stump(bn: String, xf: Transform3D, i := -1) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bn
	skel.add_child(ba)
	var mi := MT.inst(G.mesh("Gore:Cap%d" % (randi() % 3 if i < 0 else i)))
	mi.visibility_range_end = 30.0
	ba.add_child(mi)
	mi.transform = rest[bn].affine_inverse() * xf
	return ba
# where a whole part came off at the joint
const JOINT := {1: ["Neck", 0.056, 0.055], 3: ["LeftArm", 0.056, 0.010], 4: ["LeftArm", 0.042, 0.0], 5: ["LeftForeArm", 0.029, 0.0], 6: ["RightArm", 0.056, 0.010], 7: ["RightArm", 0.042, 0.0], 8: ["RightForeArm", 0.029, 0.0], 9: ["Hips", 0.084, 0.02], 10: ["LeftUpLeg", 0.056, 0.0], 11: ["Hips", 0.084, 0.02], 12: ["RightUpLeg", 0.056, 0.0]}
var caps: Array = []  # [part, node]
func joint_cap(seg: int, k: float) -> void:
	if not JOINT.has(seg):
		return
	var J: Array = JOINT[seg]
	var o: Vector3 = rest[PIVOT[seg]].origin
	var y := Vector3.UP
	if seg > 1:
		y = limb_line(seg)[1] if ENDS.has(seg) else limb_line(seg - 1)[1]
	else:
		o = rest.Head.origin + Vector3(0, -0.012, -0.004)
	y *= k
	var x := y.cross(Vector3.FORWARD).normalized()
	var ba := stump(J[0] if k > 0.0 else PIVOT[seg], Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * J[1]), o + y * J[2]))
	caps.append([seg, ba])
func drop_caps(seg: int) -> void:
	for c in caps.duplicate():
		if c[0] in TREE[seg]:
			c[1].queue_free()
			caps.erase(c)
# a belly torn open: a tangle bulging out and a length of it hanging down
var spilled := false
func spill(at: Vector3) -> bool:
	if spilled or G.opts.gore < 2:
		return false
	spilled = true
	var l: Vector3 = rest.Spine * (bone("Spine").affine_inverse() * at)
	var o := Vector3(clampf(l.x, -0.07, 0.07), clampf(l.y, 1.00, 1.14), 0.118)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Spine"
	skel.add_child(ba)
	for q in [["Gore:Guts1", Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, randf() * TAU), o + Vector3(0, 0, -0.012))], ["Gore:Skin0", Transform3D(Basis(Vector3.RIGHT, 0.5).scaled(Vector3.ONE * 1.5), o + Vector3(0, 0.055, 0.004))], ["Gore:Skin1", Transform3D(Basis(Vector3.RIGHT, 2.4).scaled(Vector3.ONE * 1.5), o + Vector3(0.01, -0.055, 0.0))], ["Gore:Skin1", Transform3D(Basis(Vector3.FORWARD, 1.4) * Basis(Vector3.RIGHT, 0.8), o + Vector3(0.055, 0, -0.004))]]:
		var mi := MT.inst(G.mesh(q[0]))
		mi.visibility_range_end = 26.0
		ba.add_child(mi)
		mi.transform = rest.Spine.affine_inverse() * q[1]
	var f: Vector3 = (bone("Spine").basis.orthonormalized() * (rest.Spine.basis.inverse() * Vector3(0, 0, 1))).normalized()
	for i in 2:
		var g = load("res://scripts/guts.gd").new()
		g.start(self, "Spine", rest.Spine.affine_inverse() * (o + Vector3([-0.03, 0.035][i], [-0.02, 0.01][i], 0.012)), f, [1.05, 0.62][i])
	var p: Vector3 = bone("Spine") * (rest.Spine.affine_inverse() * o)
	hits.append(Vector4(o.x, o.y, o.z, 0.17))
	if hits.size() > 8:
		hits.pop_front()
	push()
	spurts.append(["Spine", 6.0, 0.99, rest.Spine.affine_inverse() * o, rest.Spine.basis.inverse() * Vector3(0, -0.3, 1)])
	G.play("guts", p, 1.1, 1.0, 3.0, 0.1)
	G.fx.emit("chunks", p, f, 1.1)
	G.fx.gobs(p, f, 5)
	return true
func add_cut(seg: int, t: float, k: float) -> void:
	var L := limb_line(seg)
	var y: Vector3 = L[1] * k
	var x := y.cross(Vector3.FORWARD).normalized()
	var r: float = {3: 0.047, 4: 0.036, 6: 0.047, 7: 0.036, 9: 0.078, 10: 0.050, 11: 0.078, 12: 0.050}[seg] * (1.0 - 0.18 * t)
	var ba := stump(PIVOT[seg], Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * r), L[0] + L[1] * (L[2] * t - 0.006 * k)))
	cuts.append({"seg": seg, "t": t, "k": k, "cap": ba})
# take a limb off part way along
func sever_at(seg: int, t: float) -> Body:
	if not has(seg) or not ENDS.has(seg):
		return null
	for c in cuts:
		if c.seg == seg:
			return sever(seg)
	var bits := 1 << seg
	var kids := 0
	for s in TREE[seg]:
		if s != seg and has(s):
			kids |= 1 << s
	var g := Body.new().setup(kind, look, false)
	g.mask = Vector4i(bits | kids, 0, 0, 0)
	g.hits = hits.duplicate()
	copy_pose(g)
	for c in cuts:
		if c.seg in TREE[seg]:
			g.add_cut(c.seg, c.t, c.k)
	g.add_cut(seg, t, -1.0)
	g.push()
	for c in cuts.duplicate():
		if c.seg in TREE[seg]:
			c.cap.queue_free()
			cuts.erase(c)
	for q in TREE[seg]:
		if q != seg:
			drop_caps(q)
	mask.x &= ~kids
	for s in TREE[seg]:
		mask.y &= ~(1 << s)
	add_cut(seg, t, 1.0)
	push()
	var L := limb_line(seg)
	var inv: Transform3D = rest[PIVOT[seg]].affine_inverse()
	spurts.append([PIVOT[seg], 8.0, 0.99, inv * (L[0] + L[1] * L[2] * t), inv.basis * L[1]])
	if ragged:
		for r in RAG:
			if r[8] in TREE[seg] and r[8] != seg and rag.has(r[0]):
				rag[r[0]].queue_free()
				rag.erase(r[0])
	return g
func sever(seg: int, make := true) -> Body:
	if not has(seg):
		return null
	var bits := 0
	for s in TREE[seg]:
		if has(s):
			bits |= 1 << s
	var g: Body = null
	if make:
		g = Body.new().setup(kind, look, false)
		g.mask = Vector4i(bits, 0, 1 << seg, mask.w if seg == 1 else 0)
		g.hits = hits.duplicate()
		g.wounds = 0
		copy_pose(g)
		for c in cuts:
			if c.seg in TREE[seg]:
				g.add_cut(c.seg, c.t, c.k)
		if seg != 2:
			g.joint_cap(seg, -1.0)
		g.push()
	drop_caps(seg)
	if seg == 2:  # what was inside
		var ba := BoneAttachment3D.new()
		ba.bone_name = "Head"
		skel.add_child(ba)
		var mi := MT.inst(G.mesh("Gore:Brain"))
		ba.add_child(mi)
		mi.transform = rest.Head.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, 0.12).scaled(Vector3.ONE * 0.92), Vector3(0.004, 1.664, -0.004))
		caps.append([2, ba])
	else:
		joint_cap(seg, 1.0)
	for c in cuts.duplicate():
		if c.seg in TREE[seg]:
			c.cap.queue_free()
			cuts.erase(c)
	mask.x &= ~bits
	mask.y |= 1 << seg
	for s in TREE[seg]:
		if s != seg:
			mask.y &= ~(1 << s)
	if seg <= 2:
		mask.w &= ~(8 | 32 | 64 | (128 if seg == 1 else 0))
	push()
	spurts.append([SPURT[seg], 8.0, 0.99])
	if ragged:
		for r in RAG:
			if r[8] in TREE[seg] and rag.has(r[0]) and not (r[8] == 1 and seg == 2):
				rag[r[0]].queue_free()
				rag.erase(r[0])
	return g
func copy_pose(g: Body) -> void:
	for i in skel.get_bone_count():
		g.skel.set_bone_pose_position(i, skel.get_bone_pose_position(i))
		g.skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i))
		g.skel.set_bone_pose_scale(i, skel.get_bone_pose_scale(i))
# a hole that pumps for a few seconds
func spurt_at(p: Vector3, bn: String, out: Vector3) -> void:
	if spurts.size() >= 4 or not ids.has(bn):
		return
	var t := bone(bn)
	spurts.append([bn, randf_range(2.5, 5.0), 0.8, t.affine_inverse() * p, t.basis.orthonormalized().inverse() * out.normalized()])
func tick_spurts(dt: float) -> void:
	tick_soak(dt)
	for s in spurts.duplicate():
		s[1] -= dt
		if s[1] <= 0:
			spurts.erase(s)
			continue
		if G.opts.gore < 2:
			continue
		# a heartbeat that gets weaker
		var was: float = s[2]
		s[2] = was + dt * (1.9 if s[1] > 4.0 else 1.2)
		if floorf(s[2]) == floorf(was):
			continue
		var t := bone(s[0])
		if s.size() > 3:
			t.origin = t * (s[3] as Vector3)
		var d = (t.basis.orthonormalized() * (s[4] as Vector3) + Vector3(randf_range(-0.2, 0.2), 0.15, randf_range(-0.2, 0.2))).normalized() if s.size() > 4 else (t.basis.orthonormalized() * (rest[s[0]].basis.inverse() * OUT.get(s[0], Vector3.UP)) + Vector3(randf_range(-0.25, 0.25), 0.15, randf_range(-0.25, 0.25))).normalized()
		var k: float = clampf(s[1] / 6.0, 0.35, 1.0)
		G.fx.emit("jet", t.origin, d, 0.75 + k * 0.5)
		if k > 0.6:
			G.fx.emit("mist", t.origin, d, 0.8)
		elif randf() < 0.6:
			G.play("drip", t.origin, 0.5, 1.0, 1.5, 0.1)
		G.play("spurt", t.origin, 0.7 * k, 1.0, 2.5, 0.12)
		G.fx.fling(t.origin, (d + Vector3(0, -0.75, 0)).normalized(), 0.25 + 0.3 * k, 3.0)
# which way each stump points in the rest pose
const OUT := {"Neck": Vector3.UP, "Head": Vector3.UP, "LeftArm": Vector3(1, -0.4, 0), "RightArm": Vector3(-1, -0.4, 0), "LeftForeArm": Vector3(0.6, -1, 0), "RightForeArm": Vector3(-0.6, -1, 0), "LeftHand": Vector3(0.4, -1, 0), "RightHand": Vector3(-0.4, -1, 0), "LeftUpLeg": Vector3.DOWN, "RightUpLeg": Vector3.DOWN, "LeftLeg": Vector3.DOWN, "RightLeg": Vector3.DOWN, "LeftFoot": Vector3.DOWN, "RightFoot": Vector3.DOWN}
# smears where a bleeding body is dragged
var trail_at := Vector3.INF
func trail() -> void:
	if G.opts.gore < 2 or hits.is_empty() or not rag.has("Hips"):
		return
	var p: Vector3 = rag.Hips.global_position
	if trail_at == Vector3.INF:
		trail_at = p
	var d := p - trail_at
	d.y = 0
	if d.length() < 0.34:
		return
	if d.length() < 1.2:
		var h: Dictionary = G.world.ray(p + Vector3.UP * 0.1, p + Vector3.DOWN * 0.6, 1)
		if h:
			G.fx.splat(h.position, h.normal, 0.5, 3 + randi() % 3, d, 0.2, 1.3)
	trail_at = p

# ---- ragdoll
func build_rag() -> void:
	# the joints are made in the rest pose, so their limits mean the same thing every time
	var sc := scale.x
	var home := Transform3D(Basis(), Vector3(randf_range(-40, 40), -60, randf_range(-40, 40)))
	for r in RAG:
		if r[8] > 0 and not has(r[8]):
			continue
		if r[4] != "" and not rag.has(r[4]):
			continue
		var b := RigidBody3D.new()
		b.set_meta("body", self)
		b.set_meta("bone", r[0])
		b.set_meta("seg", r[8])
		b.mass = r[3]
		b.collision_layer = 64
		b.collision_mask = 1 | 32 | 128
		b.linear_damp = 0.15
		b.angular_damp = 1.6
		b.continuous_cd = false
		b.can_sleep = true
		var pm := PhysicsMaterial.new()
		pm.friction = 0.9
		b.physics_material_override = pm
		var t: Transform3D = rest[r[0]]
		var e: Vector3 = t.affine_inverse() * (rest[r[1]].origin as Vector3)
		if r[0] == "Neck":
			e = t.affine_inverse() * (rest.Head.origin + Vector3(0, 0.13, 0.02))
		var cs := CollisionShape3D.new()
		var cp := CapsuleShape3D.new()
		cp.radius = r[2] * sc
		cp.height = maxf(e.length() * sc + r[2] * sc * 1.1, r[2] * sc * 2.01)
		cs.shape = cp
		var up := e.normalized()
		cs.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), e * 0.5 * sc)
		b.add_child(cs)
		G.world.add_child(b)
		b.global_transform = home * Transform3D(t.basis, t.origin * sc)
		rag[r[0]] = b
		if r[4] != "":
			var pb: RigidBody3D = rag[r[4]]
			var j: Joint3D
			var o: Vector3 = t.origin * sc
			var fwd := Vector3(0, 0, 1)
			var dir := (t.basis * e).normalized()
			if r[5] == "c":
				var c := ConeTwistJoint3D.new()
				c.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(r[6]))
				c.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(r[7]))
				j = c
				var y := fwd if absf(dir.dot(fwd)) < 0.9 else Vector3.UP
				var z := dir.cross(y).normalized()
				var jb := Basis(dir, z.cross(dir), z)
				if r[0].ends_with("UpLeg"):
					jb = Basis(Vector3.RIGHT, deg_to_rad(-38)) * jb  # legs swing forward more than back
				if r[0].ends_with("Arm"):
					jb = Basis(Vector3.UP, deg_to_rad(-30 if r[0] == "LeftArm" else 30)) * jb
				j.transform = home * Transform3D(jb, o)
			else:
				var h := HingeJoint3D.new()
				var ax := Vector3.RIGHT if r[0].ends_with("Leg") else fwd.cross(dir).normalized()
				h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
				var lo := deg_to_rad(r[6])
				var hi := deg_to_rad(r[7])
				h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, lo)
				h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, hi)
				j = h
				var zz := ax if r[0].ends_with("Leg") else -ax
				var x := dir
				j.transform = home * Transform3D(Basis(x, zz.cross(x), zz), o)
			j.exclude_nodes_from_collision = true
			G.world.add_child(j)
			j.node_a = j.get_path_to(pb)
			j.node_b = j.get_path_to(b)
			b.set_meta("joint", j)
			b.tree_exiting.connect(j.queue_free)
		b.contact_monitor = r[0] in ["Spine1", "Neck", "Hips"]
		b.max_contacts_reported = 1 if b.contact_monitor else 0
		if b.contact_monitor:
			b.body_entered.connect(_thud.bind(b))
func _thud(_o, b: RigidBody3D) -> void:
	var v: float = b.get_meta("v", 0.0)
	if v > 2.2:
		G.play("thud", b.global_position, clampf(v * 0.16, 0.2, 1.0), 1.0, 3.0, 0.08)
	if v > 5.5 and hits.size() and G.opts.gore:
		G.fx.blood(b.global_position, Vector3.DOWN, 0.3)
func limp(vel: Vector3, push_at := Vector3.ZERO, impulse := Vector3.ZERO) -> void:
	if ragged:
		return
	var pose := {}
	for r in RAG:
		pose[r[0]] = bone(r[0]).orthonormalized()
	rag = {}
	build_rag()
	ragged = true
	fade = 0
	for n in rag:
		var b: RigidBody3D = rag[n]
		b.global_transform = pose[n]
		b.linear_velocity = vel + Vector3(randf(), randf(), randf()) * 0.2
		b.angular_velocity = Vector3.ZERO
		b.reset_physics_interpolation()
	if impulse != Vector3.ZERO:
		var best: RigidBody3D = rag.Hips
		var bd := 9.0
		for n in rag:
			var d: float = rag[n].global_position.distance_to(push_at)
			if d < bd:
				bd = d
				best = rag[n]
		best.apply_impulse(impulse * 0.45, push_at - best.global_position)
		rag.Spine1.apply_central_impulse(impulse * 0.55)
	set_meta("still", 0.0)
	set_meta("asleep", false)
func follow_rag(dt: float) -> void:
	if not rag.has("Hips"):
		return
	var hb: RigidBody3D = rag.Hips
	var v := hb.linear_velocity.length() + hb.angular_velocity.length() * 0.3
	var sl = hb.sleeping and (not rag.has("LeftForeArm") or rag.LeftForeArm.sleeping) and (not rag.has("Neck") or rag.Neck.sleeping)
	if sl:
		if get_meta("asleep"):
			return
	set_meta("asleep", sl)
	set_meta("still", get_meta("still") + dt if v < 0.35 else 0.0)
	for n in ["Spine1", "Neck", "Hips"]:
		if rag.has(n):
			rag[n].set_meta("v", rag[n].linear_velocity.length())
	trail()
	var ht := hb.global_transform
	global_transform = Transform3D(Basis().scaled(scale), Vector3(ht.origin.x, ht.origin.y - 0.9 * scale.x, ht.origin.z))
	var sc := scale.x
	skel.set_bone_pose_position(0, Vector3(0, 0.9, 0))
	skel.set_bone_pose_rotation(0, ht.basis.get_rotation_quaternion())
	for r in RAG:
		if r[4] == "" or not rag.has(r[0]):
			continue
		var i: int = ids[r[0]]
		var p := skel.get_bone_parent(i)
		skel.set_bone_pose_rotation(i, (skel.get_bone_global_pose(p).basis.get_rotation_quaternion().inverse() * rag[r[0]].global_transform.basis.get_rotation_quaternion()).normalized())
func drop_rag() -> void:
	for n in rag:
		if is_instance_valid(rag[n]):
			rag[n].queue_free()
	rag = {}
	ragged = false
# stand up again: remember this pose and blend out of it
func rise(yaw: float, floor_at: Vector3) -> void:
	var hips := skel.global_transform * skel.get_bone_global_pose(0)
	drop_rag()
	global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(scale), floor_at)
	var inv := skel.global_transform.affine_inverse() * hips
	fade_from = [inv.origin]
	for i in skel.get_bone_count():
		fade_from.append(skel.get_bone_pose_rotation(i) if i > 0 else inv.basis.get_rotation_quaternion())
	fade = 1.0
func _exit_tree() -> void:
	drop_rag()
