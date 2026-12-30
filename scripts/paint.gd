extends RefCounted
# Read this before touching mats.gd or g.gd: those two load before an update is switched on, so an update can never change them.
# Everything about materials therefore lives here, and the game never asks mats.gd.
# Every surface in the game gets its material here, by name.
static var flat: Dictionary
static var cache := {}
static var live: Array[WeakRef] = []
static var vol := {}
static var sh := {}
static var blank: Texture2D
static var tiles := {}
const EXTRA := {"Nylon": [0.036, 0.037, 0.040, 0.82, 0.0, 1, 0], "Webbing": [0.062, 0.063, 0.067, 0.9, 0.0, 1, 0], "DiceRed": [0.36, 0.010, 0.012, 0.14, 0.0, 1, 0], "Dough": [0.42, 0.20, 0.055, 0.7, 0.0, 1, 0], "Icing": [0.72, 0.13, 0.30, 0.35, 0.0, 1, 0], "LensDark": [0.008, 0.009, 0.012, 0.06, 0.45, 1, 0], "LensNv": [0.02, 0.10, 0.03, 0.05, 0.4, 1, 0.5], "RopeGreen": [0.22, 0.22, 0.11, 0.9, 0.0, 1, 0], "GunSteel": [0.09, 0.092, 0.10, 0.34, 0.9, 1, 0], "GunDark": [0.02, 0.02, 0.022, 0.55, 0.3, 1, 0], "Copper": [0.55, 0.22, 0.10, 0.3, 1, 1, 0], "PaintBlack": [0.010, 0.011, 0.014, 0.13, 0.35, 1, 0], "PaintSilver": [0.36, 0.37, 0.37, 0.18, 0.55, 1, 0], "PaintRed": [0.36, 0.010, 0.010, 0.14, 0.25, 1, 0], "PaintGreen": [0.012, 0.075, 0.040, 0.16, 0.3, 1, 0], "PaintTeal": [0.008, 0.075, 0.11, 0.16, 0.3, 1, 0], "PaintBlue": [0.018, 0.035, 0.075, 0.18, 0.3, 1, 0], "PaintGrey": [0.055, 0.057, 0.062, 0.16, 0.4, 1, 0], "CarGlass": [0.03, 0.045, 0.05, 0.03, 0, 0.32, 0], "LightTail": [0.42, 0.006, 0.004, 0.12, 0, 1, 0.5], "LampWhite": [0.75, 0.78, 0.8, 0.08, 0.2, 1, 0.7], "PaintOrange": [0.78, 0.115, 0.004, 0.13, 0.3, 1, 0], "PaintWhite": [0.62, 0.63, 0.63, 0.14, 0.1, 1, 0], "ShellRed": [0.45, 0.02, 0.015, 0.45, 0, 1, 0]}

static func shader(n: String) -> Shader:
	if not sh.has(n):
		sh[n] = load("res://shaders/%s.gdshader" % n)
	return sh[n]

static func setup() -> void:
	flat = JSON.parse_string(FileAccess.get_file_as_string("res://gen/mats.json"))
	flat.merge(EXTRA)
	tiles = JSON.parse_string(FileAccess.get_file_as_string("res://gen/tex.json"))
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.5, 0.5, 0.75, 0.0))
	blank = ImageTexture.create_from_image(im)

static func tex(n: String) -> Texture2D:
	var p := "res://tex/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null

static func track(m: ShaderMaterial) -> ShaderMaterial:
	live.append(weakref(m))
	light(m)
	return m

static func light(m: ShaderMaterial) -> void:
	if vol.is_empty():
		return
	m.set_shader_parameter("vol_a", vol.va)
	m.set_shader_parameter("vol_b", vol.vb)
	var c: float = vol.cell
	m.set_shader_parameter("vol_o", vol.o - Vector3.ONE * c * 0.5)
	m.set_shader_parameter("vol_s", Vector3.ONE / (vol.dim * c))
	m.set_shader_parameter("vol_k", vol.scale)
	m.set_shader_parameter("vol_sd", vol.get("sun_d", Vector3.UP))
	m.set_shader_parameter("vol_sc", vol.get("sun_c", Vector3.ZERO))

static func set_volume(v: Dictionary) -> void:
	vol = v.duplicate()
	var d := Vector3i(v.dim)
	var sz := d.x * d.y * 4
	for k in ["va", "vb"]:
		var im: Array[Image] = []
		for z in d.z:
			im.append(Image.create_from_data(d.x, d.y, false, Image.FORMAT_RGBA8, (v[k] as PackedByteArray).slice(z * sz, (z + 1) * sz)))
		var t := ImageTexture3D.new()
		t.create(Image.FORMAT_RGBA8, d.x, d.y, d.z, false, im)
		vol[k] = t
	var keep: Array[WeakRef] = []
	for w in live:
		var m = w.get_ref()
		if m:
			light(m)
			keep.append(w)
	live = keep

# item = held or moving things: sample the light close to the surface
static func get_mat(n: String, item := false) -> ShaderMaterial:
	var key := n + ("*" if item else "")
	if cache.has(key):
		return cache[key]
	var m := ShaderMaterial.new()
	if n in ["SightGlass", "SightRed"]:
		m.shader = shader("sight" if n == "SightGlass" else "flat2")
		if n == "SightRed":
			m.set_shader_parameter("color", Vector3(0.02, 0.02, 0.02))
		cache[key] = m
		return m
	if n == "Nothing":
		m.shader = shader("none")
		cache[key] = m
		return m
	if n == "Burnt":
		m.shader = shader("tex2")
		m.set_shader_parameter("tex_c", tex("V_Burn0_c"))
		m.set_shader_parameter("tex_n", tex("V_Burn0_n"))
		m.set_shader_parameter("tint", Vector3.ONE * 0.45)
		cache[key] = m
		return track(m)
	if n == "VC":
		m.shader = shader("vc2" if item else "vc")
	elif flat.has(n):
		var f: Array = flat[n]
		m.shader = shader("water" if n == "WaterDeep" else "glass" if f[5] < 1 else "flat2" if item or n.begins_with("Car") else "flat")
		m.set_shader_parameter("color", Vector3(f[0], f[1], f[2]))
		m.set_shader_parameter("rough", f[3])
		m.set_shader_parameter("metal", f[4])
		m.set_shader_parameter("alpha", f[5])
		m.set_shader_parameter("glow", f[6] * 0.42)
	else:
		var b := "Signs" if n == "Screens" else "Boards" if n == "BoardsLit" else n
		var c := tex(b + "_c")
		var nn := tex(b + "_n")
		m.shader = shader("decal" if n == "Signs" else "cut" if n in ["ChainLink", "PineSnow"] else "tex2" if item or n == "Leaves" else "tex")
		m.set_shader_parameter("tex_c", c)
		m.set_shader_parameter("tex_n", nn if nn else blank)
		if tiles.has(n):
			m.set_shader_parameter("uvk", tiles[n][0])
			m.set_shader_parameter("mean", tiles[n][1])
		elif n.begins_with("Leather") or n.begins_with("Metal") or n.begins_with("Steel") or n.begins_with("Plastic"):
			m.set_shader_parameter("nk", 0.35)
		if n.begins_with("V_Cab"):
			m.set_shader_parameter("tint", Vector3.ONE * 1.9)
		if n == "V_Gore":
			m.set_shader_parameter("tint", Vector3(0.52, 0.27, 0.27))
		if n == "V_Guts":
			m.set_shader_parameter("tint", Vector3(0.34, 0.135, 0.135))
		if n.begins_with("Front") or n == "Shops":
			m.shader = shader("front")
		if n == "LogWall":
			m.set_shader_parameter("tint", Vector3(0.80, 0.64, 0.50))
		if n == "Sand":
			m.set_shader_parameter("tint", Vector3.ONE * 0.80)
		if n == "Asphalt":
			m.set_shader_parameter("tint", Vector3.ONE * 1.5)
			m.set_shader_parameter("nk", 0.45)
		if n in ["Sidewalk", "ConcreteFloor"]:
			m.set_shader_parameter("tint", Vector3.ONE * 1.15)
		if n in ["Asphalt", "Sidewalk", "Concrete", "Gravel"]:
			m.set_shader_parameter("wet", 1.0)
		if n == "Screens":
			m.set_shader_parameter("glow", 1.1)
		if n == "BoardsLit":
			m.set_shader_parameter("glow", 0.62)
		if n == "Signs":
			m.render_priority = 1
	if item:
		m.set_shader_parameter("lift", 0.10)
	cache[key] = m
	return track(m)

static func dress(mi: MeshInstance3D, item := false) -> MeshInstance3D:
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, get_mat((mi.mesh as ArrayMesh).surface_get_name(i), item))
	return mi

static func inst(mesh: Mesh, item := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dress(mi, item)

static func plain(c: Color, glow := 0.0, alpha := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("glass" if alpha < 1 else "flat2")
	m.set_shader_parameter("color", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("alpha", alpha)
	return track(m)

# simple always-lit material for screens, markers and lasers
static func glow(c: Color, tx: Texture2D = null, top := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = top
	m.disable_fog = true
	if top:
		m.render_priority = 20
	return m
