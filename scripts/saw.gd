extends Node3D
# The chainsaw: hold the trigger, lean in.
var it: Item
var on := false
var rev := 0.0
var started := false
var gap := 0.0
var bites := {}  # person and part -> how long the chain has been in there
var idle: AudioStreamPlayer3D
var full: AudioStreamPlayer3D
var load_k := 0.0
var vis: Node3D

func setup(i: Item) -> void:
	it = i
	vis = it.get_node("Vis")
	for n in 2:
		var a := AudioStreamPlayer3D.new()
		a.stream = G.looped(G.stream("saw_idle" if n == 0 else "saw_rev"))
		a.unit_size = 5.0
		a.position = Vector3(-0.05, -0.12, 0)
		add_child(a)
		if n == 0:
			idle = a
		else:
			full = a
func squeeze(b: bool) -> void:
	on = b
	if b and not started:
		started = true
		G.play("saw_start", global_position, 1.0, 1.0, 5.0)
		G.game.hint("saw", "Hold the trigger and push the chain into it. Both hands on it is steadier.")
func _physics_process(dt: float) -> void:
	if not it.held():
		on = false
		if started and it.slot != null:
			started = false
	rev = move_toward(rev, 1.0 if on else 0.0, dt * (4.0 if on else 2.2))
	load_k = move_toward(load_k, 0.0, dt * 3.0)
	if not started:
		if idle.playing:
			idle.stop()
			full.stop()
		return
	if not idle.playing and is_inside_tree():
		idle.play()
		full.play()
	idle.volume_db = linear_to_db(clampf(0.7 * (1.0 - rev), 0.001, 1.0))
	full.volume_db = linear_to_db(clampf(rev * 1.1, 0.001, 1.1))
	full.pitch_scale = (0.75 + 0.3 * rev - 0.22 * load_k) * lerpf(0.55, 1.0, G.slow)
	vis.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.0006 + 0.0010 * rev + 0.0016 * load_k)
	for h in it.hands:
		h.buzz(0.12 + 0.35 * rev + 0.5 * load_k, 0.03)
	gap -= dt
	if rev < 0.55 or gap > 0.0 or not it.held():
		return
	gap = 0.075
	if Engine.get_physics_frames() % 5 == 0:
		G.world.noise(global_position, 26)
	var M: Dictionary = Data.MELEE.Chainsaw
	var x := it.global_transform
	for n in G.world.people:
		if n.global_position.distance_squared_to(x.origin) > 7.0:
			continue
		var h := {}
		for y in [0.0, 0.035, -0.035]:
			h = n.body.ray(x * ((M.base as Vector3) + Vector3(0, y, 0)), x * ((M.tip as Vector3) + Vector3(0, y, 0)), 0.03)
			if h.size():
				break
		if h.is_empty():
			continue
		load_k = 1.0
		var d: Vector3 = (x.basis.x * 0.5 - x.basis.y).normalized()
		n.hit({"p": h.p, "seg": h.seg, "bone": h.bone, "d": d, "dmg": 13.0, "melee": true, "blade": true, "mine": true, "saw": true})
		G.fx.blood(h.p, (-x.basis.x + Vector3.UP * randf_range(0.2, 0.9) + x.basis.z * randf_range(-0.6, 0.6)).normalized(), 1.1)
		it.smear(0.05)
		G.play("guts", h.p, 0.7, 1.2, 3.0, 0.22)
		if not is_instance_valid(n) or G.opts.gore < 2:
			continue
		var k := "%d:%d" % [n.get_instance_id(), h.seg]
		bites[k] = float(bites.get(k, 0.0)) + 1.0
		if not n.alive and bites[k] >= 4.0:
			bites[k] = 0.0
			if h.seg == 0:
				if not n.body.spilled:
					n.body.spill(h.p)
			else:
				n.cut(h.seg, d, h.p)
		return
	var tip: Vector3 = x * (M.tip as Vector3)
	for dr in G.world.doors:
		if dr.locked and dr.touch(tip, 0.16):
			dr.gap = 0.0
			dr.bash(G.player.chest(), 0.10)
			load_k = 1.0
			return
	var r: Dictionary = G.world.ray(x * (M.base as Vector3), tip, 1 | 32)
	if r:
		load_k = maxf(load_k, 0.6)
		G.fx.impact(r.position, r.normal, true)
