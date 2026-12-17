extends "res://scripts/zone.gd"
## Combat: Hollowfang Crypt. The hero holds a rune circle while waves of
## gloomlings pour out of a cursed gate. Fireballs, frost novas and meteors.

const Enemy = preload("res://scripts/enemy.gd")

var enemies := []
var wave := 1
var wave_size := 0
var kills := 0
var spawn_left := 0
var spawn_cd := 1.0
var cast_cd := 1.0
var cast_count := 0
var hero_hp := 100.0
var down_t := 0.0
var braziers := []
var rune: Node3D
var t := 0.0


func _init() -> void:
	hero_mode = "cast"
	cam_offset = Vector3(5.5, 4.2, 7.5)
	focus_offset = Vector3(0, 1.0, -3.5)
	sun_color = Color(0.55, 0.6, 1.0)
	sun_energy = 0.55
	sun_rot = Vector3(-60, -20, 0)


func height(_x: float, _z: float) -> float:
	return 0.0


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
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 3.0
	l.omni_range = 11.0
	l.shadow_enabled = false
	l.position = p + Vector3(0, 2.3, 0)
	add_child(l)
	braziers.append(l)


func _pillar(p: Vector3, broken: bool) -> void:
	var stone := Art.vary(Color(0.42, 0.4, 0.44), 0.04)
	var h := randf_range(2.0, 3.5) if broken else 7.0
	Art.part(self, Art.box(1.5, 0.5, 1.5), stone.darkened(0.15), p + Vector3(0, 0.25, 0))
	Art.part(self, Art.cyl(0.5, 0.58, h, 8), stone, p + Vector3(0, 0.5 + h * 0.5, 0))
	if broken:
		for i in 4:
			Art.rock(self, p + Vector3(randf_range(-1.6, 1.6), 0.1, randf_range(-1.6, 1.6)), randf_range(0.25, 0.5), stone)
	else:
		Art.part(self, Art.box(1.4, 0.45, 1.4), stone.darkened(0.1), p + Vector3(0, 0.5 + h, 0))


func build() -> void:
	seed(404)
	# Tiled floor
	var xf := []
	var cols := []
	for ix in range(-7, 8):
		for iz in range(-13, 6):
			var p := Vector3(ix * 2.0, -0.2 + randf_range(-0.04, 0.04), iz * 2.0)
			xf.append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.02, 0.02), 0, randf_range(-0.02, 0.02))), p))
			cols.append(Color(0.34, 0.32, 0.36).lerp(Color(0.46, 0.43, 0.44), randf()))
	Art.scatter(self, Art.box(1.92, 0.4, 1.92), xf, cols)
	Art.part(self, Art.box(60, 0.2, 60), Color(0.12, 0.1, 0.14), Vector3(0, -0.45, 0))

	# Walls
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

	# Rune circle under the hero
	hero_pos = Vector3(0, 0, 4.0)
	rune = Art.node(self, hero_pos + Vector3(0, 0.03, 0))
	var tor := TorusMesh.new()
	tor.inner_radius = 1.75
	tor.outer_radius = 1.9
	tor.rings = 48
	tor.ring_segments = 4
	Art.part(rune, tor, Art.glow_mat(Color(1.0, 0.7, 0.3), 2.5), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.1, 1))
	for i in 6:
		var a := i * TAU / 6.0
		Art.part(rune, Art.box(0.06, 0.02, 3.0), Art.glow_mat(Color(1.0, 0.65, 0.25), 2.0), Vector3.ZERO, Vector3(0, a, 0))
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		Art.part(rune, Art.box(0.22, 0.02, 0.22), Art.glow_mat(Color(1.0, 0.8, 0.4), 3.0), Vector3(cos(a), 0, sin(a)) * 1.5, Vector3(0, a, 0))

	Fx.motes(self, Vector3(0, 2.0, -8), Vector3(12, 2.5, 14), Color(0.7, 0.4, 1.0), 70, 0.2, 0.04)
	Fx.motes(self, Vector3(0, 1.0, 3), Vector3(6, 1.0, 4), Color(1.0, 0.6, 0.25), 30, 0.4, 0.03)

	wave = Game.wave
	hero_hp = Game.hero_max_hp()
	_start_wave()


func _start_wave() -> void:
	kills = 0
	var boss := wave % 5 == 0
	wave_size = 4 if boss else 3 + mini(wave, 7)
	spawn_left = wave_size
	spawn_cd = 1.2
	if boss:
		Game.log_msg.emit("[color=#ff8a6a]Wave %d: the Hollowfang Brute stirs![/color]" % wave)


func _spawn() -> void:
	var e = Enemy.new()
	var is_boss := wave % 5 == 0 and spawn_left == wave_size
	e.setup(is_boss, wave)
	e.zone = self
	e.target = main.hero
	add_child(e)
	e.position = Vector3(randf_range(-2.5, 2.5), 0, -24.5)
	enemies.append(e)
	spawn_left -= 1


func _nearest():
	var best = null
	var bd := INF
	for e in enemies:
		var d: float = e.global_position.distance_to(main.hero.global_position)
		if d < bd:
			bd = d
			best = e
	return best


func _roll_damage(mult: float) -> Array:
	var crit := randf() < Game.CRIT_CHANCE
	var d := Game.hero_damage() * mult * randf_range(0.85, 1.15) * (2.0 if crit else 1.0)
	return [d, crit]


func _hit(e, mult: float, color: Color) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var r := _roll_damage(mult)
	e.take_damage(r[0])
	var txt := str(int(r[0])) + ("!" if r[1] else "")
	main.ui.floating(e.global_position + Vector3(0, e.bar_h + 0.3, 0), txt, color, 30 if r[1] else 22)
	if e.dead:
		_on_kill(e)


func _on_kill(e) -> void:
	kills += 1
	var g: int = (3 + wave) * (5 if e.boss else 1)
	Game.add_gold(g)
	Game.add_xp("combat", (10 + wave * 3) * (4 if e.boss else 1))
	if e.boss or randf() < 0.2:
		var n := 3 if e.boss else 1
		Game.add_item("Ember Shard", n)
		main.ui.floating(e.global_position + Vector3(0, 2.6, 0), "+%d Ember Shard" % n, Color(1.0, 0.5, 0.35), 18)
	if e.boss:
		Game.log_msg.emit("[color=#ff8a6a]The Brute falls! +%d gold, 3 Ember Shards.[/color]" % g)


func _cast() -> void:
	var target = _nearest()
	if target == null:
		return
	cast_count += 1
	main.hero.cast_pulse()
	var orb: Vector3 = main.hero.staff_orb.global_position
	if cast_count % 7 == 0:
		main.ui.floating(main.hero.global_position + Vector3(0, 2.8, 0), "Starcaller's Wrath", Color(0.7, 0.85, 1.0), 20)
		var spot: Vector3 = target.global_position
		Fx.meteor(self, spot, Color(0.55, 0.75, 1.0), func():
			for e in enemies.duplicate():
				if is_instance_valid(e) and e.global_position.distance_to(spot) < 3.5:
					_hit(e, 2.2, Color(0.7, 0.85, 1.0)))
	elif cast_count % 4 == 0:
		main.ui.floating(main.hero.global_position + Vector3(0, 2.8, 0), "Frost Nova", Color(0.6, 0.9, 1.0), 20)
		Fx.nova(self, main.hero.global_position, Color(0.5, 0.85, 1.0), 8.0)
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.global_position.distance_to(main.hero.global_position) < 8.5:
				e.slow_t = 3.0
				_hit(e, 0.6, Color(0.6, 0.9, 1.0))
	else:
		var dist: float = orb.distance_to(target.global_position)
		Fx.bolt(self, orb, target, Color(1.0, 0.5, 0.15), clampf(dist / 16.0, 0.25, 1.0), func():
			_hit(target, 1.0, Color(1.0, 0.85, 0.4)))


func enemy_hits_hero(e) -> void:
	if down_t > 0.0:
		return
	hero_hp -= e.damage
	main.hero.hit()
	main.ui.floating(main.hero.global_position + Vector3(0.5, 2.3, 0), "-%d" % int(e.damage), Color(1.0, 0.3, 0.25), 20)
	Fx.burst(self, main.hero.global_position + Vector3(0, 1.2, -0.3), Color(1.0, 0.25, 0.2), 10, 2.5, 0.05, 0.4, -6.0)
	if hero_hp <= 0.0:
		down_t = 4.0
		main.hero.down = true
		Game.log_msg.emit("[color=#ff7a6a]Your hero was overwhelmed on wave %d and falls back to regroup.[/color]" % wave)
		for x in enemies:
			if is_instance_valid(x) and not x.dead:
				x._die()
		enemies.clear()
		spawn_left = 0


func meteor_strike(spot: Vector3) -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.global_position.distance_to(spot) < 3.0:
			_hit(e, 1.5, Color(0.75, 0.9, 1.0))


func _process(delta: float) -> void:
	t += delta
	rune.rotation.y += delta * 0.3
	for i in braziers.size():
		braziers[i].light_energy = 2.6 + sin(t * 11.0 + i * 2.0) * 0.35 + sin(t * 23.0 + i) * 0.2
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	if main == null:
		return

	if down_t > 0.0:
		down_t -= delta
		if down_t <= 0.0:
			main.hero.down = false
			hero_hp = Game.hero_max_hp()
			wave = maxi(1, wave - 1)
			Game.wave = wave
			_start_wave()
		return

	hero_hp = minf(Game.hero_max_hp(), hero_hp + delta * 3.0)
	if spawn_left > 0:
		spawn_cd -= delta
		if spawn_cd <= 0.0:
			_spawn()
			spawn_cd = 0.8
	elif enemies.is_empty() and kills >= wave_size:
		wave += 1
		Game.wave = wave
		Game.changed.emit()
		_start_wave()

	cast_cd -= delta
	if cast_cd <= 0.0 and not enemies.is_empty():
		_cast()
		cast_cd = 1.0

	var tgt = _nearest()
	if tgt:
		var to: Vector3 = tgt.global_position - main.hero.global_position
		var yaw := atan2(-to.x, -to.z)
		main.hero.rotation.y = lerp_angle(main.hero.rotation.y, yaw, delta * 6.0)
