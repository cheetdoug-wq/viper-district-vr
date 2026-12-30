extends Node
# A shift on the street: traffic, people walking about, pulling cars over, calls on the radio, the cells and your rank.
const MT := preload("res://scripts/paint.gd")
const Gear := preload("res://scripts/gear.gd")
# name, points, cash, gun, something to wear or drive, what the list says
const RANKS := [
	["Rookie", 0, 0, "", "", ""],
	["Officer", 120, 400, "Beretta", "sleeve:FLAG", "Beretta M9, flag badge"],
	["Senior officer", 320, 700, "Pump", "ride:Classic", "Pump shotgun, classic car"],
	["Corporal", 650, 1000, "Ump", "sleeve:WING", "UMP .45, wings badge"],
	["Sergeant", 1100, 1500, "Rifle", "sleeve:STAR", "Patrol carbine, star badge"],
	["Lieutenant", 1700, 2200, "Hk416", "ride:Saloon", "HK416, unmarked saloon"],
	["Captain", 2500, 3000, "Scar", "ride:Muscle", "SCAR, muscle car"],
	["Chief", 3600, 6000, "GoldAk", "ride:Skyline", "Golden AK, street racer"]]
const MEN := ["James", "Marcus", "Tony", "Luis", "Derek", "Sam", "Victor", "Owen", "Ray", "Carl", "Dante", "Nate", "Felix", "Hank", "Omar", "Greg"]
const LADIES := ["Maria", "Tina", "Rosa", "Kelly", "Nadia", "June", "Paula", "Dana", "Iris", "Carla", "Amber", "Lena", "Gwen", "Sofia", "Ruth", "Tasha"]
const LAST := ["Hale", "Ortiz", "Brandt", "Cole", "Mendez", "Pryce", "Doyle", "Reyes", "Novak", "Banks", "Fuller", "Quinn", "Sato", "Walsh", "Kerr", "Dixon", "Lowe", "Vance", "Moreno", "Abbott"]
const WHY := ["Speeding", "Ran a red light", "Broken tail light", "No seat belt", "On the phone", "Expired plates", "Drifting over the line"]
const STASH := {"gun": "a loaded pistol", "drugs": "a bag of pills", "cash": "a bag of stolen cash"}
const TRAFFIC := ["SedanSilver", "SedanGreen", "SedanBlack", "Wagon", "Taxi", "Luxury", "Import", "Saloon", "SedanRed", "Pickup", "Coupe", "Muscle", "Classic"]
static func rank(xp: int) -> int:
	var i := 0
	while i + 1 < RANKS.size() and xp >= int(RANKS[i + 1][1]):
		i += 1
	return i

var game
var W
var t := 0.0
var slow_t := 0.0
var cars: Array = []
var peds: Array = []
var ours: Array = []  # everybody this shift brought in who is not just walking by
var wrecks: Array = []  # cars nobody needs any more
var file := {}  # person or car -> what there is to know about them
var S := {}  # the stop you are on
var call := {}
var call_wait := 40.0
var last_call := ""
var cells: Array = []
var seats: Array = []  # [person, car, side]
var pad: Panel3D
var pad_for = null
var feel := {}  # searching: who or what, how long
var mine: Car
var spot_t := 0.0
var later: Array = []  # [when, what]
var loud: Array = []  # everybody makes room for these
var beat := {"arrests": 0, "booked": 0, "stops": 0, "calls": 0, "xp": 0}

# ---- setting out
func begin() -> void:
	game = G.game
	W = G.world
	G.save.patrol.shifts = int(G.save.patrol.shifts) + 1
	# faces for everybody who will walk or drive past, fetched while the picture is still black
	var c: Array = Data.CAST.civ.filter(func(w): return not w in ["Medical_Female_02"])
	c.shuffle()
	NPC.deck["civ"] = c.slice(0, 9)
	for who in NPC.deck.civ:
		for s in ["_c", "_n", "_h"]:
			game.shelf.append(MT.tex("P_" + who + s))
		await get_tree().process_frame
	for s in ["radio0", "cuff", "siren", "bell", "drop"]:
		G.stream(s)
	for s in ["what", "here", "ticket", "thanks", "angry", "no"]:
		for m in ["v_drvm_", "v_drvf_"]:
			G.stream(m + s + "_0")
	build_cells()
	await get_tree().process_frame
	pad = Panel3D.new().setup(Vector2i(760, 560), Vector2(0.60, 0.442))
	W.add_child(pad)
	pad.visible = false
	var P: Player = G.player
	var L: Array = W.cars.filter(func(q): return q.police)
	L.sort_custom(func(a, b): return a.global_position.distance_to(W.spawn_at) < b.global_position.distance_to(W.spawn_at))
	mine = L[0]
	var at: Vector3 = W.near_spot(mine.to_global(Vector3(0.4, 0, -2.6)), 0.6)
	P.teleport(at + Vector3.UP * 0.05, atan2(at.x - mine.global_position.x, at.z - mine.global_position.z))
	for i in 6:
		add_car(true)
		await get_tree().process_frame
	for i in 6:
		add_ped(12.0)
		await get_tree().process_frame
	radio("Shift's on, %s. Cruiser's right there." % RANKS[rank(int(G.save.patrol.xp))][0].to_lower())
	game.hint("patrol1", "Drive around and wait for the radio, or pull somebody over: get behind a car and hit the siren.")
	G.set_music("", "-")
func finish() -> void:
	for s in seats:
		drop_body(s[0])
	seats.clear()
	set_process(false)
	queue_free()
func radio(tx: String) -> void:
	G.ui("radio0", 0.5)
	game.toast("Dispatch: " + tx)

# ---- the traffic
func add_car(first := false) -> void:
	var P: Vector3 = G.player.global_position
	for i in 14:
		var a := Vector2i(randi() % 3, randi() % 3)
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].pick_random()
		var b := a + d
		if b.x < 0 or b.x > 2 or b.y < 0 or b.y > 2:
			continue
		var k := randf_range(0.1, 0.8)
		var f := (Car.corner(b) - Car.corner(a)).normalized()
		var p := Car.corner(a).lerp(Car.corner(b), k)
		if p.distance_to(P) < (24.0 if first else 65.0) or not first and p.distance_to(P) < 95.0 and G.player.cam.is_position_in_frustum(p + Vector3.UP):
			continue
		if W.cars.any(func(c): return c.global_position.distance_to(p + Vector3(-f.z, 0, f.x) * 1.7) < 9.0):
			continue
		var kind: String = TRAFFIC.pick_random()
		var c: Car = W.spawn_car(kind, p, 0.0)
		if kind != "Taxi":
			c.respray(randi() % Data.CARPAINT.size())
		c.cruise = randf_range(7.5, 11.0)
		c.start_roam(a, b, k)
		cars.append(c)
		var q := person("")
		q.car = c
		if randf() < 0.07:
			q.stolen = true
			q.bad = true
		if q.why == "Speeding":
			c.cruise = 12.5
		file[c] = q
		return
func person(who: String) -> Dictionary:
	if who == "":
		who = NPC.deck.civ.pick_random()
	var lady := "Female" in who
	var r := randf()
	var q := {"who": who, "lady": lady, "name": "%s %s" % [(LADIES if lady else MEN).pick_random(), LAST.pick_random()], "born": randi_range(1966, 2006), "licence": "valid" if r < 0.74 else "expired" if r < 0.86 else "suspended" if r < 0.91 else "warrant", "stash": "", "stolen": false, "car": null, "npc": null, "why": WHY.pick_random() if randf() < 0.75 else "", "known": false, "asked": false, "found": "", "looked": false, "frisked": false, "bad": false, "plan": ""}
	var s := randf()
	q.stash = "drugs" if s < 0.10 else "gun" if s < 0.17 else "cash" if s < 0.21 else ""
	q.bad = q.licence == "warrant" or q.stash != ""
	return q
# what they have in mind when you turn up
func plan(q: Dictionary) -> String:
	var k: float = [0.8, 1.0, 1.25][clampi(int(G.opts.diff), 0, 2)]
	var r := randf() / k
	if not q.bad:
		return "run" if r < 0.02 else ""
	return "drive" if r < 0.24 and q.car else "shoot" if r < 0.42 else "run" if r < 0.62 else ""
func why_hold(q: Dictionary) -> String:
	if q.known and q.licence == "warrant":
		return "Wanted: there's a warrant out"
	if q.known and q.stolen:
		return "The car is stolen"
	if q.found != "":
		return "Had %s" % STASH[q.found]
	return ""

# ---- people on the pavement
func add_ped(near := 30.0) -> void:
	var P: Vector3 = G.player.global_position
	for i in 24:
		var c: Vector3 = W.cells[randi() % W.cells.size()]
		var d := c.distance_to(P)
		if c.y < 0.10 or c.y > 0.3 or d < near or d > 70.0:
			continue
		if near > 20.0 and d < 45.0 and W.clear(G.player.eye(), c + Vector3.UP * 1.4):
			continue
		var n: NPC = W.spawn_npc("civ", c, randf() * TAU)
		n.state = "calm"
		peds.append(n)
		file[n] = person(str(n.body.look.who))
		file[n].npc = n
		file[n].why = ""
		return
# they touched somebody on the street, or somebody who just got out of a car
func touch(n: NPC, h: Hand) -> void:
	if not file.has(n):
		return
	if S.get("npc") != n:
		if S.size() and S.stage != "" and is_instance_valid(S.get("car")):
			return
		stop(null, n)
	if S.stage == "out" and not S.q.frisked:
		feel = {"n": n, "h": h, "t": 0.0, "at": 0.0}
func stop(c: Car, n: NPC) -> void:
	S = {"car": c, "npc": n, "q": file[c] if c else file[n], "stage": "" if c else "out", "t": 0.0, "near": false}
	S.q.plan = plan(S.q)
	S.t0 = t
	beat.stops += 1
	G.save.patrol.stops = int(G.save.patrol.stops) + 1
	if n:
		n.talk = true
		n.path = []
		speak("what")
		show_pad()

# ---- pulling somebody over
func tick_siren(dt: float) -> void:
	var c = G.player.car
	if not (c is Car) or not c.police or not c.siren_on or game.chase and is_instance_valid(game.chase) and not game.chase.dead:
		spot_t = 0.0
		return
	if S.size() and S.stage in ["", "stopping"] and is_instance_valid(S.car):
		return
	var best: Car = null
	var bd := 26.0
	for o in cars:
		if not is_instance_valid(o) or not o.roam or o.parked or o.halt:
			continue
		var q: Vector3 = c.to_local(o.global_position)
		if q.x > 2.0 and q.x < bd and absf(q.z) < 2.6 + q.x * 0.12 and o.global_basis.x.dot(c.global_basis.x) > 0.5:
			bd = q.x
			best = o
	spot_t = spot_t + dt if best else 0.0
	if best and spot_t > 0.9:
		spot_t = 0.0
		done_stop()
		pull_over(best)
func pull_over(c: Car) -> void:
	stop(c, null)
	S.stage = "stopping"
	var q: Dictionary = S.q
	game.toast("%s: %s" % [Data.CARS[c.kind], q.why if q.why != "" else "pulling over"])
	if q.plan == "drive":
		S = {}
		radio("They're running! Stop that %s." % Data.CARS[c.kind].to_lower())
		bolt(c)
		return
	c.halt = true
# puts its foot down: a real car from here on, and you know how to stop those
func bolt(c: Car) -> void:
	c.break_loose()
	cars.erase(c)
	var on := c.street_now()
	var way: Array = game.city_route(on[0], on[1] - on[0], 90)
	c.route = way
	c.ri = 1
	while c.ri < 3 and c.to_local(way[c.ri]).x < 6.0:
		c.ri += 1
	c.driver = "ai"
	c.stall = true
	c.band = true
	c.pace = 16.0
	c.pits = 1
	c.full = c.hp
	c.floor_hp = 60.0
	if c.crew == null:
		c.seat_crew(file[c].who)
	game.chase = c
	c.set_meta("since", t)
	if call.is_empty():
		call = {"t": "run", "who": [], "car": c, "at": c.global_position, "title": "Car chase", "left": 300.0, "xp": 45, "cash": 250, "seen": true}
	else:
		call.car = c
	game.hint("pit", "PIT: bring your nose up beside their back wheel, match their speed and steer into them.")
	game.road_unit(c)
# somebody hit a car in the traffic, or put a bullet in it
func bumped(c: Car, by: Car) -> void:
	if not c.roam:
		return
	var had: bool = S.size() and S.car == c
	var out_: bool = had and S.stage == "out"
	c.break_loose()
	cars.erase(c)
	c.driver = null
	wrecks.append(c)
	if had and not out_ and by == null and S.q.bad:
		S = {}
		bolt(c)
		return
	if by and by.driver is Player:
		game.toast("You hit the %s" % Data.CARS[c.kind].to_lower())
		if not had:
			points(-5, "")
			G.cash(-60, "damage")
	if not out_:
		var q: Dictionary = file.get(c, person(""))
		var w = weakref(c)
		later.append([t + 2.5, func():
			var o: Car = w.get_ref()
			if o and not o.dead and o.driver == null and W.people.size() < 15:
				var n := get_out(o, q)
				if n:
					n.talk = false
					n.scared(G.player.feet())
					peds.append(n)])
	if had and not out_:
		S = {}
		pad.visible = false
func car_down(c: Car) -> void:
	for s in seats.duplicate():
		if s[1] == c:
			unseat(s[0], null)
			s[0].state = "cuffed"
	if game.chase == c or call.get("car") == c:
		points(30, "")
		G.cash(200, "car stopped")
		game.toast("Stopped. The driver's bailing out")
		if game.chase == c:
			game.chase = null
		var q: Dictionary = file.get(c, person(NPC.deck.driver.pick_random()))
		var n := get_out(c, q)
		if n:
			ours.append(n)
			if call.size():
				call.who.append(n)
				call.car = null
			q.known = true
			q.licence = "warrant" if not q.stolen and q.stash == "" else q.licence
			var r := randf()
			n.turn_bad("Handgun" if r < 0.3 else "", "run" if r > 0.3 else "fight")
			if r > 0.72:
				n.give_up()
	if not c in wrecks:
		wrecks.append(c)
# the driver opens the door and stands next to the car
func get_out(c: Car, q: Dictionary) -> NPC:
	c.seat_crew("")
	if c.driver is String:
		c.driver = null
	c.door_t = 1.6
	var at: Vector3 = c.to_global(Vector3(c.seat_at.x, 0.2, c.lo.z - 0.65))
	var i: int = W.cell(at, at.y, 1.0)
	at = W.cells[i] if i >= 0 else W.near_spot(at, 0.8)
	var keep: Array = NPC.deck.civ
	NPC.deck.civ = [q.who]
	var n: NPC = W.spawn_npc("civ", at, c.global_rotation.y - PI / 2 + PI)
	NPC.deck.civ = keep
	n.state = "calm"
	n.talk = true
	q.npc = n
	file[n] = q
	return n
func speak(w: String) -> void:
	var q: Dictionary = S.get("q", {})
	if q.is_empty():
		return
	var at: Vector3 = q.npc.eye() if is_instance_valid(q.npc) else S.car.to_global(S.car.seat_at) if is_instance_valid(S.get("car")) else G.player.eye()
	G.play("v_drv%s_%s_0" % ["f" if q.lady else "m", w], at, 1.1, 0.94 + (hash(q.name) % 13) * 0.01, 5.0)
func tick_stop(dt: float) -> void:
	if S.is_empty():
		return
	var c = S.car
	var n = S.npc
	if c != null and not is_instance_valid(c) or n != null and (not is_instance_valid(n) or not n.alive):
		done_stop()
		return
	S.t += dt
	var P: Player = G.player
	var at: Vector3 = n.global_position if n else c.to_global(Vector3(c.seat_at.x, 0, c.lo.z))
	var d := P.feet().distance_to(at)
	match S.stage:
		"stopping":
			if c.parked:
				S.stage = "window"
				S.t = 0.0
				game.hint("stop1", "They've pulled over. Get out (A) and walk up to the driver's window.")
			elif S.t > 40.0:
				done_stop()
		"window":
			if d < 2.3 and P.car == null:
				if not S.near:
					S.near = true
					speak("what")
					S.t = 0.0
				if S.q.plan == "run" and not S.has("bail") and S.t > 1.2:
					S.bail = true
					speak("no")
					hop(c, "run")
					return
				if not S.has("card") and S.t > 1.9:
					S.card = true
					speak("here")
					show_pad()
			elif d > 60.0 and S.t > 25.0:
				let_go(true)
				return
		"out":
			if n and n.state != "calm":
				if n.state == "cuffed" and pad_for != "cuffed":
					show_pad()
			elif n and d > 14.0 and P.car == null and S.t > 20.0 or d > 45.0:
				let_go(true)
				return
	if S.has("ask"):  # dispatch looks the name up
		S.ask -= dt
		if S.ask <= 0.0:
			S.erase("ask")
			var q: Dictionary = S.q
			q.known = true
			radio("%s. %s" % [q.name, "The car is reported stolen!" if q.stolen else {"valid": "Clean. Nothing on file.", "expired": "Licence has run out.", "suspended": "Suspended licence. They shouldn't be driving.", "warrant": "There's a warrant out. Bring them in!"}[q.licence]])
			show_pad()
			if q.stolen or q.licence == "warrant":
				S.nerve = randf_range(2.0, 5.0)
	if S.has("nerve") and S.q.plan in ["shoot", "run"]:
		S.nerve -= dt
		if S.nerve <= 0.0:
			S.erase("nerve")
			snap_()
	if pad.visible and d > 6.5:
		pad.visible = false
	elif not pad.visible and d < 3.2 and P.car == null and (S.has("card") or S.stage == "out") and not (n and n.state in ["led", "seated", "jailed"]):
		show_pad()
# the driver jumps out and goes for it
func hop(c: Car, what: String) -> void:
	var q: Dictionary = S.q
	var n := get_out(c, q)
	if n == null:
		return
	S.npc = n
	S.stage = "out"
	turn(n, what)
func turn(n: NPC, what: String) -> void:
	q_bad(n)
	pad.visible = false
	n.turn_bad(["Handgun", "Revolver", "Knife"].pick_random() if what == "shoot" else "", "run" if what == "run" else "fight")
	ours.append(n)
	peds.erase(n)
	if call.is_empty():
		call = {"t": "turn", "who": [n], "car": null, "at": n.global_position, "title": "Suspect running" if what == "run" else "Armed suspect", "left": 200.0, "xp": 20, "cash": 120, "seen": true}
	else:
		call.who.append(n)
	radio("Suspect's running!" if what == "run" else "Gun! Backup's too far out, you're on your own!")
	W.noise(n.global_position, 18.0) if what == "shoot" else null
func q_bad(n: NPC) -> void:
	if file.has(n):
		file[n].bad = true
		file[n].known = true
		if file[n].licence != "warrant" and file[n].stash == "" and not file[n].stolen:
			file[n].licence = "warrant"
func snap_() -> void:
	speak("no")
	var what: String = S.q.plan
	S.q.plan = ""
	if S.npc:
		if S.npc.state == "calm":
			turn(S.npc, what)
	elif is_instance_valid(S.car):
		hop(S.car, what)

# ---- what the buttons do
func ask_name() -> void:
	S.q.asked = true
	S.ask = 2.4
	G.ui("radio0", 0.5)
	show_pad()
func step_out() -> void:
	if S.stage != "window":
		return
	var c: Car = S.car
	if S.q.plan in ["shoot", "run"] and randf() < 0.6:
		snap_()
		return
	speak("angry" if randf() < 0.4 else "here" if randf() < 0.2 else "what")
	S.npc = get_out(c, S.q)
	S.stage = "out"
	S.t = 0.0
	show_pad()
	game.hint("search", "Search: hold your hand on them, or on the boot of the car, and keep grip squeezed.")
func ticket() -> void:
	var q: Dictionary = S.q
	speak("ticket")
	if q.why != "" or q.known and q.licence in ["expired", "suspended"]:
		points(12, "")
		G.cash(45, "ticket written")
	else:
		points(-6, "They did nothing wrong. That's a complaint")
	away()
func let_go(far := false) -> void:
	var q: Dictionary = S.q
	if why_hold(q) != "":
		points(-20, "You let a wanted suspect go")
	elif not far:
		speak("thanks")
		points(6 if q.why == "" else 3, "")
	away()
func hold_them() -> void:
	var q: Dictionary = S.q
	if why_hold(q) == "":
		speak("angry")
		points(-15, "No reason to hold them")
		if S.stage == "window":
			return
		away()
		return
	if S.stage == "window":
		step_out()
	var n = S.npc
	if n == null or not is_instance_valid(n) or n.state != "calm":
		return
	if q.plan in ["shoot", "run"] and randf() < 0.5:
		snap_()
		return
	speak("angry")
	n.team = "crim"
	n.talk = false
	n.voice = "nova" if q.lady else "callum"
	n.path = []
	n.K.cash = 90
	n.state = "surrender"
	ours.append(n)
	peds.erase(n)
	game.toast("Hands on them and hold grip to cuff")
	show_pad()
# back to what they were doing
func away() -> void:
	var c = S.get("car")
	var n = S.get("npc")
	var q: Dictionary = S.get("q", {})
	S = {}
	pad.visible = false
	feel = {}
	if n and is_instance_valid(n) and n.alive and n.state == "calm":
		n.talk = false
		if c and is_instance_valid(c) and c.roam:  # gets back in
			n.go(c.to_global(Vector3(c.seat_at.x, 0, c.lo.z - 0.5)), 1.5)
			var a = weakref(n)
			var b = weakref(c)
			later.append([t + 1.6, func():
				var m: NPC = a.get_ref()
				var o: Car = b.get_ref()
				if m and o and o.roam and m.state == "calm" and m.alive:
					file.erase(m)
					q.npc = null
					W.remove_npc(m)
					o.seat_crew(q.who)
					o.driver = "civ"
					o.door_t = 1.0
					roll(o)
				elif o and o.roam:  # nobody left to drive it
					cars.erase(o)
					o.roam = false
					o.driver = null
					wrecks.append(o)])
			return
		if not n in peds:
			peds.append(n)
	elif c and is_instance_valid(c) and c.roam:
		if c.crew == null and q.get("npc") != null:  # nobody left to drive it
			cars.erase(c)
			c.roam = false
			c.driver = null
			wrecks.append(c)
		else:
			roll(c)
func roll(c: Car) -> void:
	c.parked = false
	c.halt = false
	c.over_to = 0.0
	c.wait_t = 0.0
func done_stop() -> void:
	if S.size():
		away()

# ---- the notepad
func show_pad() -> void:
	var P: Player = G.player
	if S.is_empty():
		pad.visible = false
		return
	var held: bool = S.npc and is_instance_valid(S.npc) and S.npc.state in ["cuffed", "led"]
	pad_for = "cuffed" if held else S.stage
	var at := P.eye() + Basis(Vector3.UP, P.head_yaw()) * Vector3(-0.34, -0.20, -0.66)
	var off := pad.global_position - P.eye()
	if not pad.visible or off.length() > 1.2 or off.normalized().dot(-P.cam.global_basis.z) < 0.5:
		pad.global_position = at
		pad.look_at(at + (at - P.eye()) * Vector3(1, 0.7, 1), Vector3.UP)
		pad.visible = true
		G.ui("ui_ok", 0.5)
	var q: Dictionary = S.q
	for k in pad.root.get_children():
		k.queue_free()
	var bg := ColorRect.new()
	bg.color = Panel3D.BG
	bg.size = Vector2(760, 560)
	pad.root.add_child(bg)
	var put := func(tx: String, x: float, y: float, sz: int, c := Panel3D.TXT, b := false) -> void:
		var l := Panel3D.label(tx, sz, c, b)
		l.position = Vector2(x, y)
		pad.root.add_child(l)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Panel3D.box(Panel3D.CARD, 16, 2))
	card.position = Vector2(16, 16)
	card.size = Vector2(728, 226)
	pad.root.add_child(card)
	put.call("DRIVER LICENCE" if S.car else "IDENTITY CARD", 36, 26, 18, Panel3D.BLUE, true)
	put.call(q.name, 36, 50, 38, Panel3D.TXT, true)
	put.call("Born %d" % q.born, 36, 100, 22, Panel3D.DIM)
	if S.car:
		put.call("Stopped for", 36, 134, 20, Panel3D.DIM)
		put.call(q.why if q.why != "" else "Nothing. They drove fine", 36, 158, 25, Panel3D.GOLD if q.why != "" else Panel3D.TXT, true)
		var r := TextureRect.new()
		r.texture = Menu.pic("c_" + S.car.kind)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.position = Vector2(452, 28)
		r.size = Vector2(276, 150)
		pad.root.add_child(r)
	var st := "Not checked yet"
	var sc := Panel3D.DIM
	if S.has("ask"):
		st = "Dispatch is checking..."
	elif q.known:
		st = "STOLEN CAR" if q.stolen else {"valid": "Clean", "expired": "Licence run out", "suspended": "Licence suspended", "warrant": "WANTED"}[q.licence]
		sc = Panel3D.RED if q.stolen or q.licence == "warrant" else Panel3D.GREEN if q.licence == "valid" else Panel3D.GOLD
	put.call(st, 452 if S.car else 36, 184 if S.car else 140, 25, sc, true)
	var what := []
	if q.found != "":
		what.append("Found " + STASH[q.found])
	elif q.looked or q.frisked:
		what.append("%s: nothing" % ("Car and pockets" if q.looked and q.frisked else "Car" if q.looked else "Pockets"))
	if what.size():
		put.call(what[0], 36, 196, 23, Panel3D.RED if q.found != "" else Panel3D.GREEN, true)
	var B := []
	if held:
		put.call("Hold their arm and walk them to the back door of your car, then lock them in a cell.", 24, 256, 17, Panel3D.DIM)
		B = [["Call a wagon", wagon, 0]]
	else:
		B = [["Check the name", ask_name, 0 if not q.asked else -1]]
		if S.stage == "window":
			B.append(["Out of the car", step_out, 0])
		else:
			put.call("Search: hold your hand on them%s and keep grip squeezed." % (", or on the boot," if S.car else ""), 24, 254, 20, Panel3D.DIM)
		if S.car:
			B.append(["Write a ticket", ticket, 0])
		B.append(["Let them go", let_go, 0])
		B.append(["Arrest", hold_them, 1 if why_hold(q) != "" else 0])
	for i in B.size():
		var b := Panel3D.button(B[i][0], B[i][1], 26, 356, 74)
		b.position = Vector2(20 + (i % 2) * 366, 292 + (i / 2) * 84)
		b.size = Vector2(356, 74)
		b.disabled = B[i][2] < 0
		if B[i][2] > 0:
			b.add_theme_stylebox_override("normal", Panel3D.box(Color(0.46, 0.07, 0.07), 12, 3, Panel3D.RED))
		pad.root.add_child(b)
func wagon() -> void:
	var n = S.get("npc")
	if n == null or not is_instance_valid(n) or not n.state in ["cuffed", "led"]:
		return
	if n.held_by:
		n.held_by.npc = null
		n.held_by = null
	points(10, "")
	radio("Wagon's on its way. Leave them there.")
	n.state = "cuffed"
	n.set_meta("wagon", t + 6.0)
	S.npc = null
	away()

# ---- searching with your own hands
func boot_at(p: Vector3) -> bool:
	if S.is_empty() or S.stage != "out" or not is_instance_valid(S.car) or S.q.looked:
		return false
	var l: Vector3 = S.car.to_local(p)
	return absf(l.x - S.car.lo.x) < 0.75 and absf(l.z) < 1.05 and l.y < 1.7
func tick_feel(dt: float) -> void:
	if S.is_empty() or S.stage != "out":
		feel = {}
		return
	var q: Dictionary = S.q
	var on = null
	var hh: Hand = null
	for h in [G.player.L, G.player.R]:
		if not h.closed or not h.empty() or G.player.car:
			continue
		var p: Vector3 = h.palm_goal().origin
		var n = S.npc
		if n and is_instance_valid(n) and n.state == "calm" and not q.frisked and n.global_position.distance_to(p) < 2.2 and n.body.nearest(p, 0.16).size():
			on = n
			hh = h
		elif S.car and is_instance_valid(S.car) and not q.looked:
			if boot_at(p):
				on = S.car
				hh = h
	if on == null:
		feel = {}
		return
	if feel.get("n") != on:
		feel = {"n": on, "t": 0.0, "at": 0.0}
	feel.t += dt
	if feel.t > feel.at:
		feel.at += 0.22
		hh.buzz(0.25 + feel.t * 0.25, 0.04)
		G.play("grab", hh.palm_goal().origin, 0.35, randf_range(0.8, 1.2))
	if feel.t < 1.8:
		return
	feel = {}
	var mine_: bool = q.stash != "" and (q.stash == "gun" and on is NPC or q.stash != "gun" and on is Car or S.car == null)
	if on is NPC:
		q.frisked = true
	else:
		q.looked = true
		G.play("drop", on.to_global(Vector3(on.lo.x, 0.9, 0)), 0.7)
	if mine_:
		q.found = q.stash
		points(15, "Found %s!" % STASH[q.stash])
		var at: Vector3 = hh.palm_goal().origin
		if q.stash == "gun":
			var it := Item.make("gun", "Handgun")
			W.add_child(it)
			it.global_position = at + Vector3.UP * 0.12
			it.life = 60.0
			q.plan = "run" if q.plan == "shoot" else q.plan
		else:
			W.spawn_pick("EvidenceBag" if q.stash == "drugs" else "MoneyBag", at + Vector3.UP * 0.1)
		S.nerve = randf_range(1.0, 4.0)
	else:
		game.toast("Nothing there")
	show_pad()

# ---- the ride to the station
func back_door(c: Car, side: float) -> Vector3:
	return c.to_global(Vector3(c.seat_at.x - 0.85, 0.9, (c.hi.z if side > 0 else c.lo.z)))
func near_car(p: Vector3, r: float) -> Array:
	for c in W.cars:
		if c.police and not c.dead and not c.roam and c.tail_of == null and c.linear_velocity.length() < 1.0 and c.global_position.distance_to(p) < 6.0:
			for s in [1.0, -1.0]:
				var d: Vector3 = (back_door(c, s) - p) * Vector3(1, 0, 1)
				if d.length() < r:
					return [c, s]
	return []
func led(_n: NPC) -> void:
	pad.visible = false
	if S.get("npc") == _n:
		S.npc = null
		S.stage = "gone"
		away()
	game.hint("lead", "Walk them to the back door of a police car and let go.")
func released(n: NPC) -> void:
	var L := near_car(n.global_position, 1.9)
	if L.is_empty():
		return
	for s in [L[1], -L[1]]:
		if not seats.any(func(q): return q[1] == L[0] and q[2] == s):
			seat_in(n, L[0], s)
			return
	game.toast("Your back seat is full")
func seat_in(n: NPC, c: Car, side: float) -> void:
	n.state = "seated"
	n.held_by = null
	n.vel = Vector3.ZERO
	n.path = []
	n.col.disabled = true
	seats.append([n, c, side])
	var b: Body = n.body
	n.remove_child(b)
	c.add_child(b)
	b.top_level = false
	b.sit(Vector3(c.seat_at.x - 0.98, c.seat_at.y - 0.03, side * 0.40), PI / 2)
	b.visible = true
	G.play("slide_fwd", back_door(c, side), 0.9, 0.5)
	n.global_position = c.global_position + Vector3.UP * 0.2
	game.toast("In the back. Take them to the cells: follow the light")
	if G.player.L.item == null:
		G.player.L.buzz(0.4, 0.05)
func unseat(n: NPC, h) -> void:
	for s in seats.duplicate():
		if s[0] != n:
			continue
		seats.erase(s)
		var c: Car = s[1]
		var b: Body = n.body
		c.remove_child(b)
		n.add_child(b)
		b.top_level = true
		b.scale = Vector3.ONE * b.scale.x
		var at: Vector3 = back_door(c, s[2]) + c.global_basis.z * s[2] * 0.6
		var i: int = W.cell(at, c.global_position.y, 1.2)
		n.global_position = W.cells[i] if i >= 0 else W.near_spot(at, 1.0)
		n.yaw = c.global_rotation.y
		n.state = "led"
		n.col.disabled = false
		b.clip = ""
		n.animate(0.01)
		G.play("slide_fwd", at, 0.9, 0.5)
		if h:
			n.held_by = h
			h.npc = n
func drop_body(n) -> void:  # the body sits in the car's tree, not in theirs
	if is_instance_valid(n) and is_instance_valid(n.body) and n.body.get_parent() != n:
		n.body.queue_free()
# reaching for the back door of the car
func grab(h: Hand, p: Vector3) -> bool:
	if boot_at(p):
		return true
	for s in seats:
		var c: Car = s[1]
		if not is_instance_valid(c) or c.linear_velocity.length() > 1.0 or G.player.car:
			continue
		if back_door(c, s[2]).distance_to(p) < 0.75:
			unseat(s[0], h)
			h.buzz(0.7, 0.1)
			game.hint("cell", "Walk them into a cell, step out and push the door shut.")
			return true
	return false

# ---- the cells
const JAIL := Vector3(-61.0, 0.0, 24.0)  # middle of the front, facing +X
const CW := 2.5
const CD := 2.6
var jail: Node3D
class Mesher:
	var st := {}
	func box(m: String, lo: Vector3, hi: Vector3) -> void:
		if not st.has(m):
			st[m] = SurfaceTool.new()
			st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		var s: SurfaceTool = st[m]
		for f in [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
			var c := (lo + hi) * 0.5
			var e := (hi - lo) * 0.5
			var n: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var hu := absf(u.dot(e))
			var hv := absf(v.dot(e))
			var o := c + n * absf(n.dot(e))
			for q in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
				s.set_normal(n)
				s.set_uv(Vector2((o + u * hu * q[0]).dot(u.abs()), -(o + v * hv * q[1]).dot(v.abs())))
				s.set_color(Color.WHITE)
				s.add_vertex(o + u * hu * q[0] + v * hv * q[1])
	func rod(m: String, a: Vector3, h: float, r: float) -> void:
		if not st.has(m):
			st[m] = SurfaceTool.new()
			st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var p := [Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)), Vector3(cos((i + 1) * TAU / 6), 0, sin((i + 1) * TAU / 6))]
			for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				st[m].set_normal(p[q[0]])
				st[m].set_uv(Vector2(q[0] * 0.02, q[1] * h))
				st[m].set_color(Color.WHITE)
				st[m].add_vertex(a + p[q[0]] * r + Vector3.UP * h * q[1])
	func done() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for m in st:
			st[m].generate_tangents()
			st[m].commit(mesh)
			mesh.surface_set_name(mesh.get_surface_count() - 1, m)
		return mesh
func build_cells() -> void:
	jail = Node3D.new()
	W.add_child(jail)
	var y0: float = W.floor_at(JAIL, 0.1)
	if y0 < -900.0:
		y0 = 0.0
	jail.position = Vector3(JAIL.x, y0, JAIL.z)
	var H := 2.55
	var half := CW * 1.5
	var solid: Array = []  # the parts you cannot walk through
	var m := Mesher.new()
	var wall := func(mat: String, a: Vector3, b: Vector3) -> void:
		m.box(mat, a, b)
		solid.append([a, b])
	m.box("ConcreteFloor", Vector3(-CD - 0.15, -0.2, -half - 0.15), Vector3(0.9, 0.012, half + 0.15))
	wall.call("Concrete", Vector3(-CD - 0.15, 0, -half - 0.15), Vector3(-CD, H, half + 0.15))
	for i in 4:
		var z := -half + i * CW
		if i in [0, 3]:
			var o := -0.15 if i == 0 else 0.15
			wall.call("Concrete", Vector3(-CD, 0, minf(z, z + o)), Vector3(0.06, H, maxf(z, z + o)))
		else:
			wall.call("Concrete", Vector3(-CD, 0, z - 0.06), Vector3(0.06, H, z + 0.06))
	wall.call("Concrete", Vector3(-CD - 0.35, H, -half - 0.35), Vector3(1.0, H + 0.22, half + 0.35))
	m.box("PBlack", Vector3(0.98, H + 0.02, -half - 0.33), Vector3(1.03, H + 0.20, half + 0.33))
	for i in 3:
		var z := -half + i * CW
		wall.call("PlasterWhite", Vector3(-CD, 0, z + 0.3), Vector3(-CD + 0.55, 0.46, z + CW - 0.3))  # the bench
		m.box("Nylon", Vector3(-CD, 0.46, z + 0.32), Vector3(-CD + 0.55, 0.53, z + CW - 0.32))
		# bars either side of the door
		var d0 := z + 0.78
		var d1 := d0 + 0.98
		for q in [[z + 0.06, d0 - 0.03], [d1 + 0.03, z + CW - 0.06]]:
			var n := maxi(1, int((q[1] - q[0]) / 0.115))
			for k in n + 1:
				m.rod("MetalDark", Vector3(0, 0, lerpf(q[0], q[1], float(k) / n)), H, 0.013)
			for y in [0.10, 1.05, 2.12]:
				m.box("MetalDark", Vector3(-0.012, y, q[0]), Vector3(0.012, y + 0.05, q[1]))
			solid.append([Vector3(-0.03, 0, q[0]), Vector3(0.03, H, q[1])])
		m.box("MetalDark", Vector3(-0.012, 2.12, d0 - 0.03), Vector3(0.012, 2.17, d1 + 0.03))
		for k in 8:
			m.rod("MetalDark", Vector3(0, 2.14, lerpf(d0, d1, k / 7.0)), H - 2.14, 0.013)
	var mi := MT.inst(m.done(), false)
	jail.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	jail.add_child(sb)
	for q in solid:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1] - q[0]
		cs.shape = b
		cs.position = (q[0] + q[1]) * 0.5
		sb.add_child(cs)
	# nobody finds a way through the walls
	for i in W.cells.size():
		var p: Vector3 = W.cells[i]
		if absf(p.x - jail.position.x) > 4.5 or absf(p.z - jail.position.z) > 5.5:
			continue
		var l: Vector3 = p - jail.position
		if l.x > -CD - 0.45 and l.x < 0.3 and absf(l.z) < half + 0.45:
			var inside: bool = l.x > -CD + 0.6 and range(3).any(func(k): return absf(l.z - (-half + (k + 0.5) * CW)) < CW * 0.5 - 0.22)
			W.star.set_point_disabled(i, true)
			if not inside:
				W.grid[W.key(p)].erase(i)
	# the doors
	var dm := Mesher.new()
	for k in 9:
		dm.rod("MetalDark", Vector3(0, 0.05, 0.02 + k * 0.1125), 2.02, 0.013)
	for y in [0.05, 0.96, 2.04]:
		dm.box("MetalDark", Vector3(-0.016, y, 0.0), Vector3(0.016, y + 0.055, 0.94))
	dm.box("PBlack", Vector3(-0.035, 0.88, 0.76), Vector3(0.035, 1.10, 0.94))
	var door_m := dm.done()
	for i in 3:
		var z := -half + i * CW
		var d := Door.new().setup({"s": 1.0, "p": [jail.position.x, jail.position.y, jail.position.z + z + 0.80], "a": 0.0}, door_m)
		W.add_child(d)
		W.doors.append(d)
		d.a = 1.35
		d.rotation.y = d.base + d.a
		cells.append({"door": d, "lo": Vector3(-CD, -0.5, z + 0.06), "hi": Vector3(-0.12, 2.5, z + CW - 0.06), "who": null, "shut": 0.0, "at": Vector3(-CD * 0.5, 0, z + CW * 0.5)})
	var l := Label3D.new()
	l.text = "CUSTODY"
	l.font = load("res://font/ui_bold.ttf")
	l.font_size = 120
	l.pixel_size = 0.0036
	l.outline_size = 0
	l.modulate = Color(0.75, 0.86, 1.0)
	l.position = Vector3(1.06, H + 0.52, 0)
	l.rotation.y = PI / 2
	jail.add_child(l)
func inside(k: Dictionary, p: Vector3) -> bool:
	var l := p - jail.position
	return l.x > k.lo.x and l.x < k.hi.x and l.y > k.lo.y and l.y < k.hi.y and l.z > k.lo.z and l.z < k.hi.z
func tick_cells(dt: float) -> void:
	for k in cells:
		var d: Door = k.door
		if k.who:
			if not is_instance_valid(k.who) or not k.who.alive:
				k.who = null
				d.locked = false
				continue
			k.shut += dt
			if k.shut > 25.0 and G.player.global_position.distance_to(jail.position) > 14.0:  # taken upstairs
				ours.erase(k.who)
				W.remove_npc(k.who)
				k.who = null
				d.locked = false
				d.a = 1.35
				d.v = 0.0
				d.rotation.y = d.base + d.a
			continue
		var n: NPC = null
		for o in W.people:
			if o.alive and o.state in ["led", "cuffed"] and inside(k, o.global_position):
				n = o
		if n == null:
			k.shut = 0.0
			continue
		if n.held_by == null and not inside(k, G.player.global_position):
			if k.shut == 0.0:  # steps back from the door
				var c: Vector3 = jail.position + k.at
				create_tween().tween_property(n, "global_position", Vector3(c.x, n.global_position.y, c.z), 0.5)
			k.shut += dt
			if d.held == null and k.shut > 3.2 and absf(d.a) < 0.7:
				d.a = 0.0
			if d.held == null and k.shut > 1.2 and absf(d.a) > 0.02:  # it closes by itself if you don't
				d.v = -signf(d.a) * 2.8
				d.set_physics_process(true)
			if absf(d.a) < 0.07:
				lock_up(k, n)
func lock_up(k: Dictionary, n: NPC) -> void:
	var d: Door = k.door
	if d.held:
		d.held.release()
	d.a = 0.0
	d.v = 0.0
	d.rotation.y = d.base
	d.locked = true
	k.who = n
	k.shut = 0.0
	n.state = "jailed"
	n.set_meta("booked", true)
	for c in n.body.skel.get_children():  # the cuffs come off
		if c is BoneAttachment3D and c.bone_name == "LeftHand" and c.get_child_count():
			c.queue_free()
	n.go(n.global_position, 0.0)
	G.play("clang", d.tip(), 1.3, 0.7, 8.0)
	G.play("bolt_fwd", d.tip(), 1.0, 0.7, 6.0)
	beat.booked += 1
	G.save.patrol.booked = int(G.save.patrol.booked) + 1
	points(40, "")
	G.cash(180, "booked")
	radio("Suspect's in the book. Nice work.")
	G.say("v_disp_arrest")

# ---- calls on the radio
const CALLS := ["robbery", "fight", "stolen", "hostage", "chase", "shots", "knife", "wanted"]
func new_call() -> void:
	var k: String = CALLS.filter(func(q): return q != last_call).pick_random()
	last_call = k
	make_call(k)
func street(lo := 45.0, hi := 130.0) -> Vector3:
	var P: Vector3 = G.player.global_position
	for i in 60:
		var c: Vector3 = W.cells[randi() % W.cells.size()]
		var d := c.distance_to(P)
		if c.y > 0.08 and c.y < 0.3 and d > lo and d < hi and c.distance_to(jail.position) > 20.0:
			return c
	return W.far_spot(P, P)
func bad(kind: String, at: Vector3, st := "guard") -> NPC:
	var p: Vector3 = W.near_spot(at, 2.0)
	var n: NPC = W.spawn_npc(kind, p, W.open_yaw(p, randf() * TAU))
	n.state = st
	ours.append(n)
	call.who.append(n)
	return n
func make_call(k: String) -> void:
	var at := street()
	call = {"t": k, "who": [], "car": null, "at": at, "title": "", "left": 260.0, "xp": 35, "cash": 200, "seen": false}
	var tx := ""
	match k:
		"robbery":
			call.title = "Robbery in progress"
			tx = "Robbery in progress. Armed suspects on the pavement."
			for i in 2 + int(randf() < 0.35 + int(G.opts.diff) * 0.2):
				game.queue.append(func(): if call.get("t") == "robbery": bad(["thug", "gunman", "shotgunner"][i] if i < 2 or randf() < 0.5 else "thug", at))
			W.spawn_pick("MoneyBag", W.near_spot(at, 1.5) + Vector3.UP * 0.2)
			call.xp = 55
			call.cash = 350
		"fight":
			call.title = "Fight in the street"
			tx = "Two people fighting in the street. Break it up. Shout at them first."
			game.queue.append(func():
				if call.get("t") != "fight":
					return
				var a := bad("bruiser", at, "brawl")
				var b := bad("thug", at, "brawl")
				for n in [a, b]:
					n.arm("")
					n.morale = 0.15
				b.global_position = W.near_spot(a.global_position + Vector3(1.0, 0, 0), 0.3)
				a.pal = b
				b.pal = a)
			call.xp = 30
			call.cash = 150
		"stolen":
			var L := cars.filter(func(c): return is_instance_valid(c) and c.roam and not c.halt and c.global_position.distance_to(G.player.global_position) > 30.0)
			if L.is_empty():
				call = {}
				call_wait = 5.0
				return
			var c: Car = L.pick_random()
			var q: Dictionary = file[c]
			q.stolen = true
			q.bad = true
			q.known = true
			q.asked = true
			q.why = "Stolen car"
			call.car = c
			call.title = "Stolen %s" % Data.CARS[c.kind].to_lower()
			tx = "Be on the lookout for a stolen %s. Get behind it and light it up." % Data.CARS[c.kind].to_lower()
		"hostage":
			call.title = "Hostage taken"
			tx = "Someone's being held at gunpoint. Get there now."
			game.queue.append(func():
				if call.get("t") != "hostage":
					return
				var n := bad(["thug", "slinger"][0], at)
				var h: NPC = W.spawn_npc("civ", W.near_spot(n.global_position + n.fwd() * 1.0, 0.4), n.yaw)
				h.set_meta("hostage", true)
				ours.append(h)
				call.free = h
				if randf() < 0.5:
					bad("runner", at))
			call.xp = 60
			call.cash = 300
		"chase":
			call.title = "Car chase"
			tx = "Pursuit in progress. All units, stop that car."
			var L := cars.filter(func(c): return is_instance_valid(c) and c.roam and not c.halt and c.global_position.distance_to(G.player.global_position) > 35.0)
			if L.is_empty():
				call = {}
				call_wait = 5.0
				return
			L.sort_custom(func(a, b): return a.global_position.distance_to(G.player.global_position) < b.global_position.distance_to(G.player.global_position))
			call.xp = 60
			call.cash = 300
			var c: Car = L[0]
			file[c].stolen = true
			file[c].bad = true
			call.car = c
			bolt(c)
		"shots":
			call.title = "Shots fired"
			tx = "Shots fired, shots fired! An officer is pinned down."
			for i in 2 + int(randf() < 0.3 + int(G.opts.diff) * 0.2):
				game.queue.append(func(): if call.get("t") == "shots": bad(["thug", "gunman", "thug"][i], at, "alert"))
			game.queue.append(func():
				if call.get("t") != "shots":
					return
				var o: NPC = W.spawn_npc("patrol", W.near_spot(at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 2.0))
				o.state = "alert"
				o.post = 0
				ours.append(o))
			call.xp = 60
			call.cash = 350
		"knife":
			var b := randf() < 0.4
			call.title = "Man with a bat" if b else "Man with a knife"
			tx = "Someone's waving a %s at people. Be careful." % ("bat" if b else "knife")
			game.queue.append(func(): if call.get("t") == "knife": bad("bruiser" if b else "runner", at))
			call.xp = 30
			call.cash = 160
		"wanted":
			call.title = "Wanted suspect on foot"
			tx = "A wanted suspect was seen on foot. Stop them and check the name."
			game.queue.append(func():
				if call.get("t") != "wanted":
					return
				var n: NPC = W.spawn_npc("civ", W.near_spot(at, 1.0), randf() * TAU)
				n.state = "calm"
				var q := person(str(n.body.look.who))
				q.licence = "warrant"
				q.bad = true
				q.npc = n
				q.why = ""
				file[n] = q
				ours.append(n)
				call.who.append(n))
	call.n = game.queue.size()
	radio(tx)
	game.hint("calls", "Follow the light to the call. Your wrist shows what's going on.")
func call_over(won: bool, tx := "") -> void:
	if call.is_empty():
		return
	var c := call
	call = {}
	call_wait = randf_range(35.0, 75.0)
	if c.get("car") and is_instance_valid(c.car) and game.chase == c.car and not c.car.dead:
		game.chase = null
	if won:
		beat.calls += 1
		G.save.patrol.calls = int(G.save.patrol.calls) + 1
		points(int(c.xp), "")
		G.cash(int(c.cash), c.title.to_lower())
		G.say("v_disp_clear")
	if tx != "":
		radio(tx)
	G.write()
func open_(n) -> bool:  # still something to do about this one
	return is_instance_valid(n) and n.alive and not n.gone and n.state not in ["cuffed", "led", "seated", "jailed"]
func tick_call(dt: float) -> void:
	if call.is_empty():
		if S.size() or seats.size() or game.chase and is_instance_valid(game.chase) and not game.chase.dead:
			call_wait = maxf(call_wait, 6.0)
			return
		call_wait -= dt
		if call_wait <= 0.0:
			new_call()
		return
	if game.queue.size():
		return
	call.left -= dt
	var P: Vector3 = G.player.global_position
	var L: Array = call.who.filter(open_)
	var c = call.car
	if c != null and not is_instance_valid(c):
		c = null
		call.car = null
	if c:
		if c.dead:
			c = null
			call.car = null
		elif not c.roam and game.chase == c:
			# whoever can't be spun round in time runs out of road
			if t - float(c.get_meta("since", t)) > 110.0 and c.global_position.distance_to(P) < 40.0 and c.speed() < 12.0:
				c.floor_hp = 0.0
				c.damaged(9999.0, c.global_position)
				return
		elif S.size() and S.car == c and S.stage == "out" and S.npc and not S.npc in call.who:
			call.who.append(S.npc)
			call.car = null
			c = null
	for n in L:
		if n.global_position.distance_to(P) < 24.0:
			call.seen = true
		if n.state == "flee" and call.seen and n.global_position.distance_to(P) > 85.0:
			call.who.erase(n)
			ours.erase(n)
			W.remove_npc(n)
			call_over(false, "They got away. We'll get them next time.")
			return
	if c == null and L.is_empty():
		if call.has("free") and is_instance_valid(call.free) and call.free.alive and call.free.state == "cower":
			call.at = call.free.global_position
			return
		call_over(true)
		return
	if call.left <= 0.0 and (L.is_empty() or L.all(func(n): return n.visible_d > 30.0)):
		for n in L:
			ours.erase(n)
			W.remove_npc(n)
		call_over(false, "Another unit took that one.")

# ---- what it earns you
func points(n: int, why: String) -> void:
	var was := rank(int(G.save.patrol.xp))
	G.save.patrol.xp = maxi(0, int(G.save.patrol.xp) + n)
	beat.xp += n
	if why != "":
		game.toast(why)
	var now := rank(int(G.save.patrol.xp))
	if now <= was:
		return
	for i in range(was + 1, now + 1):
		var R: Array = RANKS[i]
		var had = "rank:%d" % i in G.save.own
		if had:
			continue
		G.save.own.append("rank:%d" % i)
		if not R[3] in G.save.own:
			G.save.own.append(R[3])
		if not "wear:" + R[4] in G.save.own:
			G.save.own.append("wear:" + R[4])
		G.cash(R[2], "promotion")
		game.toast("Promoted to %s! You get: %s" % [R[0], R[5]])
		G.ui("ui_ok")
	G.say("v_disp_clear", true)
	G.write()
func arrested(n: NPC) -> void:
	beat.arrests += 1
	points(20, "")
	if not n in ours:
		ours.append(n)
	peds.erase(n)
	if S.get("npc") == n:
		show_pad()
	else:
		game.hint("lead0", "Hold their arm to walk them to your car, or leave them for the wagon.")
	if not n.has_meta("wagon"):
		n.set_meta("wagon", t + 75.0)
func killed(n: NPC) -> void:
	points(4, "")
	if S.get("npc") == n:
		away()
func lost_civ(n: NPC) -> void:
	points(-40, "")
	peds.erase(n)
	if S.get("npc") == n:
		away()
func after_down() -> void:
	if game.chase and is_instance_valid(game.chase) and not game.chase.dead:
		wrecks.append(game.chase)
	game.chase = null
	done_stop()
	for n in call.get("who", []):
		if is_instance_valid(n) and n.alive and open_(n):
			ours.erase(n)
			W.remove_npc(n)
	call_over(false, "You're patched up. Take it easy for a minute.")
	points(-10, "")
	var P: Player = G.player
	P.revive()
	P.teleport(W.spawn_at + Vector3.UP * 0.05, W.spawn_yaw)

# ---- round and round
func tick(dt: float) -> void:
	t += dt
	game.clock += dt
	game.tick_queue()
	tick_siren(dt)
	tick_stop(dt)
	tick_feel(dt)
	tick_call(dt)
	for q in later.duplicate():
		if t >= q[0]:
			later.erase(q)
			q[1].call()
	loud = []
	if game.chase and is_instance_valid(game.chase) and not game.chase.dead:
		loud.append(game.chase)
	if G.player.car is Car and G.player.car.siren_on:
		loud.append(G.player.car)
	for s in seats:
		if is_instance_valid(s[1]) and is_instance_valid(s[0]):
			s[0].global_position = s[1].to_global(Vector3(s[1].seat_at.x - 0.98, 0.2, s[2] * 0.4))
	slow_t += dt
	if slow_t < 0.25:
		return
	tick_cells(slow_t)
	tidy(slow_t)
	mark()
	slow_t = 0.0
var turn_ := 0
func tidy(_dt: float) -> void:
	var P: Vector3 = G.player.global_position
	turn_ += 1
	# only the drivers close to you are really there
	var near := []
	for c in cars.duplicate():
		if not is_instance_valid(c):
			cars.erase(c)
			continue
		var d: float = c.global_position.distance_to(P)
		if d < 26.0 and c.driver != null:
			near.append([d, c])
		elif c.crew and d > 32.0:
			c.seat_crew("")
	near.sort_custom(func(a, b): return a[0] < b[0])
	for i in near.size():
		var c: Car = near[i][1]
		if i < 3 and c.crew == null:
			c.seat_crew(file[c].who)
			break
		elif i >= 3 and c.crew and near[i][0] > 12.0:
			c.seat_crew("")
	var at: int = W.vis_at
	if W.vis.size():
		for c in cars:
			c.visible = c.global_position.distance_to(P) < 30.0 or W.can_see(at, W.block(c.global_position))
	if turn_ % 4 != 0:
		return
	if cars.size() < 6:
		add_car()
	# people
	peds = peds.filter(func(n): return is_instance_valid(n) and not n.gone and n.alive)
	for n in peds.duplicate():
		if n.global_position.distance_to(P) > 85.0 and S.get("npc") != n:
			peds.erase(n)
			file.erase(n)
			W.remove_npc(n)
	if peds.size() < 6 and W.people.size() < 15:
		add_ped()
	ours = ours.filter(func(n): return is_instance_valid(n) and not n.gone)
	for n in ours.duplicate():
		var d: float = n.global_position.distance_to(P)
		if n.state == "cuffed" and n.alive and t > float(n.get_meta("wagon", 1e9)) and d > 6.0 and not cells.any(func(k): return k.who == n) and not G.player.cam.is_position_in_frustum(n.center()):
			ours.erase(n)
			W.remove_npc(n)
			game.toast("The wagon picked up your suspect")
			continue
		if d > 60.0 and not n in call.get("who", []) and call.get("free") != n and n.state not in ["seated", "jailed", "led"] and n.alive and (n.team != "crim" or n.state in ["surrender", "calm"] or call.is_empty()):
			ours.erase(n)
			W.remove_npc(n)
	# cars nobody wants any more
	for c in W.cars.duplicate():
		if c.has_meta("unit") and not c in wrecks and (c.tail_of == null or not is_instance_valid(c.tail_of) or c.tail_of.dead):
			wrecks.append(c)
	for c in wrecks.duplicate():
		if not is_instance_valid(c):
			wrecks.erase(c)
		elif c.driver is Player:
			wrecks.erase(c)
		elif c != call.get("car") and c != S.get("car") and c.global_position.distance_to(P) > 55.0 and not G.player.cam.is_position_in_frustum(c.global_position):
			wrecks.erase(c)
			W.cars.erase(c)
			file.erase(c)
			for h in W.people:
				if h.ride == c:
					h.ride = null
			c.queue_free()
	for k in file.keys():
		if not is_instance_valid(k):
			file.erase(k)
# the light: the call, or the cells when there is somebody in your back seat
func mark() -> void:
	var P: Vector3 = G.player.feet()
	var best := Vector3.INF
	if seats.size():
		best = jail.position + Vector3(1.5, 0, 0)
	elif S.size() and S.stage in ["stopping", "window"] and is_instance_valid(S.car):
		best = S.car.global_position
	elif call.size():
		best = call.at
		if call.car and is_instance_valid(call.car):
			best = call.car.global_position
		var bd := 1e9
		for n in call.who:
			if open_(n) and n.global_position.distance_to(P) < bd:
				bd = n.global_position.distance_to(P)
				best = n.global_position
	game.beacon.visible = best != Vector3.INF and P.distance_to(best) > 5.0
	if game.beacon.visible:
		game.beacon.global_position = best + Vector3.UP * 3.5
func words() -> String:
	var xp := int(G.save.patrol.xp)
	var i := rank(xp)
	var o := "%s  %d%s\n" % [RANKS[i][0], xp, "/%d" % RANKS[i + 1][1] if i + 1 < RANKS.size() else ""]
	if seats.size():
		return o + "Take them to the cells"
	if S.size() and is_instance_valid(S.get("car")):
		return o + ("Pulling them over" if S.stage == "stopping" else "Traffic stop: %s" % S.q.name)
	if call.size():
		var L: int = call.who.filter(open_).size()
		return o + call.title + ("\n%d left" % L if L else "")
	return o + "On patrol\nBooked %d   Stops %d" % [beat.booked, beat.stops]
