extends Rig
func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	await boot()
	print("hub in ", Time.get_ticks_msec() - t0, " ms")
	await secs(2)
	ok(P.global_position.y > -0.2 and P.global_position.y < 0.3, "standing %s" % P.global_position)
	ok(game.racks.filter(func(r): return r.it != null).size() > 8, "racks filled")
	ok(G.world.cars.size() >= 6, "cars")
	print("people ", G.world.people.size(), " items ", G.world.get_children().filter(func(n): return n is Item).size())
	done()
