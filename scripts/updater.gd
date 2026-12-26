class_name Updater
extends Node
# Looks in the game's repository for a newer build, downloads it in the background and leaves it for the next start.
const URL := "https://raw.githubusercontent.com/cheetdoug-wq/viper-district-vr/main/update/version.json"
const DIR := "user://patch/"
var url := URL
var state := "idle"  # idle, looking, loading, ready, latest, offline, reinstall, off
var news := {}
var pct := 0
var http: HTTPRequest
var parts: Array = []
var at := 0
var good_t := 0.0
# The Meta version has everything while it is being tested. Meta's content rules don't allow dismemberment:
# set this to true before sending the game in for the store review.
const MILD := false
static func mild() -> bool:
	return store() and MILD
static func store() -> bool:
	return OS.has_feature("store")
static func info() -> Dictionary:
	if not FileAccess.file_exists(DIR + "patch.json"):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "patch.json"))
	return d if d is Dictionary else {}
static func keep(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR + "patch.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if store():
		state = "off"
		return
	http = HTTPRequest.new()
	http.use_threads = true
	http.timeout = 0.0
	add_child(http)
	http.request_completed.connect(got)
	if G.opts.updates and not OS.has_environment("SHOTS"):
		get_tree().create_timer(6.0).timeout.connect(check)
func _process(dt: float) -> void:
	# it has been running fine for a while: the update is good
	if good_t >= 0.0:
		good_t += dt
		if good_t > 12.0:
			good_t = -1.0
			var d := info()
			if int(d.get("tries", 0)) > 0:
				d.tries = 0
				keep(d)
	if state == "loading" and http:
		var all := 0.0
		var done := 0.0
		for i in parts.size():
			all += float(parts[i].size)
			done += float(parts[i].size) if i < at else float(http.get_downloaded_bytes()) if i == at else 0.0
		pct = int(100.0 * done / maxf(1.0, all))
func words() -> String:
	return {"idle": "", "looking": "Looking for updates", "loading": "Downloading %s   %d%%" % [news.get("version", ""), pct], "ready": "Version %s is ready. It starts next time you open the game." % news.get("version", ""), "latest": "You have the newest version.", "offline": "Couldn't reach the update server.", "reinstall": "Version %s needs a fresh install. Get it here: %s" % [news.get("version", ""), news.get("apk", "")], "off": "The Meta store keeps this version up to date."}[state]
func check() -> void:
	if state in ["looking", "loading", "off"]:
		return
	state = "looking"
	http.download_file = ""
	if http.request(url + "?t=%d" % int(Time.get_unix_time_from_system())) != OK:
		state = "offline"
func got(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if res != HTTPRequest.RESULT_SUCCESS or code != 200:
		state = "offline"
		return
	if state == "looking":
		var d = JSON.parse_string(body.get_string_from_utf8())
		if not d is Dictionary or not d.has("build"):
			state = "offline"
			return
		news = d
		var have := info()
		var mine := maxi(Data.BUILD, int(have.get("build", 0)) if have.get("ready", false) else 0)
		if int(d.build) <= mine or int(d.build) == int(have.get("bad", 0)):
			state = "ready" if mine > Data.BUILD else "latest"
			return
		if int(d.get("base", 0)) > Data.APK or d.get("parts", []).is_empty():
			state = "reinstall"
			G.game.toast("Version %s is out. This one needs a fresh install." % d.get("version", ""))
			return
		parts = d.parts
		at = 0
		state = "loading"
		G.game.toast("Downloading version %s in the background" % d.get("version", ""))
		next()
	elif state == "loading":
		var f := DIR + "new_%d.pck" % at
		if FileAccess.get_sha256(f) != str(parts[at].sha256):
			DirAccess.remove_absolute(f)
			state = "offline"
			return
		at += 1
		next()
func next() -> void:
	if at < parts.size():
		DirAccess.make_dir_recursive_absolute(DIR)
		http.download_file = DIR + "new_%d.pck" % at
		if not str(parts[at].url).begins_with(url.get_base_dir() + "/") or http.request(str(parts[at].url)) != OK:
			state = "offline"
		return
	# all there and all correct: swap it in for the next start
	var old := info()
	var names := []
	for i in parts.size():
		var n := "b%d_%d.pck" % [int(news.build), i]
		DirAccess.rename_absolute(DIR + "new_%d.pck" % i, DIR + n)
		names.append(n)
	keep({"ready": true, "build": int(news.build), "base": int(news.get("base", 0)), "version": news.get("version", ""), "files": names, "tries": 0})
	for f in old.get("files", []):
		if not f in names:
			DirAccess.remove_absolute(DIR + str(f).get_file())
	state = "ready"
	G.game.toast("Version %s is ready. It starts next time you open the game." % news.get("version", ""))
