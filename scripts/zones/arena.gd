extends "res://scripts/zone.gd"
## Shared combat logic for every combat zone. The hero holds a rune circle
## while waves of the zone's creatures pour in; every 5th wave brings the
## zone's mini boss, whose first defeat awards the trophy that unlocks the
## next zone. Subclasses only build scenery and lighting.

const Enemy = preload("res://scripts/enemy.gd")

var zone_id := "crypt"
var info: Dictionary
var use_terrain := false
var spawn_point := Vector3(0, 0, -24.5)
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
var flicker := []
var rune: Node3D
var t := 0.0


func _init() -> void:
	hero_mode = "cast"
	cam_offset = Vector3(5.5, 4.2, 7.5)
	focus_offset = Vector3(0, 1.0, -3.5)


## Flat battleground in the middle, rising terrain around it.
func height(x: float, z: float) -> float:
	if not use_terrain:
		return 0.0
	var dx := maxf(0.0, absf(x) - 11.0)
	var dz := maxf(0.0, maxf(z - 10.0, -28.0 - z))
	var d := Vector2(dx, dz).length()
	return pow(d / 6.0, 1.5) * 2.2 + noise.get_noise_2d(x, z) * amp * smoothstep(0.0, 5.0, d)


func in_arena(p: Vector3, margin: float = 1.0) -> bool:
	return absf(p.x) < 11.0 + margin and p.z < 10.0 + margin and p.z > -28.0 - margin


## A random spot around the battleground that doesn't block the camera.
func edge_point(rmax: float = 45.0) -> Vector3:
	for i in 30:
		var p := Vector3(randf_range(-rmax, rmax), 0, randf_range(-rmax - 10.0, rmax - 10.0))
		if in_arena(p) or blocks_view(p, 4.0):
			continue
		return ground(p)
	return ground(Vector3(-rmax, 0, -rmax))


func build_scenery() -> void:
	pass


func fire_light(p: Vector3, c: Color, energy: float = 3.0, rng: float = 11.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.position = p
	add_child(l)
	flicker.append(l)


func build() -> void:
	info = Game.zone_info(zone_id)
	seed(404 + Game.zone_index(zone_id) * 131)
	hero_pos = Vector3(0, 0, 4.0)
	build_scenery()
	_build_rune()
	wave = Game.zone_wave(zone_id)
	hero_hp = Game.hero_max_hp()
	_start_wave()


func _build_rune() -> void:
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
	Fx.motes(self, hero_pos + Vector3(0, 1.0, -1), Vector3(6, 1.0, 4), Color(1.0, 0.6, 0.25), 30, 0.4, 0.03)


func is_boss_wave() -> bool:
	return wave % Game.BOSS_EVERY == 0


func waves_to_boss() -> int:
	return (Game.BOSS_EVERY - wave % Game.BOSS_EVERY) % Game.BOSS_EVERY


func _start_wave() -> void:
	kills = 0
	wave_size = 4 if is_boss_wave() else 3 + mini(wave, 7)
	spawn_left = wave_size
	spawn_cd = 1.2
	if is_boss_wave():
		Game.log_msg.emit("[color=#ff8a6a]Wave %d: %s approaches![/color]" % [wave, info.boss])


func _spawn() -> void:
	var e = Enemy.new()
	var is_boss := is_boss_wave() and spawn_left == wave_size
	e.setup(info.enemy, is_boss, Game.effective_wave(zone_id, wave), info.boss if is_boss else "")
	e.zone = self
	e.target = main.hero
	add_child(e)
	e.position = spawn_point + Vector3(randf_range(-2.5, 2.5), 0, 0)
	enemies.append(e)
	spawn_left -= 1
	if is_boss:
		main.ui.floating(main.hero.global_position + Vector3(0, 3.4, -2), "%s appears!" % info.boss, Color(1.0, 0.55, 0.4), 30)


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
	var crit := randf() < Game.crit_chance()
	var d := Game.hero_damage() * mult * randf_range(0.85, 1.15) * (2.0 if crit else 1.0)
	return [d, crit]


func _hit(e, mult: float, color: Color, splash: bool = false) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var r := _roll_damage(mult)
	if splash and Game.fire_splash() > 0.0:
		var p: Vector3 = e.global_position
		Fx.burst(self, p + Vector3(0, 0.8, 0), Color(1.0, 0.5, 0.15), 16, 4.0, 0.06, 0.5, -4.0)
		for o in enemies.duplicate():
			if o != e and is_instance_valid(o) and not o.dead and o.global_position.distance_to(p) < 3.0:
				_hit(o, mult * Game.fire_splash(), Color(1.0, 0.6, 0.3))
	e.take_damage(r[0])
	var txt := str(int(r[0])) + ("!" if r[1] else "")
	main.ui.floating(e.global_position + Vector3(0, e.bar_h + 0.3, 0), txt, color, 30 if r[1] else 22)
	if e.dead:
		_on_kill(e)


func _on_kill(e) -> void:
	kills += 1
	var ew := Game.effective_wave(zone_id, wave)
	var g: int = (3 + ew) * (5 if e.boss else 1)
	Game.add_gold(g)
	Game.add_xp("combat", (10 + ew * 3) * (4 if e.boss else 1))
	if e.boss or randf() < 0.2:
		var n := 3 if e.boss else 1
		Game.add_item(info.loot, n)
		main.ui.floating(e.global_position + Vector3(0, 2.6, 0), "+%d %s" % [n, info.loot], Color(1.0, 0.75, 0.45), 18)
	var it := Game.try_gear_drop(zone_id, ew, e.boss)
	if not it.is_empty():
		var c := Game.rarity_color(it)
		main.ui.floating(e.global_position + Vector3(0, 3.0, 0), Game.item_name(it), c, 22 if int(it.rarity) >= 2 else 18)
		Fx.burst(self, e.global_position + Vector3(0, 0.6, 0), c, 24 + int(it.rarity) * 12, 3.5, 0.06, 0.9, -3.0)
	if e.boss:
		Game.log_msg.emit("[color=#ff8a6a]%s falls! +%d gold, 3 %s.[/color]" % [info.boss, g, info.loot])
		if Game.award_trophy(zone_id):
			main.ui.floating(e.global_position + Vector3(0, 3.8, 0), "TROPHY: %s" % info.drop, Color(1.0, 0.85, 0.4), 32)
			Fx.burst(self, e.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.3), 80, 7.0, 0.09, 1.5, 1.5)


func _cast() -> void:
	var target = _nearest()
	if target == null:
		return
	cast_count += 1
	main.hero.cast_pulse()
	var orb: Vector3 = main.hero.staff_orb.global_position
	if cast_count % Game.wrath_every() == 0:
		main.ui.floating(main.hero.global_position + Vector3(0, 2.8, 0), "Starcaller's Wrath", Color(0.7, 0.85, 1.0), 20)
		var spot: Vector3 = target.global_position
		Fx.meteor(self, spot, Color(0.55, 0.75, 1.0), func():
			for e in enemies.duplicate():
				if is_instance_valid(e) and e.global_position.distance_to(spot) < 3.5:
					_hit(e, 2.2, Color(0.7, 0.85, 1.0)))
	elif cast_count % Game.nova_every() == 0:
		main.ui.floating(main.hero.global_position + Vector3(0, 2.8, 0), "Frost Nova", Color(0.6, 0.9, 1.0), 20)
		Fx.nova(self, main.hero.global_position, Color(0.5, 0.85, 1.0), 8.0)
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.global_position.distance_to(main.hero.global_position) < 8.5:
				e.slow_t = 3.0
				_hit(e, 0.6, Color(0.6, 0.9, 1.0))
	else:
		var dist: float = orb.distance_to(target.global_position)
		Fx.bolt(self, orb, target, Game.spell_color(), clampf(dist / 16.0, 0.25, 1.0), func():
			_hit(target, 1.0, Color(1.0, 0.85, 0.4), true))


func enemy_hits_hero(e) -> void:
	if down_t > 0.0:
		return
	hero_hp -= e.damage
	main.hero.hit()
	if Game.thorns() > 0.0 and not e.dead:
		var back: float = e.damage * Game.thorns()
		e.take_damage(back)
		main.ui.floating(e.global_position + Vector3(0, e.bar_h + 0.3, 0), str(int(back)), Color(0.55, 1.0, 0.45), 18)
		if e.dead:
			_on_kill(e)
	main.ui.floating(main.hero.global_position + Vector3(0.5, 2.3, 0), "-%d" % int(e.damage), Color(1.0, 0.3, 0.25), 20)
	Fx.burst(self, main.hero.global_position + Vector3(0, 1.2, -0.3), Color(1.0, 0.25, 0.2), 10, 2.5, 0.05, 0.4, -6.0)
	if hero_hp <= 0.0:
		down_t = 4.0
		main.hero.down = true
		Game.log_msg.emit("[color=#ff7a6a]Your hero was overwhelmed on wave %d of %s and falls back to regroup.[/color]" % [wave, info.name])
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
	for i in flicker.size():
		flicker[i].light_energy = 2.6 + sin(t * 11.0 + i * 2.0) * 0.35 + sin(t * 23.0 + i) * 0.2
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	if main == null:
		return

	if down_t > 0.0:
		down_t -= delta
		if down_t <= 0.0:
			main.hero.down = false
			hero_hp = Game.hero_max_hp()
			wave = maxi(1, wave - 1)
			Game.set_zone_wave(zone_id, wave)
			_start_wave()
		return

	hero_hp = minf(Game.hero_max_hp(), hero_hp + delta * Game.regen())
	if spawn_left > 0:
		spawn_cd -= delta
		if spawn_cd <= 0.0:
			_spawn()
			spawn_cd = 0.8
	elif enemies.is_empty() and kills >= wave_size:
		wave += 1
		Game.set_zone_wave(zone_id, wave)
		_start_wave()

	cast_cd -= delta
	if cast_cd <= 0.0 and not enemies.is_empty():
		_cast()
		cast_cd = Game.cast_interval()

	var tgt = _nearest()
	if tgt:
		var to: Vector3 = tgt.global_position - main.hero.global_position
		var yaw := atan2(-to.x, -to.z)
		main.hero.rotation.y = lerp_angle(main.hero.rotation.y, yaw, delta * 6.0)
