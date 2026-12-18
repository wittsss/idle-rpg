extends "res://scripts/zones/arena.gd"
## Combat zone 2: Thornwild Hollow. An overgrown shrine in a dusky forest
## where bramblekin crawl out of a mossy ruin. Mini boss: Old Mossback.


func _init() -> void:
	super()
	zone_id = "thornwild"
	use_terrain = true
	noise.seed = 77
	noise.frequency = 0.05
	amp = 1.6
	sun_color = Color(1.0, 0.78, 0.5)
	sun_energy = 1.1
	sun_rot = Vector3(-25, -150, 0)


func make_env() -> Environment:
	return Art.env(Color(0.14, 0.24, 0.3), Color(0.62, 0.72, 0.48), Color(0.12, 0.16, 0.1),
		Color(0.36, 0.5, 0.34), 0.016, 0.75)


func build_scenery() -> void:
	add_child(Art.terrain(self, 150.0, 100, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 2.5, p.z * 2.5) * 0.5 + 0.5
		var c := Color(0.2, 0.36, 0.14).lerp(Color(0.34, 0.46, 0.18), n)
		if in_arena(p, -2.0):
			c = c.lerp(Color(0.42, 0.4, 0.3), 0.35 * n)
		return c))
	# Old shrine flagstones around the hero
	var xf := []
	var cols := []
	for i in 60:
		var a := randf() * TAU
		var r := randf_range(2.3, 7.0)
		var p := hero_pos + Vector3(cos(a) * r, 0.02, sin(a) * r)
		xf.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(randf_range(0.6, 1.1), 1, randf_range(0.6, 1.1))), p))
		cols.append(Color(0.45, 0.45, 0.4).lerp(Color(0.38, 0.45, 0.32), randf()))
	Art.scatter(self, Art.box(0.9, 0.06, 0.9), xf, cols, "flagstone")

	# Mossy ruin gate where the bramblekin emerge
	Art.kind = "rock"
	var g := spawn_point + Vector3(0, 0, -2.0)
	for s in [-1, 1]:
		Art.part(self, Art.cyl(0.7, 0.8, 5.5 if s < 0 else 3.6, 8), Color(0.5, 0.5, 0.45), g + Vector3(s * 3.6, (5.5 if s < 0 else 3.6) * 0.5, 0))
		Art.part(self, Art.ball(0.8, 8, 4), Color(0.3, 0.5, 0.22), g + Vector3(s * 3.6, 3.6 if s > 0 else 5.4, 0), Vector3.ZERO, Vector3(1.1, 0.4, 1.1))
	Art.part(self, Art.box(5.0, 0.8, 1.2), Color(0.48, 0.48, 0.42), g + Vector3(-1.2, 5.6, 0), Vector3(0, 0, -0.12))
	Art.part(self, Art.box(5.2, 5.0, 0.2), Art.glow_mat(Color(0.3, 0.7, 0.25, 0.45), 1.2, true), g + Vector3(0, 2.6, -0.2))
	fire_light(g + Vector3(0, 2.5, 1.5), Color(0.4, 1.0, 0.4), 3.0, 12.0)

	Art.kind = "paint"
	# Giant twisted trees, bramble thickets, glowing mushrooms
	var leaves := [Color(0.18, 0.36, 0.16), Color(0.24, 0.42, 0.18), Color(0.3, 0.38, 0.14)]
	for i in 55:
		Art.tree(self, edge_point(48.0), randf_range(2.0, 3.4), leaves[randi() % leaves.size()])
	for i in 40:
		var p := edge_point(30.0)
		for j in 6:
			Art.part(self, Art.cone(0.12, randf_range(0.8, 1.6), 4), Color(0.25, 0.22, 0.14),
				p + Vector3(randf_range(-0.8, 0.8), 0.4, randf_range(-0.8, 0.8)), Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
		Art.part(self, Art.ball(0.7, 7, 4), Color(0.2, 0.32, 0.14), p + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.3, 0.6, 1.3))
	for i in 24:
		var p := edge_point(20.0)
		for j in randi_range(2, 4):
			var q := p + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
			var s := randf_range(0.8, 1.6)
			Art.part(self, Art.cyl(0.07 * s, 0.1 * s, 0.35 * s, 6), Color(0.85, 0.85, 0.75), q + Vector3(0, 0.17 * s, 0))
			Art.part(self, Art.ball(0.24 * s, 8, 4), Art.mat(Color(0.3, 0.7, 1.0), 0.6, 1.5), q + Vector3(0, 0.38 * s, 0), Vector3.ZERO, Vector3(1, 0.55, 1))
	for i in 10:
		var p := Vector3(randf_range(-10, 10), 0, randf_range(-24, 8))
		if p.distance_to(hero_pos) < 4.0:
			continue
		Art.part(self, Art.cyl(0.45, 0.45, randf_range(2.0, 3.5), 8), Color(0.48, 0.48, 0.43), p + Vector3(0, 0.4, 0), Vector3(PI / 2, randf() * TAU, 0))
	grass(2200, 3.0, 45.0, Color(0.2, 0.36, 0.13), Color(0.34, 0.48, 0.18))
	Fx.motes(self, Vector3(0, 2.0, -8), Vector3(14, 2.5, 16), Color(0.55, 1.0, 0.4), 80, 0.1, 0.03)
