extends "res://scripts/zone.gd"
## Fishing: Mirrorlake Shore, a calm mountain lake seen from a wooden dock.

var bobber: Node3D
var line: MeshInstance3D
var water_mat: ShaderMaterial
var bob_base := Vector3.ZERO
var t := 0.0


func _init() -> void:
	hero_mode = "fish"
	noise.seed = 21
	noise.frequency = 0.05
	amp = 0.8
	swings = 1
	impact_at = 2.0
	cam_offset = Vector3(5.5, 2.8, 4.5)
	focus_offset = Vector3(0, 0.9, -3.0)
	sun_color = Color(1.0, 0.95, 0.85)
	sun_energy = 1.5
	sun_rot = Vector3(-40, 35, 0)


func height(x: float, z: float) -> float:
	var n := noise.get_noise_2d(x, z)
	var land := 0.65 + n * 0.6 + pow(maxf(0.0, z - 8.0) / 10.0, 2.0) * 3.0 + pow(maxf(0.0, absf(x) - 30.0) / 10.0, 2.0) * 4.0
	var shore := smoothstep(-9.0, -1.0, z)
	var far := 1.0 - smoothstep(-80.0, -62.0, z)
	return lerpf(-2.5, land, maxf(shore, far)) + far * (2.0 + n * 3.0)


func make_env() -> Environment:
	return Art.env(Color(0.28, 0.54, 0.9), Color(0.82, 0.9, 0.96), Color(0.2, 0.26, 0.22),
		Color(0.72, 0.82, 0.92), 0.003, 0.9)


func build() -> void:
	seed(303)
	add_child(Art.terrain(self, 220.0, 120, func(p: Vector3) -> Color:
		var n := noise.get_noise_2d(p.x * 2.5, p.z * 2.5) * 0.5 + 0.5
		var c := Color(0.32, 0.54, 0.2).lerp(Color(0.5, 0.64, 0.24), n)
		if p.y < 0.3:
			c = c.lerp(Color(0.72, 0.64, 0.46), clampf((0.3 - p.y) / 0.6, 0.0, 1.0))
		if p.y < -0.6:
			c = Color(0.35, 0.36, 0.3)
		return c))

	# Water
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 200)
	plane.subdivide_width = 120
	plane.subdivide_depth = 90
	water.mesh = plane
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water.material_override = water_mat
	water.position = Vector3(0, 0.02, -60)
	add_child(water)

	# Dock
	Art.kind = "planks"
	var start_z := 1.5
	var end_z := -6.0
	var i := 0
	var z := start_z
	while z > end_z:
		Art.part(self, Art.box(2.2, 0.12, 0.44), Art.vary(Color(0.55, 0.38, 0.22), 0.05), Vector3(randf_range(-0.04, 0.04), 0.55, z), Vector3(0, randf_range(-0.02, 0.02), 0))
		z -= 0.5
		i += 1
	for pz in [0.5, -2.0, -4.5, -5.9]:
		for px in [-1.0, 1.0]:
			Art.part(self, Art.cyl(0.12, 0.13, 2.6, 6), Color(0.4, 0.28, 0.17), Vector3(px, -0.3, pz))
	Art.part(self, Art.box(0.5, 0.5, 0.5), Color(0.5, 0.34, 0.2), Vector3(-0.7, 0.86, -3.5), Vector3(0, 0.3, 0))
	Art.part(self, Art.cyl(0.22, 0.25, 0.4, 8), Color(0.52, 0.4, 0.26), Vector3(0.75, 0.81, -1.5))

	hero_pos = Vector3(0, 0.61, -5.3)
	target_pos = Vector3(0.8, 0.05, -11.0)
	bob_base = target_pos

	# Bobber and line
	bobber = Art.node(self, target_pos)
	Art.part(bobber, Art.ball(0.12, 8, 5), Color(0.9, 0.15, 0.12))
	Art.part(bobber, Art.ball(0.122, 8, 5), Color(0.95, 0.95, 0.92), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1)).position.y = 0.06
	line = Art.part(self, Art.cyl(0.006, 0.006, 1.0, 3), Art.glow_mat(Color(0.9, 0.9, 0.9, 0.7), 1.0))

	# A little rowboat tied to the dock
	var boat := Art.node(self, Vector3(2.4, 0.05, -2.8))
	boat.rotation.y = 0.25
	Art.part(boat, Art.box(1.1, 0.4, 2.6), Color(0.5, 0.32, 0.2), Vector3(0, 0.05, 0))
	Art.part(boat, Art.box(0.9, 0.1, 2.3), Color(0.3, 0.2, 0.12), Vector3(0, 0.22, 0))
	Art.part(boat, Art.box(1.1, 0.08, 0.3), Color(0.6, 0.42, 0.25), Vector3(0, 0.25, 0.2))
	Art.part(boat, Art.cone(0.55, 0.6, 4), Color(0.5, 0.32, 0.2), Vector3(0, 0.05, -1.5), Vector3(-PI / 2, PI / 4, 0), Vector3(1, 1, 0.6))
	Art.kind = "paint"

	# Reeds and lily pads
	var xf := []
	var cols := []
	for k in 500:
		var p := Vector3(randf_range(-30, 30), 0, randf_range(-3.0, -0.5))
		if absf(p.x) < 1.6:
			continue
		var s := randf_range(0.8, 1.6)
		xf.append(Transform3D(Basis(Vector3.UP, randf() * TAU).rotated(Vector3.RIGHT, randf_range(-0.15, 0.15)).scaled(Vector3(0.6, s * 2.5, 0.6)), Vector3(p.x, 0.3 * s, p.z)))
		cols.append(Color(0.36, 0.55, 0.22).lerp(Color(0.6, 0.62, 0.3), randf()))
	Art.scatter(self, Art.cone(0.05, 0.6, 4), xf, cols)
	for k in 26:
		var p := Vector3(randf_range(-14, 14), 0.04, randf_range(-20, -3.5))
		if absf(p.x) < 1.8 and p.z > -12:
			continue
		Art.part(self, Art.cyl(0.45, 0.45, 0.02, 10), Color(0.3, 0.55, 0.22), p, Vector3(0, randf() * TAU, 0), Vector3.ONE * randf_range(0.6, 1.2))
		if randf() < 0.4:
			Art.part(self, Art.ball(0.12, 7, 4), Color(1.0, 0.7, 0.85), p + Vector3(0.1, 0.08, 0), Vector3.ZERO, Vector3(1, 0.6, 1))

	# Shoreline trees and distant mountains
	var leaves := [Color(0.3, 0.55, 0.2), Color(0.4, 0.62, 0.22), Color(0.85, 0.6, 0.18)]
	for k in 60:
		var p := Vector3(randf_range(-55, 55), 0, randf_range(3.0, 40.0))
		if p.x > -3.0 and p.z < 16.0:
			continue
		p = ground(p)
		if randf() < 0.4:
			Art.pine(self, p, randf_range(1.2, 2.2), Color(0.2, 0.4, 0.26))
		else:
			Art.tree(self, p, randf_range(1.0, 1.8), leaves[randi() % leaves.size()])
	for k in 50:
		var p := Vector3(randf_range(-90, 90), 0, randf_range(-74, -66))
		Art.pine(self, ground(p), randf_range(1.5, 2.6), Color(0.18, 0.36, 0.25))
	for k in 9:
		var p := Vector3(-120 + k * 30 + randf_range(-8, 8), -2.0, randf_range(-115, -95))
		var s := randf_range(18, 32)
		Art.part(self, Art.cone(s * 0.9, s * 1.4, 7), Color(0.42, 0.46, 0.55), p + Vector3(0, s * 0.7, 0), Vector3(0, randf() * TAU, 0))
		Art.part(self, Art.cone(s * 0.33, s * 0.52, 7), Color(0.95, 0.96, 1.0), p + Vector3(0, s * 1.15, 0), Vector3(0, randf() * TAU, 0))
	grass(1400, 2.0, 40.0, Color(0.32, 0.54, 0.18), Color(0.55, 0.66, 0.24))
	flowers(200, 3.0, 25.0, [Color(1, 0.95, 0.85), Color(0.7, 0.6, 1.0), Color(1.0, 0.85, 0.3)])
	Fx.motes(self, Vector3(0, 1.0, -6), Vector3(10, 1.0, 8), Color(0.9, 0.95, 1.0), 40, 0.05, 0.03)


func _process(delta: float) -> void:
	super(delta)
	t += delta
	var dip := 0.0
	if Game.progress > 0.82:
		dip = sin((Game.progress - 0.82) * 60.0) * 0.06 - 0.05
	bobber.position = bob_base + Vector3(0, sin(t * 2.0) * 0.025 + dip, 0)
	if main and main.hero.rod_tip:
		var a: Vector3 = main.hero.rod_tip.global_position
		var b := bobber.global_position + Vector3(0, 0.1, 0)
		line.global_position = (a + b) * 0.5
		var dir := (b - a).normalized()
		var axis := Vector3.UP.cross(dir)
		if axis.length() > 0.001:
			line.global_basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir)).scaled(Vector3(1, a.distance_to(b), 1))


func on_action(_item: String, _amount: int) -> void:
	main.hero.yank = 1.0
	Fx.burst(self, bobber.global_position, Color(0.75, 0.9, 1.0), 26, 3.5, 0.06, 0.7, -9.0)
	var fish := Art.node(self, bobber.global_position)
	Art.part(fish, Art.ball(0.2, 8, 5), Color(0.75, 0.82, 0.88), Vector3.ZERO, Vector3.ZERO, Vector3(0.6, 0.7, 1.6))
	Art.part(fish, Art.cone(0.16, 0.25, 4), Color(0.9, 0.5, 0.4), Vector3(0, 0, 0.36), Vector3(PI / 2, 0, 0), Vector3(1, 1, 0.3))
	var from := bobber.global_position
	var to: Vector3 = main.hero.global_position + Vector3(0.3, 1.1, -0.4)
	var tw := fish.create_tween()
	tw.tween_method(func(f: float):
		fish.global_position = from.lerp(to, f) + Vector3(0, sin(f * PI) * 2.2, 0)
		fish.rotation.x = f * TAU
	, 0.0, 1.0, 0.7)
	tw.tween_callback(func():
		Fx.burst(self, fish.global_position, Color(1.0, 0.95, 0.7), 10, 2.0, 0.05, 0.4, 0.0)
		fish.queue_free())
