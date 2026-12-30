extends RefCounted
const MT := preload("res://scripts/paint.gd")
# Things an officer wears: hats, masks, armour and patches, hung on the bones of a body.
# [id, name, price, what it does]
const HEAD := [["", "Nothing", 0, ""], ["H_Cap", "Police cap", 0, "Looks the part"], ["H_Ball", "Baseball cap", 150, "Off duty"], ["H_Helm", "SWAT helmet", 900, "Head hits hurt less, goggles cut flashbangs"], ["H_Nvg", "Night vision helmet", 1800, "Grab it on your forehead to see in the dark"]]
const FACE := [["", "Nothing", 0, ""], ["F_Avi", "Aviators", 150, "Flashbangs blind you for less time"], ["F_Shade", "Shades", 150, "Flashbangs blind you for less time"], ["F_Pixel", "Pixel shades", 300, "Deal with it"], ["F_Gas", "Gas mask", 500, "Fire and smoke hurt you half as much"], ["F_Clown", "Clown mask", 400, "Suspects lose their nerve sooner"], ["F_Skull", "Horned skull", 600, "Suspects lose their nerve sooner"], ["F_Oni", "Oni half mask", 600, "Suspects lose their nerve sooner"]]
const VEST := [["light", "Light", 0, "Run faster, less armour"], ["", "Standard", 0, "The normal vest"], ["heavy", "Heavy plates", 1200, "A lot more armour, but slower"]]
const PATCH := [["", "POLICE"], ["SWAT", "SWAT"], ["SHERIFF", "SHERIFF"], ["K-9 UNIT", "K-9 UNIT"], ["GANG UNIT", "GANG UNIT"], ["RIOT", "RIOT"], ["MEDIC", "MEDIC"], ["VIPER HUNTER", "VIPER HUNTER"], ["FEDERAL AGENT", "Federal agent", 200], ["BOMB SQUAD", "Bomb squad", 200], ["HOMICIDE", "Homicide", 200], ["DETECTIVE", "Detective", 200], ["AIR SUPPORT", "Air support", 200], ["SEARCH & RESCUE", "Search & rescue", 200], ["GOOD COP", "Good cop", 300], ["DONUT PATROL", "Donut patrol", 500]]
# a name tape on the chest and a badge on both shoulders
const TAPE := [["", "No name"], ["VIPER", "Viper", 100], ["GHOST", "Ghost", 100], ["REAPER", "Reaper", 100], ["MAVERICK", "Maverick", 100], ["HAMMER", "Hammer", 100], ["BEAR", "Bear", 100], ["DUKE", "Duke", 100], ["ROOKIE", "Rookie", 100], ["SARGE", "Sarge", 100], ["WOLF", "Wolf", 100], ["ACE", "Ace", 100], ["TANK", "Tank", 100], ["ANGEL", "Angel", 100], ["COBRA", "Cobra", 100], ["DOC", "Doc", 100], ["BOSS", "Boss", 100]]
const SLEEVE := [["", "Viper District"], ["none", "Nothing"], ["TAC", "Special tactics", 150], ["FLAG", "Flag", 150], ["SKULL", "No mercy", 250], ["SNAKE", "Viper hunter", 250], ["DOG", "Canine unit", 150], ["STAR", "Sheriff", 150], ["WING", "Air support", 150]]
const RIDE := [["", "Police cruiser", 0, "Quick, easy to throw around"], ["PoliceSUV", "Police SUV", 1500, "Heavy: made for ramming"], ["Muscle", "Unmarked muscle", 3000, "Loud, wide and quick"], ["Classic", "Classic cruiser", 800, "An old hand from the nineties"], ["Taxi", "Undercover taxi", 1200, "Nobody looks twice"], ["Saloon", "Unmarked saloon", 2500, "Smooth and heavy"], ["Turbo", "Turbo coupe", 6000, "Light tail, big boost"], ["Skyline", "Street racer", 8000, "Seized at a street race. Yours now."], ["Lowrider", "Hot rod", 5000, "All engine"]]
const SCARY := ["F_Clown", "F_Skull", "F_Oni"]
static func look() -> Dictionary:
	return G.save.look
static func has(k: String, id: String) -> bool:
	return str(look().get(k, "")) == id
static func ride() -> String:
	var r := str(look().get("ride", ""))
	return r if index(RIDE, r) > 0 else "Police"
static func scary() -> bool:
	return str(look().get("face", "")) in SCARY
static func dims_flash() -> bool:
	return str(look().get("face", "")) in ["F_Avi", "F_Shade"] or has("head", "H_Helm")
static func hard_hat() -> bool:
	return str(look().get("head", "")) in ["H_Helm", "H_Nvg"]
static func speed() -> float:
	return 1.12 if has("vt", "light") else 0.90 if has("vt", "heavy") else 1.0
static func plates() -> float:
	return -30.0 if has("vt", "light") else 60.0 if has("vt", "heavy") else 0.0

# put it all on; head = also what sits on the head (never on your own body: the camera is in there)
static func dress(b: Body, l: Dictionary, head: bool) -> void:
	for c in b.skel.get_children():
		if String(c.name).begins_with("Gear"):
			b.skel.remove_child(c)
			c.queue_free()
	var V: Array = Data.LOOK.vest[1]
	var dye = V[clampi(int(l.get("vest", 0)), 0, V.size() - 1)][1]
	var put := func(bone: String, m: String, at: Transform3D) -> MeshInstance3D:
		var a := b.skel.get_node_or_null("Gear" + bone) as BoneAttachment3D
		if a == null:
			a = BoneAttachment3D.new()
			a.name = "Gear" + bone
			a.bone_name = bone
			b.skel.add_child(a)
		var mi := MT.inst(G.mesh(m))
		mi.transform = (Body.rest[bone] as Transform3D).affine_inverse() * at
		a.add_child(mi)
		if m.begins_with("V_") and dye != null:
			for i in mi.mesh.get_surface_count():
				var c: Color = dye
				mi.set_surface_override_material(i, MT.plain(c if mi.mesh.surface_get_name(i) == "Nylon" else c.lightened(0.12)))
		return mi
	if head:
		var h := str(l.get("head", ""))
		var f := str(l.get("face", ""))
		if f != "" and G.models.guns.has(f) and not (h == "H_Helm" and f != "F_Gas"):  # the helmet has goggles and a face guard already
			put.call("Head", f, Transform3D())
		if h != "" and G.models.guns.has(h):
			put.call("Head", h, Transform3D())
			b.mask.x &= ~4  # the hair under it
		else:
			b.mask.x |= 4
	var vt := str(l.get("vt", ""))
	var heavy := vt == "heavy"
	if heavy:
		put.call("Spine2", "V_Front", Transform3D())
		put.call("Spine2", "V_Back", Transform3D())
		if head:
			put.call("Spine2", "V_Collar", Transform3D())
		for s in ["Left", "Right"]:
			var a: Vector3 = Body.rest[s + "Arm"].origin
			var y: Vector3 = (a - Body.rest[s + "ForeArm"].origin).normalized()
			var z := (Vector3(1.0 if a.x > 0 else -1.0, 0.25, 0) - y * Vector3(1.0 if a.x > 0 else -1.0, 0.25, 0).dot(y)).normalized()
			put.call(s + "Arm", "V_Arm", Transform3D(Basis(y.cross(z), y, z), a + z * 0.072))
	var sew := func(bone: String, mesh: ArrayMesh, mat: String, at: Transform3D) -> void:
		var mi: MeshInstance3D = put.call(bone, "V_Patch", at)
		mi.mesh = mesh
		mi.set_surface_override_material(0, MT.get_mat(mat, true))
		mi.visibility_range_end = 25.0
	var n := index(PATCH, str(l.get("patch", "")))
	var big := cloth("a%d" % n, 0.250, 0.0625, 0, Rect2((n % 2) * 0.5, (n / 2) * 0.125, 0.5, 0.125), 0.55)
	var back := Basis(Vector3.UP, PI)
	sew.call("Spine2", big, "V_PatchA", Transform3D(back.scaled(Vector3(1.0, 1.12, 1.0)), Vector3(0, 1.385, -0.1700) if heavy else Vector3(0, 1.392, -0.1590)))
	sew.call("Spine2", big, "V_PatchA", Transform3D(Basis(Vector3.RIGHT, 0.0 if heavy else -0.10).scaled(Vector3(0.90, 1.0, 1.0)), Vector3(0, 1.366, 0.1625) if heavy else Vector3(0, 1.390, 0.1480)))
	n = index(TAPE, str(l.get("tape", ""))) - 1
	if n >= 0:
		var small := cloth("n%d" % n, 0.118, 0.0295, 1, Rect2((n % 2) * 0.5, (n / 2) * 0.125, 0.5, 0.125), 0.3)
		sew.call("Spine2", small, "V_PatchN", Transform3D(Basis(Vector3.RIGHT, 0.0 if heavy else -0.10), Vector3(0.052, 1.312, 0.1665) if heavy else Vector3(0.056, 1.338, 0.1505)))
	n = index(SLEEVE, str(l.get("sleeve", "")))
	if n != 1:
		n = maxi(0, n - 1)
		var badge := cloth("s%d" % n, 0.084, 0.084, 4 if n == 2 else 2 if n == 0 else 3, Rect2((n % 4) * 0.25, (n / 4) * 0.5, 0.25, 0.5), 9.0)
		for s in ["Left", "Right"]:
			var a: Vector3 = Body.rest[s + "Arm"].origin
			var y: Vector3 = (a - Body.rest[s + "ForeArm"].origin).normalized()
			var o := Vector3(1.0 if a.x > 0 else -1.0, 0.25, 0)
			var z := (o - y * o.dot(y)).normalized()
			sew.call(s + "Arm", badge, "V_PatchS", Transform3D(Basis(y.cross(z), y, z), a + z * (0.090 if heavy else 0.0800) - y * (0.085 if heavy else 0.095)))
	b.push()
static func index(L: Array, id: String) -> int:
	for i in L.size():
		if L[i][0] == id:
			return i
	return 0
# a sewn-on piece of cloth: rounded, shield, round or flag outline, bent round what it sits on
static var cloths := {}
static func cloth(key: String, w: float, h: float, form: int, uv: Rect2, bend: float) -> ArrayMesh:
	if cloths.has(key):
		return cloths[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: Array = []
	for i in 25:
		var x := -cos(i / 24.0 * PI)  # finer towards the ends, where the outline turns
		var t := 1.0
		var b := -1.0
		var r := 22.0 / 64.0 if form == 0 else 0.14
		var asp := w / h
		match form:
			0, 1:
				var q := maxf(0.0, (absf(x) * asp - (asp - r)) / r)
				t = 1.0 - r * (1.0 - sqrt(maxf(0.0, 1.0 - q * q)))
				b = -t
			2:
				x *= 0.86
				t = 0.93 - 0.10 * cos(absf(x) * TAU)
				b = -(0.95 - 1.05 * pow(absf(x) / 0.86, 2.6))
			3:
				x *= 0.985
				t = sqrt(maxf(0.0, 0.970 - x * x))
				b = -t
			4:
				x *= 0.985
				t = 0.60
				b = -0.60
		cols.append([x, t, b])
	var put := func(x: float, y: float, z: float, n: Vector3):
		st.set_uv(Vector2(uv.position.x + uv.size.x * (x * 0.5 + 0.5), uv.position.y + uv.size.y * (0.5 - y * 0.5)))
		st.set_normal(n)
		var px := x * w * 0.5
		st.add_vertex(Vector3(px, y * h * 0.5, z - bend * px * px))
	for i in 24:
		var p: Array = cols[i]
		var q: Array = cols[i + 1]
		var n0 := Vector3(bend * p[0] * w, 0, 1).normalized()
		var n1 := Vector3(bend * q[0] * w, 0, 1).normalized()
		for v in [[p, 1, n0], [q, 1, n1], [q, 2, n1], [p, 1, n0], [q, 2, n1], [p, 2, n0]]:
			put.call(v[0][0], v[0][v[1]], 0.0, v[2])
		for k in [1, 2]:  # the thickness of the cloth
			var up := Vector3(0, 1.0 if k == 1 else -1.0, 0)
			var A: Array = [[p, 0.0], [p, -0.0045], [q, -0.0045], [p, 0.0], [q, -0.0045], [q, 0.0]]
			for v in A:
				put.call(v[0][0], v[0][k], v[1], up)
	cloths[key] = st.commit()
	return cloths[key]
static func bare(b: Body, on: bool) -> void:  # hidden together with your body
	for c in b.skel.get_children():
		if String(c.name).begins_with("Gear"):
			c.visible = on
