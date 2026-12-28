extends Rig
func _ready() -> void:
	await boot()
	var b := Body.new()
	add_child(b)
	b.setup("criminal", {"who": "Male_Adult_18"})
	for a in ["pistol_aim", "pistol_crouch", "long_crouch", "smg_crouch", "shotgun_crouch", "none_cower", "cower", "stun", "cuffed", "surrender"]:
		b.play(a, 0.0)
		b.advance(0.5)
		b.global_position = Vector3(2, 0, -5)
		await wait(2)
		print("%s head %.2f hips %.2f" % [a, b.at("Head").y, b.at("Hips").y])
	done()
