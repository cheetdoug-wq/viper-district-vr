extends Node3D
# First start of the small APK: downloads the game from the repository, then starts it.
const URL := "https://raw.githubusercontent.com/cheetdoug-wq/viper-district-vr/main/update/version.json"
const Boot := preload("res://scripts/boot.gd")
var url := URL
var http: HTTPRequest
var jobs: Array = []  # what is left to fetch: {url, sha256, size, to}
var news := {}
var state := "list"  # list, get, check, wait, done, full
var total := 0.0
var have := 0.0
var last_n := 0
var still := 0.0
var wait_t := 0.0
var sum := ""
var task := -1
var rate := 72.0
var cam: Camera3D
var board: Node3D
var placed := 0
var big: Label3D
var small: Label3D
var bar: MeshInstance3D
var xr: XRInterface
func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.02, 0.03, 0.05)
	add_child(we)
	xr = XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		var o := XROrigin3D.new()
		add_child(o)
		cam = XRCamera3D.new()
		o.add_child(cam)
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		xr.session_begun.connect(func(): var r: float = xr.get_display_refresh_rate(); if r >= 60: rate = r)
	else:
		cam = Camera3D.new()
		cam.position.y = 1.6
		add_child(cam)
	DisplayServer.screen_set_keep_on(true)
	board = Node3D.new()
	add_child(board)
	board.position = Vector3(0, 1.6, -2.2)
	line("VIPER DISTRICT", 110, 0.42, Color(0.95, 0.97, 1.0), true)
	big = line("", 62, 0.12, Color(1.0, 0.78, 0.28), true)
	small = line("", 40, -0.30, Color(0.72, 0.79, 0.90), false)
	quad(Vector2(1.6, 0.06), Color(0.10, 0.14, 0.21), 0.0)
	bar = quad(Vector2(1.6, 0.06), Color(0.12, 0.42, 0.95), 0.002)
	fill(0.0)
	http = HTTPRequest.new()
	http.use_threads = true
	add_child(http)
	http.request_completed.connect(got)
	if OS.is_debug_build() and OS.has_environment("VIPER_URL"):  # tests
		url = OS.get_environment("VIPER_URL")
	list()
func line(t: String, size: int, y: float, c: Color, bold: bool) -> Label3D:
	var l := Label3D.new()
	l.font = load("res://font/ui_bold.ttf" if bold else "res://font/ui.ttf") if ResourceLoader.exists("res://font/ui.ttf") else null
	l.text = t
	l.font_size = size
	l.pixel_size = 0.0016
	l.outline_size = 0
	l.modulate = c
	l.width = 1300
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position.y = y
	board.add_child(l)
	return l
func quad(s: Vector2, c: Color, z: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.mesh.size = s
	var k := StandardMaterial3D.new()
	k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.albedo_color = c
	m.material_override = k
	m.position.z = z
	board.add_child(m)
	return m
func fill(k: float) -> void:
	k = clampf(k, 0.001, 1.0)
	bar.scale.x = k
	bar.position.x = -0.8 * (1.0 - k)

func list() -> void:
	state = "list"
	http.download_file = ""
	http.timeout = 20.0
	big.text = "Getting ready"
	small.text = "This happens once. Stay on Wi-Fi and keep the headset on."
	if http.request(url + "?t=%d" % int(Time.get_unix_time_from_system())) != OK:
		again()
func again() -> void:
	state = "wait"
	wait_t = 5.0
	big.text = "No connection. Trying again…"
	small.text = "Check that the headset is on Wi-Fi. What is already downloaded stays."
func plan(d: Dictionary) -> void:
	news = d
	jobs = []
	total = 0.0
	have = 0.0
	for i in d.full.size():
		add(d.full[i], "user://base/base%d_%d.pck" % [int(d.base), i])
	for i in d.parts.size():
		add(d.parts[i], "user://patch/b%d_%d.pck" % [int(d.build), i])
	var room := DirAccess.open("user://").get_space_left()
	if room > 0 and room < total - have + 150e6:
		state = "full"
		big.text = "Not enough space"
		small.text = "Free up about %.1f GB on the headset, then open the game again." % ((total - have + 150e6) / 1e9)
		return
	step()
func add(p: Dictionary, to: String) -> void:
	total += float(p.size)
	# the name only exists once the file was complete and correct
	if FileAccess.file_exists(to) and Boot.read(to + ".json").get("sha256", "") == p.sha256:
		have += float(p.size)
	else:
		jobs.append({"url": str(p.url), "sha256": str(p.sha256), "size": int(p.size), "to": to})
func step() -> void:
	if jobs.is_empty():
		finish()
		return
	state = "get"
	still = 0.0
	last_n = 0
	var j: Dictionary = jobs[0]
	DirAccess.make_dir_recursive_absolute(j.to.get_base_dir())
	http.timeout = 0.0
	http.download_file = j.to + ".part"
	if not j.url.begins_with(url.get_base_dir() + "/") or http.request(j.url) != OK:
		again()
func got(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if res != HTTPRequest.RESULT_SUCCESS or code != 200:
		again()
	elif state == "list":
		var d = JSON.parse_string(body.get_string_from_utf8())
		if d is Dictionary and d.get("full", []) is Array and d.get("full", []).size() and d.get("parts", []) is Array:
			plan(d)
		else:
			again()
	elif state == "get":
		state = "check"
		sum = ""
		var f: String = jobs[0].to + ".part"
		task = WorkerThreadPool.add_task(func(): sum = FileAccess.get_sha256(f))
func checked() -> void:
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	var j: Dictionary = jobs[0]
	if sum != j.sha256:
		DirAccess.remove_absolute(j.to + ".part")
		again()
		return
	DirAccess.rename_absolute(j.to + ".part", j.to)
	Boot.write(j.to + ".json", {"sha256": j.sha256})
	have += float(j.size)
	jobs.pop_front()
	step()
func finish() -> void:
	state = "done"
	big.text = "Starting the game"
	small.text = ""
	fill(1.0)
	var b := []
	for i in news.full.size():
		b.append("base%d_%d.pck" % [int(news.base), i])
	var p := []
	for i in news.parts.size():
		p.append("b%d_%d.pck" % [int(news.build), i])
	Boot.write(Boot.FILE, {"ready": true, "build": int(news.build), "base": int(news.base), "version": news.get("version", ""), "files": p, "tries": 0})
	Boot.write(Boot.BASE, {"ready": true, "files": b})
	for i in 6:
		await get_tree().process_frame
	if not Boot.mount():
		big.text = "Almost there"
		small.text = "Close the game and open it again."
		return
	Engine.remove_meta("empty")
	# G started empty: now that everything is there it can load
	var g := get_node("/root/G")
	g.call("_ready")
	g.set_process(true)
	g.rate = rate
	Engine.physics_ticks_per_second = int(round(rate))
	get_tree().change_scene_to_file("res://main.tscn")
func _process(dt: float) -> void:
	if state == "wait":
		wait_t -= dt
		if wait_t <= 0.0:
			list()
	elif state == "check" and task >= 0 and WorkerThreadPool.is_task_completed(task):
		checked()
	elif state == "get":
		var n := http.get_downloaded_bytes()
		still = 0.0 if n != last_n else still + dt
		last_n = n
		if still > 30.0:  # the connection died without saying so
			http.cancel_request()
			again()
			return
	if state in ["get", "check"]:
		var k := (have + (float(last_n) if state == "get" else float(jobs[0].size))) / maxf(1.0, total)
		fill(k)
		big.text = "Downloading the game   %d%%" % int(100.0 * k)
		small.text = "%d of %d MB\nThis happens once. Stay on Wi-Fi and keep the headset on." % [int(k * total / 1e6), int(total / 1e6)]
	# in front of wherever they look when it starts, and again if they turn away
	if cam is XRCamera3D:
		var f := -cam.global_basis.z
		f.y = 0
		var to := board.global_position - cam.global_position
		to.y = 0
		if f.length() > 0.2 and (placed < 30 or f.normalized().dot(to.normalized()) < 0.55):
			placed += 1
			board.global_position = cam.global_position + f.normalized() * 2.2
			board.rotation.y = atan2(-f.x, -f.z)
