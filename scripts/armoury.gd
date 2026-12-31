extends Node3D
# The gun room: every gun in the game on its walls, sorted by kind.
# From a few steps away they are pictures, all drawn at once; close by they turn into the real thing.
const NEAR := 2.7
const FAR := 3.3
const ROWS := [1.84, 1.38, 0.90]
# left end as you face the wall, the way to the right, the way to you, length
const WALLS := {
	"east": [Vector3(19.62, 0, -21.5), Vector3(0, 0, 1), Vector3(-1, 0, 0), 12.1],
	"north": [Vector3(7.95, 0, -21.62), Vector3(1, 0, 0), Vector3(0, 0, 1), 11.5],
	"south": [Vector3(19.5, 0, -9.38), Vector3(-1, 0, 0), Vector3(0, 0, -1), 11.5],
	"west": [Vector3(7.78, 0, -9.4), Vector3(0, 0, -1), Vector3(1, 0, 0), 4.0],
	"west2": [Vector3(7.78, 0, -16.8), Vector3(0, 0, -1), Vector3(1, 0, 0), 4.7],
}
const PLAN := [["east", [2]], ["north", [3, 4]], ["south", [0, 5]], ["west2", [1]], ["west", [6]]]
const NAMES := ["PISTOLS", "SUBMACHINE GUNS", "RIFLES", "SNIPERS", "SHOTGUNS", "HEAVY", "HAND TO HAND"]
var info: Dictionary
var spots: Array = []  # gun, k, transform, instance numbers
var guns: MultiMesh
var tags: MultiMesh
var at := 0

func _ready() -> void:
	name = "GunRoom"
	info = JSON.parse_string(FileAccess.get_file_as_string("res://gen/wall.json"))
	var kinds: Array = [[], [], [], [], [], [], []]
	for g in Data.GUNS:
		if info.guns.has(g):
			kinds[Data.sort_of(g)].append(g)
	for g in Data.MELEE:
		if info.guns.has(g):
			kinds[6].append(g)
	for p in PLAN:
		var W: Array = WALLS[p[0]]
		var need: Array = p[1].map(func(k): return fit(kinds[k]))
		var free: float = W[3] - need.reduce(func(a, b): return a + b, 0.0)
		var gap: float = free / need.size()
		var x: float = gap * 0.5
		for i in need.size():
			section(W, x, need[i] + minf(gap * 0.7, 0.8), p[1][i], kinds[p[1][i]])
			x += need[i] + gap
	guns = lay(spots.size())
	tags = lay(spots.size() * 2)
	refresh()
func lay(n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	var q := QuadMesh.new()
	m.mesh = q
	m.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/board.gdshader")
	s.set_shader_parameter("tex", load("res://img/wall.png"))
	mi.material_override = s
	mi.custom_aabb = AABB(Vector3(7, 0, -22), Vector3(13, 3.2, 13))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return m
func wide(g: String) -> float:
	var r: Array = info.guns[g].r
	return maxf(r[2] - r[0], 0.27) + 0.07
# split over the rows so that each is about as long as the others
func rows(L: Array, w: float) -> Array:
	var R: Array = [[]]
	var x := 0.0
	for g in L:
		var l := wide(g)
		if x + l > w and R[-1].size():
			R.append([])
			x = 0.0
		R[-1].append(g)
		x += l
	return R
func fit(L: Array) -> float:
	var w := 0.6
	while rows(L, w).size() > ROWS.size() and w < 14.0:
		w += 0.05
	return w
func section(W: Array, x0: float, w: float, k: int, L: Array) -> void:
	var l := Label3D.new()
	l.font = load("res://font/ui_bold.ttf")
	l.font_size = 72
	l.pixel_size = 0.0026
	l.text = NAMES[k]
	l.outline_size = 0
	l.double_sided = false
	l.modulate = Color(0.98, 0.80, 0.36)
	add_child(l)
	var B := Basis(W[1], Vector3.UP, W[2])
	l.transform = Transform3D(B, W[0] + W[1] * (x0 + w * 0.5) + W[2] * 0.02 + Vector3.UP * 2.42)
	var R := rows(L, w)
	for i in R.size():
		var used: float = R[i].reduce(func(a, g): return a + wide(g), 0.0)
		var gap: float = minf((w - used) / R[i].size(), 0.25)
		var x: float = x0 + (w - used - gap * R[i].size()) * 0.5
		for g in R[i]:
			var r: Array = info.guns[g].r
			var c: float = wide(g) + gap
			var o: float = x + c * 0.5 - (r[0] + r[2]) * 0.5  # where the gun's own middle point goes
			var y: float = ROWS[i]
			if r[1] < -0.215:
				y += minf(-0.215 - r[1], 0.10)
			var T := Transform3D(B, W[0] + W[1] * o + W[2] * (0.022 - r[4]) + Vector3.UP * y)
			spots.append({"g": g, "k": "melee" if Data.MELEE.has(g) else "gun", "t": T, "mid": W[0] + W[1] * (x + c * 0.5) + W[2] * 0.02 + Vector3.UP * ROWS[i], "b": B, "r": r, "it": null, "w": 0.0, "real": false})
			x += c
# melee weapons lie on their side
static func turn(g: String) -> Basis:
	return Basis(Vector3(0, 0, 1), -PI / 2) if Data.MELEE.has(g) and g != "Chainsaw" else Basis()
func quad(m: MultiMesh, i: int, T: Transform3D, uv: Array, c: Color) -> void:
	m.set_instance_transform(i, T)
	m.set_instance_custom_data(i, Color(uv[0], uv[1], uv[2], uv[3]))
	m.set_instance_color(i, c)
func picture(i: int) -> void:
	var s: Dictionary = spots[i]
	var r: Array = s.r
	var T := Transform3D(s.b, s.t * Vector3((r[0] + r[2]) * 0.5, (r[1] + r[3]) * 0.5, 0.0))
	T.basis = T.basis * Basis.from_scale(Vector3(r[2] - r[0], r[3] - r[1], 1) if not s.real else Vector3.ZERO)
	quad(guns, i, T, info.guns[s.g].uv, Color.WHITE if G.game.owns(s.g) else Color(0.62, 0.62, 0.66))
# names, and the price of what is not yours yet
func refresh() -> void:
	for i in spots.size():
		var s: Dictionary = spots[i]
		picture(i)
		var own: bool = G.game.owns(s.g)
		var e: Dictionary = info.guns[s.g]
		var y := Vector3.UP * -0.170
		for k in 2:  # the name, and under it the price
			var uv: Array = e.price if k else e.name
			var w: float = uv[4] / 460.0
			var z: float = 0.95 * minf(1.0, wide(s.g) / w) if not (k and own) else 0.0
			quad(tags, i * 2 + k, Transform3D(s.b * Basis.from_scale(Vector3(w, info.th / 460.0, 1) * z), s.mid + y - Vector3.UP * 0.040 * k), uv, Color(1.0, 0.76, 0.28) if k else Color(0.90, 0.94, 1.0))
func tick(dt: float) -> void:
	var p: Vector3 = G.player.eye()
	var made := false
	for i in spots.size():
		var s: Dictionary = spots[i]
		var there: bool = s.it != null and is_instance_valid(s.it) and not s.it.used and s.it.free_home
		var d: float = p.distance_to(s.t.origin)
		var close: bool = d < (FAR if s.real else NEAR)
		if there:
			if not s.it.held():
				s.it.visible = close or not s.it.freeze
				if s.it.visible != s.real:
					s.real = s.it.visible
					picture(i)
			continue
		s.w -= dt
		if s.w > 0.0:
			if s.real:
				s.real = false
				picture(i)
		elif close and not made:
			made = true
			s.w = 4.0
			var it := Item.make(s.k, s.g)
			G.world.add_child(it)
			it.global_transform = Transform3D(s.b * turn(s.g), s.t.origin)
			it.freeze = true
			it.free_home = true
			it.home = it.global_transform
			s.it = it
			s.real = true
			picture(i)
func clear() -> void:
	for s in spots:
		if s.it and is_instance_valid(s.it) and not s.it.used and not s.it.held():
			s.it.queue_free()
		s.it = null
		s.real = false
		s.w = 0.0
	refresh()
