extends RefCounted
## Spell and impact effects: particle bursts, projectiles, novas, meteors.

const Art = preload("res://scripts/art.gd")


static func _fade_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	return g


static func _shrink_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	return c


static func _free_later(n: Node, t: float) -> void:
	n.get_tree().create_timer(t).timeout.connect(n.queue_free)


## One-shot particle burst. glow=true gives an additive, bloom-y look.
static func burst(parent: Node3D, pos: Vector3, c: Color, amount: int = 24, speed: float = 4.0,
		size: float = 0.08, life: float = 0.7, gravity: float = -9.0, glow: bool = true,
		mesh: Mesh = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.mesh = mesh if mesh else Art.ball(size, 6, 3)
	p.material_override = Art.glow_mat(c, 3.0, true) if glow else Art.mat(c)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _shrink_curve()
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	if glow:
		p.color_ramp = _fade_ramp()
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, life + 0.4)
	return p


## Continuous ambient particles (fireflies, embers, dust).
static func motes(parent: Node3D, center: Vector3, extent: Vector3, c: Color, amount: int = 60,
		rise: float = 0.15, size: float = 0.025) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.mesh = Art.ball(size, 5, 3)
	p.material_override = Art.glow_mat(c, 1.6, true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, rise, 0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 1))
	g.add_point(0.7, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	parent.add_child(p)
	p.position = center
	return p


## Flickering fire for braziers and torches.
static func fire(parent: Node3D, pos: Vector3, c: Color = Color(1.0, 0.55, 0.15), s: float = 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 36
	p.lifetime = 0.8
	p.mesh = Art.ball(0.11 * s, 6, 3)
	p.material_override = Art.glow_mat(c, 1.8, true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22 * s
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.8 * s
	p.initial_velocity_max = 1.6 * s
	p.gravity = Vector3(0, 1.5, 0)
	p.scale_amount_curve = _shrink_curve()
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.6, 1))
	g.add_point(0.4, Color(1.0, 0.6, 0.25, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.6, 0.1, 0.05, 0))
	p.color_ramp = g
	parent.add_child(p)
	p.position = pos
	return p


static func flash(parent: Node3D, pos: Vector3, c: Color, energy: float = 4.0, rng: float = 6.0,
		dur: float = 0.35) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


## A glowing orb that arcs from `from` to a (possibly moving) target node.
static func bolt(parent: Node3D, from: Vector3, target, c: Color, dur: float, on_hit: Callable,
		core_size: float = 0.22) -> void:
	var proj := Node3D.new()
	parent.add_child(proj)
	proj.global_position = from
	Art.part(proj, Art.ball(core_size, 8, 5), Art.glow_mat(c, 4.0))
	Art.part(proj, Art.ball(core_size * 1.8, 8, 5), Art.glow_mat(Color(c.r, c.g, c.b, 0.35), 2.0, true))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.5
	l.omni_range = 4.0
	proj.add_child(l)
	var trail := CPUParticles3D.new()
	trail.local_coords = false
	trail.amount = 50
	trail.lifetime = 0.4
	trail.mesh = Art.ball(core_size * 0.6, 6, 3)
	trail.material_override = Art.glow_mat(c, 3.0, true)
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	trail.gravity = Vector3(0, 0.5, 0)
	trail.scale_amount_curve = _shrink_curve()
	trail.color_ramp = _fade_ramp()
	proj.add_child(trail)
	var end: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var tw := proj.create_tween()
	tw.tween_method(func(f: float):
		var tp: Vector3 = end
		if is_instance_valid(target) and not target.dead:
			tp = target.global_position + Vector3(0, 1.0, 0)
		proj.global_position = from.lerp(tp, f) + Vector3(0, sin(f * PI) * 1.0, 0)
	, 0.0, 1.0, dur)
	tw.tween_callback(func():
		var p := proj.global_position
		burst(parent, p, c, 26, 5.0, 0.09, 0.5, -4.0)
		flash(parent, p, c, 5.0, 6.0)
		on_hit.call()
		proj.queue_free())


## Expanding ring of frost (or any colour) along the ground.
static func nova(parent: Node3D, pos: Vector3, c: Color, radius: float, dur: float = 0.6) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.85
	t.outer_radius = 1.0
	t.rings = 32
	t.ring_segments = 6
	ring.mesh = t
	var m := Art.glow_mat(c, 3.0, true)
	ring.material_override = m
	parent.add_child(ring)
	ring.global_position = pos + Vector3(0, 0.2, 0)
	ring.scale = Vector3(0.3, 1.5, 0.3)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 3.0, radius), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(ring.queue_free)
	for i in 14:
		var a := i * TAU / 14.0
		var p := pos + Vector3(cos(a), 0, sin(a)) * radius * 0.6
		burst(parent, p, c, 5, 3.0, 0.07, 0.6, -6.0, true, Art.box(0.06, 0.2, 0.06))
	flash(parent, pos + Vector3(0, 1, 0), c, 6.0, radius * 1.6, 0.5)


## A star falling from the sky onto `target`, then exploding.
static func meteor(parent: Node3D, target: Vector3, c: Color, on_hit: Callable = Callable(),
		dur: float = 0.8) -> void:
	var start := target + Vector3(-5.0, 16.0, -3.0)
	var proj := Node3D.new()
	parent.add_child(proj)
	proj.global_position = start
	Art.part(proj, Art.ball(0.35, 8, 5), Art.glow_mat(c, 5.0))
	var trail := CPUParticles3D.new()
	trail.local_coords = false
	trail.amount = 70
	trail.lifetime = 0.5
	trail.mesh = Art.ball(0.22, 6, 3)
	trail.material_override = Art.glow_mat(c, 3.0, true)
	trail.spread = 180.0
	trail.initial_velocity_max = 0.6
	trail.gravity = Vector3.ZERO
	trail.scale_amount_curve = _shrink_curve()
	trail.color_ramp = _fade_ramp()
	proj.add_child(trail)
	var tw := proj.create_tween()
	tw.tween_property(proj, "global_position", target, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		burst(parent, target + Vector3(0, 0.3, 0), c, 46, 7.0, 0.11, 0.8, -8.0)
		burst(parent, target + Vector3(0, 0.3, 0), Color(1, 0.95, 0.8), 18, 3.5, 0.06, 1.2, -2.0)
		flash(parent, target + Vector3(0, 1.5, 0), c, 8.0, 10.0, 0.6)
		var scorch := Art.part(parent, Art.cyl(1.2, 1.2, 0.02, 16), Art.glow_mat(Color(c.r, c.g, c.b, 0.6), 1.5, true))
		scorch.global_position = target + Vector3(0, 0.05, 0)
		var st := scorch.create_tween()
		st.tween_property(scorch.material_override, "albedo_color:a", 0.0, 1.5)
		st.tween_callback(scorch.queue_free)
		if on_hit.is_valid():
			on_hit.call()
		proj.queue_free())
