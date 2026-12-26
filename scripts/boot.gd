extends Node
# Runs before anything else: puts a downloaded update on top of the game, then starts it.
# Keep this file free of the game's own classes, or they load before the update does.
const FILE := "user://patch/patch.json"
const BUILD := 4
func _init() -> void:
	if OS.has_feature("store") or not FileAccess.file_exists(FILE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not d is Dictionary or not d.get("ready", false):
		return
	# a newer app already has all of it, and an update that never got the game running three times is thrown away
	if int(d.get("build", 0)) <= BUILD or int(d.get("base", 0)) > BUILD or int(d.get("tries", 0)) >= 3:
		for f in d.get("files", []):
			DirAccess.remove_absolute("user://patch/" + str(f).get_file())
		d = {"bad": int(d.get("build", 0)) if int(d.get("tries", 0)) >= 3 else 0}
		_write(d)
		return
	d.tries = int(d.get("tries", 0)) + 1
	_write(d)
	for f in d.files:
		if not ProjectSettings.load_resource_pack("user://patch/" + str(f).get_file(), true):
			push_warning("update part missing: " + str(f))
func _write(d: Dictionary) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
