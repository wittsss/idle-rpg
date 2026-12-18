extends "res://scripts/zone.gd"
## Mining: Cinderdeep Mine, a rocky quarry at dusk lit by lanterns and
## glowing emberstone veins.

var target_rock: Node3D
var crystals := []


func _init() -> void:
	hero_mode = "mine"
	noise.seed = 5
	noise.frequency = 0.05
	amp = 2.2
	flat_r = 6.0
	sun_color = Color(1.0, 0.76, 0.56)
	sun_energy = 1.3
	sun_rot = Vector3(-22, -125, 0)


func height(x: float, z: float) -> float:
	var h := super(x, z)
	var d := Vector2(x, z).length()
	return h + pow(maxf(0.0, d - 13.0) / 8.0, 1.6) * 3.0


func make_env() -> Environment:
	var e := Art.env(Color(0.16, 0.18, 0.38), Color(0.98, 0.56, 0.34), Color(0.2, 0.14, 0.12),
		Color(0.85, 0.55, 0.4), 0.006, 0.7)
	return e


func _crystal_cluster(p: Vector3, c: Color, n: int, s: float) -> void:
	for i in n:
		var cr := Art.part(self, Art.cyl(0.0, 0.12 * s, 0.7 * s, 5), Art.mat(c, 0.3, 2.2),
			p + Vector3(randf_range(-0.3, 0.3), 0.25 * s, randf_range(-0.3, 0.3)) * s,
			Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6)))
		crystals.append(cr)


func _lantern(p: Vector3) -> void:
	Art.part(self, Art.cyl(0.07, 0.09, 2.4, 6), Color(0.38, 0.25, 0.15), p + Vector3(0, 1.2, 0))
	Art.part(self, Art.box(0.7, 0.08, 0.08), Color(0.38, 0.25, 0.15), p + Vector3(0.3, 2.35, 0))
	Art.part(self, Art.box(0.22, 0.3, 0.22), Art.glow_mat(Color(1.0, 0.7, 0.3), 3.0), p + Vector3(0.6, 2.1, 0))
	Art.part(self, Art.box(0.28, 0.06, 0.28), Color(0.2, 0.18, 0.16), p + Vector3(0.6, 2.28, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 2.2
	l.omni_range = 8.0
	l.position = p + Vector3(0.6, 2.0, 0)
	add_child(l)


func build() -> void:
	seed(202)
	add_child(Art.terrain(self, 150.0, 110, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.5 + 0.5
		var c := Color(0.44, 0.38, 0.33).lerp(Color(0.58, 0.5, 0.42), n)
		if p.y > 2.5:
			c = c.lerp(Color(0.5, 0.48, 0.47), clampf((p.y - 2.5) / 4.0, 0.0, 0.7))
		if n > 0.72:
			c = c.lerp(Color(0.7, 0.42, 0.25), 0.5)
		return c))

	hero_pos = ground(Vector3.ZERO)
	target_pos = ground(Vector3(0, 0, -1.9))
	target_rock = Art.rock(self, target_pos + Vector3(0, 0.2, 0), 1.2, Color(0.45, 0.42, 0.42))
	_crystal_cluster(target_pos + Vector3(0, 0.6, 0.2), Color(1.0, 0.5, 0.15), 6, 1.2)
	var core := OmniLight3D.new()
	core.light_color = Color(1.0, 0.5, 0.2)
	core.light_energy = 2.0
	core.omni_range = 5.0
	core.position = target_pos + Vector3(0, 1.2, 0.6)
	add_child(core)

	# Cliff walls and boulders
	var stone := [Color(0.5, 0.46, 0.45), Color(0.56, 0.52, 0.5), Color(0.44, 0.4, 0.4)]
	for i in 45:
		var p := ring_point(13.0, 42.0)
		var r := randf_range(1.5, 3.5)
		var h := randf_range(4.0, 11.0)
		var c: Color = Art.vary(stone[randi() % 3], 0.04)
		Art.part(self, Art.cyl(r * randf_range(0.35, 0.7), r, h, 6), c, p + Vector3(0, h * 0.5 - 0.5, 0), Vector3(randf_range(-0.08, 0.08), randf() * TAU, randf_range(-0.08, 0.08)))
		Art.part(self, Art.cyl(r * 0.3, r * 0.6, h * 0.25, 6), c.darkened(0.1), p + Vector3(0, h + h * 0.1 - 0.5, 0), Vector3(0, randf() * TAU, 0))
	for i in 40:
		var p := ring_point(10.0, 40.0)
		Art.part(self, Art.ball(1.0, 6, 3), Art.vary(stone[randi() % 3], 0.05), p, Vector3(randf(), randf() * TAU, randf()), Vector3(randf_range(1.2, 2.8), randf_range(0.8, 1.6), randf_range(1.2, 2.8)))
	for i in 25:
		Art.rock(self, ring_point(3.0, 12.0), randf_range(0.2, 0.7), Color(0.5, 0.44, 0.4))
	for i in 7:
		var p := ring_point(5.0, 12.0)
		Art.rock(self, p, randf_range(0.8, 1.3), Color(0.42, 0.4, 0.4))
		_crystal_cluster(p + Vector3(0, 0.4, 0), [Color(1.0, 0.5, 0.15), Color(0.3, 0.9, 0.85)][randi() % 2], 4, 0.9)

	# Mine entrance set into a cliff
	var ent := ground(Vector3(-6.5, 0, -7.5))
	Art.rock(self, ent + Vector3(0, 1.0, -2.0), 5.0, Color(0.42, 0.36, 0.33))
	Art.part(self, Art.box(2.8, 3.0, 1.0), Color(0.04, 0.03, 0.03), ent + Vector3(0, 1.5, 0.3))
	for x in [-1.5, 1.5]:
		Art.part(self, Art.cyl(0.18, 0.2, 3.4, 6), Color(0.45, 0.3, 0.17), ent + Vector3(x, 1.7, 0.9))
	Art.part(self, Art.box(3.8, 0.35, 0.45), Color(0.45, 0.3, 0.17), ent + Vector3(0, 3.4, 0.9))
	Art.part(self, Art.box(0.4, 0.5, 0.06), Color(0.8, 0.7, 0.5), ent + Vector3(0, 3.4, 1.15))
	# Rails and a cart
	Art.kind = "planks"
	var dir := (ground(Vector3(-2.2, 0, 1.5)) - ent).normalized()
	var length := ent.distance_to(ground(Vector3(-2.2, 0, 1.5)))
	var yaw := atan2(dir.x, dir.z)
	for i in int(length / 0.7):
		var p := ground(ent + dir * (1.0 + i * 0.7))
		Art.part(self, Art.box(1.2, 0.08, 0.22), Color(0.38, 0.26, 0.16), p + Vector3(0, 0.04, 0), Vector3(0, yaw, 0))
	for s in [-0.4, 0.4]:
		var side: Vector3 = Vector3(dir.z, 0, -dir.x) * s
		var a: Vector3 = ent + dir + side
		var b: Vector3 = ent + dir * length + side
		Art.part(self, Art.box(0.07, 0.07, length - 1.0), Color(0.55, 0.52, 0.5), (a + b) * 0.5 + Vector3(0, 0.14, 0), Vector3(0, yaw, 0))
	var cart_p := ground(ent + dir * 4.5) + Vector3(0, 0.6, 0)
	var cart := Art.node(self, cart_p)
	cart.rotation.y = yaw
	Art.part(cart, Art.box(1.0, 0.6, 1.3), Color(0.55, 0.32, 0.2))
	Art.part(cart, Art.box(1.06, 0.08, 1.36), Color(0.35, 0.35, 0.36), Vector3(0, 0.3, 0))
	for s in [-1, 1]:
		for z in [-0.4, 0.4]:
			Art.part(cart, Art.cyl(0.2, 0.2, 0.1, 10), Color(0.2, 0.2, 0.22), Vector3(s * 0.5, -0.38, z), Vector3(0, 0, PI / 2))
	for i in 6:
		Art.part(cart, Art.ball(0.18, 6, 4), Art.mat(Color(1.0, 0.5, 0.15), 0.4, 1.8), Vector3(randf_range(-0.3, 0.3), 0.32, randf_range(-0.4, 0.4)))

	Art.kind = "paint"
	_lantern(ground(Vector3(-3.2, 0, -3.0)))
	_lantern(ground(Vector3(3.5, 0, -4.5)))
	_lantern(ground(Vector3(-8.5, 0, -5.0)))
	Fx.motes(self, Vector3(0, 1.5, -3), Vector3(12, 1.5, 10), Color(1.0, 0.55, 0.2), 60, 0.25, 0.03)


func on_impact() -> void:
	var hit := target_pos + Vector3(0, 0.9, 0.7)
	Fx.burst(self, hit, Color(1.0, 0.65, 0.25), 22, 6.0, 0.04, 0.5, -12.0)
	Fx.burst(self, hit, Color(0.45, 0.42, 0.4), 8, 3.0, 0.07, 0.8, -12.0, false, Art.box(0.1, 0.08, 0.1))
	Fx.flash(self, hit, Color(1.0, 0.6, 0.3), 3.0, 5.0, 0.2)
	var tw := target_rock.create_tween()
	var base := target_rock.position
	tw.tween_property(target_rock, "position", base + Vector3(0.04, 0, 0), 0.04)
	tw.tween_property(target_rock, "position", base, 0.08)


func _process(delta: float) -> void:
	super(delta)
	var k := 1.8 + sin(Time.get_ticks_msec() * 0.003) * 0.5
	for c in crystals:
		c.material_override.emission_energy_multiplier = k
