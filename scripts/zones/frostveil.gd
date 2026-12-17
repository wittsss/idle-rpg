extends "res://scripts/zones/arena.gd"
## Combat zone 4: Frostveil Peaks. A wind-scoured snowfield among icy spires;
## frostlings march out of an ice cave. Mini boss: Rimeclaw.


func _init() -> void:
	super()
	zone_id = "frostveil"
	use_terrain = true
	noise.seed = 909
	noise.frequency = 0.045
	amp = 2.4
	sun_color = Color(0.95, 0.97, 1.0)
	sun_energy = 1.4
	sun_rot = Vector3(-40, 40, 0)


func make_env() -> Environment:
	var e := Art.env(Color(0.22, 0.4, 0.75), Color(0.7, 0.8, 0.92), Color(0.5, 0.56, 0.64),
		Color(0.7, 0.78, 0.9), 0.006, 0.7)
	e.tonemap_exposure = 0.85
	e.glow_intensity = 0.5
	return e


func _snowy_pine(p: Vector3, s: float) -> void:
	var n := Art.pine(self, p, s, Color(0.16, 0.32, 0.26))
	for i in 4:
		Art.part(n, Art.cone(1.45 - i * 0.33, 0.5, 7), Color(0.95, 0.97, 1.0), Vector3(0, 2.15 + i * 0.85, 0), Vector3(0, randf() * TAU, 0))


func _ice(p: Vector3, s: float) -> void:
	for i in randi_range(3, 6):
		Art.part(self, Art.cyl(0.0, 0.35 * s, randf_range(1.2, 2.8) * s, 5), Art.mat(Color(0.65, 0.88, 1.0), 0.1, 0.5),
			p + Vector3(randf_range(-0.6, 0.6) * s, 0.5 * s, randf_range(-0.6, 0.6) * s), Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5)))


func build_scenery() -> void:
	add_child(Art.terrain(self, 150.0, 100, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.5 + 0.5
		var c := Color(0.72, 0.78, 0.88).lerp(Color(0.86, 0.9, 0.96), n)
		if p.y > 4.0 and n < 0.35:
			c = Color(0.45, 0.47, 0.52)
		return c))
	# Frozen pond under part of the battleground
	Art.part(self, Art.cyl(6.0, 6.0, 0.05, 20), Art.mat(Color(0.6, 0.82, 0.95), 0.05), Vector3(-5.0, 0.03, -12.0), Vector3.ZERO, Vector3(1, 1, 0.6))

	# Ice cave where the frostlings emerge
	var g := spawn_point + Vector3(0, 0, -3.0)
	Art.rock(self, g + Vector3(0, 1.5, -2.5), 6.0, Color(0.55, 0.58, 0.65))
	Art.part(self, Art.box(5.0, 4.0, 1.5), Color(0.08, 0.12, 0.2), g + Vector3(0, 2.0, 0.4))
	Art.part(self, Art.box(4.8, 3.8, 0.2), Art.glow_mat(Color(0.35, 0.7, 1.0, 0.4), 1.2, true), g + Vector3(0, 1.9, 1.2))
	for i in 7:
		Art.part(self, Art.cone(0.15, randf_range(0.6, 1.3), 5), Art.mat(Color(0.75, 0.92, 1.0), 0.1, 0.4),
			g + Vector3(-2.4 + i * 0.8, 3.7, 1.25), Vector3(PI, 0, 0))
	fire_light(g + Vector3(0, 2.0, 2.5), Color(0.45, 0.8, 1.0), 3.0, 12.0)

	for i in 60:
		_snowy_pine(edge_point(50.0), randf_range(1.2, 2.4))
	for i in 18:
		_ice(edge_point(30.0), randf_range(0.8, 1.8))
	for i in 25:
		Art.rock(self, edge_point(35.0), randf_range(0.6, 2.2), Color(0.5, 0.53, 0.6))
	# Distant snowy peaks
	for k in 8:
		var p := Vector3(-110 + k * 30 + randf_range(-8, 8), -4.0, randf_range(-120, -90))
		var s := randf_range(22, 36)
		Art.part(self, Art.cone(s * 0.9, s * 1.5, 7), Color(0.5, 0.55, 0.66), p + Vector3(0, s * 0.75, 0), Vector3(0, randf() * TAU, 0))
		Art.part(self, Art.cone(s * 0.45, s * 0.75, 7), Color(0.96, 0.97, 1.0), p + Vector3(0, s * 1.13, 0), Vector3(0, randf() * TAU, 0))
	# Falling snow
	var snow := Fx.motes(self, Vector3(0, 8.0, -8), Vector3(20, 6.0, 20), Color(1.0, 1.0, 1.0), 160, -0.6, 0.025)
	snow.material_override = Art.glow_mat(Color(0.9, 0.95, 1.0), 0.8, true)
