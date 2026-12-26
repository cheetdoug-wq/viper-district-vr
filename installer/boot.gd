extends Node
# Start of the small APK that lives in this repository. It holds the engine and nothing of the game:
# the first start downloads the game (setup.gd), every start after that puts it together here.
# Keep this file free of the game's own classes, or they load before the game does.
const BASE := "user://base/base.json"
const FILE := "user://patch/patch.json"
const BUILD := 4  # the version the downloaded base is
func _init() -> void:
	if not mount():
		Engine.set_meta("empty", true)
static func mount() -> bool:
	var b = read(BASE)
	if not b.get("ready", false):
		return false
	for f in b.files:
		if not ProjectSettings.load_resource_pack("user://base/" + str(f).get_file(), true):
			DirAccess.remove_absolute(BASE)  # damaged: fetch it again
			return false
	var d := read(FILE)
	if not d.get("ready", false):
		return true
	# an update that never got the game running three times is thrown away
	if int(d.get("build", 0)) <= BUILD or int(d.get("base", 0)) > BUILD or int(d.get("tries", 0)) >= 3:
		for f in d.get("files", []):
			DirAccess.remove_absolute("user://patch/" + str(f).get_file())
		write(FILE, {"bad": int(d.get("build", 0)) if int(d.get("tries", 0)) >= 3 else 0})
		return true
	d.tries = int(d.get("tries", 0)) + 1
	write(FILE, d)
	for f in d.files:
		if not ProjectSettings.load_resource_pack("user://patch/" + str(f).get_file(), true):
			push_warning("update part missing: " + str(f))
	return true
static func read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}
static func write(p: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://setup.tscn" if Engine.has_meta("empty") else "res://main.tscn")
