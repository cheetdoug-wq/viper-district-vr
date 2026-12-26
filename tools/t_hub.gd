extends Rig
func view(n: String, at: Vector3, to: Vector3) -> void:
	P.teleport(at, 0.0); await wait(3); look(to); rest(); await wait(12); await shot(n)
func _ready() -> void:
	await boot(); await secs(1.0); P.frozen = false; print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	await shot("hub0"); await view("hub1", Vector3(12, 0.05, -14), Vector3(13, 1.5, -21)); await view("hub2", Vector3(-6.5, 0.05, -13), Vector3(-20, 1.2, -14)); await view("hub3", Vector3(6, 0.05, -8), Vector3(14, 1.0, -4)); await view("hub4", Vector3(-2, 0.05, 6), Vector3(-4, 0.8, 14)); await view("hub5", Vector3(-3, 0.05, -10), Vector3(-3, 0.6, -10.8)); done()
