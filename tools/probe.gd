extends SceneTree
func _init():
	var C = load("res://gen/models.res").d.cars
	var m: Mesh = C.Car_Pickup.mesh
	var t := m.generate_triangle_mesh()
	for x in [-2.6,-2.3,-2.0,-1.7,-1.4,-1.1,-0.8,-0.5,-0.2,0.2]:
		print(x, " ", t.intersect_ray(Vector3(x, 3, 0.1), Vector3.DOWN).get("position"))
	print(C.meta.Pickup)
	var H = load("res://gen/heli.res").d
	var ht = H.Heli.generate_triangle_mesh()
	for z in [0.6,0.9,1.1,1.3,1.5]:
		print("floor z ",z," ", ht.intersect_ray(Vector3(1.0, 2.2, z), Vector3.DOWN).get("position"), " roof ", ht.intersect_ray(Vector3(1.0, 1.9, z), Vector3.UP).get("position"))
	for a in [-60,-45,-35,-20,0,20,40,60]:
		var d := Vector3(sin(deg_to_rad(-a)),0,cos(deg_to_rad(a)))
		print("look ",a," ", ht.intersect_ray(Vector3(1.02,2.1,1.18), d).get("position"), " down ", ht.intersect_ray(Vector3(1.02,2.1,1.18), (d+Vector3.DOWN*.6).normalized()).get("position"))
	quit()
