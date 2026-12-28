extends Node
func _ready() -> void:
	var bad := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s = load("res://scripts/" + f)
			if s == null or not s.can_instantiate():
				bad += 1
				print("FAIL ", f)
	print("== scripts bad=", bad)
	get_tree().quit()
