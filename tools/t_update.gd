extends Rig
func _ready() -> void:
	await boot()
	var U: Updater = game.updater
	U.url = OS.get_environment("UPD")
	U.check()
	for i in 72 * 30:
		await wait(1)
		OS.delay_msec(2)
		if not U.state in ["idle", "looking", "loading"]:
			break
	print("state ", U.state, " | ", U.words(), " | ", Updater.info())
	ok(U.state == OS.get_environment("WANT"), "updater ends as %s" % OS.get_environment("WANT"))
	done()
