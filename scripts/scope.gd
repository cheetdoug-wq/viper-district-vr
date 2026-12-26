extends Node3D
# The working telescope on the marksman and sniper rifles. Its camera only draws while an eye is behind the glass.
var gun
var Z: Dictionary
var vp: SubViewport
var cam: Camera3D
var mat: ShaderMaterial
var on := 0.0
var warm := 3
func setup(g, z: Dictionary) -> void:
	gun = g
	Z = z
	position = z.at
	rotation = Vector3(0, -PI / 2, 0)  # the glass looks back at you
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(z.r) * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/scope.gdshader")
	mat.set_shader_parameter("r", z.r)
	mi.material_override = mat
	add_child(mi)
	vp = SubViewport.new()
	vp.size = Vector2i(448, 448)
	vp.msaa_3d = Viewport.MSAA_2X
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new()
	cam.fov = z.fov
	cam.near = 0.3
	cam.far = 220.0
	vp.add_child(cam)
	mat.set_shader_parameter("view", vp.get_texture())
func aim() -> void:
	var t: Transform3D = gun.global_transform
	var o: Vector3 = t * ((Z.at as Vector3) + Vector3(0.30, 0, 0))
	cam.global_transform = Transform3D(Basis.looking_at((t * ((gun.D.muzzle as Vector3) + Vector3(60, 0, 0)) - o).normalized(), t.basis.y), o)
func _process(dt: float) -> void:
	if warm > 0:  # one hidden picture early on, so the first look doesn't stutter
		warm -= 1
		aim()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var use := false
	if gun.held() and G.player:
		var c := get_viewport().get_camera_3d()
		var e: Vector3 = to_local(c.global_position if c else G.player.eye())
		use = e.z > 0.015 and e.z < 0.30 and Vector2(e.x, e.y).length() < 0.075
	on = move_toward(on, 1.0 if use else 0.0, dt * 9.0)
	mat.set_shader_parameter("on", on)
	if on > 0.0:
		aim()
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
func looking() -> bool:
	return on > 0.5
