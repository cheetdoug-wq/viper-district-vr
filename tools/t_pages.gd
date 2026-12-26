extends Rig
func _ready() -> void:
	await boot()
	game.open_menu()
	var m: Menu = game.menu
	m.root.get_parent()
	for k in [["missions", "", 99], ["missions", "", 18], ["settings", "Gameplay", 0], ["settings", "Updates", 0], ["settings", "Credits", 0], ["armoury", "", 0], ["settings", "Graphics", 0], ["armoury", "", 1], ["armoury", "", 2], ["sandbox", "", 0], ["sandbox", "People", 0], ["sandbox", "Maps", 0]]:
		m.sec = k[1] if k[1] != "" else "Comfort"
		if k[0] == "sandbox" and k[1] != "":
			m.cat = k[1]
		m.sel = k[2]
		m.apage = k[2]
		m.go(k[0])
		await wait(40)
		RenderingServer.render_loop_enabled = true
		m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.vp.get_texture().get_image().save_png(out + "/pg_%s%s%d.png" % [k[0], k[1], k[2]])
		RenderingServer.render_loop_enabled = false
	done()
