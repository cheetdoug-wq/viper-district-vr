extends Node3D
# A little thing on a chain at the back of a gun: hangs, swings and gets thrown about by the kick.
var p := Vector3.ZERO  # where the weight is, in the world
var v := Vector3.ZERO
var on := false
const LEN := 0.045
func _process(dt: float) -> void:
	if not visible or not is_inside_tree():
		on = false
		return
	var a: Vector3 = (get_parent() as Node3D).global_transform * position
	if not on or p.distance_to(a) > 0.4:
		p = a + Vector3.DOWN * LEN
		v = Vector3.ZERO
		on = true
	dt = minf(dt, 0.03)
	v += Vector3.DOWN * 9.8 * dt
	v *= exp(-dt * 2.2)
	var q := p + v * dt
	q = a + (q - a).normalized() * LEN if q.distance_to(a) > 0.001 else a + Vector3.DOWN * LEN
	v = (q - p) / dt
	v = v.limit_length(3.0)
	p = q
	var y := (a - p).normalized()
	var x: Vector3 = (get_parent() as Node3D).global_basis.x.normalized()
	var z := x.cross(y)
	if z.length() < 0.05:
		z = (get_parent() as Node3D).global_basis.z
	z = z.normalized()
	var s: float = (get_parent() as Node3D).global_basis.get_scale().x
	global_transform = Transform3D(Basis(y.cross(z), y, z).scaled(Vector3.ONE * s), a)
