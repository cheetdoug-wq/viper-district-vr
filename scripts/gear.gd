extends RefCounted
const MT := preload("res://scripts/paint.gd")
# Things an officer wears: hats, masks, armour and patches, hung on the bones of a body.
# [id, name, price, what it does]
const HEAD := [["", "Nothing", 0, ""], ["H_Cap", "Police cap", 0, "Looks the part"], ["H_Ball", "Baseball cap", 150, "Off duty"], ["H_Helm", "SWAT helmet", 900, "Head hits hurt less, goggles cut flashbangs"], ["H_Nvg", "Night vision helmet", 1800, "Grab it on your forehead to see in the dark"]]
const FACE := [["", "Nothing", 0, ""], ["F_Avi", "Aviators", 150, "Flashbangs blind you for less time"], ["F_Shade", "Shades", 150, "Flashbangs blind you for less time"], ["F_Pixel", "Pixel shades", 300, "Deal with it"], ["F_Gas", "Gas mask", 500, "Fire and smoke hurt you half as much"], ["F_Clown", "Clown mask", 400, "Suspects lose their nerve sooner"], ["F_Skull", "Horned skull", 600, "Suspects lose their nerve sooner"], ["F_Oni", "Oni half mask", 600, "Suspects lose their nerve sooner"]]
const VEST := [["light", "Light", 0, "Run faster, less armour"], ["", "Standard", 0, "The normal vest"], ["heavy", "Heavy plates", 1200, "A lot more armour, but slower"]]
const PATCH := [["", "POLICE"], ["SWAT", "SWAT"], ["SHERIFF", "SHERIFF"], ["K-9 UNIT", "K-9 UNIT"], ["GANG UNIT", "GANG UNIT"], ["RIOT", "RIOT"], ["MEDIC", "MEDIC"], ["VIPER HUNTER", "VIPER HUNTER"]]
const RIDE := [["", "Police cruiser", 0, "Quick, easy to throw around"], ["PoliceSUV", "Police SUV", 1500, "Heavy: made for ramming"], ["Muscle", "Unmarked muscle car", 3000, "The fastest thing in the garage"]]
const SCARY := ["F_Clown", "F_Skull", "F_Oni"]
static func look() -> Dictionary:
	return G.save.look
static func has(k: String, id: String) -> bool:
	return str(look().get(k, "")) == id
static func ride() -> String:
	var r := str(look().get("ride", ""))
	return r if r in ["PoliceSUV", "Muscle"] else "Police"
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
	var t := str(l.get("patch", ""))
	if t != "":
		var by := Vector3(0, 1.385, -0.1665) if heavy else Vector3(0, 1.392, -0.1555)
		var back := Basis(Vector3.UP, PI)
		var p: MeshInstance3D = put.call("Spine2", "V_Patch", Transform3D(back.scaled(Vector3(1.0, 1.08, 1.0)), by))
		words(p, t, 0.236, 0.056, 0.0036)
		var q: MeshInstance3D = put.call("Spine2", "V_Patch", Transform3D(Basis(Vector3.RIGHT, 0.0 if heavy else -0.10).scaled(Vector3(0.90 if heavy else 1.0, 0.86 if heavy else 1.08, 1.0)), Vector3(0, 1.362, 0.1590) if heavy else Vector3(0, 1.388, 0.1450)))
		words(q, t, 0.236, 0.056, 0.0036)
	b.push()
static func words(on: Node3D, t: String, w: float, h: float, z: float) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	l.modulate = {"MEDIC": Color(0.80, 0.16, 0.14), "SHERIFF": Color(0.80, 0.62, 0.20), "VIPER HUNTER": Color(0.35, 0.72, 0.22)}.get(t, Color(0.74, 0.75, 0.76))
	var f := ThemeDB.fallback_font
	var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	l.pixel_size = minf(w / s.x, h / (s.y * 0.72))
	l.position.z = z
	on.add_child(l)
static func bare(b: Body, on: bool) -> void:  # hidden together with your body
	for c in b.skel.get_children():
		if String(c.name).begins_with("Gear"):
			c.visible = on
