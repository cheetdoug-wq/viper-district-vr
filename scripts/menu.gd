class_name Menu
extends Panel3D
const Gear := preload("res://scripts/gear.gd")
# The game menu: missions, sandbox, armoury, settings, calibration.
const Patrol := preload("res://scripts/patrol.gd")
const TABS := [["missions", "Missions"], ["patrol", "Patrol"], ["sandbox", "Sandbox"], ["armoury", "Armoury"], ["settings", "Settings"], ["calibrate", "Calibrate"]]
const TOP := 104.0
const DEEP := Color(0.016, 0.024, 0.042)
const EDGE := Color(0.105, 0.150, 0.230)
var page := "missions"
var main: Control
var sel := 0
var cred_p := 0
var cal := 0
var cat := "Guns"
var sec := "Comfort"
var gun := ""
var shown := ""
var dot: Control
var lights: Array = []
func open_up() -> Menu:
	setup(Vector2i(1360, 850), Vector2(1.45, 0.906))
	draw()
	return self
func go(p: String) -> void:
	page = p
	draw()
var up_s := ""
func _process(_dt: float) -> void:
	if page == "settings" and sec == "Updates" and G.game.updater.words() != up_s:
		up_s = G.game.updater.words()
		draw()
	for i in lights.size():  # the light bar on the roof of the menu
		if is_instance_valid(lights[i]):
			var k := 0.5 + 0.5 * sin(G.now * 5.0 + i * PI)
			lights[i].modulate.a = 0.30 + 0.70 * k * k
static func pic(n: String) -> Texture2D:
	var p := "res://img/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null
static func grad(a: Color, b: Color, down := false) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill_to = Vector2(0, 1) if down else Vector2(1, 0)
	return t
func image(t: Texture2D, x: float, y: float, w: float, h: float, on: Control = null, cover := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(on if on else main).add_child(r)
	return r
func text(on: Control, tx: String, x: float, y: float, sz := 24, c := TXT, bold := false, w := 0.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(tx, sz, c, bold)
	l.position = Vector2(x, y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w > 0:
		l.size = Vector2(w, 0)
		l.custom_minimum_size = Vector2(w, 0)
		l.horizontal_alignment = al
	on.add_child(l)
	return l
func flat(on: Control, x: float, y: float, w: float, h: float, st: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", st)
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(p)
	return p
func skin(b: Button, n: Color, h: Color, r := 14, e := EDGE, eh := BLUE, w := 2) -> void:
	b.add_theme_stylebox_override("normal", box(n, r, w, e))
	b.add_theme_stylebox_override("hover", box(h, r, 3, eh))
	b.add_theme_stylebox_override("pressed", box(h.lightened(0.1), r, 3, TXT))
# a button that lifts a little when you point at it
func card(x: float, y: float, w: float, h: float, f: Callable, on := false) -> Button:
	var b := button("", f, 24, int(w), int(h))
	put(b, x, y, w, h)
	b.pivot_offset = Vector2(w, h) * 0.5
	skin(b, Color(0.085, 0.165, 0.330) if on else CARD, Color(0.100, 0.170, 0.300), 16, BLUE if on else EDGE, BLUE, 3 if on else 2)
	b.mouse_entered.connect(func(): b.z_index = 1; b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.025, 0.09))
	b.mouse_exited.connect(func(): b.z_index = 0; b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	return b
func cta(tx: String, f: Callable, x: float, y: float, w: float, h := 76.0, sz := 30) -> Button:
	var b := button(tx, f, sz, int(w), int(h))
	skin(b, Color(0.105, 0.400, 0.940), Color(0.230, 0.530, 1.0), 16, Color(0.35, 0.62, 1.0), TXT)
	return put(b, x, y, w, h)
func draw() -> void:
	for c in root.get_children():
		c.queue_free()
	lights.clear()
	var W := float(size_px.x)
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(size_px)
	root.add_child(bg)
	image(grad(Color(0.045, 0.075, 0.135), Color(0.018, 0.026, 0.046), true), 0, 0, W, size_px.y, root, true)
	# top bar
	image(grad(DEEP, DEEP), 0, 0, W, TOP - 8, root, true)
	text(root, "VIPER", 30, 17, 44, TXT, true)
	text(root, "DISTRICT", 42 + font_b.get_string_size("VIPER", HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x, 17, 44, BLUE, true)
	text(root, "Precinct 17", 32, 65, 18, DIM)
	for i in 2:
		var l := image(grad(Color(1.0, 0.13, 0.12), Color(1.0, 0.13, 0.12, 0.0)) if i == 0 else grad(Color(0.10, 0.35, 1.0, 0.0), Color(0.10, 0.35, 1.0)), i * W * 0.5, TOP - 8, W * 0.5, 5, root, true)
		lights.append(l)
	var x := 392.0
	for k in TABS:
		var w := 131.0 if k[1].length() > 7 else 103.0 if k[1].length() < 7 else 124.0
		var b := button(k[1], go.bind(k[0]), 22, int(w), 62)
		b.position = Vector2(x, 18)
		b.size = Vector2(w, 62)
		var on: bool = page == k[0]
		skin(b, Color(0.105, 0.300, 0.680) if on else Color(0.030, 0.045, 0.075), Color(0.100, 0.200, 0.380), 14, BLUE if on else EDGE)
		if not on:
			b.add_theme_color_override("font_color", Color(0.76, 0.83, 0.93))
		root.add_child(b)
		x += w + 6
	var c := text(root, "$%d" % int(G.save.cash), W - 214, 28, 32, GOLD, true, 184, HORIZONTAL_ALIGNMENT_RIGHT)
	c.clip_text = true
	main = Control.new()
	main.position = Vector2(30, TOP + 16)
	main.size = Vector2(W - 60, size_px.y - TOP - 40)
	root.add_child(main)
	call("p_" + page)
	# way out
	var bx := 1300.0
	if G.game.menu == self:
		bx -= 170
		put(button("Close", func(): G.game.toggle_menu(), 23, 160, 58), bx, 650, 170, 58)
	if G.game.mode != "hub":
		bx -= 240
		put(button("Back to the yard", func(): G.game.to_hub(), 23, 228, 58), bx, 650, 228, 58)
	if shown != page:
		shown = page
		main.modulate.a = 0.0
		main.position.y += 22
		var t := main.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(main, "modulate:a", 1.0, 0.16)
		t.tween_property(main, "position:y", main.position.y - 22, 0.20)
func put(n: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	n.position = Vector2(x, y)
	if w > 0:
		n.size = Vector2(w, h if h > 0 else n.size.y)
		n.custom_minimum_size = n.size
	main.add_child(n)
	return n
func para(tx: String, x: float, y: float, w: float, sz := 24, c := DIM, on: Control = null) -> Label:
	var l := label(tx, sz, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(x, y)
	l.size = Vector2(w, 10)
	l.custom_minimum_size = Vector2(w, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(on if on else main).add_child(l)
	return l

# ---- missions: a wall of places on the left, the job on the right
var mpage := 0
var apage := 0
# page buttons under a grid
func pager(n: int, at: int, f: Callable, x: float, y: float, w: float) -> void:
	if n < 2:
		return
	var bw := (w - (n - 1) * 10.0) / n
	for i in n:
		var b := button("Page %d" % (i + 1), func(): f.call(i), 21, bw, 40)
		skin(b, Color(0.105, 0.300, 0.680) if i == at else DEEP, Color(0.100, 0.200, 0.380), 11, BLUE if i == at else EDGE)
		put(b, x + i * (bw + 10), y, bw, 40)
func p_missions() -> void:
	# what you have not played yet of the newest ones comes first
	var fresh := range(Data.NEW_FROM, Data.MISSIONS.size()).filter(func(q): return not G.save.done.has(str(q)))
	var M: Array = [Data.RAID_ID, Data.STAND_ID] + fresh + range(Data.MISSIONS.size()).filter(func(q): return not q in fresh)
	var pages := (M.size() + 11) / 12
	mpage = clampi(mpage, 0, pages - 1)
	var cw := 196.0
	var ch := 192.0
	for k in range(mpage * 12, mini(M.size(), mpage * 12 + 12)):
		var i: int = M[k]
		var m: Dictionary = Data.RAID if i == Data.RAID_ID else Data.STAND if i == Data.STAND_ID else Data.MISSIONS[i]
		var c := k - mpage * 12
		var b := card((c % 4) * (cw + 11), (c / 4) * (ch + 8), cw, ch, func(): sel = i; draw(), i == sel)
		image(pic("m_" + ("Stand" if m.has("stand") else m.map if not m.has("raid") else "Raid")), 6, 6, cw - 12, 112, b, true)
		var done: bool = G.save.done.has(str(i)) and not m.has("raid")
		var tag := "Done" if done else "$%d" % m.pay
		var tw := 30.0 + tag.length() * 13.0
		if not m.has("raid"):
			flat(b, cw - tw - 14, 14, tw, 34, box(Color(0.05, 0.34, 0.18, 0.95) if done else Color(0.02, 0.03, 0.05, 0.86), 10, 0))
			text(b, tag, cw - tw - 14, 17, 21, Color(0.70, 1.0, 0.80) if done else GOLD, true, tw, HORIZONTAL_ALIGNMENT_CENTER)
		if i in fresh or m.has("stand") and not G.save.best.has(str(i)):
			flat(b, 14, 14, 62, 34, box(Color(0.72, 0.10, 0.08, 0.95), 10, 0))
			text(b, "NEW", 14, 17, 21, TXT, true, 62, HORIZONTAL_ALIGNMENT_CENTER)
		text(b, m.title, 13, 122, 21, TXT, true, cw - 20).clip_text = true
		text(b, ("Best: wave %d" % int(G.save.best.get(str(i), 0)) if G.save.best.has(str(i)) else "Waves, until you drop") if m.has("stand") else "Anywhere in the city" if m.has("raid") else Data.MAPS[m.map].title if m.map != "Hub" else "Outside the yard", 13, 152, 16, DIM, false, cw - 20).clip_text = true
	pager(pages, mpage, func(p): mpage = p; draw(), 0, 604, 817)
	var m: Dictionary = Data.RAID if sel == Data.RAID_ID else Data.STAND if sel == Data.STAND_ID else Data.MISSIONS[sel]
	var X := 832.0
	flat(main, X, 0, 468, 638, box(CARD, 18, 2, EDGE))
	image(pic("m_" + ("Stand" if m.has("stand") else m.map if not m.has("raid") else "Raid")), X + 8, 8, 452, 206, null, true)
	image(grad(Color(0.065, 0.090, 0.140, 0.0), Color(0.065, 0.090, 0.140, 1.0), true), X + 8, 110, 452, 106, null, true)
	text(main, m.title, X + 26, 158, 40, TXT, true)
	para(m.brief, X + 26, 216, 420, 23, Color(0.82, 0.87, 0.94))
	var y := 382.0
	for g in m.goals:
		flat(main, X + 26, y + 5, 22, 22, box(Color(0, 0, 0, 0), 7, 3, BLUE))
		text(main, G.game.goal_text(g), X + 60, y, 23, TXT)
		y += 34
	if G.save.best.has(str(sel)) and sel == Data.STAND_ID:
		text(main, "Best run  %d waves" % int(G.save.best[str(sel)]), X + 60, y, 21, GREEN)
	elif G.save.best.has(str(sel)):
		text(main, "Best time  %d:%02d" % [int(G.save.best[str(sel)]) / 60, int(G.save.best[str(sel)]) % 60], X + 60, y, 21, GREEN)
	flat(main, X + 24, 482, 420, 58, box(DEEP, 14, 2, EDGE))
	for i in 3:
		var b := button(["Rookie", "Officer", "Veteran"][i], func(): G.opts.diff = i; G.write(); draw(), 22, 136, 50)
		var on := int(G.opts.diff) == i
		skin(b, Color(0.105, 0.300, 0.680) if on else DEEP, Color(0.100, 0.200, 0.380), 11, BLUE if on else DEEP)
		put(b, X + 28 + i * 138, 486, 136, 50)
	cta("Start mission", func(): G.game.start(sel), X + 24, 552, 420)

# ---- on patrol
func p_patrol() -> void:
	var S: Dictionary = G.save.patrol
	var xp := int(S.xp)
	var R: Array = Patrol.RANKS
	var i: int = Patrol.rank(xp)
	flat(main, 0, 0, 800, 638, box(CARD, 18, 2, EDGE))
	image(pic("m_Downtown"), 8, 8, 784, 262, null, true)
	image(grad(Color(0.065, 0.090, 0.140, 0.0), Color(0.065, 0.090, 0.140, 1.0), true), 8, 130, 784, 142, null, true)
	text(main, "Patrol shift", 28, 206, 46, TXT, true)
	para("Your own cruiser, the whole of downtown and a radio that won't stop. No two shifts are the same.", 28, 268, 740, 23, Color(0.82, 0.87, 0.94))
	var y := 346.0
	for q in [["Pull them over", "Get behind a car, siren on (B), then walk to the window."], ["Look closer", "Check the name. Hold a hand on them or the boot to search."], ["Take the calls", "Robberies, fights, hostages, chases. Follow the light."], ["Book them", "Walk them by the arm to your back seat, then to a cell."]]:
		flat(main, 28, y, 744, 60, box(DEEP, 12, 0))
		text(main, q[0], 46, y + 14, 23, GOLD, true)
		para(q[1], 226, y + 17, 540, 18, TXT)
		y += 68
	var X := 832.0
	flat(main, X, 0, 468, 638, box(CARD, 18, 2, EDGE))
	text(main, "Your rank", X + 26, 18, 22, DIM)
	text(main, R[i][0], X + 26, 44, 42, TXT, true)
	var next: int = R[i + 1][1] if i + 1 < R.size() else R[i][1]
	var lo: int = R[i][1]
	flat(main, X + 26, 104, 416, 22, box(DEEP, 9, 0))
	flat(main, X + 26, 104, maxf(18.0, 416.0 * (1.0 if next == lo else clampf(float(xp - lo) / (next - lo), 0.0, 1.0))), 22, box(BLUE, 9, 0))
	text(main, "%d points" % xp if next == lo else "%d of %d points" % [xp, next], X + 26, 134, 20, DIM)
	text(main, "Promotions", X + 26, 176, 24, TXT, true)
	y = 212.0
	for k in range(1, R.size()):
		var got: bool = k <= i
		var c := GREEN if got else TXT if k == i + 1 else DIM
		text(main, "✓" if got else "", X + 26, y, 20, GREEN, true)
		text(main, R[k][0], X + 52, y, 20, c, true)
		text(main, R[k][5], X + 200, y + 2, 16, c if got or k == i + 1 else DIM)
		y += 32
	text(main, "%d booked   %d stops   %d calls" % [int(S.booked), int(S.stops), int(S.calls)], X + 26, 452, 21, GOLD)
	flat(main, X + 24, 488, 420, 54, box(DEEP, 14, 2, EDGE))
	for k in 3:
		var b := button(["Rookie", "Officer", "Veteran"][k], func(): G.opts.diff = k; G.write(); draw(), 21, 136, 46)
		var on := int(G.opts.diff) == k
		skin(b, Color(0.105, 0.300, 0.680) if on else DEEP, Color(0.100, 0.200, 0.380), 11, BLUE if on else DEEP)
		put(b, X + 28 + k * 138, 492, 136, 46)
	if G.game.mode == "patrol":
		cta("End the shift", func(): G.game.to_hub(), X + 24, 554, 420, 74)
	else:
		cta("Start the shift", func(): G.game.start_patrol(), X + 24, 554, 420, 74)

# ---- after the job
func p_report() -> void:
	var r: Dictionary = G.game.report
	if r.is_empty():
		return p_missions()
	var g: String = r.grade
	var c: Color = {"S": GOLD, "A": GREEN, "B": BLUE, "C": Color(0.95, 0.75, 0.4), "D": Color(1.0, 0.35, 0.3)}[g]
	flat(main, 0, 0, 420, 638, box(CARD, 18, 2, EDGE))
	image(pic("m_" + r.map), 8, 8, 404, 190, null, true)
	image(grad(Color(0.065, 0.090, 0.140, 0.0), Color(0.065, 0.090, 0.140, 1.0), true), 8, 94, 404, 106, null, true)
	text(main, g, 0, 196, 230, c, true, 420, HORIZONTAL_ALIGNMENT_CENTER)
	text(main, "%d / 100" % r.score, 0, 490, 34, TXT, true, 420, HORIZONTAL_ALIGNMENT_CENTER)
	text(main, r.title, 0, 552, 28, DIM, true, 420, HORIZONTAL_ALIGNMENT_CENTER)
	text(main, "After-action report", 460, 4, 40, TXT, true)
	var y := 74.0
	for l in [["Suspects arrested", str(r.arrests), 1 if r.arrests else 0], ["Suspects down", str(r.kills), 0], ["Hostages freed", str(r.saved), 1 if r.saved else 0], ["Civilians lost", str(r.lost), -1 if r.lost else 1], ["Shots at people who were no threat", str(r.wrong), -1 if r.wrong else 1], ["Officers lost", str(r.men), -1 if r.men else 1], ["Doors breached", str(r.kicked), 0], ["Time", "%d:%02d" % [int(r.clock) / 60, int(r.clock) % 60], 0], ["Grade bonus", "%s$%d" % ["-" if r.bonus < 0 else "+", absi(r.bonus)], signi(r.bonus)], ["Paid", "$%d" % r.pay, 0]]:
		flat(main, 460, y, 838, 46, box(CARD, 10, 0))
		text(main, l[0], 480, y + 8, 23, TXT)
		text(main, l[1], 1060, y + 6, 25, [Color(1.0, 0.45, 0.4), TXT, GREEN][l[2] + 1], true, 220, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 51
	para("Arrests score higher than body bags. Shooting anyone who isn't a threat costs you.", 460, y + 6, 800, 20)
	cta("Run it again", func(): G.game.start(r.i), 460, 650, 260, 62, 25)

# ---- sandbox
var spage := 0
func p_sandbox() -> void:
	var cats := ["Guns", "Melee", "People", "Cars", "Throwables", "Stuff", "Maps"]
	flat(main, 0, 0, 1300, 66, box(DEEP, 16, 2, EDGE))
	for i in cats.size():
		var b := button(cats[i], func(): cat = cats[i]; spage = 0; draw(), 23, 180, 54)
		var on: bool = cat == cats[i]
		skin(b, Color(0.105, 0.300, 0.680) if on else DEEP, Color(0.100, 0.200, 0.380), 12, BLUE if on else DEEP)
		put(b, 6 + i * 184.5, 6, 181, 54)
	var L := []  # name, picture, what it does
	match cat:
		"Guns":
			for g in Data.GUNS:
				L.append([Data.GUNS[g].label, "i_" + g, G.game.spawn_front.bind("gun", g)])
		"Melee":
			for g in Data.MELEE:
				L.append([Data.MELEE[g].label, "i_" + g, G.game.spawn_front.bind("melee", g)])
		"People":
			for g in Data.KINDS:
				L.append([Data.KINDS[g].name, "p_" + g, G.game.spawn_front.bind("npc", g)])
			L.append(["Training dummy", "p_dummy", G.game.spawn_front.bind("npc", "dummy")])
		"Cars":
			for g in Data.CARS:
				L.append([Data.CARS[g], "c_" + g, G.game.spawn_front.bind("car", g)])
		"Throwables", "Stuff":
			for g in Data.PICKUPS:
				if (Data.PICKUPS[g].has("nade") or g == "GasCan") == (cat == "Throwables"):
					L.append([Data.PICKUPS[g].label, "i_" + g, G.game.spawn_front.bind("pickup", g)])
		"Maps":
			for g in Data.MAPS:
				L.append([Data.MAPS[g].title, "m_" + g, G.game.free_roam.bind(g)])
	var sp := (L.size() + 31) / 32 if L.size() > 40 else 1
	if sp > 1:
		spage = clampi(spage, 0, sp - 1)
		L = L.slice(spage * 32, spage * 32 + 32)
		pager(sp, spage, func(p): spage = p; draw(), 792, 659, 300)
	var cols := 8 if sp > 1 else 5 if L.size() <= 10 else 6 if L.size() <= 18 else 8
	var rows := maxi(4 if sp > 1 else 2 if cols == 5 else 3, ceili(float(L.size()) / cols))
	var cw := 1300.0 / cols
	var ch := minf(560.0 / rows, 230.0)
	for i in L.size():
		var b := card((i % cols) * cw + (0.0 if i % cols == 0 else 4.0), 80 + (i / cols) * ch, cw - 8, ch - 10, L[i][2])
		var p := pic(L[i][1]) if L[i][1] != "" else null
		var th := 34.0 if cols < 8 else 28.0
		if p:
			var place: bool = cat == "Maps"
			image(p, 6 if place else 14, 6 if place else 10, cw - (20 if place else 36), ch - th - (24 if place else 28), b, place)
		var l := text(b, L[i][0], 6, ch - th - 16, 23 if cols < 6 else 20 if cols < 8 else 17 if L[i][0].length() < 15 else 14, TXT, true, cw - 20, HORIZONTAL_ALIGNMENT_CENTER)
		l.clip_text = true
	put(button("Clear the area", func(): G.game.clear_area(), 23, 210, 58), 0, 650, 210, 58)
	toggle("Can't be hurt", 222, 650, func(): return G.player.god, func(v): G.player.god = v, 266, 58)
	toggle("Endless ammo", 500, 650, func(): return G.player.endless, func(v): G.player.endless = v, 280, 58)
func toggle(tx: String, x: float, y: float, get_: Callable, set_: Callable, w := 476, h := 62) -> void:
	var on: bool = get_.call()
	var b := button("", func(): set_.call(not on); G.write(); draw(), 24, w, h)
	skin(b, CARD, Color(0.100, 0.170, 0.300))
	put(b, x, y, w, h)
	text(b, tx, 18, h * 0.5 - 16, 23)
	var p := flat(b, w - 76, h * 0.5 - 16, 60, 32, box(Color(0.12, 0.42, 0.95) if on else Color(0.16, 0.20, 0.28), 16, 0))
	flat(p, 31 if on else 3, 3, 26, 26, box(TXT if on else Color(0.62, 0.69, 0.80), 13, 0))
func opt(tx: String, k: String, x: float, y: float, after := Callable()) -> void:
	toggle(tx, x, y, func(): return G.opts[k], func(v): G.opts[k] = v; if after.is_valid(): after.call(), 506, 76)
# a value you step through; the bar shows where you are
func pick(tx: String, k: String, vals: Array, names: Array, x: float, y: float, after := Callable()) -> void:
	var i := 0
	for j in vals.size():
		if absf(float(vals[j]) - float(G.opts[k])) < 0.001:
			i = j
	var f := func(s: int):
		G.opts[k] = vals[clampi(i + s, 0, vals.size() - 1)]
		if after.is_valid():
			after.call()
		G.write()
		draw()
	flat(main, x, y, 506, 76, box(CARD, 14, 2, EDGE))
	text(main, tx, x + 18, y + 22, 23)
	for s in [-1, 1]:
		var b := button("–" if s < 0 else "+", func(): f.call(s), 28, 52, 56)
		skin(b, Color(0.095, 0.135, 0.210), Color(0.100, 0.220, 0.420), 12)
		put(b, x + (268 if s < 0 else 444), y + 10, 52, 56)
	text(main, names[i], x + 322, y + 14, 23, GOLD, true, 120, HORIZONTAL_ALIGNMENT_CENTER)
	flat(main, x + 332, y + 52, 100, 6, box(Color(0.16, 0.20, 0.28), 3, 0))
	if i > 0:
		flat(main, x + 332, y + 52, 100.0 * i / (vals.size() - 1), 6, box(BLUE, 3, 0))
func p_settings() -> void:
	var secs := ["Comfort", "Hands", "Gameplay", "Graphics", "Sound", "Updates", "Credits"]
	for i in secs.size():
		var b := button(secs[i], func(): sec = secs[i]; draw(), 26, 232, 70)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var on: bool = sec == secs[i]
		skin(b, Color(0.105, 0.300, 0.680) if on else CARD, Color(0.100, 0.200, 0.380), 14, BLUE if on else EDGE)
		put(b, 0, i * 82, 232, 70)
	var pc := func(a: Array): return a.map(func(v): return "%d%%" % int(round(v * 100)))
	var ten := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
	var A := func(): G.apply_audio()
	var L := 260.0
	var X := 260.0 + 520.0
	var s := 88.0
	match sec:
		"Comfort":
			pick("Turning", "turn", [0, 1], ["Snap", "Smooth"], L, 0)
			pick("Snap angle", "snap", [15, 30, 45, 60, 90], ["15°", "30°", "45°", "60°", "90°"], X, 0)
			pick("Smooth turn speed", "turn_speed", [80, 110, 140, 180, 230], ["Slow", "Calm", "Medium", "Fast", "Wild"], L, s)
			opt("Comfort tunnel when moving", "vignette", X, s)
			pick("Seated height boost", "height", [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6], ["Off", "10 cm", "20 cm", "30 cm", "40 cm", "50 cm", "60 cm"], L, s * 2)
			opt("Left stick turns", "left", X, s * 2)
		"Hands":
			pick("Gun tilt", "gun_angle", range(-40, 45, 5), range(-40, 45, 5).map(func(v): return "%d°" % v), L, 0)
			opt("Grip toggles instead of hold", "grip_toggle", X, 0)
			opt("Weapons return when dropped", "weapon_back", L, s)
			opt("Pull things from a distance", "pull", X, s)
			opt("Skip racking the slide", "easy_reload", L, s * 2)
			opt("Show my body", "body", X, s * 2)
			pick("Ammo on your belt", "pouch", [0, 1], ["Behind", "In front"], L, s * 3)
		"Gameplay":
			pick("Gore", "gore", [0, 1, 2] if not Updater.mild() else [0, 1], ["Off", "Blood", "Full"] if not Updater.mild() else ["Off", "On"], L, 0)
			opt("Unlock every gun", "unlock", X, 0, func(): G.game.restock())
			opt("Ammo counter on guns", "ammo", L, s)
			opt("Laser sight", "laser", X, s)
			pick("Officers with you", "squad", [0, 1, 2, 3], ["Alone", "One", "Two", "Three"], L, s * 2)
			opt("Suspects may fake giving up", "fake", X, s * 2)
			pick("Gun recoil", "kick", [0.45, 1.0, 1.5], ["Light", "Strong", "Savage"], L, s * 3)
			opt("Rex, your police dog, comes along", "k9", X, s * 3)
		"Graphics":
			var R := func(): G.game.graphics()
			pick("Sharpness (next start)", "sharp", [0.8, 0.9, 1.0, 1.15, 1.3], ["Fastest", "Fast", "Normal", "Sharp", "Sharpest"], L, 0, R)
			pick("Edge savings", "edge", [0, 1, 2, 3], ["Off", "A little", "Normal", "A lot"], X, 0, R)
			para("If the game ever stutters, go for Fast and A lot. If it runs smoothly and you want a cleaner picture, go for Sharp. Sharpness changes the next time you open the game.", L, s + 8, 1000, 22)
		"Sound":
			pick("Overall volume", "master", ten, pc.call(ten), L, 0, A)
			pick("Music", "music", ten, pc.call(ten), X, 0, A)
			pick("Voices on the radio", "voice", ten, pc.call(ten), L, s, A)
		"Updates":
			var U: Updater = G.game.updater
			text(main, "Viper District VR  %s" % Data.VERSION, L, 0, 34, TXT, true)
			para(U.words() if U.words() != "" else "The game looks for a new version every time it starts.", L, 56, 1000, 26)
			if U.state != "off":
				opt("Update by itself", "updates", L, 170)
				put(button("Look now", func(): U.check(); draw(), 25, 240, 62), X, 170, 240, 62)
				para("New versions download in the background while you play and switch on the next time you open the game. Your guns, cash and settings stay.", L, 262, 1000, 22)
		"Credits":
			var C: Array = JSON.parse_string(FileAccess.get_file_as_string("res://credits.json"))
			text(main, "Made with work by", L, 0, 32, TXT, true)
			if C.size() > 39:
				put(button("Page %d of %d" % [cred_p + 1, ceili(C.size() / 39.0)], func(): cred_p = (cred_p + 1) % ceili(C.size() / 39.0); draw(), 20, 200, 42), L + 820, -4, 200, 42)
			C = C.slice(cred_p * 39, cred_p * 39 + 39)
			for i in C.size():
				var x := L + (i / 13) * 346.0
				var y := 54.0 + (i % 13) * 44.0
				text(main, C[i].what if C[i].what.length() < 41 else C[i].what.left(39) + "…", x, y, 15, TXT, true, 334).clip_text = true
				text(main, "%s%s" % [C[i].by, "   " + C[i].licence if C[i].licence != "" else ""], x, y + 20, 14, DIM, false, 334).clip_text = true

# ---- armoury
func bar(on: Control, tx: String, k: float, x: float, y: float, w: float) -> void:
	text(on, tx, x, y - 13, 16, DIM)
	flat(on, x + 84, y - 4, w - 84, 7, box(Color(0.15, 0.20, 0.30), 4, 0))
	flat(on, x + 84, y - 4, maxf(7.0, (w - 84) * clampf(k, 0.0, 1.0)), 7, box(BLUE, 4, 0))
var bench := ""  # what is on the workbench: a gun, or "officer"
var gpage := 0
func p_armoury() -> void:
	if bench == "officer":
		return p_officer()
	if bench != "":
		return p_bench()
	var tabs := [["Pistols", []], ["SMGs", []], ["Rifles", []], ["Snipers", []], ["Shotguns", []], ["Heavy", []], ["Hand to hand", Data.MELEE.keys()]]
	for g in Data.GUNS:
		tabs[Data.sort_of(g)][1].append(g)
	apage = clampi(apage, 0, tabs.size() - 1)
	for t in tabs.size():
		var b := button(tabs[t][0], func(): apage = t; gpage = 0; draw(), 20, 180, 52)
		skin(b, Color(0.105, 0.300, 0.680) if t == apage else DEEP, Color(0.100, 0.200, 0.380), 12, BLUE if t == apage else EDGE)
		put(b, t * 188.0, 0, 180, 52)
	var L: Array = tabs[apage][1]
	var gp := (L.size() + 9) / 10
	gpage = clampi(gpage, 0, gp - 1)
	L = L.slice(gpage * 10, gpage * 10 + 10)
	pager(gp, gpage, func(p): gpage = p; draw(), 784, 659, 300)
	var cw := 253.0
	for i in L.size():
		var g: String = L[i]
		var gun: bool = Data.GUNS.has(g)
		var d: Dictionary = Data.GUNS[g] if gun else Data.MELEE[g]
		var own: bool = G.game.owns(g)
		var x := (i % 5) * (cw + 11)
		var y := 66.0 + (i / 5) * 290.0
		flat(main, x, y, cw, 280, box(CARD, 16, 2, EDGE))
		image(grad(Color(0.10, 0.15, 0.25, 0.85), Color(0.065, 0.090, 0.140, 0.0), true), x + 6, y + 6, cw - 12, 110, null, true)
		image(pic("i_" + g), x + 12, y + 6, cw - 24, 112)
		text(main, d.label, x + 16, y + 112, 22, TXT, true, cw - 32).clip_text = true
		if gun:
			bar(main, "Damage", (d.dmg * d.get("pellets", 1) if d.dmg > 0.0 or not g in ["Rpg", "Gl06", "M79", "Flamer"] else 165.0) / 165.0, x + 16, y + 158, cw - 32)
			bar(main, "Speed", 0.085 / d.rate, x + 16, y + 176, cw - 32)
			bar(main, "Holds", sqrt(d.mag / 100.0), x + 16, y + 194, cw - 32)
		else:
			para(d.info, x + 16, y + 148, cw - 32, 18)
		if own and gun:
			cta("Customize", func(): bench = g; draw(), x + 12, y + 218, cw - 24, 52, 23)
		elif own:
			text(main, "Yours", x, y + 230, 23, GREEN, true, cw, HORIZONTAL_ALIGNMENT_CENTER)
		elif int(G.save.cash) >= d.price:
			cta("Buy  $%d" % d.price, func(): G.game.buy(g, d.price, d.label), x + 12, y + 218, cw - 24, 52, 25)
		else:
			var b := button("$%d" % d.price, func(): pass, 25, cw - 24, 52)
			b.disabled = true
			put(b, x + 12, y + 218, cw - 24, 52)
	var lv := int(G.save.armor)
	text(main, "Vest", 0, 662, 26, TXT, true)
	for k in 3:
		flat(main, 74 + k * 46, 670, 40, 16, box(BLUE if k < lv else Color(0.15, 0.20, 0.30), 6, 0))
	if lv < 3:
		var b := button("Upgrade vest  $%d" % (1500 * (lv + 1)), func(): G.game.buy_armor(), 23, 280, 58)
		b.disabled = int(G.save.cash) < 1500 * (lv + 1)
		put(b, 230, 650, 280, 58)
	cta("Your officer", func(): bench = "officer"; draw(), 524, 650, 240, 58, 23)
func swatch(c, c2, x: float, y: float, on: bool, f: Callable, w := 58.0) -> void:
	var b := button("", f, 20, int(w), 58)
	var q: Color = Color(0.16, 0.17, 0.19) if c == null else (c as Color).linear_to_srgb()
	skin(b, q, q.lightened(0.2), 12, GOLD if on else EDGE, BLUE, 5 if on else 2)
	put(b, x, y, w, 58)
	if c2 != null:
		flat(b, w * 0.5, 12, w * 0.5 - 12, 34, box((c2 as Color).linear_to_srgb(), 6, 0))
	if c == null:
		text(b, "–", 0, 10, 26, TXT, true, w, HORIZONTAL_ALIGNMENT_CENTER)
# a list of things down the side, what you can pick for one of them as cards
var shelf := {}  # which list is open, per page
func shelves(at: String, L: Array) -> String:
	var cur := str(shelf.get(at, L[0][0]))
	if not L.any(func(q): return q[0] == cur):
		cur = L[0][0]
	for i in L.size():
		var q: Array = L[i]
		var on: bool = q[0] == cur
		var st := minf(63.0, 576.0 / L.size())
		var b := button(q[1], func(): shelf[at] = q[0]; draw(), 23 if st > 55.0 else 19, 212, st - 7.0)
		skin(b, Color(0.105, 0.300, 0.680) if on else DEEP, Color(0.100, 0.200, 0.380), 12, BLUE if on else EDGE)
		put(b, 0, 62 + i * st, 212, st - 7.0)
	return cur
# rows: [id, name, price, what it does]
func cards(rows: Array, cur: String, key: String, pick: Callable) -> void:
	if rows.size() > 9 or (rows.size() and rows[0].size() > 4 and str(rows[0][4]).begins_with("p_")):  # many small ones, mostly picture
		for i in rows.size():
			var o: Array = rows[i]
			var on: bool = o[0] == cur
			var price: int = o[2]
			var own: bool = price == 0 or G.opts.unlock or key + o[0] in G.save.own
			var b := button("", func(): pick.call(o[0], price, o[1]), 22, 200, 110)
			skin(b, Color(0.105, 0.300, 0.680) if on else CARD, Color(0.100, 0.200, 0.380), 14, BLUE if on else EDGE)
			b.disabled = not own and int(G.save.cash) < price
			put(b, 232.0 + (i % 4) * 207, 62.0 + (i / 4) * 116, 200, 110)
			var im := pic(o[4]) if o[4] != "" else null
			if im:
				image(im, 10, 8, 180, 66 if im.get_width() == im.get_height() else 50, b)
			if im:
				text(b, o[1], 12, 80, 18, TXT, true, 130).clip_text = true
			else:
				text(b, o[1], 12, 22, 20, TXT, true, 180)
			text(b, "On" if on else "Yours" if own else "$%d" % price, 132, 80, 17, TXT if on else GREEN if own else GOLD, true, 58, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	for i in rows.size():
		var o: Array = rows[i]
		var on: bool = o[0] == cur
		var price: int = o[2] if o.size() > 2 else 0
		var own: bool = price == 0 or G.opts.unlock or key + o[0] in G.save.own
		var x := 232.0 + (i % 3) * 274
		var y := 62.0 + (i / 3) * 172
		var b := button("", func(): pick.call(o[0], price, o[1]), 22, 264, 162)
		skin(b, Color(0.105, 0.300, 0.680) if on else CARD, Color(0.100, 0.200, 0.380), 14, BLUE if on else EDGE)
		b.disabled = not own and int(G.save.cash) < price
		put(b, x, y, 264, 162)
		var im := pic(o[4]) if o.size() > 4 else null
		if im:
			image(im, 154, 44, 100, 96, b)
		text(b, o[1], 14, 8, 23, TXT, true, 240).clip_text = true
		var p := para(o[3] if o.size() > 3 else "", 14, 40, 140 if im else 236, 17, Color(0.80, 0.87, 0.97) if on else DIM, b)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text(b, "On" if on else "Yours" if own else "$%d" % price, 14, 130, 20, TXT if on else GREEN if own else GOLD, true)
# a gun on the bench. The real thing turns next to the screen
var part := "paint"  # which part of the gun the finish goes on
func p_bench() -> void:
	var g := bench
	var D: Dictionary = Data.GUNS[g]
	var f: Dictionary = G.save.fit.get(g, {})
	text(main, D.label, 0, 0, 40, TXT, true)
	var own: bool = G.game.owns(g)
	if own:
		put(button("Surprise me", func(): surprise(g), 22, 190, 46), 846, 0, 190, 46)
		put(button("Look on every gun", func(): everywhere(g), 22, 250, 46), 1048, 0, 250, 46)
	var L: Array = []
	for q in [["sight", "Sights"], ["tip", "Muzzle"], ["under", "Front grip"], ["light", "Light, laser"], ["mag", "Magazine"], ["trig", "Trigger"], ["ammo", "Ammo"], ["trace", "Tracers"]]:
		if Data.FIT[q[0]].any(func(o): return o[0] != "" and Data.can_fit(g, q[0], o[0])):
			L.append(q)
	L.append(["paint", "Finish"])
	L.append(["shine", "Shine"])
	for q in [["stick", "Sticker", "stick_l"], ["engrave", "Engraving", "eng_l"], ["count", "Kill counter", "cnt"]]:
		if Gun.Deco.plate(g, q[2]).size() or q[0] != "count" and Gun.Deco.plate(g, "stick" if q[0] == "stick" else "eng_r").size():
			L.append([q[0], q[1]])
	if g != "Taser":
		L.append(["charm", "Charm"])
	var cur := shelves("gun", L)
	if not own:
		para("Take it to the range and try it. To keep it, buy it.", 232, 80, 760, 30, TXT)
		if int(G.save.cash) >= D.price:
			cta("Buy  $%d" % D.price, func(): G.game.buy(g, D.price, D.label), 232, 200, 420, 90, 36)
		else:
			text(main, "$%d. You have $%d" % [D.price, int(G.save.cash)], 232, 206, 34, GOLD, true)
		para(D.info, 232, 330, 760, 26, DIM)
	elif cur == "paint":
		var c := int(f.get("paint", 0))
		var x := 232.0
		var pts := {"paint": true, "paint_s": false, "paint_m": false, "paint_t": false}
		for n in ["slide", "barrel", "cyl", "mag", "trigger"]:
			if G.models.guns.has(g + ":" + n):
				pts[Gun.Deco.slot(n)] = true
		if not pts.get(part, false):
			part = "paint"
		for q in Data.PARTS:
			if pts[q[0]]:
				var b := button(q[1], func(): part = q[0]; draw(), 21, 190, 46)
				skin(b, Color(0.105, 0.300, 0.680) if part == q[0] else DEEP, Color(0.100, 0.200, 0.380), 12, BLUE if part == q[0] else EDGE)
				put(b, x, 60, 190, 46)
				x += 198
		if part != "paint":
			c = int(f.get(part, -1))
			var b := button("Same as the gun", func(): G.game.fit_gun(g, part, -1, 0, "Same"), 21, 200, 46)
			skin(b, Color(0.105, 0.300, 0.680) if c < 0 else DEEP, Color(0.100, 0.200, 0.380), 12, GOLD if c < 0 else EDGE)
			put(b, 1064, 60, 200, 46)
		var at: Texture2D = pic("paints")
		for i in Data.PAINT.size():
			var p: Array = Data.PAINT[i]
			var X := 232.0 + (i % 9) * 115
			var Y := 118.0 + (i / 9) * 84
			var b := button("", func(): G.game.fit_gun(g, part, i, 0, p[0]), 20, 108, 77)
			skin(b, DEEP, CARD, 10, GOLD if c == i else EDGE, BLUE, 5 if c == i else 2)
			put(b, X, Y, 108, 77)
			if at:
				var t := AtlasTexture.new()
				t.atlas = at
				t.region = Rect2((i % 8) * 128, (i / 8) * 88, 128, 88)
				image(t, 6, 6, 96, 65, b, true)
		text(main, "As it is on the rest of the gun" if c < 0 else Data.PAINT[c][0], 232, 118 + ((Data.PAINT.size() + 8) / 9) * 84 + 2, 26, GOLD, true)
	else:
		var R: Array = []
		for o in (Data.FIT[cur] if cur != "shine" else Data.SHINE):
			if o[0] == "" or cur == "shine" or Data.can_fit(g, cur, o[0]):
				var inf: String = Data.FIT_INFO.get(o[0], "")
				if cur == "ammo" and o[0] == "less" and Data.shells(g):
					inf = "Beanbags. Knocks them down, they give up"
				if cur == "count" and o[0] == "on":
					inf = "A little display on the left side counts who this gun put down. So far: %d" % Gun.kills_of(g)
				if cur == "shine":
					inf = {"": "As the maker sent it", "matte": "Flat, no glare", "satin": "Soft shine", "mirror": "You can fix your hair in it", "worn": "Years in a holster", "spark": "It catches the light"}[o[0]]
				var nm: String = "Beanbag" if cur == "ammo" and o[0] == "less" and Data.shells(g) else o[1]
				var im: String = "g_" + o[0]
				match cur:
					"tip":
						im = "g_" + str(D.get("tip", "Supp")) if o[0] == "on" else im
					"charm":
						im = "g_C_" + o[0]
					"stick":
						im = "s_" + o[0]
					"engrave", "count", "shine", "trace":
						im = ""
				R.append([o[0], nm, o[2], inf, im])
		cards(R, str(f.get(cur, "")), "%s:%s:" % [g, cur], func(id, price, l): G.game.fit_gun(g, cur, id, price, l))
	put(button("Back", func(): bench = ""; draw(), 26, 200, 62), 0, 646, 200, 62)
	if own:
		put(button("Strip it back", func(): G.save.fit.erase(g); G.write(); G.game.refit(g); draw(), 24, 220, 62), 214, 646, 220, 62)
	var T := Data.tuned(g, f)
	bar(main, "Damage", (T.dmg * T.get("pellets", 1) if not bench in ["Rpg", "Gl06", "M79", "Flamer"] else 165.0) / 165.0, 470, 662, 250)
	bar(main, "Holds", sqrt(T.mag / 100.0), 470, 690, 250)
	bar(main, "Speed", 0.085 / T.rate, 770, 662, 250)
	bar(main, "Kick", T.kick / 3.0, 770, 690, 250)
# a random look, only with what is free or already yours
func surprise(g: String) -> void:
	var f: Dictionary = G.save.fit.get(g, {}).duplicate()
	var n: int = Data.PAINT.size()
	f.paint = 1 + randi() % (n - 1)
	for k in ["paint_s", "paint_m", "paint_t"]:
		f[k] = randi() % n if randf() < 0.55 else -1
	for k in ["shine", "stick", "engrave", "charm"]:
		var L: Array = (Data.SHINE if k == "shine" else Data.FIT[k]).filter(func(o): return o[2] == 0 or G.opts.unlock or "%s:%s:%s" % [g, k, o[0]] in G.save.own)
		f[k] = L.pick_random()[0]
	G.save.fit[g] = f
	G.write()
	G.ui("rack", 0.5)
	G.game.refit(g)
	G.game.redraw()
# the same finish on everything you own
func everywhere(g: String) -> void:
	var f: Dictionary = G.save.fit.get(g, {})
	for o in Data.GUNS:
		if o != g and G.game.owns(o):
			if not G.save.fit.has(o):
				G.save.fit[o] = {}
			for k in ["paint", "paint_s", "paint_m", "paint_t"]:
				G.save.fit[o][k] = f.get(k, 0 if k == "paint" else -1)
			if f.get("shine", "") == "" or "%s:shine:%s" % [o, f.get("shine", "")] in G.save.own or G.opts.unlock:
				G.save.fit[o].shine = f.get("shine", "")
	G.write()
	for o in Data.GUNS:
		if G.game.owns(o):
			G.game.refit(o)
	G.ui("rack", 0.5)
	G.game.toast("Same finish on every gun you own")
	G.game.redraw()
func p_officer() -> void:
	text(main, "Your officer", 0, 0, 40, TXT, true)
	var cur := shelves("officer", [["head", "Headgear"], ["face", "Face"], ["vt", "Vest"], ["patch", "Vest patch"], ["tape", "Name tape"], ["sleeve", "Shoulder badge"], ["ride", "Your cruiser"], ["ridec", "Cruiser paint"], ["uni", "Uniform"], ["vest", "Gear colour"], ["glove", "Gloves"], ["skin", "Skin"]])
	if Data.LOOK.has(cur) or cur == "ridec":
		var L: Array = Data.LOOK[cur][1] if cur != "ridec" else Data.CARPAINT
		var on := clampi(int(G.save.look.get(cur, 0)), 0, L.size() - 1)
		for i in L.size():
			var c = L[i][1]
			if cur == "skin":
				var s: Color = c if c != null else Color(1, 1, 1)
				c = Color(0.46 * s.r, 0.25 * s.g, 0.17 * s.b)
			swatch(c, null, 232.0 + (i % 8) * 100, 62 + (i / 8) * 68, on == i, func(): G.game.wear_it(cur, i, 0, ""), 90)
		text(main, L[on][0] if L[on][0] != "" else "As it left the factory", 232, 146 + ((L.size() - 1) / 8) * 68, 28, GOLD, true)
		if cur == "ridec":
			para("Goes on every unmarked car you pick as your cruiser. Marked police cars keep their lettering.", 232, 196 + ((L.size() - 1) / 8) * 68, 780, 24, DIM)
	else:
		var R: Array = []
		for o in {"head": Gear.HEAD, "face": Gear.FACE, "vt": Gear.VEST, "patch": Gear.PATCH, "tape": Gear.TAPE, "sleeve": Gear.SLEEVE, "ride": Gear.RIDE}[cur]:
			if cur in ["patch", "tape", "sleeve"]:
				var n := R.size() - (1 if cur == "tape" else 1 if cur == "sleeve" and R.size() > 1 else 0)
				R.append([o[0], o[1], o[2] if o.size() > 2 else 0, "", "p_%s%d" % [cur, n] if n >= 0 and o[0] != "none" else ""])
				continue
			R.append([o[0], o[1], o[2] if o.size() > 2 else 0, o[3] if o.size() > 3 else "", ("c_Police" if o[0] == "" else "c_" + o[0]) if cur == "ride" else "g_" + o[0]])
		cards(R, str(G.save.look.get(cur, "")), "wear:%s:" % cur, func(id, price, l): G.game.wear_it(cur, id, price, l))
	put(button("Back", func(): bench = ""; draw(), 26, 200, 62), 0, 646, 200, 62)

# ---- calibration
const FIT_STEPS := [["Stand like a T", "Stand up straight and look ahead. Hold both arms straight out to the sides, then squeeze both triggers together.\n\nThis measures your height and your arms. Playing seated? Turn on the seated height boost in Settings first."],
	["Let your arms hang", "Drop both arms and let them hang loose at your sides. Squeeze both triggers.\n\nYour holsters and belt go exactly where your hands land."],
	["Point like a pistol", "Look at the blue dot below. Hold your right hand the way you'd really aim a pistol at it, then squeeze the right trigger.\n\nThis sets how guns sit in your hand."]]
func p_calibrate() -> void:
	if cal > 2:
		return p_fit()
	var s: Array = FIT_STEPS[cal]
	for i in 3:
		flat(main, i * 82, 14, 74, 10, box(BLUE if cal >= i else Color(0.15, 0.20, 0.30), 5, 0))
	put(label("Step %d of 3" % (cal + 1), 24, BLUE, true), 0, 36)
	put(label(s[0], 54, TXT, true), 0, 70)
	para(s[1], 0, 156, 900, 30, TXT)
	if cal == 2:
		var d := Panel.new()
		d.add_theme_stylebox_override("panel", box(BLUE, 26, 6, TXT))
		put(d, 624, 500, 52, 52)
		dot = d
	if cal > 0:
		put(button("Start again", func(): cal = 0; draw(), 26, 240, 68), 0, 645)
	put(button("Skip this step", func(): cal += 1; draw(), 26, 260, 68), 256, 645)
# fine tuning, with your own body standing next to the screen
func p_fit() -> void:
	text(main, "Look at your double. Move your hands: it should move just like you.", 0, 0, 27, TXT)
	var X := 520.0
	var s := 92.0
	step("Hands forward", "hand_f", 1.0, -8, 8, "%d cm", 0, 56)
	step("Hands up", "hand_u", 1.0, -8, 8, "%d cm", X, 56)
	step("Hand size", "hand_s", 0.05, 0.8, 1.25, "%d%%", 0, 56 + s, 100.0)
	step("Arm length", "arm", 0.02, 0.8, 1.3, "%d%%", X, 56 + s, 100.0)
	step("Gun tilt", "gun_angle", 2.0, -45, 45, "%d°", 0, 56 + s * 2)
	step("Gun turned in", "gun_yaw", 2.0, -30, 30, "%d°", X, 56 + s * 2)
	step("Eye height", "eye", 0.01, 1.25, 2.05, "%d cm", 0, 56 + s * 3, 100.0)
	step("Holster height", "hip", 0.01, 0.42, 0.66, "%d cm", X, 56 + s * 3, 100.0 * float(G.opts.eye))
	para("Changes show straight away and save by themselves.", 0, 56 + s * 4 + 6, 1000, 24)
	put(button("Measure me again", func(): cal = 0; draw(), 26, 290, 68), 0, 645)
	put(button("Done", func(): G.game.calibrated(), 28, 240, 68), 306, 645)
func step(tx: String, k: String, by: float, lo: float, hi: float, f: String, x: float, y: float, mul := 1.0) -> void:
	flat(main, x, y, 506, 76, box(CARD, 14, 2, EDGE))
	text(main, tx, x + 18, y + 22, 23)
	for s in [-1, 1]:
		var b := button("–" if s < 0 else "+", func(): G.opts[k] = clampf(snappedf(float(G.opts[k]) + by * s, by * 0.5), lo, hi); G.opts.fitted = true; G.write(); draw(), 28, 52, 56)
		skin(b, Color(0.095, 0.135, 0.210), Color(0.100, 0.220, 0.420), 12)
		put(b, x + (268 if s < 0 else 444), y + 10, 52, 56)
	text(main, f % int(round(float(G.opts[k]) * mul)), x + 322, y + 22, 24, GOLD, true, 120, HORIZONTAL_ALIGNMENT_CENTER)
func dot_at() -> Vector3:
	var u := (dot.global_position + dot.size * 0.5) / Vector2(size_px) if is_instance_valid(dot) else Vector2(0.5, 0.7)
	return to_global(Vector3((u.x - 0.5) * size_m.x, (0.5 - u.y) * size_m.y, 0))
