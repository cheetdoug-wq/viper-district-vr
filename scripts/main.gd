extends Node3D
const MT := preload("res://scripts/paint.gd")
# The game itself: yard, missions, sandbox, objectives, menus, wrist display, saving.
var mode := "boot"  # hub play free load
var mission := -1
var M: Dictionary
var goals: Array = []
var shots := 0
var wrong := 0  # shots at people who were no threat
var men := 0  # officers lost
var report := {}
var updater: Updater
var kicked := 0
var kills := 0
var arrests := 0
var saved := 0
var lost := 0
var clock := 0.0
var over := false
var waved := false
var stream_t := 0.0
var menu: Menu
var console: Menu
var toast_l: Label3D
var toast_q: Array = []
var toast_t := 0.0
var wrist: Panel3D
var wl := {}
var wrist_t := 0.0
var lasers: Array = []
var bombs: Array = []
var chase: Car
var racks: Array = []
var score := 0
var last_hit := 0.0
var combo := 0
var board: Label3D
var tour := 0
var tour_t := 0.0
var snap: Array = []
var slow_left := 0.0
var slow_on := false
var slow_e := 1.0
var xr: XRInterface
var sim := false
var beacon: MeshInstance3D
var paused := false
var tip: Label3D
var autosave := 0.0
var intro := false
var again: Array = []

# g.gd cannot change through an update, so settings and save rules newer than 3.0 are handled here
const NEW_OPTS := {"sharp": 1.0, "edge": 2}
func settle() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string(G.path)) if FileAccess.file_exists(G.path) else null
	var was: Dictionary = j if j is Dictionary else {}
	var o: Dictionary = was.get("opts", {})
	for k in NEW_OPTS:
		G.opts[k] = type_convert(o[k], typeof(NEW_OPTS[k])) if o.has(k) else NEW_OPTS[k]
	G.opts.sharp = clampf(G.opts.sharp, 0.7, 1.5)
	G.opts.edge = clampi(G.opts.edge, 0, 3)
	var v := maxi(int(was.get("v", 0)), int(was.get("save", {}).get("v", 0)))
	if v < 4:  # the raid used to be number 10, where a new mission sits now
		for k in G.save:
			if G.save[k] is Dictionary and G.save[k].has("10"):
				if not G.save[k].has("99"):
					G.save[k]["99"] = G.save[k]["10"]
				G.save[k].erase("10")
	if v < 5 and Updater.store() and int(G.opts.gore) == 1:  # the Meta version used to hold it back
		G.opts.gore = 2
	G.save["v"] = 5
func _ready() -> void:
	G.game = self
	settle()
	MT.setup()
	process_physics_priority = 5
	var fx := Node3D.new()
	fx.set_script(load("res://scripts/fx.gd"))
	G.fx = fx
	var w := Node3D.new()
	w.set_script(load("res://scripts/world.gd"))
	add_child(w)
	add_child(fx)
	var p := Player.new()
	add_child(p)
	sim = OS.get_cmdline_user_args().has("--sim")
	start_xr()
	toast_l = Label3D.new()
	toast_l.font = load("res://font/ui_bold.ttf")
	toast_l.font_size = 56
	toast_l.pixel_size = 0.00072
	toast_l.outline_size = 14
	toast_l.no_depth_test = true
	toast_l.render_priority = 30
	toast_l.outline_render_priority = 29
	toast_l.width = 900
	toast_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(toast_l)
	for i in 2:
		var l := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.003, 0.003, 1)
		l.mesh = b
		l.material_override = MT.glow(Color(0.35, 0.7, 1.0, 0.8), null, true)
		l.visible = false
		add_child(l)
		var d := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.008
		s.height = 0.016
		d.mesh = s
		d.material_override = MT.glow(Color(0.8, 0.93, 1.0), null, true)
		d.visible = false
		add_child(d)
		lasers.append([l, d, false])
	beacon = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.05
	c.bottom_radius = 0.05
	c.height = 7.0
	beacon.mesh = c
	beacon.material_override = MT.glow(Color(0.3, 0.7, 1.0, 0.28))
	beacon.visible = false
	add_child(beacon)
	make_wrist()
	updater = Updater.new()
	add_child(updater)
	if Updater.mild():  # what the store allows
		G.opts.gore = mini(int(G.opts.gore), 1)
	if Updater.store():
		add_child(load("res://scripts/owner.gd").new())  # by path: a new class name would break updates for 3.0
	snap = G.save.load if G.save.load.size() else [[0, "gun", "Handgun"], [1, "gun", "Taser"], [2, "gun", "Smg"], [3, "melee", "Baton"], [4, "nade", "Flashbang"], [5, "nade", "FragGrenade"]]
	intro = G.save.first
	await to_hub()
# only the headset has these. The size of the picture has to be set before the first frame: changing it later rebuilds the headset's screens
func graphics(first := false) -> void:
	var o := xr as OpenXRInterface
	if not o or not o.is_initialized():
		return
	if first and absf(o.render_target_size_multiplier - float(G.opts.sharp)) > 0.001:
		o.render_target_size_multiplier = G.opts.sharp
	if o.foveation_level != int(G.opts.edge):
		o.foveation_level = int(G.opts.edge)
func start_xr() -> void:
	xr = XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var o := xr as OpenXRInterface
		graphics(true)
		o.session_begun.connect(func(): var r: float = o.get_display_refresh_rate(); if r >= 60: G.rate = r; Engine.physics_ticks_per_second = int(round(r)))
		o.pose_recentered.connect(func(): G.player.recentre())
		o.session_visible.connect(func(): paused = true)
		o.session_focussed.connect(func(): paused = menu != null)
func _notification(w: int) -> void:
	if w in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		remember()
		G.write()

# ---- carrying gear between places
func remember() -> void:
	if mode not in ["hub", "free"]:
		return
	take_snap()
	G.save.load = snap
func take_snap() -> void:
	snap = []
	var P: Player = G.player
	for k in P.kit:  # in the hand, on the floor or holstered: it is still yours
		snap.append([int(k), P.kit[k].kind, P.kit[k].id])
	for s in P.slots:
		if s.item and is_instance_valid(s.item) and s.t != "belt" and not snap.any(func(q): return int(q[0]) == int(s.i)):
			snap.append([s.i, s.item.kind, s.item.id])
	for h in [P.L, P.R]:
		if h.item is Item and h.item.kind in ["gun", "melee"] and h.item.hands[0] == h and h.item.home_slot == null:
			for s in P.slots:
				if s.t != "belt" and s.item == null and not snap.any(func(q): return int(q[0]) == int(s.i)) and fits(h.item, s):
					snap.append([s.i, h.item.kind, h.item.id])
					break
	arm_up()
# never go anywhere without a sidearm
func arm_up() -> void:
	if snap.any(func(q): return q[1] == "gun" and q[2] != "Taser"):
		return
	for i in [0, 1]:
		if not snap.any(func(q): return int(q[0]) == i):
			snap.append([i, "gun", "Handgun"])
			return
	for q in snap:
		if int(q[0]) == 0:
			q[1] = "gun"
			q[2] = "Handgun"
func fits(it: Item, s: Dictionary) -> bool:
	match s.t:
		"hip":
			return (it is Gun and it.D.holster == "hip") or it.id in ["Baton", "Knife"]
		"back":
			return (it is Gun and it.D.mass > 2.0) or (it.kind == "melee" and it.id != "Knife")
		_:
			return it.id == "Knife"
func dress_player() -> void:
	var P: Player = G.player
	for h in [P.L, P.R]:
		h.item = null
		h.part = ""
		h.limb = null
		h.npc = null
		h.door = null
		h.wheel = null
		h.climb_on = false
		h.pulling = null
	P.car = null
	P.col.disabled = false
	P.climbers.clear()
	for s in P.slots:
		s.item = null
	P.kit.clear()
	P.body.hits.clear()
	P.body.push()
	arm_up()
	for q in snap:
		var it := Item.make(q[1], q[2])
		G.world.add_child(it)
		P.stow(it, P.slots[int(q[0])])
	P.mags = {}
	for g in Data.GUNS:
		P.mags[g] = Data.spares(g) if g in ["Handgun", "Taser"] else 0
	for q in snap:
		if q[1] == "gun":
			P.mags[q[2]] = Data.spares(q[2])
	P.last_gun = "Handgun"
	P.place_slots()

# ---- going places
func load_place(n: String, m: String) -> void:
	mode = "load"
	close_menu()
	var P: Player = G.player
	P.frozen = true
	P.fade_to = 1.0
	if G.slow != 1.0:
		G.set_slow(1.0)
		slow_on = false
	while P.fade < 0.99:
		await get_tree().process_frame
	for h in [P.L, P.R]:
		h.item = null
		h.limb = null
		h.npc = null
		h.door = null
		h.wheel = null
		h.climb_on = false
		h.pulling = null
		h.part = ""
	if P.car:
		P.car.driver = null
		P.car = null
	bombs = []
	again = []
	chase = null
	heli = null
	suspect = null
	racks = []
	console = null
	beacon.visible = false
	board = null
	G.set_music("", "")
	toast(Data.MAPS[n].title)
	await G.world.load_map(n)
	P.revive()
	dress_player()
	P.teleport(G.world.spawn_at + Vector3.UP * 0.05, G.world.spawn_yaw)
	P.torch = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not warmed:
		await warm_up()
	mode = m
	P.frozen = false
	P.fade_to = 0.0
	G.set_music("", Data.MAPS[n].amb if Data.MAPS[n].amb == "club" else "amb_" + Data.MAPS[n].amb)
var warmed := false
func warm_up() -> void:
	# draw every kind of material once behind the black fade, so nothing hitches mid-fight
	warmed = true
	var P: Player = G.player
	var f := -P.cam.global_basis.z
	var at := P.eye() + f * 1.5
	var bin := Node3D.new()
	G.world.add_child(bin)
	var k := 0
	for n in DirAccess.get_files_at("res://shaders"):
		n = n.trim_suffix(".remap")
		if not n.ends_with(".gdshader") or n == "sky.gdshader":
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/" + n)
		for multi in 2:
			var q := QuadMesh.new()
			q.size = Vector2(0.02, 0.02)
			var i: GeometryInstance3D
			if multi:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = q
				mm.instance_count = 1
				mm.set_instance_transform(0, Transform3D())
				i = MultiMeshInstance3D.new()
				i.multimesh = mm
			else:
				i = MeshInstance3D.new()
				i.mesh = q
			i.material_override = m
			bin.add_child(i)
			i.global_position = at + P.cam.global_basis.x * (k * 0.03 - 0.4)
			k += 1
	for n in G.fx.bursts:
		G.fx.emit(n, at + f, Vector3.UP, 0.2)
	G.fx.muzzle(at + f, f, 0.01)
	for i in 6:
		await get_tree().process_frame
	bin.queue_free()
	G.fx.clear()
	G.fx.stop_all()
func to_hub() -> void:
	if mode in ["load", "setup"]:
		return
	if mode == "free":
		remember()
	await load_place("Hub", "hub")
	G.player.endless = true
	build_hub()
	G.set_music("music_menu", "-")
	G.write()
	if intro:
		tour = 1
		tour_t = 1.5
		console.page = "calibrate"
		console.draw()
func free_roam(n: String) -> void:
	if mode in ["load", "setup"]:
		return
	remember()
	if n == "Hub":
		to_hub()
		return
	await load_place(n, "free")
	G.player.endless = true
func start(i: int) -> void:
	if mode in ["load", "setup"]:
		return
	report = {}
	remember()
	mission = i
	M = Data.MISSIONS[i] if i < Data.MISSIONS.size() else roll_raid()
	if not snap.any(func(q): return q[1] == "gun"):
		snap.append([0, "gun", "Handgun"])
	await load_place(M.map, "setup")
	var P: Player = G.player
	P.endless = false
	P.god = false
	shots = 0
	wrong = 0
	men = 0
	kicked = 0
	kills = 0
	arrests = 0
	saved = 0
	lost = 0
	clock = 0
	over = false
	waved = false
	stream_t = 4.0
	goals = []
	for g in M.goals:
		goals.append({"t": g.t, "n": g.get("n", 1), "have": 0, "time": g.get("time", 0.0), "kind": g.get("kind", ""), "label": g.get("label", ""), "item": g.get("item", ""), "done": false})
	var W = G.world
	var spots: Array = W.data.spawn.criminal.duplicate()
	spots.sort_custom(func(a, b): return Vector3(a[0], a[1], a[2]).distance_to(W.spawn_at) > Vector3(b[0], b[1], b[2]).distance_to(W.spawn_at))
	var used := 0
	var ks: Array = M.enemies.keys()
	ks.sort_custom(func(a, b): return Data.KINDS[a].hp > Data.KINDS[b].hp)
	for k in ks:
		for j in int(M.enemies[k]):
			var s: Array = spots[used % spots.size()]
			var at := Vector3(s[0], s[1], s[2])
			at = W.near_spot(at, 0.3 if used < spots.size() else 2.5)
			W.spawn_npc(k, at, W.open_yaw(at, s[3]))
			used += 1
			if used % 3 == 0:
				await get_tree().process_frame
	var cs: Array = W.data.spawn.civilian
	for j in mini(int(M.get("civs", 0)), 8):
		if cs.size():
			var s: Array = cs[j % cs.size()]
			var at: Vector3 = W.near_spot(Vector3(s[0], s[1], s[2]), 0.2 if j < cs.size() else 1.5)
			W.spawn_npc("civ", at, W.open_yaw(at, s[3]))
	for g in goals:
		if g.t == "defuse":
			for j in g.n:
				add_bomb(W.near_spot(place(spots, j * 2 + 1), 1.2))
		elif g.t == "collect":
			for j in g.n:
				var it: Item = W.spawn_pick(g.item, W.near_spot(place(spots, j * 2), 1.0))
				it.goal = true
		elif g.t == "chase":
			start_chase()
		elif g.t == "heli":
			start_heli()
	if M.map != "Hub" and heli == null:
		lock_doors()
		spawn_squad()
	if M.get("dark", false):
		RenderingServer.global_shader_parameter_set("g_power", float(Data.MAPS[M.map].power) * 0.22)
		RenderingServer.global_shader_parameter_set("g_sky", (Data.MAPS[M.map].sky as Vector3) * 0.42)
		RenderingServer.global_shader_parameter_set("g_low", (Data.MAPS[M.map].low as Vector3) * 0.34)
		P.torch = true
		toast("The power's out")
	mode = "play"
	toast(M.title)
	G.set_music("music_action", "-")
	G.music.volume_db -= 6
	hint("mission", "Your wrist shows the job. Shout with X, hands on a surrendered suspect to cuff them.")
# a job nobody has seen before
func roll_raid() -> Dictionary:
	var m: Dictionary = Data.RAID.duplicate(true)
	m.map = Data.RAID_MAPS.pick_random()
	m.title = Data.RAIDS.pick_random()
	var n := randi_range(6, 9) + int(G.opts.diff)
	var mix: Dictionary = [
		{"thug": 4.0, "runner": 1.5, "gunman": 3.0, "bruiser": 1.0, "shotgunner": 1.5, "rifleman": 1.5, "heavy": 0.7},
		{"sprayer": 4.0, "thug": 2.0, "slinger": 1.5, "torcher": 1.2, "runner": 1.5, "shotgunner": 1.0, "shield": 0.6},
		{"suit": 3.0, "operator": 3.0, "elite": 1.0, "shield": 1.0, "slinger": 1.0},
		{"rifleman": 3.0, "gunman": 2.0, "elite": 1.0, "gunner": 0.7, "torcher": 0.8, "heavy": 0.5}].pick_random()
	if m.map in ["Junkyard", "Docks", "Skyline"]:
		mix.sniper = 0.9
	for i in n:
		var k := weighted(mix)
		if k in ["sniper", "gunner"] and m.enemies.has(k):
			k = m.enemies.keys()[0]
		m.enemies[k] = int(m.enemies.get(k, 0)) + 1
	m.goals = []
	var r := randf()
	if r < 0.45:
		m.civs = randi_range(2, 4)
		m.goals.append({"t": "rescue", "n": 2})
	elif r < 0.7:
		m.goals.append({"t": "collect", "n": 3, "item": "EvidenceBag", "label": "evidence bags"})
	elif r < 0.85:
		m.goals.append({"t": "defuse", "n": 2, "time": 280.0})
	m.goals.append({"t": "clear"})
	m.dark = randf() < 0.5
	m.pay = 1000 + n * 60
	return m
# some doors are shut for good until you go through them
func lock_doors() -> void:
	var W = G.world
	for d in W.doors:
		if d.global_position.distance_to(W.spawn_at) > 2.5 and randf() < 0.45:
			d.locked = true
			d.lock_hp = 1.0
	var P: Player = G.player
	for s in P.slots:
		if s.t in ["belt", "chest"] and not is_instance_valid(s.item):
			var it := Item.make("nade", "BreachCharge")
			W.add_child(it)
			P.stow(it, s)
			break
	P.place_slots()
func spawn_squad() -> void:
	var W = G.world
	for i in int(G.opts.squad):
		var at := Vector3.ZERO
		for k in 12:  # never two of them on one spot
			at = W.near_spot(W.spawn_at + Basis(Vector3.UP, W.spawn_yaw) * Vector3(-0.8 + i * 1.6, 0, 1.0), 0.4 + 0.15 * k)
			if not W.people.any(func(o): return o.global_position.distance_to(at) < 0.8):
				break
		var n: NPC = W.spawn_npc("swat", at, W.spawn_yaw + PI)
		n.post = i
		n.state = "alert"
		if i == 0:
			get_tree().create_timer(2.6).timeout.connect(func(): if is_instance_valid(n) and mode == "play": n.radio("stack", 0.0))
func breached(d: Door, from: Vector3) -> void:
	kicked += 1
	event("breach")
	# whoever stands behind it is stunned for a moment
	var c: Vector3 = d.to_global(d.ctr)
	var f := (c - from) * Vector3(1, 0, 1)
	for n in G.world.people:
		var q: Vector3 = n.global_position - c
		if n.hostile() and q.length() < 5.5 and q.dot(f) > 0.0 and absf(q.y) < 2.2 and G.world.clear(c + f.normalized() * 0.5, n.eye()):
			n.stun(1.5)
			n.morale -= 0.2
	for n in G.world.people:
		if n.team == "cop" and n.alive and n.visible_d < 9.0:
			n.radio("breach", 6.0)
			break
func grade() -> Dictionary:
	var s := 72.0
	var all := arrests + kills
	s += 26.0 * arrests / all if all > 0 else 14.0
	s += 6.0 if clock < 240.0 else 0.0
	s -= lost * 30.0 + wrong * 7.0 + men * 14.0
	s = clampf(s, 0.0, 100.0)
	return {"score": int(s), "g": "S" if s >= 96 else "A" if s >= 86 else "B" if s >= 74 else "C" if s >= 55 else "D"}
func place(sp: Array, i: int) -> Vector3:
	var s: Array = sp[i % sp.size()]
	return Vector3(s[0], s[1], s[2])
func goal_text(g: Dictionary) -> String:
	match g.t:
		"clear":
			return "Deal with every suspect"
		"rescue":
			return "Free %d hostages" % int(g.n)
		"defuse":
			return "Cut %d charges in time" % int(g.n)
		"collect":
			return "Recover %d %s" % [int(g.n), g.label]
		"arrest":
			return "Get %s, dead or alive" % Data.KINDS[g.kind].name
		"hold":
			return "Hold out for %d minutes" % int(g.time / 60.0)
		"chase":
			return "Stop the van"
		"heli":
			return "Shoot up the truck from the air"
		"pursue":
			return "Run the truck down in a cruiser"
		"catch":
			return "Catch the driver, dead or alive"
	return ""

# ---- during a mission
func hostiles() -> Array:
	return G.world.people.filter(func(n): return n.hostile() and not n.dummy)
func tick_mission(dt: float) -> void:
	if over:
		return
	clock += dt
	var W = G.world
	var left := hostiles().size()
	if M.has("wave") and not waved and clock > M.wave.at:
		waved = true
		reinforce(M.wave.enemies)
	if M.has("stream"):
		stream_t -= dt
		if stream_t < 0 and left < int(M.stream.max):
			stream_t = M.stream.every
			var mix := {}
			mix[weighted(M.stream.mix)] = 1
			if clock > 60:
				mix[weighted(M.stream.mix)] = 1
			reinforce(mix, clock < 14.0)
	var all := true
	for g in goals:
		if g.done:
			continue
		match g.t:
			"clear":
				g.done = left == 0 and (waved or not M.has("wave") or clock > 5.0) and goals.all(func(q): return q.done or q.t in ["clear", "arrest"])
			"rescue":
				g.have = saved
				g.done = saved >= g.n
				if not g.done and W.people.filter(func(n): return n.team == "civ" and n.alive).size() + saved < g.n:
					fail("Too many hostages lost")
					return
			"defuse":
				g.done = g.have >= g.n
				g.time -= dt
				if not g.done and g.time <= 0:
					for b in bombs:
						G.fx.explode(b.global_position, 9.0, 300)
					fail("The charges went off")
					return
			"collect":
				g.done = g.have >= g.n
			"arrest":
				g.done = not W.people.any(func(n): return n.kind == g.kind and n.hostile())
			"hold":
				g.time -= dt
				g.done = g.time <= 0
			"chase":
				g.done = chase == null or chase.dead
			"heli":
				g.done = tick_heli(g, dt)
			"pursue":
				g.done = chase == null or chase.dead
			"catch":
				g.done = suspect != null and (not is_instance_valid(suspect) or not suspect.hostile() and not suspect.state in ["down", "stun", "held"])
		if g.done:
			G.ui("ui_ok")
			toast("Done: " + goal_text(g))
		all = all and g.done
	if all:
		win()
	for b in bombs.duplicate():
		bomb_tick(b, dt)
	mark()
func weighted(m: Dictionary) -> String:
	var s := 0.0
	for k in m:
		s += m[k]
	var r := randf() * s
	for k in m:
		r -= m[k]
		if r <= 0:
			return k
	return m.keys()[0]
func reinforce(en: Dictionary, quiet := false) -> void:
	var W = G.world
	if not quiet:
		G.say("v_disp_waves")
		toast("More Vipers inbound")
	var sp: Array = W.data.spawn.criminal.map(func(s): return Vector3(s[0], s[1], s[2])).filter(func(p): return p.distance_to(G.player.feet()) > 9.0)
	if sp.is_empty():
		sp = [W.far_spot(G.player.feet(), G.player.feet())]
	for k in en:
		for j in int(en[k]):
			var n: NPC = W.spawn_npc(k, W.near_spot(sp.pick_random(), 1.0))
			n.state = "fight"
			n.last = G.player.feet()
			n.see = 0.5
			n.go(n.last, 2.8)
# where to go next: a soft light column over the closest objective
func mark() -> void:
	var best := Vector3.INF
	var bd := 1e9
	var P: Vector3 = G.player.feet()
	var L := []
	for g in goals:
		if g.done:
			continue
		if g.t == "defuse":
			for b in bombs:
				L.append(b.global_position)
		elif g.t == "collect":
			for it in G.world.get_children():
				if it is Item and it.goal:
					L.append(it.global_position)
		elif g.t == "rescue":
			for n in G.world.people:
				if n.team == "civ" and n.alive:
					L.append(n.global_position)
		elif g.t == "arrest":
			for n in G.world.people:
				if n.kind == g.kind and n.hostile():
					L.append(n.global_position)
		elif g.t == "chase" and chase:
			L.append(chase.global_position)
		elif g.t == "pursue" and chase and goals[0].done:
			if G.player.car is Car:
				L.append(chase.global_position)
			elif heli == null or G.player.car != heli:
				for c in G.world.cars:
					if c.police and not c.dead:
						L.append(c.global_position)
		elif g.t == "catch" and suspect and is_instance_valid(suspect):
			L.append(suspect.global_position)
	if L.is_empty() and heli == null:
		for n in hostiles():
			L.append(n.global_position)
	for q in L:
		var d: float = P.distance_to(q)
		if d < bd:
			bd = d
			best = q
	beacon.visible = best != Vector3.INF and bd > 3.0
	if beacon.visible:
		beacon.global_position = best + Vector3.UP * 3.5
func win() -> void:
	over = true
	G.say("v_pilot_home" if heli else "v_disp_clear", true)
	var gr := grade()
	var bonus := int(float(M.pay) * {"S": 0.5, "A": 0.3, "B": 0.15, "C": 0.0, "D": -0.25}[gr.g])
	var pay: int = M.pay + arrests * 90 + bonus
	report = {"title": M.title, "map": M.map, "grade": gr.g, "score": gr.score, "bonus": bonus, "pay": pay, "arrests": arrests, "kills": kills, "saved": saved, "lost": lost, "wrong": wrong, "men": men, "clock": clock, "kicked": kicked, "i": mission}
	G.cash(pay, "mission pay")
	G.save.done[str(mission)] = true
	var bk := str(mission)
	if not G.save.best.has(bk) or float(G.save.best[bk]) > clock:
		G.save.best[bk] = clock
	G.write()
	toast("Mission complete.  %d arrests, %d down, %d:%02d" % [arrests, kills, int(clock) / 60, int(clock) % 60])
	G.set_music("music_menu", "-")
	await get_tree().create_timer(4.0).timeout
	if mode == "play" and over and G.player.alive:
		if menu == null:
			open_menu()
		menu.go("report")
func fail(why: String) -> void:
	if over:
		return
	over = true
	G.set_music("", "-")
	toast("Mission failed.  " + why)
	await get_tree().create_timer(5.0).timeout
	if mode == "play" and over:
		to_hub()
func player_down() -> void:
	G.say("v_disp_officerdown", true)
	G.ui("slow_in")
	for h in [G.player.L, G.player.R]:
		h.release()
	if G.player.car:
		G.player.car.leave()
	if mode == "play":
		fail("Officer down")
		return
	toast("You went down. Back on your feet in a second.")
	await get_tree().create_timer(3.0).timeout
	if mode in ["hub", "free"]:
		G.player.revive()
		G.player.teleport(G.world.spawn_at + Vector3.UP * 0.05, G.world.spawn_yaw)
func killed(n: NPC, h: Dictionary) -> void:
	if n.dummy:
		again.append([n, n.home, 9.0])
		return
	if n.team == "cop":
		men += 1
		toast("Officer down!")
		G.say("v_disp_officerdown")
		return
	if n.team != "crim":
		lost += 1
		toast("A civilian is dead.")
		G.cash(-200, "civilian killed")
		return
	kills += 1
	G.save.kills = int(G.save.kills) + 1
	if mode == "play":
		G.cash(int(n.K.cash))
		if randf() < 0.25:
			G.say("v_disp_down")
	if h.get("seg", 0) in [1, 2] and h.get("mine", false) and not h.get("melee", false):
		toast("Headshot")
func arrested(n: NPC) -> void:
	arrests += 1
	G.save.arrests = int(G.save.arrests) + 1
	if mode == "play":
		G.cash(int(n.K.cash) * 2, "arrest")
		G.say("v_disp_arrest") if randf() < 0.6 else G.play("v_officer_arrest_%d" % (randi() % 2), G.player.eye(), 1.0)
func rescued(_n: NPC) -> void:
	saved += 1
	G.cash(120, "hostage freed")
	if randf() < 0.8:
		G.say("v_disp_hostage")
func objective_item(it: Item) -> void:
	if not it.goal:
		return
	it.goal = false
	for g in goals:
		if g.t == "collect" and not g.done:
			g.have += 1
			toast("%d of %d %s" % [g.have, g.n, g.label])
	G.ui("cash")
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(it):
		it.let_go()
		it.queue_free()
func add_bomb(at: Vector3) -> void:
	var b := Node3D.new()
	G.world.add_child(b)
	b.global_position = at
	var P: Dictionary = G.models.pickups.BreachCharge
	var m := MT.inst(P.mesh)
	m.scale = Vector3.ONE * 1.5
	m.position.y = P.half.y * 1.5
	b.add_child(m)
	var l := Label3D.new()
	l.font_size = 60
	l.pixel_size = 0.0012
	l.modulate = Color(1, 0.2, 0.15)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 0.36
	b.add_child(l)
	b.set_meta("l", l)
	b.set_meta("k", 0.0)
	bombs.append(b)
func bomb_tick(b: Node3D, dt: float) -> void:
	var on := false
	for h in [G.player.L, G.player.R]:
		if h.closed and h.empty() and h.palm_goal().origin.distance_to(b.global_position + Vector3.UP * 0.1) < 0.33:
			on = true
			h.buzz(0.25, 0.02)
	var k: float = maxf(0.0, b.get_meta("k") + (dt if on else -dt))
	b.set_meta("k", k)
	var T := 0.0
	for g in goals:
		if g.t == "defuse":
			T = g.time
	var l: Label3D = b.get_meta("l")
	l.text = "Cutting %d%%" % int(k / 2.0 * 100) if on else "%d:%02d" % [int(T) / 60, int(T) % 60]
	if fmod(T, 1.0) < dt:
		G.play("beep", b.global_position, 0.5)
	if k >= 2.0:
		bombs.erase(b)
		b.queue_free()
		G.play("cuff", b.global_position, 1.2)
		for g in goals:
			if g.t == "defuse":
				g.have += 1
				toast("Charge %d of %d cut" % [g.have, g.n])
func start_chase() -> void:
	chase = G.world.spawn_car("Van", Vector3(20, 0.1, 97), PI)
	chase.wake()
	chase.driver = "ai"
	chase.hp = 900
	chase.route = LOOP.duplicate()
	chase.ri = 4
	for i in 2:
		G.world.spawn_car(["Police", "Police"][i], Vector3(-8.0 + i * 4.4, 0.05, 10.5), -PI / 2)
const LOOP := [Vector3(48, 0, 27), Vector3(56, 0, 38), Vector3(56, 0, 88), Vector3(48, 0, 98), Vector3(0, 0, 98), Vector3(-48, 0, 98), Vector3(-56, 0, 88), Vector3(-54.5, 0, 62), Vector3(-56, 0, 38), Vector3(-48, 0, 27), Vector3(0, 0, 26.5)]
func car_down(c: Car, _who) -> void:
	if c == chase and heli:
		truck_down(c)
	elif c == chase:
		toast("Van stopped")
		for i in 2:
			var n: NPC = G.world.spawn_npc(["gunman", "thug"][i], G.world.near_spot(c.global_position + Vector3(3, 0, 2 - i * 4), 2.0))
			n.knock(Vector3(0, 3, 0), c.global_position, 2.5)

# ---- the helicopter job
var heli: Heli
var suspect: NPC
var tail_car: Car
var warned := false
# a long run of random turns round the blocks, on the right-hand side of the road
func city_route(at: Vector2i, d: Vector2i, n: int) -> Array:
	var X := [-90.0, 0.0, 90.0]
	var Z := [-70.0, 0.0, 70.0]
	var out := []
	for i in n:
		var to := at + d
		var a := Vector3(X[at.x], 0, Z[at.y])
		var b := Vector3(X[to.x], 0, Z[to.y])
		var f := (b - a).normalized()
		var r := Vector3(-f.z, 0, f.x) * 1.7
		out.append(a + f * 11.0 + r)
		out.append((a + b) * 0.5 + r)
		out.append(b - f * 11.0 + r)
		var opts := []
		for e in [d, d, Vector2i(-d.y, d.x), Vector2i(d.y, -d.x), Vector2i(-d.y, d.x), Vector2i(d.y, -d.x)]:
			var q: Vector2i = to + e
			if q.x >= 0 and q.x < 3 and q.y >= 0 and q.y < 3:
				opts.append(e)
		at = to
		d = opts.pick_random()
	return out
func start_heli() -> void:
	var W = G.world
	var P: Player = G.player
	suspect = null
	warned = false
	var way := city_route(Vector2i(2, 0), Vector2i(-1, 0), 90)
	chase = W.spawn_car("Pickup", (way[0] as Vector3) + Vector3(-14, 0.06, 0), PI)
	chase.stall = true
	chase.hp = 900.0
	chase.floor_hp = 400.0
	chase.route = way
	chase.ri = 1
	chase.driver = "ai"
	chase.seat_crew("Male_Adult_08" if G.people.has("Male_Adult_08") else Data.CAST.thug[0])
	chase.wake()
	tail_car = W.spawn_car("SedanBlack", (way[0] as Vector3) + Vector3(-1, 0.06, 0), PI)
	tail_car.route = way
	tail_car.ri = 1
	tail_car.driver = "ai"
	tail_car.pace = 14.0
	tail_car.seat_crew(Data.CAST.gunman[1])
	tail_car.wake()
	for q in [["gunman", Vector3(-1.05, 0.72, 0.30)], ["rifleman", Vector3(-1.95, 0.72, -0.30)]]:
		var n: NPC = W.spawn_npc(q[0], chase.to_global(q[1]), 0.0)
		n.ride = chase
		n.ride_at = q[1]
		n.state = "fight"
		n.cool = 5.0
	heli = Heli.new().setup()
	W.add_child(heli)
	heli.start(chase)
	heli.board(P)
	# Air One keeps a rifle by the door
	if not P.slots.any(func(s): return is_instance_valid(s.item) and s.item is Gun and Data.GUNS[s.item.id].auto):
		for s in P.slots:
			if s.t in ["back", "shoulder"] and not is_instance_valid(s.item):
				var it := Item.make("gun", "Rifle")
				W.add_child(it)
				P.stow(it, s)
				P.place_slots()
				break
	P.mags["Rifle"] = maxi(int(P.mags.get("Rifle", 0)), 8)
	get_tree().create_timer(1.5).timeout.connect(func(): G.say("v_pilot_start", true))
func tick_heli(g: Dictionary, dt: float) -> bool:
	if heli == null or chase == null:
		return true
	if heli.state == "follow":
		g.time -= dt
		if not warned and clock > 9.0:
			warned = true
			G.say("v_pilot_hits", true)
		if chase.hp <= chase.floor_hp + 1.0 or g.time <= 0.0:
			var gap := 1e9
			var at := Vector3(-45, 0.1, 35)
			for p in G.world.data.get("pads", []):
				var q := Vector3(p[0], p[1], p[2])
				if q.distance_to(heli.pos) < gap:
					gap = q.distance_to(heli.pos)
					at = q
			heli.bring_down(at)
			chase.pace = 12.5  # it is limping now
			G.say("v_pilot_down", true)
			toast("Good hits. Air One is putting you down.")
	return heli.state == "down"
func heli_landed() -> void:
	G.say("v_pilot_land", true)
	toast("A to hop out")
	chase.floor_hp = 0.0
	chase.hp = 330.0
func heli_left() -> void:
	toast("Take a cruiser and follow the light")
	for c in G.world.cars:
		if c.police:
			c.siren_on = true
			break
func truck_down(c: Car) -> void:
	G.say("v_pilot_foot", true)
	toast("The driver's running")
	var W = G.world
	if tail_car and is_instance_valid(tail_car) and not tail_car.dead and tail_car.global_position.distance_to(c.global_position) < 60.0:
		tail_car.driver = null
		tail_car.seat_crew("")
		var b: NPC = W.spawn_npc("gunman", W.near_spot(tail_car.to_global(Vector3(0.4, 0, -2.0)), 1.2), tail_car.global_rotation.y)
		b.state = "fight"
		b.last = G.player.feet()
	var at: Vector3 = W.near_spot(c.to_global(Vector3(0.4, 0, -2.0)), 1.2)
	suspect = W.spawn_npc("driver", at, c.global_rotation.y)
	suspect.see = 0.0
	suspect.last = G.player.feet()
	var sp: Array = W.data.spawn.criminal.map(func(s): return Vector3(s[0], s[1], s[2]))
	sp.sort_custom(func(a, b): return absf(a.distance_to(at) - 32.0) < absf(b.distance_to(at) - 32.0))  # far enough for a real foot chase
	suspect.state = "flee"
	suspect.go(W.near_spot(sp[0], 1.0), suspect.K.speed)
	# friends waiting where they run to
	for i in 3:
		W.spawn_npc(["thug", "gunman", "shotgunner"][i], W.near_spot(sp[(i + 1) % sp.size()], 1.5), randf() * TAU)

# ---- the yard
func owns(g: String) -> bool:
	return G.opts.unlock or g in G.save.own
func buy(g: String, price: int, l: String) -> void:
	if int(G.save.cash) >= price and not owns(g):
		G.save.own.append(g)
		G.cash(-price, l)
		G.write()
		restock()
		redraw()
func fit_gun(g: String, slot: String, v, price: int, l: String) -> void:
	var key := "%s:%s:%s" % [g, slot, v]
	if price > 0 and not G.opts.unlock and not key in G.save.own:
		if int(G.save.cash) < price:
			return
		G.save.own.append(key)
		G.cash(-price, l)
	if not G.save.fit.has(g):
		G.save.fit[g] = {}
	G.save.fit[g][slot] = v
	G.write()
	G.ui("rack", 0.5)
	refit(g)
	redraw()
# swap every gun of that kind you have for one with the new parts
func refit(g: String) -> void:
	for it in G.world.get_children():
		if it is Gun and it.id == g and not it.used and (it.home_slot != null or it.free_home or it.held()):
			it.redress()
	if piece and is_instance_valid(piece):
		piece.queue_free()
		piece = null
func rewear() -> void:
	if twin and is_instance_valid(twin):
		twin.wear(G.save.look)
# what you are working on turns next to the screen
var piece: Item
func tick_piece(dt: float) -> void:
	var at: Menu = null
	for p in [menu, console]:
		if p != null and is_instance_valid(p) and p.page == "armoury" and Data.GUNS.has(p.bench) and (p == menu or G.player.global_position.distance_to(p.global_position) < 6.5):
			at = p
			break
	if piece and (at == null or not is_instance_valid(piece) or piece.id != at.bench):
		if is_instance_valid(piece):
			piece.queue_free()
		piece = null
	if at == null:
		return
	if piece == null:
		piece = Item.make("gun", at.bench)
		add_child(piece)
		piece.freeze = true
		piece.collision_layer = 0
		piece.collision_mask = 0
		piece.set_meta("shown", true)
		piece.set_process(false)
		piece.set_physics_process(false)
	var big := 1.5 if at == menu else 2.2
	var o := at.to_global(Vector3(at.size_m.x * 0.5 + (0.42 if at == menu else 0.34), 0.05, 0.10))
	piece.global_transform = Transform3D(Basis(Vector3.UP, G.now * 0.7).scaled(Vector3.ONE * big), o) * Transform3D(Basis(), -Vector3(0.12, 0.02, 0))
func buy_armor() -> void:
	var p := 1500 * (int(G.save.armor) + 1)
	if int(G.save.cash) >= p and int(G.save.armor) < 3:
		G.save.armor = int(G.save.armor) + 1
		G.cash(-p, "vest upgrade")
		G.write()
		redraw()
func redraw() -> void:
	for m in [menu, console]:
		if m:
			m.draw()
func rack(k: String, id: String, t: Transform3D) -> void:
	racks.append({"k": k, "id": id, "t": t, "it": null, "w": 0.0})
func restock() -> void:
	if mode == "hub":
		racks = racks.filter(func(r): if r.it and is_instance_valid(r.it) and not r.it.used: r.it.queue_free(); return false)
		fill_racks()
func fill_racks() -> void:
	racks = []
	var x := 8.6
	var flat := Basis(Vector3(0, 1, 0), PI)
	var i := 0
	for g in ["Rifle", "Scar", "Ak", "Lmg", "Dmr", "Sniper", "Pump", "Auto12", "Smg", "Vector", "Shotgun"]:
		if owns(g):
			rack("gun", g, Transform3D(flat, Vector3(9.35 + (i % 4) * 1.32, 2.28 - (i / 4) * 0.42, -21.24)))
			i += 1
	i = 0
	for g in ["Handgun", "Colt", "Revolver", "Eagle", "Tec9", "Taser"]:
		if owns(g):
			rack("gun", g, Transform3D(flat, Vector3(14.35 + (i % 2) * 0.62, 2.10 - (i / 2) * 0.42, -21.24)))
			i += 1
	x = 15.9
	for g in ["Baton", "Bat", "Crowbar", "Knife"]:
		if owns(g):
			rack("melee", g, Transform3D(Basis() if g != "Baton" else Basis(Vector3(0, 0, 1), PI / 2), Vector3(x, 1.45 if g != "Knife" else 1.7, -21.22)))
		x += 0.75
	x = 8.7
	for g in ["FragGrenade", "FragGrenade", "Flashbang", "Flashbang", "SmokeGrenade", "Molotov"]:
		rack("nade", g, Transform3D(Basis(), Vector3(x, 0.92, -18.05)))
		x += 0.42
	x = 12.5
	for g in ["Medkit", "Medkit", "BodyArmor", "Adrenaline"]:
		rack("pickup", g, Transform3D(Basis(), Vector3(x, 0.92, -18.05)))
		x += 0.62
	x = 16.3
	for g in ["AmmoBox", "RiotShield", "GasCan"]:
		rack("nade" if g == "GasCan" else "pickup", g, Transform3D(Basis(), Vector3(x, 0.92, -18.05)))
		x += 0.75
	for j in 4:
		if owns(["Handgun", "Smg", "Rifle", "Revolver"][j]):
			rack("gun", ["Handgun", "Smg", "Rifle", "Revolver"][j], Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3(0, 1, 0), PI), Vector3(-9.05, 1.03, -9.6 - j * 3.0)))
func rack_tick(dt: float) -> void:
	for a in again.duplicate():  # knocked-out dummies come back
		a[2] -= dt
		if a[2] <= 0.0:
			again.erase(a)
			if is_instance_valid(a[0]):
				G.world.remove_npc(a[0])
			dummy(a[1])
	for r in racks:
		if r.it == null or not is_instance_valid(r.it) or r.it.used:
			r.w -= dt
			if r.w <= 0.0:
				r.w = 5.0
				var it := Item.make(r.k, r.id)
				G.world.add_child(it)
				it.global_transform = r.t if r.k in ["gun", "melee"] else Transform3D(r.t.basis, r.t.origin + Vector3.UP * it.half.y)
				it.freeze = true
				it.free_home = true
				it.home = it.global_transform
				r.it = it
				return
func dummy(at: Vector3) -> void:
	var n: NPC = G.world.spawn_npc("bruiser", at, 0.0)
	n.dummy = true
	n.arm("")
	n.hp = 170
	n.max_hp = 170
	n.K = n.K.duplicate()
	n.K.cash = 0
func build_hub() -> void:
	var W = G.world
	console = Menu.new().open_up()
	W.add_child(console)
	console.global_position = Vector3(0, 1.78, -14.68)
	console.scale = Vector3.ONE * 1.75
	fill_racks()
	for i in 12:
		var t := Target.new().setup("mover" if i in [5, 9, 10] else "plate")
		W.add_child(t)
		t.global_position = Vector3(-15.0 - (i % 6) * 3.4, 0.0, -8.6 - (i * 5 % 12) * 1.08)
		t.x0 = t.position
		W.targets.append(t)
	board = Label3D.new()
	board.font = load("res://font/ui_bold.ttf")
	board.font_size = 90
	board.pixel_size = 0.003
	board.position = Vector3(-8.35, 2.75, -14.5)
	board.rotation.y = PI / 2
	board.text = "RANGE  0"
	board.modulate = Color(1, 0.8, 0.35)
	W.add_child(board)
	for a in [["ARMOURY", Vector3(13.7, 2.95, -21.2), 0.0], ["GYM", Vector3(13.6, 2.8, -1.0), PI]]:
		var l := Label3D.new()
		l.font = board.font
		l.font_size = 80
		l.pixel_size = 0.0032
		l.text = a[0]
		l.position = a[1]
		l.rotation.y = a[2]
		l.double_sided = false
		l.modulate = Color(0.75, 0.87, 1)
		W.add_child(l)
	for p in [Vector3(11, 0.06, -5), Vector3(13.6, 0.06, -4), Vector3(16.2, 0.06, -5.4)]:
		dummy(p)
	for i in 4:
		W.spawn_car(["Police", "Pickup", "SedanBlack", "Swat"][i], Vector3(-12.9 + i * 4.4, 0.02, 11.0), -PI / 2)
	W.spawn_car("Police", Vector3(9.5, 0.02, 11.0), -PI / 2)
	W.spawn_car("SedanSilver", Vector3(2, 0.02, 24.0), PI)
	W.spawn_car("SedanRed", Vector3(9, 0.02, 24.0), PI)
	W.spawn_car("Ambulance", Vector3(16.5, 0.02, 11.0), -PI / 2)
	W.star.set_point_disabled(0, false)
	for i in 9:
		var it := Item.make("pickup", ["MoneyBag", "Toolbox", "DonutBox", "GasCan", "Laptop", "GoldBar", "Coffee", "EnergyDrink", "RiotShield"][i]) if i != 3 else Item.make("nade", "GasCan")
		W.add_child(it)
		it.global_position = Vector3(19.4, 1.0 + it.half.y, -13.4 - i * 0.85)
func target_hit(_t: Target) -> void:
	var n := G.now
	combo = combo + 1 if n - last_hit < 2.0 else 1
	last_hit = n
	score += 10 * mini(combo, 5)
	if board:
		board.text = "RANGE  %d%s" % [score, "   x%d" % mini(combo, 5) if combo > 1 else ""]
	event("shot")

# ---- first-time tour with the trainer's voice
func calibrated() -> void:
	G.save.first = false
	G.write()
	console_page("missions")
	if menu:
		menu.go("missions")
	if tour > 0 and tour < 3:
		tour = 3
		tour_t = 0.0
		G.say("v_coach_fits", true)
	else:
		toast("Calibration saved")
func console_page(p: String) -> void:
	if console:
		console.go(p)
func event(e: String) -> void:
	match [tour, e]:
		[4, "drew"]:
			tour = 5
			tour_t = 0.6
		[6, "racked"]:
			tour = 7
			tour_t = 0.2
	if e in ["racked", "loaded"]:
		G.ui("ui_ok", 0.35)
func tick_tour(dt: float) -> void:
	tour_t -= dt
	if tour_t > 0 or tour == 0:
		return
	match tour:
		1:
			G.say("v_coach_welcome", true)
			toast("Walk up to the screen and calibrate")
			tour = 2
			tour_t = 1e9
		3:
			if not G.voice.playing:
				tour = 4
				G.say("v_coach_grab", true)
				toast("Reach to your right hip and hold grip")
				tour_t = 1e9
		5:
			if not G.voice.playing:
				tour = 6
				G.say("v_coach_reload", true)
				toast("A drops the mag. Grab a new one off the front of your belt, push it in, pull the slide back.")
				tour_t = 1e9
		7:
			if not G.voice.playing:
				tour = 0
				intro = false
				G.say("v_coach_go", true)
				toast("Yard's yours. The big screen starts missions.")

# ---- sandbox
func spawn_front(k: String, id: String) -> void:
	var P: Player = G.player
	var f := Basis(Vector3.UP, P.head_yaw()) * Vector3(0, 0, -1)
	var W = G.world
	var at := P.feet() + f * (1.1 if k in ["gun", "melee", "pickup"] else 3.2 if k == "npc" else 6.5)
	match k:
		"npc":
			var g: float = W.floor_at(at, P.feet().y)
			if g < -900:
				at = W.near_spot(P.feet() + f * 2, 2.0)
			else:
				at.y = g
		"car":
			var h: Dictionary = W.ray(at + Vector3.UP * 3, at + Vector3.DOWN * 4, 1)
			at.y = h.position.y + 0.1 if h else P.feet().y
			if not W.ray(P.eye(), P.eye() + f * 9.0, 1).is_empty():
				toast("Not enough room here. Go outside.")
				return
	match k:
		"npc":
			if id == "dummy":
				dummy(at)
			else:
				var n: NPC = W.spawn_npc(id, at, atan2(-f.x, -f.z))
				if n.team == "crim":
					n.state = "guard"
		"car":
			W.spawn_car(id, at, P.head_yaw()).wake()
		_:
			var kk := "nade" if Data.PICKUPS.get(id, {}).has("nade") or id == "GasCan" else k
			var it := Item.make(kk, id)
			W.add_child(it)
			it.global_position = P.eye() + f * 0.75 - Vector3.UP * 0.35
			it.linear_velocity = Vector3.UP * 0.5
	G.ui("ui_ok")
	if W.people.size() > 22:
		for n in W.people:
			if not n.alive:
				W.remove_npc(n)
				break
func clear_area() -> void:
	for n in G.world.people.duplicate():
		if not n.dummy:
			G.world.remove_npc(n)
	for it in G.world.get_children():
		if it is Item and not it.free_home and it.slot == null and not it.held() and it.kind != "prop":
			it.queue_free()
	G.fx.clear()
func slowmo(s: float) -> void:
	slow_left = s
	slow_on = true
	G.set_slow(0.35)
	G.ui("slow_in")
func toggle_slow() -> void:
	if slow_on:
		slow_on = false
		G.set_slow(1.0)
		G.ui("slow_out")
	else:
		if slow_e > 0.15:
			slow_on = true
			slow_left = 0
			G.set_slow(0.30)
			G.ui("slow_in")

# ---- menu, laser, wrist, messages
func toggle_menu() -> void:
	if menu:
		close_menu()
	else:
		if mode not in ["load", "setup"]:
			open_menu()
func open_menu() -> void:
	menu = Menu.new()
	menu.page = "sandbox" if mode == "free" else "report" if mode == "play" and over and report.size() else "missions"
	menu.cal = 0
	add_child(menu)
	menu.open_up()
	var P: Player = G.player
	var f := Basis(Vector3.UP, P.head_yaw()) * Vector3(0, 0, -1)
	menu.global_position = P.eye() + f * 1.25 - Vector3.UP * 0.12
	menu.look_at(menu.global_position + f, Vector3.UP)
	menu.rotate_object_local(Vector3.RIGHT, -0.08)
	menu.scale = Vector3.ONE * 0.85
	paused = true
	G.ui("ui_ok")
	if P.car:
		menu.reparent(P.car)
func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
		paused = false
		G.ui("ui_back", 0.6)
func tick_laser() -> void:
	var P: Player = G.player
	var pans := [menu] if menu else [console] if console and P.eye().distance_to(console.global_position) < 6.5 else []
	for i in 2:
		var h: Hand = [P.L, P.R][i]
		var L: Array = lasers[i]
		var got := false
		for p in pans:
			if not is_instance_valid(p) or not h.empty() and p == console:
				continue
			var g := h.palm_goal()
			var a: Array = p.aim(g.origin, -g.basis.z)
			if a.is_empty():
				continue
			var o: Hand = h.other
			if i == 0 and not p.aim(o.palm_goal().origin, -o.palm_goal().basis.z).is_empty() and o.empty() and h.trig < 0.5 and not L[2]:
				continue
			got = true
			var press: bool = h.trig > 0.6 or a[1] < 0.045
			if press and not L[2]:
				h.buzz(0.5, 0.03)
			p.move(a[0], press)
			L[2] = press
			if absf(h.stick.y) > 0.6:
				p.scroll(a[0], h.stick.y > 0)
			L[0].visible = true
			L[1].visible = true
			var e: Vector3 = g.origin - g.basis.z * a[1]
			L[0].global_transform = Transform3D(g.basis * Basis.from_scale(Vector3(1, 1, a[1])), (g.origin + e) * 0.5)
			L[1].global_position = e
			break
		if got != h.ui_on:
			h.ui_on = got
			if not got:
				L[0].visible = false
				L[1].visible = false
				L[2] = false
				for p in pans:
					if is_instance_valid(p) and not h.other.ui_on:
						p.off()
		if got and menu and i == 1:
			break
	for p in [menu, console]:
		if p != null and p.page == "calibrate" and p.cal < 3:
			measure(p)
# ---- measuring the player
func measure(p: Menu) -> void:
	var P: Player = G.player
	var both: bool = P.L.trig > 0.7 and P.R.trig > 0.7
	if G.now < float(p.get_meta("arm", 0.0)) or P.L.ui_on_button(p) or P.R.ui_on_button(p):
		return
	var l := P.L.grip_node.global_position
	var r := P.R.grip_node.global_position
	var floor_y := P.global_position.y
	match p.cal:
		0:
			var span := l.distance_to(r)
			var e: float = P.cam.position.y + float(G.opts.height)
			if not both or span < 0.9:
				return
			G.opts.eye = clampf(e, 1.25, 2.05) if e >= 1.25 else 1.66
			G.opts.span = span + 0.18
			var sc := float(G.opts.eye) / 1.66
			var palm := P.R.K.origin.length()
			G.opts.arm = snappedf(clampf((span * 0.5 / sc - 0.178) / (0.517 + palm), 0.82, 1.28), 0.01)
		1:
			var top: float = maxf(l.y, r.y) - floor_y
			if not both or top > float(G.opts.eye) * 0.72:
				return
			G.opts.hip = snappedf(clampf(((l.y + r.y) * 0.5 - floor_y + 0.04) / float(G.opts.eye), 0.44, 0.64), 0.005)
			G.opts.hip_w = snappedf(clampf(Vector2(l.x - r.x, l.z - r.z).length() * 0.5, 0.17, 0.30), 0.005)
		2:
			if P.R.trig < 0.7 or P.L.trig > 0.4:
				return
			var g := P.R.aim_node.global_basis.orthonormalized()
			var to: Vector3 = (p.dot_at() - r).normalized()
			var q := g.inverse() * to  # where the dot is, seen from the controller
			if q.z > -0.4:
				return
			G.opts.gun_yaw = clampi(int(round(rad_to_deg(atan2(q.x, -q.z)))), -30, 30)
			G.opts.gun_angle = clampi(int(round(rad_to_deg(asin(clampf(q.y, -1, 1))))), -45, 45)
	G.opts.fitted = true
	G.write()
	p.cal += 1
	p.set_meta("arm", G.now + 0.9)
	p.draw()
	G.ui("ui_ok")
	P.L.buzz(1, 0.1)
	P.R.buzz(1, 0.1)
# your double: copies you, so you can see whether the body fits
var twin: Body
func tick_twin() -> void:
	var at: Menu = null
	for p in [menu, console]:
		if p != null and is_instance_valid(p) and (p.page == "calibrate" or p.page == "armoury" and p.bench == "officer") and (p == menu or G.player.global_position.distance_to(p.global_position) < 6.5):
			at = p
			break
	if at == null:
		if twin:
			twin.queue_free()
			twin = null
		return
	var B: Body = G.player.body
	if twin == null or not is_instance_valid(twin):
		twin = Body.new().setup("officer", {"acc": 1 | 2 | 16}, false)
		twin.mask.w |= 2
		add_child(twin)
		twin.wear(G.save.look)
		twin.push()
	B.copy_pose(twin)
	var i: int = Body.ids["Head"]
	var hb: Basis = B.skel.global_basis.orthonormalized().inverse() * G.player.cam.global_basis.orthonormalized() * Basis(Vector3.UP, PI) * Body.rest["Head"].basis
	twin.skel.set_bone_pose_rotation(i, (twin.skel.get_bone_global_pose(twin.skel.get_bone_parent(i)).basis.orthonormalized().inverse() * hb).get_rotation_quaternion())
	var side := at.global_basis.x * (at.size_m.x * 0.5 + 0.55)
	var y := G.player.global_position.y
	var o := at.global_position + side + at.global_basis.z * 0.25
	twin.global_transform = Transform3D(Basis(Vector3.UP, G.player.torso).scaled(B.scale), Vector3(o.x, y, o.z))
func toast(t: String) -> void:
	if t == "":
		return
	if toast_q.size() < 4 and (toast_q.is_empty() or toast_q[-1] != t) and not (toast_l.text == t and toast_t > 0):
		toast_q.append(t)
func hint(k: String, t: String) -> void:
	if k in G.save.seen:
		return
	G.save.seen.append(k)
	toast(t)
func make_wrist() -> void:
	wrist = Panel3D.new().setup(Vector2i(480, 300), Vector2(0.12, 0.075))
	add_child(wrist)
	wrist.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var R := wrist.root
	var bg := ColorRect.new()
	bg.color = Panel3D.BG
	bg.size = Vector2(480, 300)
	R.add_child(bg)
	for d in [["hp", 14, Color(0.93, 0.27, 0.26)], ["ar", 62, Panel3D.BLUE]]:
		var b := ColorRect.new()
		b.color = Panel3D.CARD
		b.position = Vector2(16, d[1])
		b.size = Vector2(300, 36)
		R.add_child(b)
		var f := ColorRect.new()
		f.color = d[2]
		f.position = Vector2(16, d[1])
		f.size = Vector2(300, 36)
		R.add_child(f)
		wl[d[0]] = f
		var n := Panel3D.label("", 26, Panel3D.TXT, true)
		n.position = Vector2(26, d[1] + 1)
		R.add_child(n)
		wl[d[0] + "t"] = n
	wl.mag = Panel3D.label("", 50, Panel3D.GOLD, true)
	wl.mag.position = Vector2(336, 8)
	R.add_child(wl.mag)
	wl.magt = Panel3D.label("spare mags", 20, Panel3D.DIM)
	wl.magt.position = Vector2(336, 68)
	R.add_child(wl.magt)
	wl.o = Panel3D.label("", 27, Panel3D.TXT)
	wl.o.position = Vector2(16, 112)
	wl.o.size = Vector2(450, 180)
	wl.o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	R.add_child(wl.o)
func tick_wrist(dt: float) -> void:
	var P: Player = G.player
	var b: Transform3D = P.body.bone("LeftForeArm")
	var h: Transform3D = P.body.bone("LeftHand")
	var ax: Vector3 = (h.origin - b.origin).normalized()
	var pg := P.L.palm_now()
	var out := (-pg.basis.x - ax * (-pg.basis.x).dot(ax)).normalized()
	var x := ax
	var z := out
	var y := z.cross(x)
	wrist.global_transform = Transform3D(Basis(x, y, z), h.origin - ax * 0.075 + out * 0.047)
	if x.dot(P.cam.global_basis.x) < 0.0:
		wrist.global_basis = Basis(-x, -y, z)
	wrist.visible = P.car == null
	wrist_t -= dt
	if wrist_t > 0:
		return
	wrist_t = 0.25
	var g := P.last_gun
	for hh in [P.L, P.R]:
		if hh.item is Gun:
			g = hh.item.id
	var o := ""
	if mode == "play":
		for q in goals:
			o += ("✓ " if q.done else "") + goal_text(q) + (("  %d/%d" % [q.have, q.n]) if q.t in ["rescue", "defuse", "collect"] else ("  (%d left)" % hostiles().size()) if q.t == "clear" and not q.done else "") + (("  %d:%02d" % [int(q.time) / 60, int(q.time) % 60]) if q.t in ["hold", "defuse"] and not q.done else "") + "\n"
	elif mode == "hub":
		o = "Precinct 17 yard\nMenu button opens the menu anywhere"
	elif mode == "free":
		o = "Sandbox\n%s" % Data.MAPS.get(G.world.name_, {"title": ""}).title
	var v := [int(ceil(P.hp)), int(ceil(P.armor)), "∞" if P.endless else str(P.mags.get(g, 0)), o]
	if wl.get("v") == v:
		return
	wl.v = v
	wl.hp.size.x = 300.0 * P.hp / 100.0
	wl.hpt.text = "%d" % v[0]
	wl.ar.size.x = 300.0 * P.armor / P.max_armor()
	wl.art.text = "Vest %d" % v[1]
	wl.mag.text = v[2]
	wl.magt.text = "shells" if Data.shells(g) else "loaders" if g == "Revolver" else "spare mags"
	wl.o.text = o
	wrist.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func _physics_process(dt: float) -> void:
	if mode == "play" and not paused:
		tick_mission(dt)
	elif mode == "hub":
		rack_tick(dt)
func _process(dt: float) -> void:
	var P: Player = G.player
	if P == null:
		return
	var rt := dt / G.slow
	tick_laser()
	tick_twin()
	tick_piece(dt)
	tick_wrist(rt)
	tick_tour(rt)
	toast_t -= rt
	if toast_t <= 0:
		if toast_q.size():
			toast_l.text = toast_q.pop_front()
			toast_t = 1.8 + toast_l.text.length() * 0.045
		else:
			toast_l.text = ""
	var f := -P.cam.global_basis.z
	var want := P.eye() + f * 1.3 - P.cam.global_basis.y * 0.44
	toast_l.global_position = want if toast_l.global_position.distance_to(want) > 1.2 else toast_l.global_position.lerp(want, 1.0 - exp(-6.0 * rt))
	toast_l.modulate.a = clampf(toast_t * 3.0, 0, 1)
	toast_l.outline_modulate.a = toast_l.modulate.a
	if slow_on:
		if slow_left > 0:
			slow_left -= rt
			if slow_left <= 0:
				toggle_slow()
		else:
			slow_e -= rt * 0.16
			if slow_e <= 0:
				slow_e = 0
				toggle_slow()
	else:
		slow_e = minf(1.0, slow_e + rt * 0.12)
	autosave += rt
	if autosave > 45.0:
		autosave = 0
		remember()
		G.write()
