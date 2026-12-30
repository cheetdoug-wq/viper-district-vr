extends Rig
func _ready() -> void:
	await boot()
	game.open_menu()
	var m: Menu = game.menu
	m.root.get_parent()
	G.save.look = {"head": "H_Nvg", "face": "F_Oni"}
	for k in ([["missions", "", 98], ["missions", "", 30], ["sandbox", "Maps", 0], ["settings", "Gameplay", 0], ["armoury", "", 0], ["armoury", "", 1], ["armoury", "", 2], ["armoury", "", 6], ["sandbox", "Guns", 0], ["sandbox", "Melee", 0], ["sandbox", "People", 0]] if OS.get_environment("P44") else [["armoury", "", 0], ["armoury", "", 1], ["armoury", "", 2], ["armoury", "", 5], ["armoury", "officer/vt", 0], ["armoury", "officer/tape", 0], ["armoury", "officer/sleeve", 0], ["armoury", "officer/ridec", 0], ["armoury", "officer/ride", 0], ["armoury", "Ak47/paint", 0], ["settings", "Gameplay", 0], ["settings", "Credits", 0], ["sandbox", "Cars", 0]] if OS.get_environment("NEW") else [["missions", "", 99], ["missions", "", 18], ["settings", "Gameplay", 0], ["settings", "Updates", 0], ["settings", "Credits", 0], ["armoury", "", 0], ["settings", "Graphics", 0], ["settings", "Hands", 0], ["armoury", "", 1], ["armoury", "", 2], ["sandbox", "", 0], ["sandbox", "People", 0], ["sandbox", "Maps", 0]]):
		m.sec = k[1] if k[1] != "" else "Comfort"
		if k[0] == "sandbox" and k[1] != "":
			m.cat = k[1]
		m.sel = k[2]
		m.apage = k[2]
		m.bench = ""
		if k[0] == "armoury" and k[1] != "":
			m.bench = k[1].get_slice("/", 0)
			m.shelf["officer" if m.bench == "officer" else "gun"] = k[1].get_slice("/", 1)
		m.go(k[0])
		await wait(40)
		RenderingServer.render_loop_enabled = true
		m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.vp.get_texture().get_image().save_png(out + "/pg_%s%s%d.png" % [k[0], k[1].replace("/", "_"), k[2]])
		RenderingServer.render_loop_enabled = false
	done()
