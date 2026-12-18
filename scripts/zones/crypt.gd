extends "res://scripts/zones/arena.gd"
## Combat zone 1: Hollowfang Crypt. Cursed catacombs; gloomlings pour out of a
## glowing gate. Mini boss: the Hollowfang Brute.


func _init() -> void:
	super()
	zone_id = "crypt"
	sun_color = Color(0.55, 0.6, 1.0)
	sun_energy = 0.55
	sun_rot = Vector3(-60, -20, 0)


func make_env() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.02, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.34, 0.6)
	e.ambient_light_energy = 0.55
	Art._common(e, Color(0.25, 0.14, 0.38), 0.018)
	e.glow_intensity = 0.8
	return e


func _brazier(p: Vector3, c: Color) -> void:
	Art.part(self, Art.cyl(0.15, 0.3, 1.2, 6), Color(0.25, 0.22, 0.22), p + Vector3(0, 0.6, 0))
	Art.part(self, Art.cyl(0.6, 0.35, 0.4, 8), Color(0.32, 0.27, 0.24), p + Vector3(0, 1.35, 0))
	Art.part(self, Art.ball(0.42, 8, 4), Art.glow_mat(c, 1.2), p + Vector3(0, 1.5, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	Fx.fire(self, p + Vector3(0, 1.6, 0), c, 1.4)
	fire_light(p + Vector3(0, 2.3, 0), c)


func _pillar(p: Vector3, broken: bool) -> void:
	Art.kind = "rock"
	var stone := Art.vary(Color(0.42, 0.4, 0.44), 0.04)
	var h := randf_range(2.0, 3.5) if broken else 7.0
	Art.part(self, Art.box(1.5, 0.5, 1.5), stone.darkened(0.15), p + Vector3(0, 0.25, 0))
	Art.part(self, Art.cyl(0.5, 0.58, h, 8), stone, p + Vector3(0, 0.5 + h * 0.5, 0))
	if broken:
		for i in 4:
			Art.rock(self, p + Vector3(randf_range(-1.6, 1.6), 0.1, randf_range(-1.6, 1.6)), randf_range(0.25, 0.5), stone)
	else:
		Art.part(self, Art.box(1.4, 0.45, 1.4), stone.darkened(0.1), p + Vector3(0, 0.5 + h, 0))
	Art.kind = "paint"


func build_scenery() -> void:
	# Tiled floor
	var xf := []
	var cols := []
	for ix in range(-7, 8):
		for iz in range(-13, 6):
			var p := Vector3(ix * 2.0, -0.2 + randf_range(-0.04, 0.04), iz * 2.0)
			xf.append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.02, 0.02), 0, randf_range(-0.02, 0.02))), p))
			cols.append(Color(0.34, 0.32, 0.36).lerp(Color(0.46, 0.43, 0.44), randf()))
	Art.scatter(self, Art.box(1.92, 0.4, 1.92), xf, cols, "flagstone")
	Art.part(self, Art.box(60, 0.2, 60), Color(0.12, 0.1, 0.14), Vector3(0, -0.45, 0))

	# Walls
	Art.kind = "rock"
	for side in [-1, 1]:
		for iz in range(-13, 6):
			var blk := Vector3(side * 15.2, 2.5, iz * 2.0)
			Art.part(self, Art.box(1.6, 5.0 + randf_range(-0.3, 0.6), 2.0), Art.vary(Color(0.3, 0.28, 0.33), 0.03), blk)
	for ix in range(-7, 8):
		if absf(ix) <= 2:
			continue
		Art.part(self, Art.box(2.0, 6.5, 1.6), Art.vary(Color(0.3, 0.28, 0.33), 0.03), Vector3(ix * 2.0, 3.2, -26.5))

	# Cursed gate where enemies emerge
	for s in [-1, 1]:
		Art.part(self, Art.box(1.6, 8.0, 1.8), Color(0.35, 0.32, 0.38), Vector3(s * 4.2, 4.0, -26.0))
		Art.part(self, Art.cone(0.5, 1.4, 4), Color(0.6, 0.55, 0.5), Vector3(s * 4.2, 8.7, -26.0))
	Art.part(self, Art.box(10.0, 1.2, 1.8), Color(0.33, 0.3, 0.36), Vector3(0, 8.0, -26.0))
	Art.part(self, Art.ball(0.5, 8, 5), Art.glow_mat(Color(0.7, 0.3, 1.0), 4.0), Vector3(0, 8.0, -25.0))
	Art.part(self, Art.box(6.8, 7.4, 0.2), Art.glow_mat(Color(0.32, 0.1, 0.55, 0.55), 1.3, true), Vector3(0, 3.7, -26.2))
	var gl := OmniLight3D.new()
	gl.light_color = Color(0.6, 0.25, 1.0)
	gl.light_energy = 4.0
	gl.omni_range = 14.0
	gl.position = Vector3(0, 3, -23)
	add_child(gl)

	Art.kind = "paint"
	# Pillars, braziers, bones
	for z in [-20.0, -13.0, -6.0, 1.0, 7.0]:
		for x in [-10.0, 10.0]:
			_pillar(Vector3(x, 0, z), randf() < 0.3)
	_brazier(Vector3(-5.5, 0, 3.0), Color(1.0, 0.55, 0.2))
	_brazier(Vector3(5.5, 0, 3.0), Color(1.0, 0.55, 0.2))
	_brazier(Vector3(-6.0, 0, -12.0), Color(0.55, 0.35, 1.0))
	_brazier(Vector3(6.0, 0, -12.0), Color(0.55, 0.35, 1.0))
	for i in 18:
		var p := Vector3(randf_range(-13, 13), 0.05, randf_range(-24, 8))
		if absf(p.x) < 4.0:
			continue
		Art.part(self, Art.ball(0.16, 7, 5), Color(0.9, 0.86, 0.76), p + Vector3(0, 0.1, 0))
		Art.part(self, Art.cyl(0.04, 0.04, 0.6, 5), Color(0.88, 0.84, 0.74), p + Vector3(0.25, 0.04, 0.1), Vector3(PI / 2, randf() * TAU, 0))
	Fx.motes(self, Vector3(0, 2.0, -8), Vector3(12, 2.5, 14), Color(0.7, 0.4, 1.0), 70, 0.2, 0.04)
