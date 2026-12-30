class_name NPC
extends AnimatableBody3D
const MT := preload("res://scripts/paint.gd")
const Gear := preload("res://scripts/gear.gd")
# Suspects, hostages and yard dummies: senses, fighting, giving up, being grabbed, getting hurt.
const SKINS := [Vector3(1, 1, 1), Vector3(0.86, 0.78, 0.74), Vector3(0.60, 0.47, 0.40), Vector3(0.42, 0.31, 0.26), Vector3(1.06, 1.02, 0.98)]
const TOPS := [Vector3(0.9, 0.9, 0.9), Vector3(0.55, 0.10, 0.10), Vector3(0.16, 0.24, 0.42), Vector3(0.34, 0.34, 0.36), Vector3(0.20, 0.28, 0.18), Vector3(0.45, 0.33, 0.18), Vector3(1, 1, 1)]
const CIVT := [Vector3(0.75, 0.70, 0.62), Vector3(0.32, 0.50, 0.66), Vector3(0.70, 0.36, 0.30), Vector3(0.42, 0.58, 0.40), Vector3(0.80, 0.66, 0.30), Vector3(0.56, 0.42, 0.62)]
const BOTS := [Vector3(1, 1, 1), Vector3(0.35, 0.36, 0.40), Vector3(0.46, 0.40, 0.32), Vector3(0.20, 0.22, 0.28)]
var kind := "thug"
var K: Dictionary
var body: Body
var hp := 100.0
var max_hp := 100.0
var armor := 0.0
var alive := true
var state := "guard"
var gun := ""
var gun_vis: Node3D
var att: BoneAttachment3D
var yaw := 0.0
var vel := Vector3.ZERO
var path: PackedVector3Array = []
var pi_ := 0
var spd := 2.0
var t := 0.0
var think := 0.0
var see := 0.0
var seen := false
var last := Vector3.ZERO
var morale := 0.5
var stun_t := 0.0
var clip_n := 0
var burst := 0
var cool := 0.0
var reload_t := -1.0
var melee_t := -1.0
var melee_hit := false
var held_by = null
var hold_t := 0.0
var touched := false
var dragged := 0.0
var down_t := 0.0
var strafe := Vector3.ZERO
var strafe_t := 0.0
var flee_n := 0
var home := Vector3.ZERO
var col: CollisionShape3D
var stuck := 0.0
var voice := "callum"
var pitch := 1.0
var aim_p := 0.0
var aim_y := 0.0
var flinch := 0.0
var fl_q := Quaternion.IDENTITY
var fell := false
var dummy := false
var team := "crim"
var anim_acc := 0.0
var cower_t := 0.0
var corpse_t := 0.0
var gone := false
var sees := false
var fist := false
var goal_p := Vector3.INF
var bleed_t := 0.0
var visible_d := 0.0
var say_t := 0.0
var foe: NPC = null  # who they are after when it is not you
var fake_t := -1.0  # only pretending to give up
var job: NPC = null
var post := 0
var talk_t := 0.0
var busy_t := 0.0
# ---- using cover: run to it, hide, lean out, go again
var phase := ""  # "", run, hide, peek
var cov := Vector3.INF
var peek_at := Vector3.INF
var low := false  # something to crouch behind; otherwise a corner to step out of
var ph_t := 0.0
var cycles := 0
var blind_t := 0.0
var find_t := 0.0
var open_t := 0.0
var flank_t := 0.0  # on the way round the side
var fell_back := false
var scare := 0.0
var hunt := 0
var sup := 0
var blind_n := 0
var stay := false  # on duty in the yard, goes nowhere
var heal_t := 0.0
var on_rope = null  # sliding down from the helicopter
var ride: Car = null  # standing in the back of this truck
var ride_at := Vector3.ZERO
var guard_vis: MeshInstance3D  # the riot shield
var guard_hp := 0.0
var beam: MeshInstance3D  # a sniper's laser
var beam_t := 0.0
var nades := 0
var one_nade := false
var jet: Node3D  # the flamethrower's flame
static var arms := {}  # what this mission has loaded for each kind
static var plain := false  # everybody with the usual gun (tests)
static var loose: Array = []  # guns lying about that somebody unarmed could use
var pin_t := 0.0  # rounds are coming in close: head down
var rush_t := 0.0  # going for it while you reload
var rush_look := 0.0
var fetch: Item = null
var fetch_t := 0.0
var nade_t := 6.0
const SHIELD_W := 0.30
const SHIELD_LO := 0.42
const SHIELD_HI := 1.60

func setup(k: String, at: Vector3, y: float) -> NPC:
	kind = k
	K = Data.KINDS[k].duplicate()
	if Data.ARMS.has(k) and not plain:
		K.gun = arms.get(k, Data.ARMS[k]).pick_random()
		if not K.has("nade") and k in ["rifleman", "gunman", "operator", "heavy"] and randf() < 0.14 and int(G.opts.diff) > 0:
			K.nade = "FragGrenade"
			one_nade = true
	team = "civ" if k in ["civ", "vip"] else "cop" if K.get("cop", false) else "crim"
	var df: float = [0.8, 1.0, 1.2][clampi(int(G.opts.diff), 0, 2)]
	hp = K.hp * (df if team == "crim" else 1.0)
	max_hp = hp
	armor = K.get("armor", 0.0)
	morale = K.brave + randf_range(-0.15, 0.15)
	var boss: bool = K.get("boss", false)
	var lk := dress(k)
	body = Body.new().setup("criminal", lk)
	body.owner_npc = self
	add_child(body)
	body.top_level = true
	sync_to_physics = false
	collision_layer = 8
	collision_mask = 0
	col = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.7
	col.shape = c
	col.position.y = 0.87
	add_child(col)
	position = at
	yaw = y
	home = at
	voice = "nova" if team == "crim" and lady() else "grav" if team == "crim" and (boss or k in ["heavy", "gunner", "elite", "sniper", "shield"] or randf() < 0.2) else ["callum", "harry"].pick_random()
	pitch = randf_range(0.92, 1.1) * (1.0 if voice in ["nova", "grav"] else 0.84 if boss or k in ["bruiser", "gunner"] else 1.0)
	att = BoneAttachment3D.new()
	att.bone_name = "Socket_RightHand"
	body.skel.add_child(att)
	if K.gun != "":
		arm(K.gun)
	if K.get("shield", false):
		lift_shield()
	nades = (1 if one_nade else 2) if K.has("nade") else 0
	nade_t = randf_range(5.0, 11.0)
	state = "cower" if team == "civ" else "guard"
	think = randf() * 0.4
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(body.scale), at)
	pick_anim()
	body.advance(randf())
	return self
# nobody should meet the same face twice in a row
static var used: Array = []
static var deck := {}  # the faces this mission has loaded, by kind
static func dress(k: String) -> Dictionary:
	var c: Array = deck.get(k, Data.CAST.get(k, Data.CAST.thug))
	if k == "civ" and G.world:
		c = Data.LOCALS.get(G.world.name_, c)
	var free := c.filter(func(w): return not w in used)
	var who: String = (free if free.size() else c).pick_random()
	used.append(who)
	if used.size() > 9:
		used.pop_front()
	var lk := {"who": who}
	if randf() < Data.VEIL.get(k, 0.0) and not who in ["N_Fsb", "N_Swat", "Fire_Male_03"]:  # those have their faces covered already
		lk.veil = 1 if k in ["heavy", "elite", "gunner"] else [1, 1, 2, 2, 3, 4].pick_random()
		if who in ["Male_Adult_17", "Male_Adult_18", "Male_Adult_04", "Delivery_Male_01", "Construction_Male_01", "Construction_Male_04"] and k != "heavy":
			lk.veil = 2  # they already wear something on their head
		lk.veil_c = Data.VEIL_C.pick_random() if k != "heavy" else Data.VEIL_C[0]
	if k == "grizz":
		lk.scale = 1.11
	if k in ["inmate", "riot", "ox"]:
		lk.suit = Vector3(0.52, 0.125, 0.010)
		if k == "ox":
			lk.scale = 1.13
		return lk
	if k != "civ" and not k in Data.BOSSES and not Data.KINDS[k].get("cop", false) and not k in ["cop", "suit", "elite", "gunner"] and not who.begins_with("N_"):
		lk.tint = [Vector3.ONE, Vector3.ONE, Vector3(0.6, 0.6, 0.65), Vector3(0.85, 0.7, 0.6), Vector3(0.65, 0.75, 0.65)].pick_random()
		lk.legs = [Vector3.ONE, Vector3(0.6, 0.6, 0.62), Vector3(0.8, 0.75, 0.65)].pick_random()
	return lk
func arm(g: String) -> void:
	if gun_vis:
		gun_vis.queue_free()
		gun_vis = null
	gun = g
	if g == "":
		return
	gun_vis = Node3D.new()
	att.add_child(gun_vis)
	clip_n = Data.GUNS.get(g, {}).get("mag", 0)
	if g == "Chainsaw":  # you hear them long before you see them
		var a := AudioStreamPlayer3D.new()
		a.stream = G.looped(G.stream("saw_idle"))
		a.unit_size = 7.0
		a.max_distance = 60.0
		gun_vis.add_child(a)
		a.name = "Noise"
		a.play.call_deferred()
	elif g == "Flamer":
		jet = load("res://scripts/jet.gd").new()
		gun_vis.add_child(jet)
		jet.serve(self, Data.GUNS[g].muzzle)
	for p in Gun.PARTS:
		if G.models.guns.has(g + ":" + p):
			var mi := MT.inst(G.mesh(g + ":" + p))
			gun_vis.add_child(mi)
			if p in ["barrel", "cyl"] and G.models.guns.meta.get(g, {}).has("hinge"):
				mi.position = Gun.vv(G.models.guns.meta[g].hinge)
			elif p == "mag" and G.models.guns.meta.get(g, {}).has("mag"):
				mi.position = Gun.vv(G.models.guns.meta[g].mag)
# ---- the riot shield: a plate in front of them that stops anything it covers
func lift_shield() -> void:
	guard_hp = 420.0
	guard_vis = MT.inst(G.models.pickups["RiotShield"].mesh)
	body.add_child(guard_vis)
	guard_vis.top_level = true
	hold_shield()
func shielded() -> bool:
	return guard_vis != null and alive and not body.ragged and state in ["fight", "alert", "guard", "flee"] and stun_t <= 0.0 and body.fade <= 0.0
func shield_xf() -> Transform3D:
	var f := fwd()
	return Transform3D(Basis(Vector3.UP, yaw), global_position + f * 0.44 + Vector3(f.z, 0, -f.x) * 0.05 + Vector3.UP * (SHIELD_LO + SHIELD_HI) * 0.5)
func hold_shield() -> void:
	guard_vis.global_transform = shield_xf() * Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO)
# does a shot along this line meet the plate before it meets them? returns the spot or INF
func shield_hit(o: Vector3, d: Vector3) -> Vector3:
	if not shielded() or d.dot(fwd()) > -0.12:
		return Vector3.INF
	var x := shield_xf().affine_inverse()
	var a := x * o
	var b := x.basis * d
	if a.z < 0.0 or b.z > -0.01:
		return Vector3.INF
	var q := a + b * (-a.z / b.z)
	if absf(q.x) > SHIELD_W or absf(q.y) > (SHIELD_HI - SHIELD_LO) * 0.5:
		return Vector3.INF
	return x.affine_inverse() * q
func shield_dent(p: Vector3, dmg: float) -> void:
	guard_hp -= dmg
	G.play("clang", p, 0.8, randf_range(0.9, 1.2), 6.0, 0.03)
	G.fx.emit("spark", p, fwd())
	flinch = maxf(flinch, 0.35)
	if guard_hp <= 0.0:
		drop_shield()
		stun(1.3)
	G.game.hint("shield", "The shield stops bullets. Shoot the feet, get around the side, or shove it with something heavy.")
func drop_shield() -> void:
	if guard_vis == null:
		return
	var xf := guard_vis.global_transform
	guard_vis.queue_free()
	guard_vis = null
	var it := Item.make("pickup", "RiotShield")
	G.world.add_child(it)
	it.global_transform = xf
	it.linear_velocity = vel + fwd() * 0.8 + Vector3.UP * 0.6
	it.life = 120.0
func eye() -> Vector3:
	return body.at("Head") + Vector3.UP * 0.08
func center() -> Vector3:
	return body.at("Spine2")
func fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))
const TAME := ["surrender", "cuffed", "led", "seated", "jailed", "calm"]
func hostile() -> bool:
	return alive and team == "crim" and state not in TAME
func cuffable() -> bool:
	return alive and not body.ragged and (state == "surrender" or state == "cower" or (team == "crim" and state == "stun"))
func anim_class() -> String:
	return Data.GUNS[gun].anim if Data.GUNS.has(gun) else Data.MELEE[gun].anim if Data.MELEE.has(gun) else "none"
func say(w: String, force := false) -> void:
	if team == "cop":
		if w == "pain":
			radio("hit", 8.0)
		return
	if team == "civ":
		if lady() and w == "pain":
			G.play("v_civ_scream_0", eye(), 1.0, pitch, 6.0, 1.5)
		return
	if not alive or (say_t > 0 and not force):
		return
	say_t = randf_range(2.5, 6.0)
	G.play("v_%s_%s_%d" % [voice, w, randi() % 2], eye(), 1.25, pitch, 6.0, 0.0 if force else 0.8)

func pick_anim() -> void:
	var c := anim_class()
	var v := vel.length()
	var f := fwd()
	var fd := vel.dot(f)
	var sd := vel.dot(Vector3(f.z, 0, -f.x))
	if on_rope:
		body.play("pistol_aim", 0.1)  # both fists on the rope
		aim_p = -0.62
		return
	match state:
		"surrender":
			body.play("surrender", 0.35)
		"cuffed":
			body.play("cuffed", 0.4)
		"cower":
			body.play("cower", 0.3)
		"stun", "held":
			body.play("stun", 0.15)
		_:
			if melee_t >= 0.0:
				return
			if reload_t >= 0.0 and not (phase == "hide" and low):
				return
			var up := state in ["fight", "alert"] and c != "none"
			if phase == "hide" and low and v < 0.6 and state == "fight" and c != "none":
				body.play("cower" if reload_t < 0.0 and ph_t > 0.25 else c + "_crouch", 0.18)
			elif v < 0.25:
				body.play((c + "_aim" if up else c + "_idle") if c != "none" else "none_idle")
			elif up and v < 2.9 and state == "fight":
				body.play(c + ("_aimF" if absf(fd) >= absf(sd) and fd > 0 else "_aimB" if absf(fd) >= absf(sd) else "_aimL" if sd > 0 else "_aimR"))
			else:
				body.play(c + ("_run" if v > 2.6 else "_walk"))
var owed := 0.0
func _physics_process(dt: float) -> void:
	if gone or state == "seated":
		return
	if visible_d > 22.0 and alive and not body.ragged and on_rope == null and ride == null and lit <= 0.0 and body.spurts.is_empty() and state != "held":
		owed += dt  # far off nobody sees them think less often
		if (Engine.get_physics_frames() + get_index()) % ((2 if visible_d < 40.0 else 3) + int(G.game.eco > 1)) != 0:
			return
		dt = owed
	owed = 0.0
	t += dt
	say_t -= dt
	dragged = maxf(0, dragged - dt)
	body.tick_spurts(dt)
	if lit > 0.0:
		lit -= dt
		if alive:
			burn(dt * 1.1)
		if flames == null:
			flames = G.fx.flame(9, 0.16)
			body.skel.add_child(flames)
			flames.position = Vector3(0, 1.05, 0)
		if lit <= 0.0:
			flames.emitting = false
	if not alive:
		corpse_t += dt
	if body.ragged:
		limp_tick(dt)
		return
	if not alive:
		return
	if state != "fight" and phase != "":
		phase = ""
		flank_t = 0.0
	if beam_t > 0.0 and not (state == "fight" and stun_t <= 0.0):
		beam_off()
	cool -= dt
	visible_d = global_position.distance_to(G.player.global_position)
	if on_rope:
		if is_instance_valid(on_rope):
			vel = Vector3.ZERO
			animate(dt)
			return
		on_rope = null
	if body.fade > 0.0:
		vel = Vector3.ZERO
	elif state == "held":
		held_tick(dt)
	elif state == "led":
		led_tick(dt)
	elif state == "jailed":
		vel = Vector3.ZERO
	elif state == "vip" and stun_t <= 0.0:
		vip_tick(dt)
	elif state == "calm" and stun_t <= 0.0:
		calm_tick(dt)
	elif state == "brawl" and stun_t <= 0.0:
		brawl_tick(dt)
	elif stun_t > 0.0:
		stun_t -= dt
		vel = Vector3.ZERO
		if stun_t <= 0:
			state = "fight" if team == "crim" else "alert" if team == "cop" else "cower"
			if team == "crim" and (hp < max_hp * 0.4 or gun == "") and randf() < 0.55:
				give_up()
	elif state in ["surrender", "cuffed", "cower"]:
		vel = Vector3.ZERO
		if state == "cower" and visible_d < 6.0 and talk_t < G.now and G.game.live() and lady():
			talk_t = G.now + randf_range(9.0, 20.0)
			if G.world.clear(eye(), G.player.eye()):
				G.play("v_civ_%s_0" % ["help", "noshoot", "guns"].pick_random(), eye(), 0.9, pitch, 4.0, 2.5)
		if fake_t > 0.0:
			fake_tick(dt)
		if state == "surrender" and randf() < dt * 0.02 and visible_d > 9.0 and gun == "" and randf() < 0.3:
			flee()
	elif ride and not dummy:
		ride_tick(dt)
	elif team == "cop":
		squad_tick(dt)
	elif not dummy:
		brain(dt)
	else:
		vel = Vector3.ZERO
		if G.player:
			yaw = lerp_angle(yaw, atan2(G.player.global_position.x - global_position.x, G.player.global_position.z - global_position.z), 0.02)
	if ride == null:
		move(dt)
	elif is_instance_valid(ride):
		global_position = ride.to_global(ride_at)
	else:
		ride = null
	# far away people animate less often
	anim_acc += dt
	var step := 0.1 if not body.visible else 0.0 if visible_d < 12.0 else 0.028 if visible_d < 25.0 else 0.06
	if anim_acc >= step:
		animate(anim_acc)
		anim_acc = 0.0
func animate(dt: float) -> void:
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(body.scale), global_position)
	if ride:  # lean with the truck
		body.global_basis = Basis(Quaternion(Vector3.UP, ride.global_basis.y.normalized())) * body.global_basis
	var v := vel.length()
	pick_anim()
	var k := 1.0
	if reload_t >= 0.0:
		k = 1.0 / 2.1
	elif melee_t >= 0.0:
		k = 1.0 / 0.75
	elif v > 0.25:
		k = v / (2.0 * clampf(0.36 + 0.2 * v, 0.3, 1.32))
	body.advance(dt, k)
	if guard_vis:
		if state in ["surrender", "cuffed"]:
			drop_shield()
		else:
			hold_shield()
	flinch = maxf(0.0, flinch - dt * 3.0)
	if state in ["fight", "alert"] and gun != "" and body.fade <= 0:
		body.aim(aim_y, aim_p)
	if flinch > 0:
		body.twist("Spine1", Quaternion.IDENTITY.slerp(fl_q, sin(flinch * PI) * 0.6))
	if state in ["held", "stun"]:
		body.twist("Spine1", Quaternion(Vector3(0, 0, 1), sin(t * 9.0) * 0.06))
	elif state == "led":  # wrists together behind the back
		for q in [["Left", 1.0], ["Right", -1.0]]:
			body.twist(q[0] + "Arm", Quaternion(Vector3.RIGHT, 0.42))
			body.twist(q[0] + "ForeArm", Quaternion(Vector3(0, 0, 1), -1.05 * q[1]) * Quaternion(Vector3.RIGHT, 0.35))

# ---- walking
func go(to: Vector3, s: float) -> void:
	path = G.world.find_path(global_position, to)
	pi_ = 1 if path.size() > 1 else 0
	spd = s
	goal_p = to
func move(dt: float) -> void:
	var w := Vector3.ZERO
	if pi_ < path.size() and state not in ["held", "stun", "surrender", "cuffed", "cower"] and body.fade <= 0:
		while pi_ < path.size() - 1 and G.world.walk_clear(global_position, path[pi_ + 1]) :
			pi_ += 1
			if pi_ % 3 == 0:
				break
		var d := path[pi_] - global_position
		d.y = 0
		if d.length() < 0.25:
			pi_ += 1
		else:
			w = d.normalized() * spd
		stuck = stuck + dt if vel.length() < 0.2 else 0.0
		if stuck > 1.0:
			stuck = 0
			path = []
	elif strafe != Vector3.ZERO:
		w = strafe
		if not G.world.walk_clear(global_position, global_position + strafe.normalized() * 0.5):
			strafe = Vector3.ZERO
			w = Vector3.ZERO
	for o in G.world.people:
		if o == self or not o.alive or o.body.ragged:
			continue
		var d: Vector3 = global_position - o.global_position
		d.y = 0
		var l := d.length()
		if l <= 0.01:  # exactly on top of each other: one goes left, one goes right
			d = Vector3.RIGHT.rotated(Vector3.UP, yaw) * (1.0 if get_instance_id() > o.get_instance_id() else -1.0)
			l = 1.0
			w += d * 1.6
		elif l < 0.7 and absf(global_position.y - o.global_position.y) < 1.5:
			w += d / l * (0.7 - l) * 7.0
	if not body.ragged and G.player.car == null:
		var d: Vector3 = global_position - G.player.global_position
		var l := Vector2(d.x, d.z).length()
		if l < 0.45 and l > 0.01 and state != "held" and absf(d.y) < 1.5:
			w += Vector3(d.x, 0, d.z) / l * 1.5
	vel = vel.lerp(w, 1.0 - exp(-10.0 * dt))
	if vel.length() < 0.02:
		return
	stride += Vector2(vel.x, vel.z).length() * dt
	if stride > 0.78:
		stride = 0.0
		foot_ = 1 - foot_
		G.fx.step(get_instance_id(), global_position, yaw, foot_)
	var n := global_position + vel * dt
	var g: float = G.world.floor_at(n, global_position.y)
	if g < -900.0:  # no floor there: slide along the edge instead of stopping dead
		for q in [Vector3(n.x, n.y, global_position.z), Vector3(global_position.x, n.y, n.z)]:
			g = G.world.floor_at(q, global_position.y)
			if g > -900.0 and q.distance_squared_to(global_position) > 1e-7:
				n = q
				break
			g = -999.0
	if g < -900.0:
		vel *= 0.2
		if stuck > 0.4:  # wedged into a corner: ease back to the middle of the spot we stand on
			var c: int = G.world.cell(global_position, global_position.y)
			var m: Vector3 = G.world.cells[c] if c >= 0 else G.world.cells[G.world.star.get_closest_point(global_position)]
			global_position = global_position.move_toward(m, dt * 1.5)
		return
	n.y = move_toward(global_position.y, g, dt * 4.0) if g > global_position.y - 0.7 else g
	global_position = n
	if state in TAME and state != "calm":
		return
	for d in G.world.doors:
		if d.global_position.distance_squared_to(global_position) < 2.5 and absf(d.a) < d.lim * 0.7 and d.held == null:
			if d.locked and d.global_position.distance_squared_to(global_position) < 1.1 and state != "guard":
				d.unlock()  # they have the keys
			d.shove(global_position, 4.0)
func face(p: Vector3, dt: float, r := 9.0) -> void:
	var d := p - global_position
	yaw = lerp_angle(yaw, atan2(d.x, d.z), 1.0 - exp(-r * dt))

# ---- thinking
# in the bed of a moving truck: hang on and shoot at whoever is after it
func ride_tick(dt: float) -> void:
	if not is_instance_valid(ride) or ride.dead:
		hop_off()
		return
	think -= dt
	if think <= 0.0:
		think = 0.2
		foe = null
		sees = G.player.alive and eye().distance_to(G.player.eye()) < 60.0 and G.world.clear(eye(), G.player.eye(), [ride.get_rid()] + ([G.player.car.get_rid()] if G.player.car else []))
		see = 1.0 if sees else maxf(0.0, see - 0.05)
		state = "fight"
		if sees:
			last = G.player.feet()
	vel = Vector3.ZERO
	fight(dt)
	vel = Vector3.ZERO
	path = []
	strafe = Vector3.ZERO
func hop_off() -> void:
	var v := ride.linear_velocity if is_instance_valid(ride) else Vector3.ZERO
	ride = null
	knock(v * 0.8 + Vector3(randf_range(-1.5, 1.5), 2.5, randf_range(-1.5, 1.5)), center(), 2.5)
func can_see() -> bool:
	var P: Player = G.player
	if not P.alive or P.god and not G.game.live() and dummy:
		return false
	var e := eye()
	var h := P.eye()
	var d := h - e
	var l := d.length()
	if l > float(K.get("far", 46.0)) * (1.0 if state != "guard" else 0.8):
		return false
	var f := fwd()
	if state == "guard" and l > 2.5 and Vector3(d.x, 0, d.z).normalized().dot(f) < (0.35 if not P.torch else 0.1):
		return false
	if G.fx.smoked(e, h):
		return false
	return G.world.clear(e, h, [P.car.get_rid()] if P.car else []) or G.world.clear(e, P.chest(), [P.car.get_rid()] if P.car else [])
func foe_ok() -> bool:
	if foe != null and (not is_instance_valid(foe) or not foe.alive):
		foe = null
	return foe != null
func foe_chest() -> Vector3:
	return foe.center() if foe_ok() else G.player.chest()
func foe_feet() -> Vector3:
	return foe.global_position if foe_ok() else G.player.feet()
# you first, but an officer who is much closer gets their attention too
func look_round() -> bool:
	var best := 1e9
	foe = null
	var any := can_see()
	if any:
		best = visible_d
	for n in G.world.people:
		if (n.team != "cop" and n.state != "vip") or not n.alive or n.body.ragged or n.on_rope:
			continue
		var d := global_position.distance_to(n.global_position)
		if d * 1.3 > best or d > 34.0 or state == "guard" and d > 2.5 and (n.global_position - global_position).normalized().dot(fwd()) < 0.35:
			continue
		if G.fx.smoked(eye(), n.eye()) or not G.world.clear(eye(), n.eye()):
			continue
		best = d * 1.3
		foe = n
		any = true
	return any

# ---- the officers who come with you: cover, shoot back, cuff whoever gives up
func radio(w: String, gap := 5.0) -> void:
	if G.gap.get("squad", -99.0) > G.now - 1.6 or G.gap.get("sq_" + w, -99.0) > G.now - gap:
		return
	G.gap["squad"] = G.now
	G.gap["sq_" + w] = G.now
	G.play("v_swat_%s_0" % w, eye(), 1.1, 1.0 if post % 2 == 0 else 0.9, 5.0)
func squad_tick(dt: float) -> void:
	var P: Player = G.player
	think -= dt
	talk_t -= dt
	busy_t -= dt
	if stay:
		duty(dt)
		return
	if dodge_nade(dt):
		return
	if think <= 0.0:
		think = 0.2 + randf() * 0.1
		var was := foe
		foe = null
		var bd := 32.0
		for n in G.world.people:
			if not n.hostile() or n.dummy or n.body.ragged or n.state in ["guard", "stun", "held"] and n.see < 0.45:
				continue
			var d := global_position.distance_to(n.global_position)
			if d < bd and G.world.clear(eye(), n.center()) and not G.fx.smoked(eye(), n.center()):
				bd = d
				foe = n
		sees = foe != null
		if foe == null and phase != "" and was != null and is_instance_valid(was) and was.hostile() and not was.body.ragged and blind_t < 3.5:
			foe = was  # ducked down: they are still out there
		if foe and was == null and talk_t < 0.0:
			radio("contact", 9.0)
		if foe:
			talk_t = 4.0
		elif talk_t < 0.0 and talk_t > -0.3 and G.game.hostiles().size() and G.game.live():
			radio("moving" if randf() < 0.5 else "clear", 14.0)
			talk_t = -1.0
		if job and (not is_instance_valid(job) or not job.cuffable() or job.held_by):
			job = null
		if foe == null and job == null:
			for n in G.world.people:
				if n.state == "surrender" and n.fake_t <= 0.0 and n.held_by == null and global_position.distance_to(n.global_position) < 11.0 and not G.world.people.any(func(o): return o != self and o.team == "cop" and o.job == n):
					job = n
					busy_t = 1.6  # leave the player the first chance
					break
	if foe_ok():
		state = "fight"
		job = null
		if sees:
			last = foe.global_position
		var d := foe.center() - eye()
		var fl := Vector2(d.x, d.z).length()
		aim_p = lerpf(aim_p, clampf(atan2(-d.y, fl), -0.9, 0.9), 1.0 - exp(-10.0 * dt))
		var tucked := false
		if fl > 5.0 and P.feet().distance_to(global_position) < 13.0:
			see = 1.0
			tucked = cover_tick(dt, foe.center(), fl)
		else:
			phase = ""
		if not tucked:
			path = []
		if phase == "run" and vel.length() > 2.6:
			yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-9.0 * dt))
		else:
			face(foe.center(), dt, 9.0)
		if not Data.GUNS.has(gun):  # lost it: out comes the backup
			arm("Handgun")
			cool = 0.9
			reload_t = -1.0
			G.play("holster", eye(), 0.6)
		var GD: Dictionary = Data.GUNS[gun]
		if reload_t >= 0.0:
			reload_t += dt
			if reload_t > 2.1:
				reload_t = -1.0
				clip_n = GD.mag
		elif clip_n <= 0:
			reload_t = 0.0
			body.play(anim_class() + "_reload", 0.15, 0.0)
			click()
			if phase == "peek":
				ph_t = 0.0
		elif cool <= 0.0 and sees and not (phase == "hide" and low) and vel.length() < 3.0 and absf(wrapf(atan2(d.x, d.z) - yaw, -PI, PI)) < 0.2:
			if burst <= 0:
				burst = randi_range(2, 4)
			if safe_line(eye(), foe.center()):
				shoot(P)
				burst -= 1
				clip_n -= 1
				cool = GD.rate * 1.3 if burst > 0 else randf_range(0.7, 1.5)
			else:  # somebody in the way: step aside
				cool = 0.2
				if strafe == Vector3.ZERO and not tucked:
					strafe = Vector3(d.z, 0, -d.x).normalized() * (1.7 if post % 2 == 0 else -1.7)
					strafe_t = 0.7
		strafe_t -= dt
		if strafe_t < 0.0:
			strafe = Vector3.ZERO
		return
	strafe = Vector3.ZERO
	state = "alert"
	phase = ""
	aim_p = lerpf(aim_p, 0.12, 0.05)
	if kind == "medic":
		medic(dt)
	reload_t = -1.0
	if job:
		var d := global_position.distance_to(job.global_position)
		if d > 0.95:
			if busy_t < 0.0 and (pi_ >= path.size() or goal_p.distance_to(job.global_position) > 0.6):
				go(job.global_position, 2.4)
		else:
			path = []
			if job.cuffable():
				job.cuff()
				radio("custody", 3.0)
			job = null
		if vel.length() < 0.3:
			face(job.global_position if job else last, dt)
	else:
		var y := P.torso
		var b := Basis(Vector3.UP, y)
		var want: Vector3 = P.feet() + b * Vector3(-0.75 if post % 2 == 0 else 0.75, 0, 1.15 + 0.35 * (post % 2))
		var far := global_position.distance_to(want)
		if far > 1.3 and (pi_ >= path.size() or goal_p.distance_to(want) > 1.3):
			go(G.world.near_spot(want, 0.35), 4.3 if far > 6.0 else 2.5 if far > 2.5 else 1.5)
		if vel.length() < 0.3:
			var f := b * Vector3(0, 0, -1)
			if post % 2 == 1:  # one of them watches the back
				f = b * Vector3(0.8, 0, 0.6)
			yaw = lerp_angle(yaw, atan2(f.x, f.z), 1.0 - exp(-4.0 * dt))
	if vel.length() > 0.3:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-7.0 * dt))
# the medic looks after you when it goes quiet
func medic(dt: float) -> void:
	var P: Player = G.player
	heal_t -= dt
	if heal_t > 0.0 or not P.alive or P.hp > 65.0 or P.car or P.line or visible_d > 2.6:
		return
	heal_t = 14.0
	P.hp = minf(100.0, P.hp + 40.0)
	G.play("heal", P.chest(), 0.9)
	G.game.toast("The medic patched you up")
# standing about in the yard: looks at you when you come near, now and then a few steps
func duty(dt: float) -> void:
	state = "guard"
	phase = ""
	if visible_d < 3.5:
		path = []
		face(G.player.eye(), dt, 3.0)
	elif pi_ >= path.size():
		if randf() < dt * 0.06:
			go(G.world.near_spot(home, 2.2), 1.2)
	elif vel.length() > 0.2:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-6.0 * dt))
# somebody dropped something that goes bang
func dodge_nade(dt: float) -> bool:
	scare -= dt
	if scare > 0.0:
		if vel.length() > 0.5:
			yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-10.0 * dt))
		return pi_ < path.size()
	if Item.hot.is_empty() or fmod(t, 0.25) > dt:
		return false
	for o in Item.hot.duplicate():
		if not is_instance_valid(o):
			Item.hot.erase(o)
			continue
		var d: float = o.global_position.distance_to(global_position)
		if o.held() or d > 5.0 or not G.world.clear(o.global_position + Vector3.UP * 0.2, eye()):
			continue
		var away: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1)
		away = away.normalized() if away.length() > 0.1 else fwd()
		var best := Vector3.INF
		var bd := d
		for k in 7:
			var q: Vector3 = G.world.near_spot(global_position + away.rotated(Vector3.UP, (k - 3) * 0.5) * 5.0, 0.8)
			var e: float = q.distance_to(o.global_position) - absf(k - 3) * 0.2
			if e > bd and G.world.walk_clear(global_position, global_position + (q - global_position).limit_length(1.2)):
				bd = e
				best = q
		if best != Vector3.INF:
			phase = ""
			scare = 1.7
			go(best, K.speed * 1.15)
			if team == "crim":
				say("hear", true)
			return true
	return false
func click() -> void:
	var GD: Dictionary = Data.GUNS.get(gun, {})
	G.play("mago_" + ("b" if float(GD.get("mass", 1.0)) > 5.0 or GD.has("zoom") else "p" if float(GD.get("mass", 1.0)) < 2.0 else "r"), eye(), 0.6)
# ---- cover
const LOW := 1.0  # top of the head when tucked right down
# a spot close by that the other one cannot see, with somewhere to shoot from
func find_cover(tp: Vector3, far: bool) -> bool:
	var W = G.world
	var best := -1e9
	var me := global_position
	var d0 := me.distance_to(tp)
	for i in 16:
		var a := randf() * TAU
		var r := 0.0 if i == 0 else lerpf(1.2, 8.5, sqrt(randf()))
		var p := me + Vector3(cos(a) * r, 0, sin(a) * r)
		var c: int = W.cell(p, me.y)
		if c < 0:
			continue
		p = W.cells[c]
		var d := p.distance_to(tp)
		if d < 3.5 or W.people.any(func(o): return o != self and o.alive and (o.cov.distance_to(p) < 1.3 or o.global_position.distance_to(p) < 0.9)):
			continue
		var ey := tp + Vector3.UP * 0.32  # their eyes, not their chest
		var up: bool = W.clear(p + Vector3.UP * 1.72, ey)
		if W.clear(p + Vector3.UP * (LOW if up else 1.25), ey):
			continue
		var pk := p
		if not up:  # behind a wall: is there a corner right here?
			var s := Vector3(tp.z - p.z, 0, -(tp.x - p.x)).normalized()
			if W.clear(p + s * 0.24 + Vector3.UP * 1.76, ey) or W.clear(p - s * 0.24 + Vector3.UP * 1.76, ey):
				continue
			pk = Vector3.INF
			for q in [s * 0.8, s * -0.8, s * 1.4, s * -1.4]:
				var z = p + q
				if W.cell(z, p.y, 0.4) >= 0 and W.clear(z + Vector3.UP * 1.5, ey) and W.walk_clear(p, z):
					pk = z
					break
			if pk == Vector3.INF:
				continue
		var sc := -r * 0.9 - absf(d - 11.0) * 0.25 + (0.8 if up else 0.0) + randf() * 1.5
		if far:
			sc += (d - d0) * 1.2
		elif cycles >= 3:  # time to move up
			sc += (d0 - d) * 0.8
		if sc > best:
			best = sc
			cov = p
			peek_at = pk
			low = up
	return best > -1e8
# a round went right past
func near_miss(o: Vector3) -> void:
	if not hostile() or dummy or body.ragged or ride:
		return
	if state in ["guard", "alert"]:
		if state == "guard" and randf() < 0.5:
			say("hear", true)
		see = maxf(see, 0.3)
		last = o * Vector3(1, 0, 1) + Vector3.UP * global_position.y
		G.world.alarm(global_position, last)
		return
	if state != "fight" or K.get("boss", false) or guard_vis:
		return
	pin_t = minf(2.6, pin_t + 0.55 * (1.35 - K.brave * 0.6))
	morale -= 0.012
	rush_t = 0.0
	if phase == "peek" and pin_t > 0.7:
		ph_t = 0.0
	elif phase == "hide":
		ph_t = maxf(ph_t, minf(pin_t, 1.6))
	elif phase == "":
		find_t = minf(find_t, 0.1)
# somebody of ours is out in the open and needs you to keep your head down
func mate_moving() -> bool:
	for n in G.world.people:
		if n != self and n.team == "crim" and n.alive and n.state == "fight" and (n.flank_t > 0.0 or n.rush_t > 0.0 or n.phase == "run") and n.global_position.distance_squared_to(global_position) < 400.0:
			return true
	return false
# you are out of rounds and close enough to jump
func you_are_dry() -> bool:
	var P: Player = G.player
	var any := false
	for h in [P.L, P.R]:
		if h.item is Gun and h.part == "grip":
			any = true
			if h.item.live() > 0:
				return false
	return any and P.alive and not P.car
# bare hands or a knife, and there is a gun lying on the floor
func fetch_tick(dt: float) -> bool:
	fetch_t -= dt
	if fetch != null and (not is_instance_valid(fetch) or fetch.held() or fetch.is_queued_for_deletion() or fetch_t < 0.0):
		fetch = null
		fetch_t = 2.0
	if fetch == null:
		if fetch_t > 0.0:
			return false
		fetch_t = randf_range(0.5, 0.9)
		var bd := 6.5
		for q in loose.duplicate():
			if not is_instance_valid(q) or q.is_queued_for_deletion():
				loose.erase(q)
				continue
			var ds: float = q.global_position.distance_to(global_position)
			if ds < bd and not q.held() and absf(q.global_position.y - global_position.y) < 1.2 and q.global_position.distance_to(G.player.feet()) > 1.6 and not G.world.people.any(func(n): return n != self and n.alive and n.fetch == q):
				bd = ds
				fetch = q
		if fetch == null:
			return false
		fetch_t = 5.0
		phase = ""
		melee_t = -1.0
		go(G.world.near_spot(fetch.global_position, 0.6), K.speed)
	if Vector2(fetch.global_position.x - global_position.x, fetch.global_position.z - global_position.z).length() < 0.85:
		var g: String = fetch.id
		loose.erase(fetch)
		fetch.queue_free()
		fetch = null
		path = []
		arm(g)
		clip_n = maxi(1, int(Data.GUNS[g].mag * randf_range(0.4, 1.0)))
		K.aim = maxf(K.aim, 0.06)
		cool = randf_range(0.9, 1.4)
		G.play("slide_back", center(), 0.8)
		pick_anim()
		return true
	if pi_ >= path.size():
		fetch_t = minf(fetch_t, 0.3)
	if vel.length() > 0.2:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-10.0 * dt))
	return true
# true while it decides where they stand
func cover_tick(dt: float, tp: Vector3, fl: float) -> bool:
	blind_t = 0.0 if sees else blind_t + dt
	find_t -= dt
	ph_t -= dt
	match phase:
		"run":
			if global_position.distance_to(cov) < 0.4:
				phase = "hide"
				open_t = 0.0
				path = []
				ph_t = randf_range(0.4, 1.3)
			elif pi_ >= path.size() or ph_t < 0.0:
				phase = ""
				find_t = 0.6
		"hide":
			if pi_ >= path.size():
				open_t = open_t + dt if sees else 0.0
				if open_t > 0.45:  # they came round the side
					phase = ""
					find_t = 0.0
					open_t = 0.0
					return false
			if ph_t < 0.0 and reload_t < 0.0:
				phase = "peek"
				ph_t = randf_range(1.5, 3.0) + K.brave
				sup = 0
				if not low:
					go(peek_at, 2.3)
		"peek":
			if ph_t < 0.0 or clip_n <= 0:
				phase = "hide"
				open_t = 0.0
				ph_t = randf_range(0.7, 2.2) * (1.4 - K.brave * 0.6)
				cycles += 1
				if not low:
					go(cov, 2.6)
				if cycles > 3 or blind_t > 7.0:
					phase = ""
					find_t = 0.0
		_:
			if find_t < 0.0 and G.gap.get("cover", -9.0) < G.now - 0.02:
				G.gap["cover"] = G.now
				find_t = randf_range(1.2, 2.2)
				if find_cover(tp, hp < max_hp * 0.4 and not fell_back):
					if hp < max_hp * 0.4:
						fell_back = true
					if cycles > 3:
						cycles = 0
					strafe = Vector3.ZERO
					phase = "run"
					ph_t = 4.0
					go(cov, K.speed)
				else:
					cov = Vector3.INF
	return phase != ""
# they take turns shooting at you: only so many at the same time
static var turns := {}
func my_turn() -> bool:
	if foe != null or K.get("boss", false):
		return true
	var n := 0
	for k in turns.keys():
		if turns[k] < G.now or not is_instance_id_valid(k):
			turns.erase(k)
		elif k != get_instance_id():
			n += 1
	if n >= [1, 2, 3][clampi(int(G.opts.diff), 0, 2)]:
		return false
	turns[get_instance_id()] = G.now + 1.4
	return true
# looking down a barrel: the longer you keep it on them the more they think about it
var press_t := 0.0
func aimed_at() -> bool:
	var P: Player = G.player
	if visible_d > 15.0 or not P.alive or P.car:
		return false
	for h in [P.L, P.R]:
		if h.item is Gun and h.part == "grip":
			var d: Vector3 = center() - h.item.global_position
			if (h.item.global_basis.x as Vector3).dot(d.normalized()) > cos(atan(0.55 / maxf(0.5, d.length()))):
				return G.world.clear(h.item.global_position, center())
	return false
func pressed(dt: float) -> bool:
	if fmod(t, 0.2) > dt:
		return false
	if not aimed_at():
		press_t = maxf(0.0, press_t - 0.1)
		return false
	press_t += 0.2
	if press_t < 0.7 + clampf(morale, 0.0, 1.0) * 1.0:
		return false
	press_t = 0.0
	if randf() < nerve() + (0.12 if visible_d < 6.0 else 0.0):
		give_up()
		return true
	morale -= 0.06
	return false
# how likely they are to drop it right now
func nerve() -> float:
	return clampf(0.66 - morale * 0.80 + (1.0 - hp / max_hp) * 0.5 + (0.35 if gun == "" else 0.0) + (0.4 if stun_t > 0.0 else 0.0) + (0.09 if Gear.scary() else 0.0) - (0.15 if K.get("boss", false) and hp > max_hp * 0.5 else 0.0) + [0.12, 0.0, -0.12][clampi(int(G.opts.diff), 0, 2)], 0.0, 0.95)
# somebody next to them went down or put their hands up
func shaken(by: float) -> void:
	if not hostile() or dummy or ride or body.ragged:
		return
	morale -= by * (1.25 - K.brave * 0.5)
	if K.get("boss", false) or state == "guard" or randf() > nerve() * 0.6:
		return
	if visible_d < 16.0 or gun == "":
		get_tree().create_timer(randf_range(0.4, 1.5)).timeout.connect(func(): if is_instance_valid(self) and hostile() and not body.ragged: give_up())
	elif state != "flee":
		flee()
# nobody of ours in the way
func safe_line(a: Vector3, b: Vector3) -> bool:
	var P: Player = G.player
	var L := [P.eye(), P.chest()]
	for n in G.world.people:
		if n != self and n.alive and (n.team != "crim" or n.state in ["surrender", "cuffed"]):
			L.append(n.center())
	for q in L:
		var c := Geometry3D.get_closest_point_to_segment(q, a, b)
		if c.distance_to(q) < 0.42 and c.distance_to(b) > 0.3:
			return false
	return true
# hands up, but there is a pistol tucked in the back of the belt
func fake_tick(dt: float) -> void:
	fake_t -= dt
	if fake_t > 0.0:
		return
	for h in [G.player.L, G.player.R]:
		if h.item is Gun and (h.item.global_basis.x as Vector3).dot((center() - h.item.global_position).normalized()) > 0.96:
			fake_t = randf_range(0.8, 2.0)  # not while you keep them covered
			return
	fake_t = -1.0
	if state != "surrender" or held_by or visible_d < 0.8:
		return
	arm("Handgun")
	state = "fight"
	see = 1.0
	last = G.player.feet()
	cool = 0.75
	morale = 0.4
	G.play("slide_back", center(), 0.8)
	say("taunt", true)
	for n in G.world.people:
		if n.team == "cop" and n.alive and n.visible_d < 14.0:
			n.radio("fake", 1.0)
			break
	G.game.hint("fake", "Some of them only pretend to give up. Keep your gun on them until the cuffs are on.")
func brain(dt: float) -> void:
	var P: Player = G.player
	think -= dt
	if think <= 0.0:
		think = 0.16 + randf() * 0.1 + visible_d * 0.004
		var had := sees
		sees = look_round()
		if had and not sees:  # you slipped out of sight: they guess where you were heading
			var gv: Vector3 = (foe.vel if foe else G.player.velocity) * Vector3(1, 0, 1)
			if gv.length() > 0.6:
				last = G.world.near_spot(last + gv.limit_length(4.0) * 0.8, 0.8)
		if sees:
			last = foe_feet()
	if sees:
		see = minf(1.0, see + dt * (3.4 if state != "guard" else clampf(2.0 - visible_d * 0.06, 0.4, 1.9)))
	else:
		see = maxf(0.0, see - dt * 0.35)
	if state in ["fight", "alert"] and dodge_nade(dt):
		return
	if state in ["fight", "alert"] and pressed(dt):
		return
	match state:
		"guard":
			if see >= 0.75:
				spot()
				return
			if pi_ >= path.size():
				vel *= 0.9
				if randf() < dt * 0.16:
					var p: Vector3 = G.world.near_spot(home, 5.0)
					go(p, 1.25)
			elif vel.length() > 0.2:
				yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-6.0 * dt))
		"alert":
			if see >= 0.4:
				spot()
				return
			if pi_ >= path.size():
				cower_t += dt
				yaw += sin(t * 1.3) * dt * 1.2
				if cower_t > 1.6 and hunt > 0:  # look in the next corner
					hunt -= 1
					cower_t = 0
					go(G.world.near_spot(last if last != Vector3.ZERO else global_position, 7.0), 2.0)
				elif cower_t > 5.0:
					cower_t = 0
					state = "guard"
					home = global_position
			else:
				yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-7.0 * dt)) if vel.length() > 0.2 else yaw
			aim_p = lerpf(aim_p, 0.0, 0.1)
			aim_y = lerpf(aim_y, 0.0, 0.1)
		"flee":
			if pi_ >= path.size():
				if flee_n < 5 and global_position.distance_to(goal_p) > 3.0:  # got held up on the way: keep running
					flee_n += 1
					go(G.world.near_spot(goal_p, 1.5), K.speed)
				elif visible_d < 7.0:
					give_up()
				else:
					state = "alert"
					cower_t = 0
			elif vel.length() > 0.2:
				yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-9.0 * dt))
		"fight":
			fight(dt)
func spot() -> void:
	if state != "fight":
		say("spot" if randf() < 0.7 else "taunt")
	state = "fight"
	see = 1.0
	seen = true
	cool = randf_range(1.3, 2.3) * [1.5, 1.0, 0.6][clampi(int(G.opts.diff), 0, 2)] * (1.15 - K.brave * 0.3)  # time to get the gun up
	path = []
	find_t = 0.0
	press_t = 0.0
	hunt = 3
	G.world.alarm(global_position, last)
	if flank_t <= 0.0 and foe == null and not K.get("scope", false) and gun != "" and randf() < 0.75:
		try_flank()
# three on one: somebody goes round the side while the others keep you busy
func try_flank() -> void:
	var L: Array = G.world.people.filter(func(n): return n != self and n.team == "crim" and n.alive and n.state == "fight" and n.global_position.distance_to(global_position) < 22.0)
	if L.size() < 2 or L.filter(func(n): return n.flank_t > 0.0).size() >= (2 if L.size() > 3 else 1):
		return
	var f := last
	var me := (global_position - f) * Vector3(1, 0, 1)
	for i in 8:
		var a := randf_range(1.2, 2.3) * (1.0 if i % 2 else -1.0)
		var q := f + me.normalized().rotated(Vector3.UP, a) * randf_range(6.0, 11.0)
		var c: int = G.world.cell(q, f.y)
		if c < 0:
			continue
		var w: PackedVector3Array = G.world.find_path(global_position, G.world.cells[c])
		if w.size() < 4 or w.size() > 90:
			continue
		var ok := true
		for k in range(0, w.size(), 4):
			if w[k].distance_to(f) < 4.5:
				ok = false
				break
		if ok:
			phase = ""
			path = w
			pi_ = 1
			spd = K.speed * 0.92
			goal_p = G.world.cells[c]
			flank_t = 11.0
			return
func alarm(at: Vector3) -> void:
	if state == "calm" and team == "civ" and alive:
		scared(at)
		return
	if state == "guard" and alive and not dummy and team == "crim":
		state = "alert"
		cower_t = 0
		hunt = 2
		go(G.world.near_spot(at, 3.0), 3.0)
		if randf() < 0.4:
			say("hear")
func fight(dt: float) -> void:
	var P: Player = G.player
	var tp := foe_chest() if sees else last + Vector3.UP * 1.2
	var d := tp - eye()
	var fl := Vector2(d.x, d.z).length()
	var GD: Dictionary = Data.GUNS.get(gun, {})
	if not P.alive and foe == null:
		vel *= 0.9
		if randf() < dt * 0.3:
			say("taunt")
		return
	pin_t = maxf(0.0, pin_t - dt)
	if GD.is_empty():  # knives, bats, fists
		if fl > 2.6 and fetch_tick(dt):
			return
		if melee_t >= 0.0:
			melee(dt)
			face(tp, dt)
			return
		if fl > 1.35 or absf(d.y) > 1.6:
			if pi_ >= path.size() or goal_p.distance_to(last) > 1.0:
				go(last, K.speed)
			if vel.length() > 0.2 and fl > 2.5:
				yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-9.0 * dt))
			else:
				face(tp, dt)
		else:
			path = []
			face(tp, dt, 14.0)
			if cool <= 0:
				melee_t = 0
				melee_hit = false
				body.play((anim_class() if gun != "" else "knife") + "_melee", 0.1, 0.0)
				G.play("whoosh", eye(), 0.5)
		return
	var want := atan2(-d.y, fl)
	aim_p = lerpf(aim_p, clampf(want, -0.9, 0.9), 1.0 - exp(-10.0 * dt))
	flank_t -= dt
	rush_t -= dt
	rush_look -= dt
	if rush_look <= 0.0:
		rush_look = 0.3
		if rush_t <= 0.0 and foe == null and ride == null and pin_t < 0.2 and fl < 15.0 and fl > 4.0 and not K.get("scope", false) and reload_t < 0.0 and hp > max_hp * 0.45 and int(G.opts.diff) > 0 and you_are_dry() and randf() < 0.10 + K.brave * 0.22:
			rush_t = randf_range(1.6, 2.6)
			phase = ""
			go(last, K.speed)
			say("taunt", true)
		elif blind_t > 3.5 and flank_t < -6.0 and phase != "run" and foe == null and not K.get("scope", false) and randf() < 0.22:
			try_flank()
	var tucked := false
	if rush_t > 0.0:
		if pi_ >= path.size() or fl < 4.0:
			rush_t = 0.0
			find_t = 0.6
		see = maxf(see, 0.7)
	elif ride == null and not guard_vis and not K.get("scope", false) and not (K.get("close", false) and fl < 14.0):
		if flank_t > 0.0:
			if pi_ >= path.size() or sees and fl < 7.0:
				flank_t = 0.0
				find_t = 0.0
			tucked = true
			see = maxf(see, 0.7)
		elif fl > 3.0:
			tucked = cover_tick(dt, tp, fl)
			if tucked:
				see = maxf(see, 0.6)
		else:
			phase = ""
	if tucked and vel.length() > 2.6:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-9.0 * dt))
	else:
		face(tp, dt, 8.0)
	if reload_t >= 0.0:
		reload_t += dt
		if reload_t > 2.1:
			reload_t = -1.0
			clip_n = GD.mag
	elif clip_n <= 0:
		reload_t = 0.0
		body.play(anim_class() + "_reload", 0.15, 0.0)
		click()
		find_t = 0.0
		if randf() < 0.6:
			say("reload")
		burst = 0
	strafe_t -= dt
	if tucked:
		strafe = Vector3.ZERO
	elif not sees:
		strafe = Vector3.ZERO
		if see < 0.2 and pi_ >= path.size():
			state = "alert"
			cower_t = 0
			go(last, 2.6)
			return
		if pi_ >= path.size():
			go(last, 2.4)
	elif K.get("scope", false):  # a sniper stays put and only shifts when you get close
		if fl < 9.0 and strafe_t < 0.0:
			strafe_t = 3.0
			go(G.world.far_spot(global_position, P.feet()), K.speed)
	elif guard_vis:  # walks you down behind the plate
		if fl > 3.2 and (pi_ >= path.size() or strafe_t < 0.0):
			strafe_t = 1.2
			go(last, 1.5)
		elif fl <= 3.2:
			path = []
			if fl < 1.5 and cool <= 0.0 and foe == null and absf(d.y) < 1.4:
				cool = 1.6
				P.damage(12.0, eye())
				G.play("clang", eye(), 1.0, 0.7)
	elif rush_t > 0.0:
		pass
	elif K.get("close", false) and fl > 6.0:
		if pi_ >= path.size() or strafe_t < 0:
			strafe_t = 1.0
			go(last, K.speed * 0.8)
	elif strafe_t < 0.0:
		strafe_t = randf_range(0.7, 2.2)
		path = []
		var s := Vector3(d.z, 0, -d.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
		var b := -Vector3(d.x, 0, d.z).normalized()
		strafe = Vector3.ZERO if randf() < 0.35 else (s + b * (0.9 if fl < 4.0 else -0.5 if fl > 14.0 else 0.0)).normalized() * K.speed * 0.5
	if nades > 0 and foe == null and toss(dt, fl):
		return
	if K.get("scope", false):
		snipe(dt, d)
	elif phase == "peek" and not sees and reload_t < 0.0 and cool <= 0.0 and GD.auto and blind_t > 0.3 and blind_t < 6.0:
		if sup <= 0:  # keeps your head down where they last saw you
			cool = 0.35
			if pin_t <= 0.0 and randf() < (0.8 if mate_moving() else 0.35):
				sup = randi_range(4, 9)
		else:
			sup -= 1
			clip_n -= 1
			cool = GD.rate * 1.3
			shoot(P, tp)
	elif phase == "hide" and low and pin_t > 0.5 and reload_t < 0.0 and cool <= 0.0 and foe == null and clip_n > 2 and G.world.clear(eye() + Vector3.UP * 0.4, tp):  # just the gun over the top, no looking
		blind_n = blind_n - 1 if blind_n > 0 else (randi_range(2, 5) if randf() < 0.3 else 0)
		cool = maxf(GD.rate * 1.4, 0.18)
		if blind_n > 0:
			clip_n -= 1
			shoot(P, tp + Vector3(randf_range(-1.1, 1.1), randf_range(0.0, 0.9), randf_range(-1.1, 1.1)))
		else:
			cool = randf_range(0.8, 1.6)
	elif sees and not (phase == "hide" and low) and vel.length() < 3.0 and reload_t < 0.0 and cool <= 0.0 and see > 0.55 and absf(wrapf(atan2(d.x, d.z) - yaw, -PI, PI)) < 0.25:
		if jet:
			if fl > 7.4:
				return
			jet.push()
			clip_n -= 1
			cool = 0.05
			burst -= 1
			if burst <= 0:
				burst = randi_range(18, 40)
				cool = randf_range(0.7, 1.5)
			return
		if burst <= 0:
			if not my_turn():
				cool = randf_range(0.25, 0.6)
				return
			burst = randi_range(K.burst[0], K.burst[1]) if K.has("burst") else randi_range(2, 5) if GD.auto else (1 if GD.rate > 0.2 else randi_range(1, 3))
		shoot(P)
		burst -= 1
		clip_n -= 1
		cool = maxf(GD.rate * 1.15, 0.16 if not GD.auto else 0.0) if burst > 0 else randf_range(1.0, 2.2) * [1.5, 1.0, 0.65][clampi(int(G.opts.diff), 0, 2)]
	if randf() < dt * 0.07:
		say("taunt" if randf() < 0.5 else "fire")
# the red line tells you where the next shot goes: break it before it goes off
func snipe(dt: float, d: Vector3) -> void:
	var on: bool = sees and reload_t < 0.0 and see > 0.55 and absf(wrapf(atan2(d.x, d.z) - yaw, -PI, PI)) < 0.35 and cool <= 0.0
	if not on:
		beam_t = maxf(0.0, beam_t - dt * 2.0)
		if beam_t <= 0.0:
			beam_off()
		elif beam:
			beam.visible = false
		return
	beam_t += dt
	var need: float = [2.4, 1.7, 1.2][clampi(int(G.opts.diff), 0, 2)]
	var o := muzzle()
	var tp := foe_chest()
	if beam == null:
		beam = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.012, 1.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
		m.albedo_color = Color(1.0, 0.05, 0.03, 0.55)
		bm.material = m
		beam.mesh = bm
		beam.top_level = true
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		G.play("beep", eye(), 1.0, 1.7, 20.0)
		G.game.hint("laser", "Red laser: a sniper has you. Get behind something before it goes off.")
	var wob := Vector3(sin(t * 2.1), sin(t * 2.9 + 1.0), sin(t * 1.7 + 2.0)) * 0.30 * maxf(0.0, 1.0 - beam_t / need)
	var e := (tp + wob - o).normalized()
	var h: Dictionary = G.world.ray(o, o + e * 120.0, 1 | 32 | 128)
	var l: float = o.distance_to(h.position) if h else 120.0
	beam.visible = beam_t < need * 0.75 or fmod(beam_t, 0.12) < 0.07
	beam.global_transform = Transform3D(Basis.looking_at(e, Vector3.UP if absf(e.y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(1, 1, l)), o + e * l * 0.5)
	if beam_t >= need:
		beam_off()
		shoot(G.player)
		clip_n -= 1
		cool = randf_range(1.8, 3.2)
func beam_off() -> void:
	beam_t = 0.0
	if beam:
		beam.queue_free()
		beam = null
# a firebomb or a grenade over the cover you are sitting behind
func toss(dt: float, fl: float) -> bool:
	nade_t -= dt
	if nade_t > 0.0 or reload_t >= 0.0 or fl < 6.0 or fl > 19.0 or see < 0.3 or absf(last.y - global_position.y) > 3.0:
		return false
	nade_t = 0.8  # nothing clear to throw through: look again soon
	var o := eye() + fwd() * 0.35 + Vector3.UP * 0.25
	var tp: Vector3 = last + Vector3(randf_range(-0.9, 0.9), 0.1, randf_range(-0.9, 0.9))
	var tm := clampf(fl / 10.0, 0.75, 1.6)
	var g := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var v := (tp - o) / tm + Vector3.UP * g * tm * 0.5
	var top := o + v * tm * 0.45 - Vector3.UP * g * 0.5 * pow(tm * 0.45, 2)
	if not G.world.clear(o, top) or not G.world.clear(top, tp + Vector3.UP * 0.5):
		return false
	nade_t = randf_range(9.0, 16.0) * [1.5, 1.0, 0.75][clampi(int(G.opts.diff), 0, 2)]
	nades -= 1
	var it := Item.make("nade", K.nade)
	G.world.add_child(it)
	it.global_position = o
	it.linear_velocity = v
	it.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), 4.0)
	it.ignite()
	if K.nade != "Molotov":
		it.arm_t = 3.2 - tm - 1.5
	G.play("whoosh", o, 0.9, 0.8)
	say("taunt", true)
	G.game.toast("Molotov!" if K.nade == "Molotov" else "Grenade!")
	cool = 0.9
	flinch = 1.0
	fl_q = Quaternion(Vector3.RIGHT, 0.45)
	return true
func muzzle() -> Vector3:
	return gun_vis.global_transform * (Data.GUNS[gun].muzzle as Vector3) if gun_vis and Data.GUNS.has(gun) else eye()
func shoot(P: Player, at := Vector3.INF) -> void:
	var GD: Dictionary = Data.GUNS[gun]
	var o := muzzle()
	var tp := (foe_chest() if at == Vector3.INF else at) + Vector3.UP * randf_range(-0.25, 0.18)
	var l := o.distance_to(tp)
	var sk: float = K.aim * [1.7, 1.15, 0.75][clampi(int(G.opts.diff), 0, 2)] * (1.0 + minf(1.0, (foe.vel if foe else P.velocity).length() / 5.0) * 0.8) * (0.8 + minf(1.2, l / 20.0)) * (1.25 if vel.length() > 0.8 else 1.0) * (1.4 if G.slow < 0.6 else 1.0) * (1.0 + pin_t * 0.45)
	if K.get("scope", false):
		sk *= 0.45
	var e := (tp - o).normalized()
	e = (e + Vector3(randfn(0, sk), randfn(0, sk * 0.8), randfn(0, sk))).normalized()
	if not G.world.ray(eye(), o, 1).is_empty():
		o = eye()
	G.play("supp" if GD.get("hush", false) else GD.snd, o, 1.1, GD.get("pitch", 1.0), 9.0)
	G.fx.muzzle(o, e, 0.35 if GD.get("hush", false) else 1.4 if GD.get("pellets", 1) > 1 else 0.9)
	G.world.fire(o, e, gun, self)
	flinch = maxf(flinch, 0.25)
	fl_q = Quaternion(Vector3.RIGHT, -0.16)
func melee(dt: float) -> void:
	melee_t += dt / 0.75
	vel *= 0.8
	if gun == "Chainsaw" and melee_hit and melee_t > 0.6 and melee_t < 0.9:  # it keeps biting
		melee_hit = false
		melee_t = 0.92
		G.play("saw_rev", eye(), 1.0)
	if melee_t > 0.42 and not melee_hit:
		melee_hit = true
		var P: Player = G.player
		if foe_ok():
			if global_position.distance_to(foe.global_position) < 1.75:
				foe.hit({"p": foe.center(), "seg": 0, "bone": "Spine2", "d": fwd(), "dmg": Data.MELEE[gun].dmg * 0.5 if gun != "" else 9.0, "melee": true, "blade": Data.MELEE.get(gun, {}).get("blade", false)})
				G.play("flesh" if Data.MELEE.get(gun, {}).get("blade", false) else "hit", foe.center(), 1.0)
		elif global_position.distance_to(P.feet()) < 1.75 and absf(P.feet().y - global_position.y) < 1.4 and not blocked(P):
			P.damage(Data.MELEE[gun].dmg * 0.55 if gun != "" else 9.0, eye())
			G.play("flesh" if Data.MELEE.get(gun, {}).get("blade", false) else "hit", P.chest(), 1.0)
	if melee_t >= 1.0:
		melee_t = -1.0
		cool = randf_range(0.3, 0.9)
# you can parry: something solid held up between you and the swing
func blocked(P: Player) -> bool:
	for h in [P.L, P.R]:
		if h.item is Item and (h.item.kind in ["melee", "gun"] or h.item.mass > 2.5):
			var p: Vector3 = h.item.global_position
			var mid := (eye() + P.eye()) * 0.5
			if p.distance_to(mid) < 0.55 and p.y > P.chest().y - 0.25:
				G.play("clang", p, 1.0)
				G.fx.emit("spark", p, Vector3.UP)
				h.buzz(1, 0.1)
				stun(0.9)
				G.game.toast("Blocked")
				return true
	return false

# ---- giving up
# ---- people on the street who have nothing to do with it (yet)
var talk := false  # standing here talking to you
var calm_t := 0.0
var fright := 0.0
var pal: NPC = null
func calm_tick(dt: float) -> void:
	fright = maxf(0.0, fright - dt)
	if pi_ < path.size():
		if vel.length() > 0.2:
			yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-6.0 * dt))
		return
	vel *= 0.8
	if talk:
		if visible_d < 6.0:
			face(G.player.feet(), dt, 4.0)
		return
	calm_t -= dt
	if calm_t <= 0.0:
		calm_t = randf_range(1.0, 7.0) if randf() < 0.4 else 0.0
		for i in 8:
			var a := yaw + randf_range(-0.9, 0.9) * (1.0 + i * 0.4)
			var q: Vector3 = global_position + Vector3(sin(a), 0, cos(a)) * randf_range(9.0, 20.0)
			var c: int = G.world.cell(q, global_position.y, 0.3)
			if c >= 0 and G.world.cells[c].y > 0.08:  # stay on the pavement
				go(G.world.cells[c], randf_range(1.15, 1.6))
				return
func scared(at: Vector3) -> void:
	if fright > 0.0 or talk:
		return
	fright = 9.0
	var d := (global_position - at) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else fwd()
	go(G.world.near_spot(global_position + d.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 26.0, 4.0), 3.9)
	if lady() and randf() < 0.5:
		G.play("v_civ_scream_0", eye(), 0.9, pitch, 6.0, 2.0)
# somebody you took for harmless
func turn_bad(g: String, what: String) -> void:
	for k in Data.KINDS.thug:
		if k != "name":
			K[k] = Data.KINDS.thug[k]
	team = "crim"
	talk = false
	voice = "nova" if lady() else "callum"
	morale = 0.45 + randf_range(-0.15, 0.15)
	hp = 90.0
	max_hp = hp
	last = G.player.feet()
	if what == "run":
		state = "flee"
		flee_n = 0
		go(G.world.far_spot(global_position, G.player.feet()), 4.2)
		return
	if g != "":
		arm(g)
		G.play("slide_back", center(), 0.8)
	state = "fight"
	see = 1.0
	cool = 1.0
	path = []
func led_tick(dt: float) -> void:
	vel = Vector3.ZERO
	if held_by == null:
		return
	if not is_instance_valid(held_by) or held_by.npc != self:
		held_by = null
		return
	var d: Vector3 = (held_by.palm_goal().origin - body.at("Spine2")) * Vector3(1, 0, 1)
	var l := d.length()
	if l > 1.6:  # slipped out of your hand
		held_by.npc = null
		held_by = null
		G.game.patrol.released(self)
		return
	if l > 0.30:
		vel = d.normalized() * minf((l - 0.30) * 9.0, 3.6)
	yaw = lerp_angle(yaw, G.player.head_yaw() + PI, 1.0 - exp(-5.0 * dt))
func brawl_tick(dt: float) -> void:
	if pal == null or not is_instance_valid(pal) or not pal.alive or pal.state != "brawl":
		vel *= 0.8
		face(G.player.feet(), dt)
		cower_t += dt
		if cower_t > 1.5:
			state = "fight"
			see = 1.0
			last = G.player.feet()
		return
	face(pal.global_position, dt)
	var d: Vector3 = (pal.global_position - global_position) * Vector3(1, 0, 1)
	vel = d.normalized() * clampf((d.length() - 0.95) * 3.0, -1.2, 2.5)
	if melee_t >= 0.0:
		var was := melee_t
		melee_t += dt / 0.75
		if was < 0.42 and melee_t >= 0.42 and d.length() < 1.5:
			pal.flinch = 1.0
			pal.fl_q = Quaternion(Vector3(-0.8, randf_range(-1, 1), 0).normalized(), 0.6)
			G.play("hit", pal.center(), 0.8)
			if randf() < 0.3:
				pal.say("pain")
		if melee_t >= 1.0:
			melee_t = -1.0
			cool = randf_range(0.3, 1.6)
	elif cool <= 0.0 and d.length() < 1.4:
		melee_t = 0.0
		body.play("baton_melee", 0.08, 0.0)

func heard_shout(from: Vector3, dir: Vector3) -> void:
	if not hostile() or dummy:
		return
	var d := eye() - from
	var l := d.length()
	if l > 16.0 or d.normalized().dot(dir) < 0.2 or not G.world.clear(from, eye()):
		return
	last = G.player.feet()
	if state == "guard":
		state = "fight"
		see = 1.0
		morale -= 0.12
	var c := nerve() + (0.26 if aimed_at() else 0.0) + (0.1 if l < 5.0 else 0.0)
	if randf() < c:
		give_up()
	else:
		morale -= 0.14
		cool = maxf(cool, randf_range(0.5, 1.1))  # it throws them off all the same
func give_up() -> void:
	if ride or not alive or state in TAME or team != "crim" or dummy:
		return
	drop_gun()
	drop_shield()
	beam_off()
	state = "surrender"
	if G.opts.fake and G.game.live() and not K.get("boss", false) and kind != "driver" and hp > max_hp * 0.3 and randf() < [0.0, 0.07, 0.16][clampi(int(G.opts.diff), 0, 2)]:
		fake_t = randf_range(2.2, 5.0)
	stun_t = 0
	melee_t = -1
	reload_t = -1
	path = []
	strafe = Vector3.ZERO
	say("surrender", true)
	G.world.shake(self, 0.10)
	G.game.hint("cuff", "They gave up. Put your hand on them and hold grip to cuff them.")
func flee() -> void:
	state = "flee"
	flee_n = 0
	go(G.world.far_spot(global_position, G.player.feet()), K.speed * 1.1)
func cuff() -> void:
	if team == "civ":
		if G.game.patrol and not has_meta("hostage"):
			state = "calm"
			return
		if kind == "vip":
			follow()
		else:
			free_civ()
		return
	if state == "cuffed":
		return
	drop_gun()
	stun_t = 0
	fake_t = -1.0
	state = "cuffed"
	col.disabled = false
	G.play("cuff", center(), 1.0)
	G.game.arrested(self)
	var c := MT.inst(G.mesh("Handcuffs:body"))
	body.skel.add_child(c)
	var a := BoneAttachment3D.new()
	a.bone_name = "LeftHand"
	body.skel.add_child(a)
	c.reparent(a, false)
func free_civ() -> void:
	if state != "cower":
		return
	else:
		state = "freed"
		G.play("cuff", center(), 0.8, 1.3)
		G.game.rescued(self)
		if lady():
			G.play("v_civ_thanks_0", eye(), 1.0, pitch, 5.0)
		go(G.world.spawn_at, 3.6)
		dummy = false
		team = "saved"
# somebody you walk out: stays right behind you, drops to the floor when it gets loud
func follow() -> void:
	if state != "cower":
		return
	state = "vip"
	G.play("cuff", center(), 0.8, 1.3)
	G.game.toast("They're with you. Walk them to the light.")
	G.ui("ui_ok")
func vip_tick(dt: float) -> void:
	think -= dt
	var P: Player = G.player
	var far := global_position.distance_to(P.feet())
	if think <= 0.0:
		think = 0.3
		var at: Vector3 = P.feet() + Basis(Vector3.UP, P.torso) * Vector3(0.35, 0, 1.2)
		if far > 2.0:
			go(G.world.near_spot(at, 0.3), 4.6 if far > 6.0 else 3.4 if far > 3.4 else 1.8)
		elif far < 1.5:
			path = []
	if vel.length() > 0.25:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-8.0 * dt))
	elif far < 4.0:
		face(P.feet(), dt, 3.0)
func lady() -> bool:
	return "Female" in str(body.look.get("who", ""))
func stun(s: float) -> void:
	if team == "cop":
		s *= 0.3
	if alive and not ride and not body.ragged and state not in ["surrender", "cuffed", "held", "freed", "led", "seated", "jailed", "vip"]:
		state = "stun" if team == "crim" else state
		stun_t = maxf(stun_t, s)
		melee_t = -1
		reload_t = -1
		strafe = Vector3.ZERO
		path = []
func tased() -> void:
	if not alive:
		return
	else:
		drop_gun()
		say("pain", true)
		G.play("taser", center(), 0.9)
		if team == "crim" and not dummy:
			G.game.event("tased")
	knock(Vector3.ZERO, center(), 5.0)
	morale = -1.0
	G.game.hint("tased", "Shocked. Hold grip on them to cuff them before they get up.")

# ---- grabbed by the player
func seize(h: Hand) -> void:
	if state in ["freed", "vip"]:
		return
	if G.game.patrol and state in TAME and state != "surrender":
		h.npc = null
		if state in ["cuffed", "led"]:  # take them by the arm
			state = "led"
			held_by = h
			h.npc = self
			col.disabled = false
			G.game.patrol.led(self)
		elif state == "calm":
			G.game.patrol.touch(self, h)
		return
	if team == "cop":
		h.npc = null
		return
	if gun_vis and gun_vis.global_position.distance_to(h.palm_goal().origin) < 0.22 and not (gun == ""):
		var g := gun
		var xf := gun_vis.global_transform
		arm("")
		Gun.stock = true
		var it: Item = Item.make("gun" if Data.GUNS.has(g) else "melee", g)
		Gun.stock = false
		G.world.add_child(it)
		it.global_transform = xf.orthonormalized()
		if it is Gun and clip_n > 0:
			it.mag_n = mini(it.mag_n, clip_n)
		h.npc = null
		h.take(it)
		stun(1.4)
		G.game.toast("Disarmed")
		G.game.event("disarm")
		morale -= 0.4
		return
	held_by = h
	hold_t = 0
	state = "held" if state not in ["surrender", "cuffed", "cower"] else state
	melee_t = -1
	reload_t = -1
	path = []
	strafe = Vector3.ZERO
	if state == "held":
		say("pain", true)
	else:
		held_by = null
		h.npc = null
func held_tick(dt: float) -> void:
	if held_by == null or not is_instance_valid(held_by) or held_by.npc != self:
		state = "fight"
		held_by = null
		return
	hold_t += dt
	var p: Vector3 = held_by.palm_goal().origin
	var a: Vector3 = body.at("Spine2")
	var d := p - a
	d.y = 0
	var l := d.length()
	vel = (d.normalized() * maxf(0.0, l - 0.11) * 9.0).limit_length(5.0)
	face(G.player.feet(), dt, 6.0)
	if held_by.trig > 0.8 and held_by.item == null and hold_t > 0.4:
		hp -= dt * 16.0
		if hp <= 0:
			die({"p": eye(), "d": Vector3.UP, "dmg": 1.0, "melee": true, "mine": true, "seg": 0, "bone": "Neck"})
			return
	if hold_t > 3.5 and l > 0.1:
		held_by.npc = null
		held_by.buzz(1, 0.1)
		held_by = null
		state = "fight"
		cool = 0.2
		morale += 0.1
func let_go(v: Vector3) -> void:
	held_by = null
	if state in ["led", "calm", "jailed", "seated"]:
		if state == "led":
			G.game.patrol.released(self)
		return
	if not alive or body.ragged:
		return
	state = "fight" if team == "crim" else "cower"
	if v.length() > 1.6:
		drop_gun()
		knock(v * 1.1 + Vector3.UP * 0.8, center(), 2.2)
	else:
		stun(0.8)

# ---- getting hurt
func hit(h: Dictionary) -> void:
	if gone or state == "seated":
		return
	var dmg: float = h.dmg
	var seg: int = h.seg
	var mel: bool = h.get("melee", false)
	var blade: bool = h.get("blade", false)
	var d: Vector3 = h.d
	if guard_vis and mel and not h.get("car", false):
		if h.get("heavy", false):  # a hard shove rips it out of their hands
			G.play("clang", h.p, 1.0, 0.7)
			drop_shield()
			stun(1.2)
		elif shielded() and d.dot(fwd()) < -0.3:
			shield_dent(h.p, dmg * 0.3)
			return
	if not mel or blade:
		body.bleed(h.p, h.bone, 0.10 if not mel else 0.12)
		G.fx.blood(h.p, d, clampf(dmg / 38.0, 0.45, 1.6), not mel)
		G.play("flesh", h.p, 0.9)
	elif dmg > 25:
		G.fx.blood(h.p, d, 0.35)
		body.bleed(h.p, h.bone, 0.07)
	if G.opts.gore == 2 and (not mel or blade):
		meat[seg] = float(meat.get(seg, 0.0)) + dmg
		if dmg > 30.0 and randf() < (0.7 if seg in [1, 2] else 0.4):
			body.spurt_at(h.p, h.bone, -d)
	if not alive:
		hurt_corpse(h)
		return
	if h.get("mine", false) and team != "crim":
		oops()
		G.game.toast("Watch your fire: that's one of ours" if team == "cop" else "Watch your fire: that's a civilian")
	var real := dmg * (2.9 if seg in [1, 2] and not mel else 1.7 if seg in [1, 2] else 0.62 if seg > 2 else 1.0)
	if armor > 0 and seg == 0 and not h.get("car", false):
		var a := minf(armor, real * float({"ap": 0.25, "hp": 0.92}.get(h.get("ammo", ""), 0.75)))
		armor -= a
		real -= a
		G.play("clang", h.p, 0.4, 0.7)
	if stay and not G.game.live():
		flinch = 1.0
		return
	hp -= real
	flinch = 1.0
	if phase == "peek":
		ph_t = 0.0
	elif phase == "":
		find_t = 0.0
	var ax := Vector3.UP.cross(global_basis.inverse() * d)
	fl_q = Quaternion(Vector3(d.dot(Vector3(cos(yaw), 0, -sin(yaw))) * -0.0 + 0.2, 0.25 * randf_range(-1, 1), 0).normalized(), 0.5) if ax.length() > 0.01 else fl_q
	if state in ["guard", "alert", "flee"] and team == "crim" and not dummy:
		last = G.player.feet()
		spot()
	if state in ["surrender", "led"] and h.get("mine", false) and mel == false and fake_t < 0.0:
		oops()
		G.game.toast("They had already given up")
	morale -= real * 0.004
	if hp > 0.0 and seg > 2 and torn(seg) and team == "crim" and not dummy and not K.get("boss", false):  # nobody goes on fighting without an arm or a leg
		hp = 0.0
	if hp <= 0.0:
		die(h)
		return
	if randf() < 0.55:
		say("pain", true)
	if state == "calm":
		talk = false
		scared(h.p - d)
	if h.get("car", false):
		knock(d * float(h.force) * 0.05, h.p, 3.0)
		return
	if mel and h.get("heavy", false):
		if randf() < 0.45:
			drop_gun()
		knock(d * 3.2 + Vector3.UP * 1.0, h.p, 2.4)
	elif h.get("stun", false) and state != "held":
		stun(2.2)
		if randf() < 0.35:
			drop_gun()
	elif seg in [6, 7, 8] and randf() < 0.4 and not mel:
		drop_gun()
		stun(0.6)
	elif seg >= 9 and randf() < 0.3 and not mel:
		knock(vel + d * 1.2, h.p, 2.6)
	elif not mel and real > 45 and not K.has("vest") and randf() < 0.4:
		knock(d * 2.0 + Vector3.UP * 0.5, h.p, 2.4)
	elif hp < max_hp * 0.5 and morale < 0.45 and team == "crim" and not dummy and randf() < 0.5:
		if gun == "" or randf() < 0.6:
			give_up()
		else:
			flee()
func oops() -> void:
	if G.gap.get("oops", -9.0) < G.now - 0.5:
		G.gap["oops"] = G.now
		G.game.wrong += 1
func hurt_corpse(h: Dictionary) -> void:
	var rb: RigidBody3D = body.rag.get(h.bone, body.rag.get("Spine1"))
	if rb and is_instance_valid(rb):
		rb.sleeping = false
		body.set_meta("asleep", false)
		rb.apply_impulse(h.d * clampf(h.dmg * 0.35, 2, 30), h.p - rb.global_position)
	maybe_cut(h)
	maybe_spill(h)
# rubber rounds: it hurts like hell, knocks the fight out of them and leaves them alive
func rubber(n: int, dmg: float) -> void:
	if not alive or gone:
		return
	if state in ["surrender", "cuffed", "held", "freed"] or team != "crim" or dummy:
		return
	var big := clampf(dmg * n / 60.0, 0.35, 2.0)
	stun(0.5 + big * 0.7)
	morale -= 0.28 * big
	say("pain", true)
	if randf() < nerve() + 0.12 * big:
		if not body.ragged:
			give_up()
	elif randf() < 0.30 * big:
		drop_gun()
		knock(Vector3.ZERO, center(), 2.6)
var lit := 0.0  # burning for this much longer
var flames: CPUParticles3D
func light_up(s: float) -> void:
	if alive and not gone and team == "crim" and not dummy:
		if lit <= 0.0:
			G.play("whoosh", center(), 0.8)
		lit = maxf(lit, s)
func burn(dt: float) -> void:
	hp -= 24 * dt
	body.par("burn", clampf(1.0 - hp / max_hp, 0, 0.9))
	if hp <= 0:
		die({"p": center(), "d": Vector3.UP, "dmg": 5.0, "melee": true, "seg": 0, "bone": "Spine2", "mine": true})
	elif randf() < dt:
		say("pain", true)
func blast(at: Vector3, dmg: float, force: float) -> void:
	var c := center()
	var d := (c - at).normalized()
	body.bleed(c - d * 0.1, "Spine2", 0.16)
	G.fx.blood(c, d, 1.2)
	var was := alive
	if alive:
		hp -= dmg * (0.6 if armor > 0 else 1.0)
		if hp <= 0:
			die({"p": c, "d": (d + Vector3.UP * 0.5).normalized(), "dmg": dmg, "melee": false, "seg": 0, "bone": "Spine2", "mine": true, "blast": true, "force": force * 30})
		else:
			knock(d * force * 0.5 + Vector3.UP * 2.0, c, 3.5)
	elif body.rag.has("Spine1"):
		body.set_meta("asleep", false)
		for n in body.rag:
			body.rag[n].apply_central_impulse((d + Vector3.UP * 0.7) * force * body.rag[n].mass * 0.7)
	if G.opts.gore == 2 and dmg > 70 and not alive:
		for i in (3 if dmg > 120 else 1):
			var s: int = [1, 4, 7, 10, 12, 3, 6, 9, 11].pick_random()
			cut(s, d, c)
	if was and not alive:
		body.par("burn", 0.35)
# keep hitting the same arm, leg or head and it comes off, whatever you are shooting with
var meat := {}
var stride := 0.0
var foot_ := 0
func torn(seg: int) -> bool:
	return G.opts.gore == 2 and float(meat.get(seg, 0.0)) > (190.0 if K.has("vest") else 125.0)
# what a shot takes off, once they're dead (heads can go at the same moment)
func maybe_cut(h: Dictionary) -> void:
	if G.opts.gore < 2 or alive:
		return
	var f: float = h.dmg * float(h.get("pellets", 1))
	var sg: bool = Data.scatter(h.get("gun", ""))
	var near: bool = h.get("dist", 9.0) < 7.0
	var seg: int = h.seg
	var blade: bool = h.get("blade", false)
	if seg in [1, 2]:
		if (sg and near and h.get("pellets", 1) > 2) or f > 150:
			cut(1, h.d, h.p, true)
		elif f > 80 or (Data.GUNS.get(h.get("gun", ""), {}).get("pen", false) and randf() < 0.55) or (not h.get("melee", false) and randf() < 0.18):
			cut(2, h.d, h.p, true)
		elif blade and randf() < 0.3:
			cut(1, h.d, h.p)
		elif torn(seg):
			meat[seg] = 0.0
			cut(1 if not body.has(2) else 2, h.d, h.p, true)
	elif seg > 2 and (torn(seg) or (sg and near and h.get("pellets", 1) > 1) or f > 84 or (Data.GUNS.get(h.get("gun", ""), {}).get("pen", false) and randf() < 0.14) or (blade and randf() < 0.4)):
		meat[seg] = 0.0
		cut(seg, h.d, h.p)
# a belly that gave way
func maybe_spill(h: Dictionary) -> void:
	if G.opts.gore < 2 or alive or body.spilled or h.seg != 0 or K.has("vest") or not (h.get("blast", false) or str(h.get("bone", "")) in ["Hips", "Spine", "Spine1"]):
		return
	var f: float = h.dmg * float(h.get("pellets", 1))
	var big: bool = Data.scatter(h.get("gun", "")) and h.get("dist", 9.0) < 9.0
	if h.get("blast", false) or (h.get("blade", false) and f > 45.0) or (big and f > 40.0) or f > 75.0 or float(meat.get(0, 0.0)) > 210.0:
		if randf() < 0.85:
			body.spill(h.p)
func cut(seg: int, d: Vector3, p: Vector3, burst_ := false) -> void:
	if not body.has(seg):
		return
	G.play("tear", p, 1.0, 1.0, 3.0, 0.1)
	if burst_:
		G.fx.gobs(p, d + Vector3.UP * 0.4, 6 if seg == 1 else 4, true)
	if seg == 1 and burst_:
		body.sever(2, false)
	# off where the shot landed; near a joint it goes at the joint
	var t := 0.0
	var g: Body
	if Body.ENDS.has(seg):
		t = body.along(seg, p)
		var kid: int = Body.TREE[seg][1] if Body.TREE[seg].size() > 1 else 0
		if t > 0.86 and kid and body.has(kid):
			seg = kid
			t = 0.0
		elif not body.cuts.any(func(c): return c.seg == seg):
			t = clampf(t, 0.26, 0.82)
		else:
			t = 0.0
	if t > 0.0:
		g = body.sever_at(seg, t)
	else:
		g = body.sever(seg, not (burst_ and seg == 2))
	G.fx.gib_splash(p)
	G.game.event("cut")
	if g:
		add_child(g)
		g.top_level = true
		g.global_transform = body.global_transform
		var it := Item.gib(g, seg, t)
		it.linear_velocity = d * randf_range(1.5, 3.2) + Vector3(randf_range(-1, 1), randf_range(1.5, 3.0), randf_range(-1, 1))
		it.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
func drop_gun() -> void:
	if gun == "" or gun_vis == null:
		return
	var g := gun
	var xf := gun_vis.global_transform
	var n := clip_n
	arm("")
	Gun.stock = true
	var it: Item = Item.make("gun" if Data.GUNS.has(g) else "melee", g)
	Gun.stock = false
	G.world.add_child(it)
	it.global_transform = xf.orthonormalized()
	it.linear_velocity = vel + Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6))
	it.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
	it.life = 120.0
	if it is Gun and not it.revolving():
		it.mag_n = clampi(n, 0, it.D.mag - 1)
	if it is Gun and G.world:
		loose.append(it)
		if loose.size() > 12:
			loose.pop_front()
func knock(v: Vector3, p: Vector3, secs: float) -> void:
	if body.ragged or state == "cuffed" and alive:
		return
	if held_by:
		held_by.npc = null
		held_by = null
	col.disabled = true
	drop_shield()
	beam_off()
	if ride:
		v += ride.linear_velocity * 0.8 if is_instance_valid(ride) else Vector3.ZERO
		ride = null
	stun_t = 0
	melee_t = -1
	reload_t = -1
	path = []
	strafe = Vector3.ZERO
	if state != "cower" and state != "freed" and state != "vip":
		state = "down"
	body.limp(vel + v, p)
	down_t = secs
	fell = false
func limp_tick(dt: float) -> void:
	body.follow_rag(dt)
	if not body.rag.has("Hips"):
		return
	var hp_: Vector3 = body.rag.Hips.global_position
	global_position = Vector3(hp_.x, hp_.y, hp_.z)
	if not alive:
		if corpse_t > 1.4 and not fell and body.rag.Hips.linear_velocity.length() < 0.5:
			fell = true
			var g: Dictionary = G.world.ray(body.at("Spine2"), body.at("Spine2") + Vector3.DOWN * 0.8, 1)
			if g and G.opts.gore:
				G.fx.pool(g.position, g.normal, randf_range(1.0, 1.7), randf_range(12.0, 20.0))
				G.play("squish", g.position, 0.5, 0.8)
	else:
		if dragged > 0:
			return
		down_t -= dt
		if down_t <= 0 and body.get_meta("still") > 0.25 or down_t < -4.0:
			get_up()
func get_up() -> void:
	var h: Vector3 = body.rag.Hips.global_position
	var f: float = G.world.floor_at(h, h.y)
	if f < -900:
		f = h.y - 0.2
	if f < -900 or h.y < -20:
		die({"p": h, "d": Vector3.DOWN, "dmg": 1.0, "melee": true, "seg": 0, "bone": "Hips"})
		return
	var u: Vector3 = body.rag.Spine1.global_position - h
	yaw = atan2(-u.x, -u.z) if body.rag.Hips.global_basis.z.y > 0 else atan2(u.x, u.z)
	global_position = Vector3(h.x, f, h.z)
	body.rise(yaw, global_position)
	col.disabled = false
	vel = Vector3.ZERO
	if state == "down" and team == "civ":
		state = "calm"
		scared(G.player.feet())
		pick_anim()
		return
	if state == "down":
		state = "fight" if team == "crim" else "alert"
		see = 0.6
		last = G.player.feet()
	if team == "crim" and not dummy and (gun == "" and randf() < 0.75 or morale < 0):
		give_up()
	pick_anim()
func die(h: Dictionary) -> void:
	if not alive:
		return
	if team == "cop":
		radio("hit", 0.0)
	say("pain", true)
	alive = false
	hp = 0
	if held_by:
		held_by.npc = null
		held_by = null
	var g := gun
	if g != "":
		drop_gun()
	drop_shield()
	beam_off()
	col.disabled = true
	var shot: bool = not h.get("melee", false)
	var f: float = h.get("force", clampf(h.dmg * float(h.get("pellets", 1)) * 0.55, 6.0, 95.0) if shot else clampf(h.dmg * 0.8, 5, 60))
	var d: Vector3 = (h.d as Vector3) + Vector3.UP * 0.12
	if body.ragged:
		body.set_meta("asleep", false)
		hurt_corpse(h)
	else:
		if ride and is_instance_valid(ride):
			vel = ride.linear_velocity * 0.8
		body.limp(vel, h.p, d * f)
		ride = null
	state = "dead"
	vel = Vector3.ZERO
	if shot:
		maybe_cut(h)
		maybe_spill(h)
	if team == "crim":
		G.world.shake(self, 0.45 if K.get("boss", false) else 0.22 if body.cuts.size() or (body.mask.x & 0x1fff) != 0x1fff else 0.13)
	G.game.killed(self, h)
