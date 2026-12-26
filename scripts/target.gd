class_name Target
extends Node3D
const MT := preload("res://scripts/paint.gd")
# Steel targets for the range. kind: plate (pops back up), mover (slides on a rail)
var kind := "plate"
var down := 0.0
var fall := 0.0
var x0 := Vector3.ZERO
var t := 0.0
var face: MeshInstance3D
var hits := 0
func setup(k: String) -> Target:
	kind = k
	var m := MT.plain(Color(0.75, 0.75, 0.72))
	var red := MT.plain(Color(0.6, 0.03, 0.02))
	face = MeshInstance3D.new()
	add_child(face)
	for d in [[0.24, 0.34, Vector3(0, 0.55, 0), m], [0.085, 0.10, Vector3(0, 1.02, 0), m], [0.09, 0.09, Vector3(0, 0.62, 0), red]]:
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = 0.02 if d[3] == m else 0.026
		c.radial_segments = 24
		var i := MeshInstance3D.new()
		i.mesh = c
		i.rotation.z = PI / 2
		i.scale = Vector3(d[1] / d[0], 1, 1)
		i.position = d[2]
		i.material_override = d[3]
		face.add_child(i)
	var post := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.04, 0.5, 0.05)
	post.mesh = b
	post.position = Vector3(0, 0.12, 0)
	post.material_override = MT.plain(Color(0.06, 0.06, 0.07))
	add_child(post)
	return self
# ray test against the plate: returns distance or -1
func ray(o: Vector3, d: Vector3) -> float:
	if down > 0.0:
		return -1.0
	var n := global_basis.x
	var k := d.dot(n)
	if absf(k) < 0.01:
		return -1.0
	var s := (global_position - o).dot(n) / k
	if s < 0:
		return -1.0
	var l := to_local(o + d * s)
	return s if Vector2(l.z / 0.24, (l.y - 0.55) / 0.34).length() < 1.0 or Vector2(l.z / 0.1, (l.y - 1.02) / 0.1).length() < 1.0 else -1.0
func hit(o: Vector3) -> void:
	down = 2.2
	hits += 1
	G.play("clang", global_position + Vector3.UP * 0.6, 1.2, 1.4, 8.0)
	G.fx.emit("spark", global_position + Vector3.UP * 0.6, o - global_position)
	G.game.target_hit(self)
func touch(p: Vector3, _sp: float) -> bool:
	if down <= 0 and to_local(p).distance_to(Vector3(0, 0.6, 0)) < 0.35:
		hit(p)
		return true
	else:
		return false
func _process(dt: float) -> void:
	down -= dt
	fall = move_toward(fall, 1.0 if down > 0 else 0.0, dt * (7.0 if down > 0 else 2.0))
	face.rotation.z = fall * 1.5
	if kind == "mover":
		t += dt
		position = x0 + Vector3(0, 0, sin(t * 0.8) * 1.6)
