extends "res://scripts/zone.gd"
## Woodcutting: Elderwood Grove, a warm, golden-lit forest clearing.

var target_tree: Node3D


func _init() -> void:
	hero_mode = "chop"
	noise.seed = 11
	noise.frequency = 0.045
	amp = 1.3
	sun_color = Color(1.0, 0.86, 0.62)
	sun_energy = 1.5
	sun_rot = Vector3(-36, -55, 0)


func make_env() -> Environment:
	return Art.env(Color(0.26, 0.5, 0.86), Color(0.98, 0.84, 0.62), Color(0.22, 0.28, 0.16),
		Color(0.85, 0.85, 0.7), 0.0035, 0.75)


func build() -> void:
	seed(101)
	add_child(Art.terrain(self, 150.0, 110, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 2.5, p.z * 2.5) * 0.5 + 0.5
		var c := Color(0.22, 0.42, 0.1).lerp(Color(0.44, 0.56, 0.14), n)
		var path := absf(p.x + 1.5 - sin(p.z * 0.12) * 2.5)
		if path < 1.8 and p.z > 1.0:
			c = c.lerp(Color(0.58, 0.44, 0.27), 0.85 * (1.0 - path / 1.8))
		if p.y > 3.0:
			c = c.lerp(Color(0.42, 0.48, 0.3), 0.5)
		return c))

	hero_pos = ground(Vector3.ZERO)
	target_pos = ground(Vector3(0, 0, -2.0))
	target_tree = Art.tree(self, target_pos, 1.4, Color(0.34, 0.6, 0.2))
	target_tree.rotation.y = 0.4

	var leaves := [Color(0.3, 0.55, 0.17), Color(0.42, 0.63, 0.2), Color(0.25, 0.46, 0.2),
		Color(0.88, 0.6, 0.16), Color(0.8, 0.38, 0.12), Color(0.36, 0.58, 0.22)]
	for i in 80:
		var p := ring_point(7.0, 48.0)
		if randf() < 0.25:
			Art.pine(self, p, randf_range(1.1, 2.0), Color(0.2, 0.42, 0.26))
		else:
			Art.tree(self, p, randf_range(0.9, 1.9), leaves[randi() % leaves.size()])
	for i in 30:
		Art.rock(self, ring_point(4.0, 30.0), randf_range(0.3, 1.1), Color(0.5, 0.5, 0.46))
	for i in 14:
		var p := ring_point(3.0, 14.0)
		for j in randi_range(2, 4):
			Art.mushroom(self, p + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), randf_range(0.7, 1.4))

	# Woodcutter's camp: log pile, chopping block, stump
	Art.kind = "bark"
	var camp := ground(Vector3(-2.6, 0, 0.6))
	for i in 5:
		var row := 0 if i < 3 else 1
		var x := (i if i < 3 else i - 3) * 0.36 - 0.36 + row * 0.18
		Art.part(self, Art.cyl(0.18, 0.18, 1.6, 8), Color(0.52, 0.34, 0.2),
			camp + Vector3(x, 0.18 + row * 0.32, 0), Vector3(PI / 2, 0, 0))
		Art.part(self, Art.cyl(0.15, 0.15, 1.62, 8), Color(0.86, 0.72, 0.5),
			camp + Vector3(x, 0.18 + row * 0.32, 0), Vector3(PI / 2, 0, 0))
	var block := ground(Vector3(-1.6, 0, -3.6))
	Art.part(self, Art.cyl(0.4, 0.45, 0.5, 9), Color(0.5, 0.33, 0.2), block + Vector3(0, 0.25, 0))
	Art.part(self, Art.cyl(0.36, 0.36, 0.02, 9), Color(0.85, 0.7, 0.48), block + Vector3(0, 0.51, 0))
	var stump := ground(Vector3(-3.5, 0, -2.5))
	Art.part(self, Art.cyl(0.5, 0.6, 0.6, 9), Color(0.45, 0.3, 0.18), stump + Vector3(0, 0.3, 0))
	Art.part(self, Art.cyl(0.46, 0.46, 0.02, 9), Color(0.82, 0.68, 0.46), stump + Vector3(0, 0.61, 0))

	Art.kind = "paint"
	grass(2600, 1.2, 40.0, Color(0.3, 0.52, 0.15), Color(0.55, 0.66, 0.22))
	flowers(500, 2.0, 30.0, [Color(1, 0.95, 0.85), Color(1.0, 0.82, 0.25), Color(0.75, 0.5, 0.95), Color(0.95, 0.4, 0.35)])
	Fx.motes(self, Vector3(0, 2.0, -2), Vector3(14, 2.0, 12), Color(1.0, 0.85, 0.4), 70)


func on_impact() -> void:
	var tw := target_tree.create_tween()
	tw.tween_property(target_tree, "rotation:z", 0.035, 0.05)
	tw.tween_property(target_tree, "rotation:z", -0.02, 0.1)
	tw.tween_property(target_tree, "rotation:z", 0.0, 0.15)
	var hit := target_pos + Vector3(0.1, 1.0, 0.5)
	Fx.burst(self, hit, Color(0.86, 0.7, 0.46), 12, 3.5, 0.06, 0.9, -10.0, false, Art.box(0.08, 0.04, 0.12))
	Fx.burst(self, hit, Color(1.0, 0.9, 0.6), 6, 2.0, 0.04, 0.3, 0.0)
	Fx.burst(self, target_pos + Vector3(0, 4.5, 0), Color(0.4, 0.65, 0.2), 6, 1.0, 0.07, 2.0, -1.5, false, Art.box(0.12, 0.02, 0.08))
