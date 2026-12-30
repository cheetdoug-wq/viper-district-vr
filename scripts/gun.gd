class_name Gun
extends Item
# A gun with working parts: magazine, slide or bolt, chamber, break-open barrels, swing-out cylinder.
var D: Dictionary
var meta: Dictionary
var parts := {}
var mag_n := -1  # rounds in the seated magazine, -1 = none
var chamber := false
var slide := 0.0  # 0 closed .. 1 back
var locked := false
var slide_hand = null
var slide_from := 0.0
var racked := false
var cyc := -1.0
var cool := 0.0
var pulled := false
var open := 0.0  # break barrel / cylinder: 0 shut .. 1 open
var is_open := false
var ch: Array = []  # shotgun/revolver chambers: 0 empty 1 live 2 spent
var ch_i := 0
var ins = null  # magazine item being pushed in
var ins_hand = null
var ins_s := 0.0
var ins_from := 0.0
var ins_l := 0.0  # where the hand was along the well when the mag went in
var ins_grip := Transform3D()  # palm on the magazine
var mag_home := Vector3.ZERO
var pull_hand = null  # hand on the seated magazine
var pull_l := 0.0
var pull_x := 0.0
var rec_p := 0.0
var rec_v := 0.0
var back := 0.0
var back_v := 0.0
var load_gap := 0.0
var count: Label3D
var laser: MeshInstance3D
var vel_ang := 0.0
var trig := 0.0
const LPIN := Vector3(0.078, -0.004, 0)
const BORE := 0.033  # the bolt turns about this height
const PARTS := ["body", "slide", "handle", "barrel", "trigger", "hammer", "mag", "cyl", "spin"]
const SHOT := preload("res://scripts/shot.gd")
var wheel := false  # a cylinder
var brk := false  # breaks open
var lever := false  # works its own lever after a shot
var rocket := false  # one round, and that is the whole magazine
var one := false
var feed_k := "shell"  # what it is fed with
var spun := 0.0  # barrels up to speed
var spin_a := 0.0
var heat := 0  # shots in this burst
var climb := 0.0  # where the burst has pushed the muzzle
var side_p := 0.0
var side_v := 0.0
var roll_p := 0.0
var roll_v := 0.0
var tube := false  # shells go into a tube, one at a time
var pumped := false  # and your front hand works the action
var manual := false  # a bolt you work by hand after every shot
var slide_len := 0.0
var fore_ref := 0.0
var pump_free := false
var fit := {}
var light_on := 0  # 0 off, 1 light, 2 light and laser, 3 laser
var lamp := Vector3.ZERO
var tip_x := 0.0
static var stock := false  # what suspects carry is never customised
var full_auto := true
var rounds_vis: Array = []

func build() -> void:
	D = Data.tuned(id, {} if stock else G.save.fit.get(id, {}))
	meta = G.models.guns.meta[id]
	tube = meta.has("tube")
	manual = D.get("manual", false)
	lever = D.get("lever", false)
	pumped = tube and not D.has("bolt_at") and not lever and not D.get("selfload", false)
	rocket = D.get("launch", "") in ["rocket", "bolt"]
	one = rocket or id == "Taser"
	wheel = Data.wheel(id)
	feed_k = D.get("feed", "shell")
	for p in PARTS:
		if G.models.guns.has(id + ":" + p):
			var n := Node3D.new()
			add_child(n)
			n.name = p
			var mi := MT.inst(G.mesh(id + ":" + p))
			n.add_child(mi)
			parts[p] = n
	if D.get("ext", false):
		longer(parts.mag.get_child(0), id)
	if meta.has("mag"):
		mag_home = vv(meta.mag)
		parts.mag.position = mag_home
	if pumped:
		slide_len = D.bolt
	outfit()
	if meta.has("hinge"):
		brk = not wheel
		var h := vv(meta.hinge)
		for p in ["barrel", "cyl"]:
			if parts.has(p):
				parts[p].position = h
		ch = []
		for c in meta.chambers:
			ch.append(1)
			var r := MT.inst(G.mesh("Ammo:" + ("round357" if wheel else feed_k)))
			parts["barrel" if parts.has("barrel") else "cyl"].add_child(r)
			r.position = vv(c) - h
			rounds_vis.append(r)
	var bb: AABB = G.mesh(id + ":body").get_aabb()
	if parts.has("barrel") and meta.has("hinge"):
		bb = bb.merge(AABB(Vector3(0.05, 0, -0.02), Vector3(D.muzzle.x - 0.05, 0.03, 0.04)))
	half = bb.size * 0.5
	_shape(half * 0.92, bb.get_center())
	_phys(D.mass)
	fill()
	count = Label3D.new()
	count.pixel_size = 0.00042
	count.font_size = 48
	count.double_sided = false
	count.outline_size = 10
	count.modulate = Color(0.6, 0.95, 1.0)
	count.position = Vector3(minf(0.0, D.palm.x) - 0.04, D.muzzle.y + 0.057, 0)
	count.rotation = Vector3(0, -PI / 2, 0)
	count.visible = false
	count.no_depth_test = false
	add_child(count)
	laser = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1, 0.0022, 0.0022)
	laser.mesh = b
	laser.material_override = MT.glow(Color(1, 0.1, 0.08, 0.55))
	laser.visible = false
	add_child(laser)
	show_parts()
	glass()
var scope: Node3D
# the working telescope: built in, or the one you bolted on
func glass() -> void:
	var z: Dictionary = {} if stock else D.get("zoom", {})
	if fit.get("sight", "") == "Acog" and Data.can_fit(id, "sight", "Acog"):
		var k: float = D.get("sight_k", 0.85)
		z = {"at": (D.sight as Vector3) + Vector3(-0.0785, 0.0505, 0) * k, "r": 0.0135 * k, "fov": 13.0}
	if scope:
		remove_child(scope)
		scope.queue_free()
		scope = null
	if z.size():
		scope = load("res://scripts/scope.gd").new()
		add_child(scope)
		scope.setup(self, z)
# an extended magazine is the same one drawn out at the bottom
static func longer(mi: MeshInstance3D, g: String) -> void:
	var d := vv(G.models.guns.meta[g].dir)
	var bb: AABB = mi.mesh.get_aabb()
	var top := -9.0
	for i in 8:
		top = maxf(top, bb.get_endpoint(i).dot(d))
	var s := 0.32
	mi.transform = Transform3D(Basis(Vector3.RIGHT + d * d.x * s, Vector3.UP + d * d.y * s, Vector3.BACK + d * d.z * s), -d * top * s)
# sights, suppressor, grip, light and paint, as chosen in the armoury
func redress() -> void:
	for n in [self] + parts.values():
		for c in n.get_children():
			if String(c.name).begins_with("Att") or String(c.name).begins_with("Charm"):
				n.remove_child(c)
				c.queue_free()
	for n in parts:
		for mi in parts[n].find_children("*", "MeshInstance3D", true, false):
			MT.dress(mi, true)
	tip_x = 0.0
	lamp = Vector3.ZERO
	var had: int = D.mag
	D = Data.tuned(id, G.save.fit.get(id, {}))
	if D.mag != had and not revolving():
		if parts.has("mag"):
			parts.mag.get_child(0).transform = Transform3D()
			if D.get("ext", false):
				longer(parts.mag.get_child(0), id)
		if mag_n >= 0:
			mag_n = D.mag - 1
	full_auto = true
	outfit()
	glass()
func outfit() -> void:
	fit = {} if stock else G.save.fit.get(id, {})
	dress(self, parts, id, fit)
	if fit.get("light", "") == "Light" and D.has("light"):
		lamp = D.light + Vector3(0.034, -0.014, 0)
	if fit.get("tip", "") != "" and D.has("tip"):
		tip_x = {"on": 0.129 if D.tip == "SuppP" else 0.163, "CanS": 0.080, "Comp": 0.040, "Brake": 0.055, "Prong": 0.043}.get(fit.tip, 0.0)
	quiet = D.get("hush", false) or tip_x > 0.0 and fit.tip in ["on", "CanS"]
	grip_on = D.has("under") and G.clips.grips.has(fit.get("under", ""))
	green = fit.get("light", "") == "LaserG" and D.has("light")
	laser_c = Color(0.1, 1, 0.12, 0.6) if green else Color(1, 0.1, 0.08, 0.55)
	if laser:
		laser.material_override = MT.glow(laser_c)
var quiet := false
var jet: Node3D  # the flamethrower's flame
var grip_on := false  # a grip under the front that the hand closes round
var green := false
var laser_c := Color(1, 0.1, 0.08, 0.55)
var rest_t := 0.0  # bipod standing on something
static func dress(root: Node3D, pt: Dictionary, g: String, f: Dictionary) -> void:
	var GD: Dictionary = Data.GUNS[g]
	var add := func(n: String, at: Vector3, on: Node3D, k := 1.0):
		var mi := MT.inst(G.mesh("Att:" + n))
		on.add_child(mi)
		mi.position = at
		mi.scale = Vector3.ONE * k
		mi.name = "Att" + n
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_name(i) == "SightGlass":
				var m := ShaderMaterial.new()
				m.shader = MT.shader("sight")
				m.set_shader_parameter("ring", 1.0 if n == "Holo" else 0.0)
				m.set_shader_parameter("drop", (at.y + 0.026 * k - GD.muzzle.y) / 18.0)
				mi.set_surface_override_material(i, m)
	var st: String = f.get("sight", "")
	if GD.has("sight") and st != "":
		add.call(st, GD.sight, pt.slide if GD.get("grip_mag", false) and GD.sight.x < 0.0 else root, GD.get("sight_k", 0.85))
	elif GD.has("iron"):
		add.call("Iron", GD.iron, root)
	if GD.has("tip") and f.get("tip", "") != "":
		if f.tip == "on":
			add.call(GD.tip, GD.muzzle - Vector3(0.0155, 0, 0), root)
		else:
			add.call(f.tip, GD.muzzle - Vector3(0.002, 0, 0), root, 0.86 if GD.tip == "SuppP" else 1.0)
	if GD.has("under") and f.get("under", "") != "":
		add.call(f.under, GD.under + ({"Stop": Vector3(0.052, 0.0, 0), "Bipod": Vector3(0.080, 0.0, 0)}.get(f.under, Vector3.ZERO) as Vector3), root)
	if GD.has("light") and f.get("light", "") == "LaserG":
		add.call("LaserG", GD.light + Vector3(0, -0.011, 0), root)
	elif GD.has("light") and f.get("light", "") != "":
		add.call("Light", GD.light, root, 0.9)
	if f.get("charm", "") != "" and G.models.guns.has("Charm:" + str(f.charm)):
		var ch_ = load("res://scripts/charm.gd").new()
		ch_.name = "Charm"
		ch_.add_child(MT.inst(G.mesh("Charm:" + str(f.charm))))
		root.add_child(ch_)
		ch_.position = heel(g)
	var p: int = clampi(int(f.get("paint", 0)), 0, Data.PAINT.size() - 1)
	if p > 0:
		var c: Color = Data.PAINT[p][1]
		for n in pt:
			for mi in pt[n].find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var m = mi.get_surface_override_material(i)
					if m is ShaderMaterial and m.shader.resource_path.ends_with("tex2.gdshader"):
						var q: ShaderMaterial = m.duplicate()
						q.set_shader_parameter("paint", Vector4(c.r, c.g, c.b, 1.0))
						if Data.PAINT[p][2] != null:
							var e: Color = Data.PAINT[p][2]
							q.set_shader_parameter("paint2", Vector4(e.r, e.g, e.b, float(Data.PAINT[p][3]) if Data.PAINT[p].size() > 3 else 1.0))
						mi.set_surface_override_material(i, MT.track(q))
# the back edge at the bottom of the grip, where a lanyard goes
static var heels := {}
static func heel(g: String) -> Vector3:
	if not heels.has(g):
		var p: Vector3 = Data.GUNS[g].palm
		var b := Vector3(p.x - 0.02, p.y - 0.05, 0)
		var m: ArrayMesh = G.mesh(g + ":body")
		var low := 9.0
		var L: Array = []
		for i in m.get_surface_count():
			for v in (m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if v.x > p.x - 0.075 and v.x < p.x + 0.02 and v.y < p.y and v.y > p.y - 0.10:
					L.append(v)
					low = minf(low, v.y)
		var x := 9.0
		for v in L:
			if v.y < low + 0.016 and v.x < x:
				x = v.x
				b = Vector3(v.x + 0.002, v.y, 0)
		heels[g] = b
	return heels[g]
static func vv(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])
func revolving() -> bool:
	return ch.size() > 0
func fill() -> void:
	if revolving():
		for i in ch.size():
			ch[i] = 1
	else:
		mag_n = D.mag - 1
		chamber = true
func live() -> int:
	return ch.count(1) if revolving() else (1 if chamber else 0) + maxi(0, mag_n)
func ready_to_fire() -> bool:
	return (not is_open and ch[ch_i] == 1) if revolving() else chamber and slide < 0.1

func offer(p: Transform3D, hand) -> Array:
	var l := (global_transform.affine_inverse() * p).origin
	var gb := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
	var gx := Transform3D(gb.inverse(), D.palm)
	var L: Array = []
	var other = held() and hands[0] != hand
	var long: bool = D.has("run")
	var fore: Vector3 = D.fore - Vector3(slide * slide_len, 0, 0) if long else D.palm + Vector3(0.012, -0.012, 0)
	if not held():
		return [l.distance_to(D.palm) * 0.75, "grip", gx] if l.distance_to(D.palm) < 0.17 else [l.distance_to(l.clamp($Shape.position - half, $Shape.position + half)) + 0.02, "grip", gx]
	if other:
		if D.has("bolt_at"):
			var sp: Vector3 = D.bolt_at - Vector3(slide * D.bolt, 0, 0)
			var ds := sp - l
			var dd := Vector3(maxf(0.0, absf(ds.x) - D.bolt_len), ds.y, ds.z).length()
			L.append([dd * 0.95 + (0.0 if l.y > D.bolt_at.y - 0.03 else 0.05), "slide", Transform3D(gb.inverse(), sp)])
		if mag_n >= 0 and meta.has("mag") and id != "Taser" and ins == null and not is_open:
			# only the low end of the magazine: anywhere else you mean the gun itself
			var lo := mag_home - vv(meta.dir) * (0.046 if D.has("grip_mag") else 0.038)
			var up := mag_home + vv(meta.dir) * (-0.035 if D.has("grip_mag") else 0.0)
			var q := Geometry3D.get_closest_point_to_segment(l, lo, up)
			L.append([l.distance_to(q) + (0.025 if D.has("grip_mag") else 0.012) + (0.0 if l.y < lo.y + 0.03 else 0.05), "mag", Transform3D(gb.inverse(), mag_home + hand.mag_palm(id) if hand is Hand and hand.mag_palm(id) != Vector3.INF else q)])
		if is_open:
			var o: Vector3 = Vector3(D.muzzle.x * 0.6, -0.06, 0)
			L.append([l.distance_to(o), "shut", Transform3D(gb.inverse(), o)])
		if long:
			# slide your hand anywhere along the front
			var r: Vector2 = D.run
			fore.x = clampf(l.x, r.x - slide * slide_len, r.y - slide * slide_len)
			if grip_on:
				var u: Vector3 = D.under - Vector3(0, 0.043, 0)
				if l.distance_to(u) < l.distance_to(fore) + 0.03:
					fore = u
		L.append([l.distance_to(fore) * (0.62 if long else 0.75), "fore", Transform3D(gb.inverse(), fore)])
		L.sort_custom(func(a, b): return a[0] < b[0])
		return L[0]
	return [9.0, "", Transform3D()]

func grabbed(h, part: String) -> void:
	match part:
		"slide":
			slide_hand = h
			slide_from = slide
			h.slide_start = (global_transform.affine_inverse() * h.palm_goal()).origin.x
			racked = false
			h.buzz(0.4, 0.03)
			G.play("grab", global_position, 0.5)
			return
		"mag":
			# holding on: it slides out when you pull it down
			pull_hand = h
			pull_l = along(h.palm_goal().origin)
			pull_x = 0.0
			h.buzz(0.35, 0.03)
			G.play("grab", global_position, 0.4, 1.3)
			return
		"shut":
			set_open(false)
			h.release()
			return
	super.grabbed(h, part)
	if part == "fore" and pumped:
		fore_ref = h.on_item.origin.x + slide * slide_len
		pump_free = slide > 0.05
	if part == "grip":
		G.play("grab", global_position, 0.7)
		G.player.last_gun = id
		hint()
func released(h) -> void:
	if h == slide_hand:
		slide_hand = null
		if not locked or slide < 0.92:
			locked = false
		if slide > 0.3:
			G.play("slf_p" if D.mass < 2.0 else "slf_r", global_position, 0.9, heft())
		if racked:
			feed()
		return
	if h == pull_hand:
		pull_hand = null
		return
	if h == ins_hand:
		ins_hand = null
		if ins_s > 0.45:
			seat_mag()
		else:
			cancel_insert()
		return
	pulled = false
	if pumped and h.part == "fore" and slide < 0.4:
		slide = 0.0
	super.released(h)
	if hands.size() and hands[0].part == "fore":
		hands[0].part = "fore"
func hint() -> void:
	if revolving():
		G.game.hint("rev" if wheel else "brk" + feed_k, "B breaks it open. Push fresh ones from %s into the back, then B or a flick to shut it." % G.player.ammo_at() if brk else "B opens it. Bring shells or a speedloader from %s, then B or a flick to shut it." % G.player.ammo_at())
	elif id == "Crossbow":
		G.game.hint("xbow", "One bolt at a time. Bring the next one from %s and lay it on the rail from the front. You can pull them back out of walls." % G.player.ammo_at())
	elif id == "Flint":
		G.game.hint("flint", "One shot. Push a new cartridge from %s into the end of the barrel." % G.player.ammo_at())
	elif id == "Flamer":
		G.game.hint("flamer", "Hold the trigger. Keep it off walls right next to you. New tanks from %s drop in on top." % G.player.ammo_at())
	elif D.get("ping", false):
		G.game.hint("garand", "Eight rounds and the clip jumps out by itself. Push a new one from %s in from the top." % G.player.ammo_at())
	elif rocket:
		G.game.hint("rpg", "One rocket. Bring the next one from %s and push it into the front. Keep your distance." % G.player.ammo_at())
	elif D.get("spin", false):
		G.game.hint("mini", "Hold the trigger: it spins up, then it fires. Ammo box from %s goes on the side." % G.player.ammo_at())
	elif lever:
		G.game.hint("lever", "The lever works itself. Push rounds from %s into the side." % G.player.ammo_at())
	elif manual and tube:
		G.game.hint("clip", "Work the bolt after each shot. Clips from %s go in from the top." % G.player.ammo_at())
	elif manual:
		G.game.hint("bolt", "After each shot grab the bolt handle, pull it back and push it home. Put your eye to the scope.")
	elif tube and not pumped:
		G.game.hint("auto12", "Push shells in from below. When it locks open, B shuts it.")
	elif tube:
		G.game.hint("pump", "Pull the front grip back, then forward, after each shot. Push shells in from below.")
	elif id != "Taser":
		G.game.hint("reload", "A drops the mag. Fresh one from %s, slap it in, rack the slide." % G.player.ammo_at())

func target() -> Transform3D:
	var t: Transform3D
	if hands[0].part == "fore" or hands[0].part == "free":
		t = super.target()
	else:
		var a = hands[0]
		t = a.palm_goal() * a.on_item.affine_inverse()
		if hands.size() > 1:
			var b = hands[1]
			var la: Vector3 = a.on_item.origin
			var lb: Vector3 = b.on_item.origin
			var have := t.basis * (lb - la)
			var want: Vector3 = b.palm_goal().origin - a.palm_goal().origin
			if have.length() > 0.08 and want.length() > 0.05:
				var bs := Basis(Quaternion(have.normalized(), want.normalized())) * t.basis
				t = Transform3D(bs, a.palm_goal().origin - bs * la)
	# recoil lifts the muzzle and shoves the gun back
	var pv: Vector3 = D.palm
	t = t * Transform3D(Basis(), pv) * Transform3D(Basis(Vector3.UP, side_p) * Basis(Vector3(0, 0, 1), rec_p + climb) * Basis(Vector3.RIGHT, roll_p), Vector3(-back, back * 0.18, 0)) * Transform3D(Basis(), -pv)
	return t

func trigger(h, on: bool) -> void:
	if on and h.part == "fore" and lamp != Vector3.ZERO:  # support hand works the light
		light_on = (light_on + 1) % 4
		G.play("dry", global_position, 0.6, 1.4)
		h.buzz(0.4, 0.03)
		return
	if h != main() or h.part != "grip":
		return
	pulled = on
	if on:
		if D.auto and full_auto:
			cool = minf(cool, 0.0)
	if on and not D.get("spin", false):
		pull()
func pull() -> void:
	if cool > 0.0:
		return
	if revolving():
		if is_open:
			return
		if wheel:
			ch_i = (ch_i + 1) % ch.size()
			G.play("cyl_spin", global_position, 0.25, 1.6)
			if ch[ch_i] != 1:
				dry()
				return
		else:
			ch_i = 0 if ch[0] == 1 else ch.size() - 1
			if ch[ch_i] != 1:
				dry()
				return
		ch[ch_i] = 2
		shoot()
	elif slide > 0.1 or not chamber:
		dry()
	else:
		chamber = false
		shoot()
		if D.get("selfload", false):
			if mag_n > 0:
				mag_n -= 1
				chamber = true
			else:
				mag_n = 0
		elif rocket:
			mag_n = -1
			parts.mag.visible = false
		elif lever:
			spent = true
			slow = 0.10
		elif manual:
			spent = true
			if G.opts.easy_reload:
				slow = 0.55
		elif pumped:
			spent = true
			pump_free = true
		else:
			cyc = 0.0
var heat_t := 9.0
var slow := -1.0  # the bolt working itself (easy reload)
var spent := false  # an empty shell still in the chamber
func feel() -> String:  # what its magazine sounds like
	return "b" if D.mass > 5.0 or D.has("zoom") else "p" if D.mass < 2.0 else "r"
func heft() -> float:
	return clampf(1.22 - float(D.mass) * (0.16 if D.mass < 2.0 else 0.05), 0.8, 1.12)
func dry() -> void:
	G.play("dry", global_position, 0.7)
	cool = 0.2
	for h in hands:
		h.buzz(0.3, 0.02)
	pulled = false
	G.game.hint("empty", "Out of rounds. A new box is %s." % G.player.ammo_at() if D.get("spin", false) else "Empty. Bolts are %s." % G.player.ammo_at() if id == "Crossbow" else "Empty. Rockets are %s." % G.player.ammo_at() if rocket else "Empty. Rounds are %s." % G.player.ammo_at() if tube and feed_k != "shell" and mag_n <= 0 else "Pump it." if pumped and mag_n > 0 else "Work the bolt." if manual and mag_n > 0 else "Empty. Shells are %s: push them in from below." % G.player.ammo_at() if tube else "Empty. A drops the mag, grab a fresh one from %s." % G.player.ammo_at() if not revolving() else "Empty. B opens it.")
func muzzle() -> Vector3:
	return global_transform * ((D.muzzle as Vector3) + Vector3(tip_x, 0, 0))
func shoot() -> void:
	cool = D.rate
	var o := muzzle()
	var d := global_basis.x.normalized()
	var two := hands.size() > 1
	var k: float = D.kick * ((0.38 if grip_on else 0.45 if fit.get("under", "") == "Stop" else 0.5) if two else 1.0) * (0.22 if rest_t > 0.0 else 1.0)
	# every shot shoves it back and up, a burst walks away from you, and each gun has its own way of doing it
	var R: float = G.opts.get("kick", 1.0)
	var light: bool = not D.has("bolt") or D.mass < 2
	rec_v += (5.0 if light else 2.9) * k * R
	back_v += (1.25 if light else 1.75) * k * R
	rec_v = minf(rec_v, 15.0 if light else 12.0)
	back_v = minf(back_v, 5.0)
	heat += 1
	heat_t = 0.0
	climb = minf(climb + (0.020 if light else 0.0125) * k * R * (1.0 if heat > 1 else 0.6), 0.30)
	var lean := float(absi(hash(id)) % 100) / 100.0 * TAU
	side_v += (sin(lean + heat * 0.55) * 0.55 + randf_range(-0.6, 0.6)) * (1.35 if light else 0.75) * k * R
	roll_v += randf_range(-1.0, 1.0) * 1.6 * k * R
	G.game.shots += 1
	for h in hands:
		h.buzz(clampf(0.55 + k * 0.35, 0, 1), 0.05 + 0.045 * k)
	if id == "Taser":
		G.play("taser", o, 1.0)
		G.fx.tracer(o, o + d * 8.0)
		mag_n = -1
		parts.mag.visible = false
		var r: Dictionary = G.world.bullet(global_transform * Vector3(0, D.muzzle.y, 0), d, D.range, null, 0.10)
		if r.has("npc") and r.npc.shield_hit(global_transform * Vector3(0, D.muzzle.y, 0), d) != Vector3.INF:
			r.npc.shield_dent(r.p, 5.0)
		elif r.has("npc"):
			r.npc.tased()
		G.fx.tracer(o, r.p)
		return
	if D.has("launch") and D.launch == "flame":
		if jet == null:
			jet = load("res://scripts/jet.gd").new()
			add_child(jet)
			jet.setup(self)
		jet.push()
		return
	if D.get("launch", "") == "bolt":
		G.play(D.snd, o, 1.0, 1.0, 5.0)
		G.world.noise(o, 8)
		SHOT.go(self, global_transform * mag_home, d, "bolt")
		return
	if D.get("black", false):
		for i in 3:
			G.fx.emit("boomsmoke", o + d * (0.1 + i * 0.25), d)
		G.fx.emit("dust", global_transform * Vector3(0.05, 0.05, 0.02), global_basis.y)
	if quiet:
		var short: bool = fit.get("tip", "") == "CanS"
		G.play("supp", o, 1.15 if short else 1.0, (1.0 if D.mass < 2.0 else 0.8) * (1.1 if short else 1.0), 6.5 if short else 5.0)
		G.fx.muzzle(o, d, 0.35)
		G.world.noise(o, 19 if short else 13)
	else:
		var loud: bool = tip_x > 0.0 and fit.tip == "Brake"
		G.play(D.snd, o, 1.4 if loud else 1.25, D.get("pitch", 1.0), 14.0 if loud else 11.0)
		G.fx.muzzle(o, d, (1.5 if D.get("pellets", 1) > 1 else 1.0) * (0.3 if tip_x > 0.0 and fit.tip == "Prong" else 1.0))
		G.world.noise(o, 60 if loud else 45)
	if D.get("ammo", "") == "fire":
		G.fx.dragon(o, d)
	if D.has("launch"):
		SHOT.go(self, o, d, D.launch)
	else:
		G.world.fire(o - d * 0.12, d, id, null, D)
	if not revolving() and not pumped and not manual and not rocket and (heat % 3 == 0 or not D.get("spin", false)):
		G.fx.casing(D.get("case", "case9"), Transform3D(global_basis, global_transform * (D.eject as Vector3)), global_basis * Vector3(randf_range(-0.4, 0.2), randf_range(1.2, 2.0), randf_range(1.6, 2.6)) + linear_velocity)
func feed() -> void:
	# the slide going forward picks up the next round
	if not chamber and mag_n > 0:
		mag_n -= 1
		chamber = true
		locked = false
		G.game.event("racked")
	racked = false
func take_mag(to_hand := true) -> Item:
	if mag_n < 0:
		return null
	var m := Item.make("mag", id)
	m.rounds = mag_n
	if D.get("ext", false):
		m.stretch()
	G.world.add_child(m)
	m.global_transform = global_transform * Transform3D(Basis(), parts.mag.position)
	m.linear_velocity = linear_velocity + global_basis * (-vv(meta.dir)) * 1.6
	m.life = 40.0
	m.add_collision_exception_with(self)
	if rocket:
		m.rounds = 1
		chamber = false
	mag_n = -1
	parts.mag.visible = false
	parts.mag.position = mag_home
	pull_hand = null
	pull_x = 0.0
	G.game.event("mag_out")
	return m
# how far a point is along the way in (metres, up the well)
func along(p: Vector3) -> float:
	return (global_transform.affine_inverse() * p).dot(vv(meta.dir))
func mag_xf() -> Transform3D:
	return global_transform * Transform3D(Basis(), parts.mag.position)
func tick_pull(dt: float) -> void:
	if pull_hand == null:
		if pull_x > 0.0 and ins == null and mag_n >= 0:
			pull_x = move_toward(pull_x, 0.0, dt * 1.2)
			parts.mag.position = mag_home - vv(meta.dir) * pull_x
		return
	if mag_n < 0 or not held():
		var q = pull_hand
		pull_hand = null
		q.item = null
		q.part = ""
		return
	var h = pull_hand
	var d := pull_l - along(h.palm_goal().origin)
	# a little stiction first, then it comes with the hand
	var x := clampf(d - 0.018, 0.0, float(meta.travel))
	if x > 0.004 and pull_x <= 0.004:
		h.buzz(0.6, 0.03)
		G.play("magt", mag_xf().origin, 0.8)
	pull_x = x
	parts.mag.position = mag_home - vv(meta.dir) * x
	h.on_item = Transform3D(h.on_item.basis, h.on_item.origin)
	if x > float(meta.travel) * 0.8:
		var g := (h.on_item as Transform3D)
		g.origin -= mag_home
		var m := take_mag()
		h.item = null
		h.part = ""
		m.linear_velocity = linear_velocity
		h.take(m, "free", g)
		G.play("mago_" + feel(), global_position, 0.9)
func button(h, which: int) -> void:
	if h != main():
		return
	if revolving():
		set_open(not is_open)
		return
	if tube:
		if which == 1 and lever and not chamber and mag_n > 0 and cyc < 0.0:
			cyc = 0.0
		elif which == 1 and locked:
			locked = false
			G.play("slf_p" if D.mass < 2.0 else "slf_r", global_position, 1.0, heft())
			feed()
			h.buzz(0.6, 0.05)
		elif which == 1:
			G.player.toggle_torch()
		return
	if which == 0:
		if id == "Taser":
			mag_n = -1
			if not chamber:
				G.game.toast("Fresh cartridge: grab one from %s" % G.player.ammo_at())
		elif mag_n >= 0:
			take_mag()
			G.play("mago_" + feel(), global_position, 1.0)
			h.buzz(0.5, 0.04)
	else:
		if locked:
			locked = false
			G.play("slf_p" if D.mass < 2.0 else "slf_r", global_position, 1.0, heft())
			feed()
			h.buzz(0.6, 0.05)
		elif D.auto:
			full_auto = not full_auto
			G.play("dry", global_position, 0.8)
			G.game.toast("Full auto" if full_auto else "Single shot")
		else:
			G.player.toggle_torch()
func set_open(o: bool) -> void:
	if o == is_open or not revolving():
		return
	is_open = o
	G.play("break_open" if o else "break_shut", global_position, 1.0)
	for h in hands:
		h.buzz(0.6, 0.06)
	if o:
		var any := false
		for i in ch.size():
			if ch[i] == 2:
				ch[i] = 0
				any = true
				var p := global_transform * vv(meta.chambers[i])
				G.fx.casing("case9" if wheel else "shell", Transform3D(global_basis, p), global_basis * Vector3(-1.6, 1.4, randf_range(-0.5, 0.5)) + linear_velocity)
		if any:
			G.play("case", global_position, 0.6)
	else:
		ch_i = 0
		G.game.event("shut")

# the pump: your front hand carries it back and forward
func pump(dt: float) -> void:
	var h = null
	for q in hands:
		if q.part == "fore":
			h = q
	if h == null or hands.size() < 2:
		slide = move_toward(slide, 0.0 if slide < 0.4 else slide, dt * 6.0)
		parts.slide.position.x = -slide * slide_len
		return
	var a = hands[0]
	var want: float = (h.palm_goal().origin - a.palm_goal().origin).dot(global_basis.x.normalized())
	var pull: float = (fore_ref - a.on_item.origin.x) - want  # how far the hand came back
	if not pump_free:
		if pull > (0.022 if not chamber else 0.07):
			pump_free = true
			h.buzz(0.6, 0.03)
		elif pull < 0.0 and pull > -0.10:
			fore_ref = move_toward(fore_ref, fore_ref - pull, dt * 0.4)  # settle where the hand really is
	var was := slide
	if pump_free:
		slide = clampf(pull / slide_len, 0.0, 1.0)
	else:
		slide = 0.0
	if was < 0.93 and slide >= 0.93 and not racked:
		racked = true
		h.buzz(0.9, 0.05)
		G.play("slide_back", global_position, 1.1, 0.8)
		if chamber or spent:
			if chamber:
				chamber = false
			spent = false
			G.fx.casing("shell", Transform3D(global_basis, global_transform * (D.eject as Vector3)), global_basis * Vector3(-0.3, 1.0, 2.2) + linear_velocity)
	if racked and slide < 0.12:
		h.buzz(0.9, 0.05)
		G.play("slide_fwd", global_position, 1.1, 0.8)
		feed()
		pump_free = false
	parts.slide.position.x = -slide * slide_len
	h.on_item = Transform3D(h.on_item.basis, Vector3(fore_ref - slide * slide_len, h.on_item.origin.y, h.on_item.origin.z))
func _process_parts(dt: float) -> void:
	if pumped:
		pump(dt)
	elif D.has("bolt"):
		if slide_hand:
			var x: float = (global_transform.affine_inverse() * slide_hand.palm_goal()).origin.x
			slide = clampf(slide_from + (slide_hand.slide_start - x) / D.bolt, 0.0, 1.0)
			if slide > 0.93 and not racked:
				racked = true
				slide_hand.buzz(0.8, 0.04)
				G.play("slb_p" if D.mass < 2.0 else "slb_r", global_position, 1.0, heft())
				if chamber or spent:
					chamber = false
					spent = false
					G.fx.casing(D.get("case", "case9"), Transform3D(global_basis, global_transform * (D.eject as Vector3)), global_basis * Vector3(0, 1.2, 1.4))
			slide_hand.on_item = Transform3D(slide_hand.on_item.basis, (D.bolt_at as Vector3) - Vector3(slide * D.bolt, 0, 0))
		elif cyc >= 0.0:
			var was := cyc
			cyc += dt / (0.34 if lever else 0.5 if manual else minf(0.10, D.rate * 0.95))
			slide = sin(minf(cyc, 1.0) * PI)
			if was < 0.5 and cyc >= 0.5:
				if spent:
					spent = false
					G.fx.casing(D.get("case", "case9"), Transform3D(global_basis, global_transform * (D.eject as Vector3)), global_basis * Vector3(0, 1.2, 1.4))
				if mag_n > 0:
					mag_n -= 1
					chamber = true
				elif lever:
					mag_n = 0
				elif mag_n <= 0:
					locked = true
					cyc = -1.0
					slide = 1.0
					G.play("slide_back", global_position, 0.7)
					if D.get("ping", false) and mag_n == 0:
						var c := take_mag()
						c.linear_velocity = linear_velocity + global_basis * Vector3(-0.5, 2.6, 0.7)
						c.angular_velocity = Vector3(4, 9, 14)
						c.life = 12.0
						G.play("ping", global_position, 1.0, 1.0, 5.0)
			if cyc >= 1.0:
				cyc = -1.0
				slide = 0.0
		else:
			slide = move_toward(slide, 1.0 if locked else 0.0, dt * 14.0)
		if parts.has("slide"):
			parts.slide.position.x = -slide * D.bolt
			if manual:  # the handle turns up before the bolt comes back
				var up := -smoothstep(0.0, 0.12, slide) * 1.0
				var br: float = D.get("bore", BORE)
				parts.slide.basis = Basis(Vector3.RIGHT, up)
				parts.slide.position.y = br - cos(up) * br
				parts.slide.position.z = -sin(up) * br
		if lever and parts.has("handle"):  # swings down and forward about its pin
			var lb := Basis(Vector3(0, 0, 1), slide * 0.95)
			parts.handle.transform = Transform3D(lb, LPIN - lb * LPIN)
		elif parts.has("handle"):  # the charging handle stays put while the gun cycles
			var hx: float = -slide * D.bolt if slide_hand else 0.0
			parts.handle.position.x = hx if slide_hand else move_toward(parts.handle.position.x, 0.0, dt * 1.6)
	if parts.has("trigger"):
		trig = move_toward(trig, 1.0 if pulled else 0.0, dt * 12)
		parts.trigger.position.x = -trig * 0.006
	if revolving():
		open = move_toward(open, 1.0 if is_open else 0.0, dt * 7.0)
		if parts.has("barrel"):
			parts.barrel.rotation.z = -open * 0.62
		else:
			parts.cyl.rotation.x = open * 1.45
		for i in ch.size():
			rounds_vis[i].visible = ch[i] > 0 and open > 0.02
	if parts.has("spin") or D.get("spin", false):
		var was_s := spun
		spun = move_toward(spun, 1.0 if pulled and held() else 0.0, dt * (2.2 if pulled else 0.8))
		if was_s <= 0.0 and spun > 0.0:
			G.play("mini_up", global_position, 0.9)
		elif was_s >= 0.98 and spun < 0.98:
			G.play("mini_down", global_position, 0.9)
		if spun > 0.0 and parts.has("spin"):
			spin_a = fmod(spin_a + spun * 42.0 * dt, TAU)
			var sb := Basis(Vector3.RIGHT, spin_a)
			var ax := Vector3(0, D.muzzle.y + 0.0, 0) if not meta.has("axis") else vv(meta.axis)
			parts.spin.transform = Transform3D(sb, ax - sb * ax)
	rec_v += (-rec_p * 300.0 - rec_v * 24.0) * dt
	rec_p += rec_v * dt
	back_v += (-back * 420.0 - back_v * 30.0) * dt
	back += back_v * dt
	side_v += (-side_p * 210.0 - side_v * 20.0) * dt
	side_p += side_v * dt
	roll_v += (-roll_p * 260.0 - roll_v * 22.0) * dt
	roll_p += roll_v * dt
	heat_t += dt
	if heat_t > 0.16:
		heat = 0 if heat_t > 0.35 else heat
		climb *= exp(-7.0 * dt)

func _physics_process(dt: float) -> void:
	cool -= dt
	load_gap -= dt
	if slow > 0.0:
		slow -= dt
		if slow <= 0.0 and spent and slide_hand == null and cyc < 0.0:
			cyc = 0.0
			G.play("bolt_back", global_position, 0.9)
	_process_parts(dt)
	if meta.has("mag"):
		tick_pull(dt)
	super._physics_process(dt)
	if not held():
		return
	rest_t = maxf(0.0, rest_t - dt)
	if fit.get("under", "") == "Bipod" and D.has("under") and Engine.get_physics_frames() % 6 == 0:
		var a := global_transform * ((D.under as Vector3) + Vector3(0.08, -0.03, 0))
		if linear_velocity.distance_to(G.player.platform_vel()) < 0.5 and global_basis.y.y > 0.8 and G.world.ray(a, a - global_basis.y * 0.25, 1 | 32 | 64 | 128):
			if rest_t <= 0.0:
				G.play("magt", a, 0.6)
				for q in hands:
					q.buzz(0.4, 0.03)
				G.game.hint("bipod", "Bipod down. It hardly kicks while the legs stand on something.")
			rest_t = 0.2
	if pulled and D.auto and full_auto and cool <= 0.0 and (spun >= 0.98 or not D.get("spin", false)):
		pull()
	if ins:
		insert_tick()
	else:
		look_for_ammo()
	# a sharp flick shuts an open action
	if is_open and open > 0.95:
		var w = (global_basis.inverse() * (angular_velocity - G.player.spin_vel()))
		if (absf(w.z) > 9.0 and w.z > 0 and brk) or (absf(w.x) > 9.0 and wheel):
			set_open(false)

func look_for_ammo() -> void:
	for h in [G.player.L, G.player.R]:
		var m = h.item
		if m == null or not (m is Item) or m == self or m.hands[0] != h:
			continue
		if m.kind in ["mag", "shell", "loader"] and not m.has_meta("free_of"):
			m.set_meta("free_of", true)
			add_collision_exception_with(m)
		var l := global_transform.affine_inverse() * (m.global_position as Vector3)
		if m.kind == "mag" and m.id == id and mag_n < 0 and not revolving():
			# the well pulls the magazine straight once it is close
			var dir := vv(meta.dir)
			var want: Vector3 = global_transform.affine_inverse() * (h.palm_goal() * (h.on_item as Transform3D).affine_inverse()).origin
			var s: float = 1.0 - (mag_home - want).dot(dir) / float(meta.travel)
			var off := (want - (mag_home - dir * (1.0 - s) * float(meta.travel))).length()
			var k := smoothstep(0.15, 0.05, off) * smoothstep(-1.5, -0.35, s)
			if s > 1.7:
				k = 0.0
			m.snap_k = k
			m.snap_xf = global_transform * Transform3D(Basis(), mag_home - dir * (1.0 - clampf(s, -1.5, 0.0)) * float(meta.travel))
			if off < 0.075 and s > -0.22 and s < 0.9:
				start_insert(m, h, s)
				return
		elif m.kind == "shell" and tube:
			var c: Vector3 = to_global(vv(meta.tube))
			if (mag_n < D.mag and not (feed_k == "ball" and chamber)) and load_gap <= 0.0 and c.distance_to(m.global_position) < 0.085:
				var n_: int = mini(m.rounds, D.mag - maxi(0, mag_n)) if feed_k in ["clip", "belt"] else 1
				mag_n = maxi(0, mag_n) + n_
				m.rounds -= n_ if feed_k in ["shell", "round", "ball"] else m.rounds
				load_gap = 0.20
				G.play("shell_in", c, 1.0)
				h.buzz(0.6, 0.04)
				if D.get("selfload", false):
					if not chamber:
						mag_n -= 1
						chamber = true
				elif lever and not chamber and cyc < 0.0:
					cyc = 0.0
				elif locked and G.opts.easy_reload:
					locked = false
					feed()
					G.play("slide_fwd", global_position, 0.9)
				var v2 = m.get_node_or_null("Vis2")
				if v2:
					v2.visible = m.rounds > 1
				if m.rounds <= 0:
					h.release()
					m.queue_free()
				G.game.event("loaded")
				return
		elif m.kind == "shell" and brk and is_open and load_gap <= 0.0:
			for i in ch.size():
				if ch[i] != 0:
					continue
				var c: Vector3 = to_global(parts.barrel.transform * (vv(meta.chambers[i]) - vv(meta.hinge)))
				if c.distance_to(m.global_position) < 0.10:
					ch[i] = 1
					m.rounds -= 1
					load_gap = 0.22
					G.play("shell_in", c, 1.0)
					h.buzz(0.6, 0.04)
					var v2 = m.get_node_or_null("Vis2")
					if v2:
						v2.visible = m.rounds > 1
					if m.rounds <= 0:
						h.release()
						m.queue_free()
					if not ch.has(0):
						G.game.event("loaded")
					return
		elif m.kind == "loader" and wheel and is_open:
			var mid := Vector3.ZERO
			for q in meta.chambers:
				mid += vv(q) / meta.chambers.size()
			var c: Vector3 = to_global(parts.cyl.transform * (mid - vv(meta.hinge) - Vector3(0.008, 0.0018, 0)))
			if c.distance_to(m.global_position) < 0.10:
				for i in ch.size():
					ch[i] = 1
			if ch[0] == 1 and c.distance_to(m.global_position) < 0.10:
				G.play("shell_in", c, 1.2)
				h.buzz(0.9, 0.06)
				h.release()
				m.queue_free()
				G.game.event("loaded")
				return
func start_insert(m: Item, h, s0 := 0.0) -> void:
	ins = m
	ins_hand = h
	ins_from = clampf(s0, 0.0, 0.35)
	ins_s = ins_from
	ins_l = along(h.palm_goal().origin)
	ins_grip = h.on_item
	m.snap_k = 0.0
	m.set_collision_layer(0)
	m.set_collision_mask(0)
	m.hands.clear()
	m.freeze = true
	m.visible = false
	parts.mag.visible = true
	parts.mag.position = mag_home - vv(meta.dir) * (1.0 - ins_s) * float(meta.travel)
	h.item = self
	h.part = "insert"
	h.buzz(0.35, 0.03)
	G.play("dry", global_position, 0.4, 0.7)
func insert_tick() -> void:
	var dir := vv(meta.dir)
	var h = ins_hand
	if h == null:
		return
	ins_s = ins_from + (along(h.palm_goal().origin) - ins_l) / float(meta.travel)
	var s := clampf(ins_s, 0.0, 1.0)
	parts.mag.position = mag_home - dir * (1.0 - s) * float(meta.travel)
	var off: float = h.palm_goal().origin.distance_to((mag_xf() * ins_grip).origin)
	if ins_s > 0.86:
		seat_mag()
	elif ins_s < -0.35 or off > 0.20:
		var m: Item = ins
		var g := ins_grip
		cancel_insert()
		if h.item == self:
			h.item = null
			h.part = ""
			h.take(m, "free", g)
func cancel_insert() -> void:
	var m: Item = ins
	ins = null
	ins_hand = null
	parts.mag.visible = false
	parts.mag.position = mag_home
	if m == null:
		return
	m.visible = true
	m.freeze = false
	m.collision_layer = 2
	m.collision_mask = 1 | 2 | 32 | 64 | 128
	m.global_transform = global_transform * Transform3D(Basis(), mag_home - vv(meta.dir) * float(meta.travel) * 1.3)
	m.add_collision_exception_with(self)
	m.linear_velocity = Vector3.ZERO
	m.gravity_scale = 1.0
func seat_mag() -> void:
	var m: Item = ins
	var h = ins_hand
	ins = null
	ins_hand = null
	mag_n = m.rounds
	parts.mag.position = mag_home
	parts.mag.visible = true
	G.play("magi_" + feel(), global_position, 1.1)
	rec_v += 0.9  # the slap
	for q in hands:
		q.buzz(0.7, 0.05)
	if h:
		h.buzz(1.0, 0.06)
		h.item = null
		h.part = ""
		h.solid_wait = 0.25
	m.queue_free()
	G.game.event("mag_in")
	if one:
		chamber = true
		mag_n = 0
		G.game.toast("Taser ready" if id == "Taser" else "Loaded" if id == "Crossbow" else "Rocket in")
	elif D.get("selfload", false):
		feed()
	elif (G.opts.easy_reload or D.get("ping", false)) and not chamber:
		locked = false
		feed()
		G.play("slf_p" if D.mass < 2.0 else "slf_r", global_position, 0.9, heft())

func show_parts() -> void:
	if parts.has("mag"):
		parts.mag.visible = mag_n >= 0 or ins != null
func _process(_dt: float) -> void:
	var h: bool = held() and hands[0].part == "grip"
	count.visible = h and G.opts.ammo
	laser.visible = h and (G.opts.laser or green or (light_on >= 2 and lamp != Vector3.ZERO))
	if count.visible:
		var t := ("%d" % live()) if not one else ("READY" if chamber else "EMPTY")
		if not revolving() and not one and not D.get("spin", false):
			if mag_n < 0 and not tube:
				t = "%d  NO MAG" % (1 if chamber else 0)
			elif not chamber:
				t = "%d  PUMP" % mag_n if pumped else "%d  BOLT" % mag_n if manual and not lever else "%d  RACK" % mag_n
		if revolving() and is_open:
			t = "%d  OPEN" % live()
		if count.text != t:
			count.text = t
			count.modulate = Color(1, 0.4, 0.3) if live() <= D.mag * 0.25 else Color(0.6, 0.95, 1.0)
	if laser.visible:
		var lo: Vector3 = D.light + Vector3(0.030, -0.011, 0) if green else lamp if light_on >= 2 and lamp != Vector3.ZERO else D.muzzle
		var o := global_transform * lo
		var r: Dictionary = G.world.ray(o, o + global_basis.x * 25.0, 1 | 2 | 4 | 32 | 64 | 128)
		var L: float = o.distance_to(r.position) if r else 25.0
		laser.scale = Vector3(L, 1, 1)
		laser.position = lo + Vector3(L * 0.5, 0, 0)
