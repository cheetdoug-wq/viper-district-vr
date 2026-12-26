extends Node
func _ready() -> void:
	if OS.get_environment("SHARP") != "":
		G.opts.sharp = float(OS.get_environment("SHARP"))
	var g = load("res://main.tscn").instantiate()
	add_child(g)
	var t := Time.get_ticks_msec()
	while g.mode != "hub" and Time.get_ticks_msec() - t < 25000:
		await get_tree().process_frame
	for i in 60:
		await get_tree().process_frame
	var P = G.player
	var o := g.xr as OpenXRInterface
	print("mode ", g.mode, " xr init ", o.is_initialized(), " use_xr ", get_viewport().use_xr, " views ", o.get_view_count(), " size ", o.get_render_target_size(), " rate ", o.get_display_refresh_rate(), " session ", o.get_session_state())
	print("cam ", P.cam.position, " eye ", P.eye(), " paused ", g.paused)
	for h in [P.L, P.R]:
		print(h.side, " grip ", h.grip_node.get_is_active(), h.grip_node.position, " aim ", h.aim_node.get_is_active(), h.aim_node.position, " tracker ", h.grip_node.tracker, h.grip_node.pose)
	print("action sets ", o.get_action_sets())
	var im := get_viewport().get_texture().get_image()
	if im:
		im.save_png(OS.get_environment("SHOTS") + "/xr.png")
		print("image ", im.get_size())
	await get_tree().create_timer(2).timeout
	print("fps ", Engine.get_frames_per_second(), " cam ", P.cam.position)
	for q in [[0.8, 3], [1.3, 0], [1.0, 2]]:
		G.opts.sharp = q[0]
		G.opts.edge = q[1]
		g.graphics()
		for i in 12:
			await get_tree().process_frame
		print("graphics ", q, " > size ", o.get_render_target_size(), " times ", o.render_target_size_multiplier, " foveation ", o.foveation_level, " fps ", Engine.get_frames_per_second())
	print("XRDONE")
	get_tree().quit()
