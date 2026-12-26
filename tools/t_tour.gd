extends Rig
func _ready() -> void:
	await boot()
	game.tour = 1
	game.tour_t = 1.5
	var last := -1
	var said := ""
	for i in 72 * 60:
		await wait(1)
		if game.tour != last or game.toast_l.text != said:
			last = game.tour
			said = game.toast_l.text
			print("%.1f s step %d: %s" % [i / 72.0, last, said])
	done()
