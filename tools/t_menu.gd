extends Rig
func _ready() -> void:
	await boot()
	G.save.cash = 2300
	G.save.done = {"0": 1}
	get_viewport().disable_3d = true
	var m := Menu.new()
	add_child(m)
	m.open_up()
	game.menu = m
	m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var i := 0
	for p in [["missions", ""], ["sandbox", "Guns"], ["sandbox", "Stuff"], ["sandbox", "People"], ["sandbox", "Maps"], ["armoury", ""], ["settings", ""], ["calibrate", ""]]:
		m.page = p[0]
		m.cat = p[1]
		m.draw()
		await secs(0.4)
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		m.vp.get_texture().get_image().save_png(out + "/menu%d.png" % i)
		RenderingServer.render_loop_enabled = false
		i += 1
	done()
