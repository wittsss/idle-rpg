extends "res://scripts/zones/arena.gd"
## Combat zone 3: Emberfall Caldera. A basalt crater crossed by lava rivers;
## cinder imps spill from a glowing fissure. Mini boss: Magmaw the Molten.

var lava_mats := []


func _init() -> void:
	super()
	zone_id = "caldera"
	use_terrain = true
	noise.seed = 313
	noise.frequency = 0.06
	amp = 2.0
	sun_color = Color(1.0, 0.55, 0.35)
	sun_energy = 1.0
	sun_rot = Vector3(-35, 160, 0)


func make_env() -> Environment:
	var e := Art.env(Color(0.12, 0.05, 0.06), Color(0.75, 0.3, 0.14), Color(0.08, 0.04, 0.03),
		Color(0.45, 0.18, 0.1), 0.02, 0.55)
	e.glow_intensity = 1.0
	return e


func _lava(p: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var m := Art.glow_mat(Color(1.0, 0.42, 0.08), 2.2)
	lava_mats.append(m)
	Art.part(self, Art.box(size.x, size.y, size.z), m, p, Vector3(0, rot_y, 0))
	Art.part(self, Art.box(size.x + 0.5, size.y * 0.5, size.z + 0.5), Color(0.15, 0.08, 0.06), p + Vector3(0, -0.05, 0), Vector3(0, rot_y, 0))


func build_scenery() -> void:
	add_child(Art.terrain(self, 150.0, 100, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.5 + 0.5
		var c := Color(0.12, 0.1, 0.1).lerp(Color(0.26, 0.2, 0.18), n)
		if n > 0.75:
			c = c.lerp(Color(0.45, 0.16, 0.08), 0.6)
		return c))

	# Lava rivers crossing the battleground and pools at the edges
	_lava(Vector3(0, 0.02, -9.0), Vector3(30.0, 0.06, 1.6), 0.12)
	_lava(Vector3(-6.0, 0.02, -17.0), Vector3(16.0, 0.06, 1.0), -0.5)
	for i in 8:
		var p := edge_point(28.0)
		_lava(p + Vector3(0, 0.05, 0), Vector3(randf_range(3, 7), 0.06, randf_range(3, 7)), randf() * TAU)
	fire_light(Vector3(-6, 1.5, -9), Color(1.0, 0.45, 0.15), 3.0, 12.0)
	fire_light(Vector3(6, 1.5, -9), Color(1.0, 0.45, 0.15), 3.0, 12.0)

	# The fissure where imps emerge
	var g := spawn_point + Vector3(0, 0, -2.0)
	_lava(g + Vector3(0, 0.03, 0), Vector3(7.0, 0.06, 1.4))
	Art.part(self, Art.box(6.5, 5.0, 0.2), Art.glow_mat(Color(1.0, 0.35, 0.05, 0.22), 1.0, true), g + Vector3(0, 2.5, -0.5))
	for s in [-1, 1]:
		Art.part(self, Art.cyl(0.6, 1.6, 7.0, 6), Color(0.14, 0.11, 0.11), g + Vector3(s * 4.5, 3.4, -0.5), Vector3(0, randf(), s * 0.08))
	fire_light(g + Vector3(0, 2.0, 1.5), Color(1.0, 0.4, 0.1), 4.0, 14.0)

	# Basalt spires and boulders
	for i in 45:
		var p := edge_point(48.0)
		var r := randf_range(1.0, 3.0)
		var h := randf_range(4.0, 12.0)
		Art.part(self, Art.cyl(r * 0.3, r, h, 6), Art.vary(Color(0.16, 0.13, 0.13), 0.03), p + Vector3(0, h * 0.5 - 0.4, 0), Vector3(randf_range(-0.1, 0.1), randf() * TAU, randf_range(-0.1, 0.1)))
	for i in 30:
		Art.rock(self, edge_point(30.0), randf_range(0.5, 1.6), Color(0.2, 0.16, 0.15))
	# A distant volcano with a glowing crater
	var v := Vector3(-30, -2, -95)
	Art.part(self, Art.cyl(9.0, 40.0, 38.0, 9), Color(0.16, 0.1, 0.1), v + Vector3(0, 19, 0))
	Art.part(self, Art.cyl(8.0, 8.0, 0.5, 9), Art.glow_mat(Color(1.0, 0.4, 0.1), 3.0), v + Vector3(0, 38.1, 0))
	Fx.motes(self, Vector3(0, 2.0, -8), Vector3(16, 3.0, 18), Color(1.0, 0.5, 0.15), 120, 0.8, 0.035)


func _process(delta: float) -> void:
	super(delta)
	var k := 1.3 + sin(t * 1.5) * 0.25
	for m in lava_mats:
		m.albedo_color = Color(1.0 * k, 0.42 * k, 0.08 * k)
