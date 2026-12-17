extends Node3D
## A combat enemy. Each zone has its own creature kind, and every 5th wave
## brings a bigger, named mini boss of that kind.
##   gloomling  - hunched crypt goblin with glowing eyes (boss: Hollowfang Brute)
##   bramblekin - walking stump with a leafy crown (boss: Old Mossback)
##   cinderimp  - winged imp with glowing cracks (boss: Magmaw the Molten)
##   frostling  - crystalline ice creature (boss: Rimeclaw)

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const GLOOM_TINTS := [Color(0.42, 0.32, 0.55), Color(0.35, 0.45, 0.32), Color(0.3, 0.36, 0.5)]
const DEATH_COLOR := {
	"gloomling": Color(0.6, 0.3, 1.0), "bramblekin": Color(0.5, 0.9, 0.3),
	"cinderimp": Color(1.0, 0.45, 0.1), "frostling": Color(0.6, 0.9, 1.0),
}

var zone
var target: Node3D
var kind := "gloomling"
var display_name := ""
var hp := 30.0
var max_hp := 30.0
var speed := 1.7
var damage := 3.0
var boss := false
var dead := false
var slow_t := 0.0
var bar_h := 1.9
var attack_cd := 0.8
var t := 0.0
var base_scale := 1.0
var body: Node3D
var club_arm: Node3D
var wings := []


func setup(k: String, is_boss: bool, eff_wave: int, boss_name: String = "") -> void:
	kind = k
	boss = is_boss
	display_name = boss_name
	max_hp = (22.0 + eff_wave * 9.0) * (7.0 if boss else 1.0)
	hp = max_hp
	damage = (2.5 + eff_wave * 0.8) * (2.5 if boss else 1.0)
	speed = 1.2 if boss else randf_range(1.5, 2.1)
	if kind == "cinderimp" and not boss:
		speed *= 1.25
	t = randf() * 10.0
	body = Art.node(self)
	match kind:
		"bramblekin": _build_bramblekin()
		"cinderimp": _build_cinderimp()
		"frostling": _build_frostling()
		_: _build_gloomling()
	if boss:
		base_scale = 2.1
		bar_h *= 2.0
	body.scale = Vector3.ONE * base_scale


# --- Builders ------------------------------------------------------------------

func _build_gloomling() -> void:
	var skin: Color = Color(0.5, 0.16, 0.14) if boss else GLOOM_TINTS[randi() % GLOOM_TINTS.size()]
	var eye := Color(1.0, 0.25, 0.15) if boss else Color(0.75, 1.0, 0.3)
	for s in [-1, 1]:
		Art.part(body, Art.box(0.18, 0.42, 0.2), skin.darkened(0.25), Vector3(s * 0.18, 0.21, 0))
		Art.part(body, Art.box(0.22, 0.1, 0.3), skin.darkened(0.4), Vector3(s * 0.18, 0.04, -0.06))
	Art.part(body, Art.ball(0.42, 10, 6), skin, Vector3(0, 0.78, 0.05), Vector3(0.35, 0, 0), Vector3(1, 1.05, 0.9))
	Art.part(body, Art.ball(0.3, 8, 5), skin.lightened(0.25), Vector3(0, 0.7, -0.2), Vector3.ZERO, Vector3(1, 1, 0.6))
	Art.part(body, Art.box(0.6, 0.14, 0.5), Color(0.35, 0.24, 0.15), Vector3(0, 0.5, 0))
	var head := Art.node(body, Vector3(0, 1.15, -0.28))
	Art.part(head, Art.ball(0.3, 10, 6), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.9, 1))
	Art.part(head, Art.box(0.36, 0.12, 0.2), skin.darkened(0.15), Vector3(0, -0.12, -0.2))
	for s in [-1, 1]:
		Art.part(head, Art.cone(0.1, 0.5, 4), skin.darkened(0.1), Vector3(s * 0.36, 0.08, 0.02), Vector3(0, 0, -s * 1.25))
		Art.part(head, Art.ball(0.06, 6, 4), Art.glow_mat(eye, 4.0), Vector3(s * 0.11, 0.04, -0.26))
		Art.part(head, Art.cone(0.03, 0.1, 4), Color(0.95, 0.92, 0.8), Vector3(s * 0.09, -0.2, -0.3), Vector3(PI, 0, 0))
	if boss:
		for s in [-1, 1]:
			Art.part(head, Art.cone(0.09, 0.55, 5), Color(0.9, 0.85, 0.72), Vector3(s * 0.2, 0.35, 0.05), Vector3(-0.4, 0, -s * 0.5))
			Art.part(body, Art.ball(0.22, 8, 5), Color(0.35, 0.33, 0.35), Vector3(s * 0.42, 1.0, 0.05), Vector3.ZERO, Vector3(1.1, 0.7, 1))
	_arms(skin, 0.42, 0.95, Color(0.42, 0.28, 0.16), "club")


func _build_bramblekin() -> void:
	var bark := Color(0.38, 0.26, 0.16) if not boss else Color(0.32, 0.25, 0.18)
	var leaf := Art.vary(Color(0.32, 0.55, 0.2), 0.06)
	var eye := Color(1.0, 0.75, 0.25) if not boss else Color(0.6, 1.0, 0.4)
	for s in [-1, 1]:
		Art.part(body, Art.cyl(0.08, 0.14, 0.45, 5), bark.darkened(0.2), Vector3(s * 0.18, 0.2, 0), Vector3(0, 0, s * 0.25))
	Art.part(body, Art.cyl(0.3, 0.4, 0.95, 7), bark, Vector3(0, 0.82, 0))
	Art.part(body, Art.ball(0.18, 7, 4), Color(0.3, 0.5, 0.22), Vector3(0.22, 0.75, -0.22))
	Art.part(body, Art.ball(0.14, 7, 4), Color(0.35, 0.55, 0.25), Vector3(-0.25, 1.0, 0.15))
	for s in [-1, 1]:
		Art.part(body, Art.ball(0.065, 6, 4), Art.glow_mat(eye, 4.0), Vector3(s * 0.11, 1.0, -0.33))
	Art.part(body, Art.box(0.22, 0.06, 0.05), Color(0.1, 0.06, 0.04), Vector3(0, 0.82, -0.36))
	for i in 5:
		var o := Vector3(randf_range(-0.3, 0.3), 1.45 + randf_range(0, 0.25), randf_range(-0.3, 0.3))
		Art.part(body, Art.ball(randf_range(0.25, 0.38), 8, 5), Art.vary(leaf, 0.05), o)
	for i in 3:
		Art.part(body, Art.ball(0.06, 6, 4), Color(1.0, 0.6, 0.8), Vector3(randf_range(-0.3, 0.3), 1.75, randf_range(-0.3, 0.3)))
	if boss:
		Art.part(body, Art.box(0.5, 0.4, 0.15), Color(0.3, 0.5, 0.22), Vector3(0, 0.6, -0.36))
		for i in 4:
			Art.part(body, Art.ball(0.45, 8, 5), Art.vary(leaf.darkened(0.1), 0.05), Vector3(randf_range(-0.5, 0.5), 2.0, randf_range(-0.5, 0.5)))
	_arms(bark, 0.38, 1.05, bark.darkened(0.1), "thorn")


func _build_cinderimp() -> void:
	var skin := Color(0.16, 0.1, 0.1) if not boss else Color(0.22, 0.2, 0.2)
	var glow := Color(1.0, 0.45, 0.1)
	if boss:
		# Magmaw: a hulking basalt golem with lava seams
		for s in [-1, 1]:
			Art.part(body, Art.box(0.3, 0.5, 0.32), skin, Vector3(s * 0.22, 0.25, 0))
		Art.part(body, Art.box(0.85, 0.75, 0.6), skin, Vector3(0, 0.85, 0), Vector3(0.15, 0, 0))
		Art.part(body, Art.box(0.5, 0.06, 0.62), Art.glow_mat(glow, 3.0), Vector3(0, 0.95, 0))
		Art.part(body, Art.box(0.06, 0.6, 0.62), Art.glow_mat(glow, 3.0), Vector3(0.12, 0.8, 0))
		Art.part(body, Art.box(0.5, 0.42, 0.45), skin, Vector3(0, 1.4, -0.12))
		Art.part(body, Art.box(0.3, 0.08, 0.05), Art.glow_mat(Color(1.0, 0.75, 0.2), 4.0), Vector3(0, 1.32, -0.35))
		for s in [-1, 1]:
			Art.part(body, Art.ball(0.06, 6, 4), Art.glow_mat(Color(1.0, 0.9, 0.3), 5.0), Vector3(s * 0.12, 1.47, -0.35))
			Art.part(body, Art.cyl(0.0, 0.14, 0.4, 5), skin, Vector3(s * 0.4, 1.3, 0.05), Vector3(0, 0, -s * 0.6))
		_arms(skin, 0.55, 1.1, skin, "fist")
		return
	for s in [-1, 1]:
		Art.part(body, Art.box(0.12, 0.36, 0.14), skin, Vector3(s * 0.14, 0.18, 0))
	Art.part(body, Art.ball(0.3, 8, 5), skin, Vector3(0, 0.62, 0), Vector3(0.2, 0, 0), Vector3(1, 1.1, 0.9))
	Art.part(body, Art.ball(0.17, 8, 5), Art.glow_mat(glow, 2.5), Vector3(0, 0.58, -0.17), Vector3.ZERO, Vector3(1, 1.2, 0.6))
	for i in 3:
		Art.part(body, Art.box(0.03, 0.22, 0.03), Art.glow_mat(glow, 3.0), Vector3(randf_range(-0.2, 0.2), 0.7, randf_range(-0.2, 0.2)), Vector3(0, 0, randf_range(-0.6, 0.6)))
	var head := Art.node(body, Vector3(0, 1.0, -0.12))
	Art.part(head, Art.ball(0.22, 8, 5), skin)
	for s in [-1, 1]:
		Art.part(head, Art.cone(0.06, 0.3, 4), Color(0.3, 0.12, 0.08), Vector3(s * 0.14, 0.2, 0.04), Vector3(-0.3, 0, -s * 0.4))
		Art.part(head, Art.ball(0.05, 6, 4), Art.glow_mat(Color(1.0, 0.9, 0.3), 5.0), Vector3(s * 0.08, 0.03, -0.19))
	Art.part(head, Art.box(0.14, 0.03, 0.03), Art.glow_mat(glow, 3.0), Vector3(0, -0.08, -0.2))
	for s in [-1, 1]:
		var w := Art.node(body, Vector3(s * 0.18, 0.85, 0.18))
		Art.part(w, Art.box(0.55, 0.38, 0.03), Color(0.45, 0.1, 0.08), Vector3(s * 0.3, 0.12, 0), Vector3(0, 0, s * 0.35))
		Art.part(w, Art.cyl(0.015, 0.025, 0.6, 4), skin, Vector3(s * 0.3, 0.3, 0), Vector3(0, 0, -s * 1.2))
		wings.append(w)
	Art.part(body, Art.cone(0.06, 0.6, 4), skin, Vector3(0, 0.4, 0.35), Vector3(-1.9, 0, 0))
	_arms(skin, 0.3, 0.8, Color(0.3, 0.28, 0.28), "fork")


func _build_frostling() -> void:
	var ice := Color(0.65, 0.85, 0.98)
	if boss:
		# Rimeclaw: a shaggy white beast crowned with ice
		var fur := Color(0.9, 0.92, 0.95)
		for s in [-1, 1]:
			Art.part(body, Art.box(0.3, 0.5, 0.34), fur.darkened(0.1), Vector3(s * 0.22, 0.25, 0))
		Art.part(body, Art.ball(0.55, 10, 6), fur, Vector3(0, 0.95, 0.05), Vector3(0.3, 0, 0), Vector3(1.1, 1.05, 0.95))
		var head := Art.node(body, Vector3(0, 1.45, -0.38))
		Art.part(head, Art.ball(0.32, 10, 6), fur)
		Art.part(head, Art.box(0.3, 0.16, 0.22), Color(0.4, 0.45, 0.55), Vector3(0, -0.1, -0.24))
		for s in [-1, 1]:
			Art.part(head, Art.ball(0.06, 6, 4), Art.glow_mat(Color(0.4, 0.9, 1.0), 5.0), Vector3(s * 0.12, 0.06, -0.28))
			Art.part(head, Art.cone(0.05, 0.25, 5), Color(0.98, 0.98, 0.95), Vector3(s * 0.1, -0.24, -0.32), Vector3(PI + 0.4, 0, 0))
			Art.part(head, Art.cone(0.08, 0.5, 5), Art.mat(ice, 0.2, 0.6), Vector3(s * 0.22, 0.3, 0.05), Vector3(-0.3, 0, -s * 0.5))
		for i in 5:
			Art.part(body, Art.cone(0.1, 0.5, 5), Art.mat(ice, 0.2, 0.6), Vector3(randf_range(-0.3, 0.3), 1.35, 0.3 + randf_range(0, 0.15)), Vector3(-0.6, 0, randf_range(-0.4, 0.4)))
		_arms(fur, 0.58, 1.15, Color(0.85, 0.9, 1.0), "claw")
		return
	for s in [-1, 1]:
		Art.part(body, Art.cyl(0.07, 0.12, 0.45, 5), Art.mat(ice.darkened(0.15), 0.25), Vector3(s * 0.16, 0.22, 0))
	Art.part(body, Art.cyl(0.24, 0.38, 0.8, 6), Art.mat(ice, 0.2, 0.25), Vector3(0, 0.82, 0))
	Art.part(body, Art.ball(0.2, 6, 4), Art.mat(Color(0.85, 0.95, 1.0), 0.15, 0.4), Vector3(0, 0.85, -0.22), Vector3.ZERO, Vector3(1, 1.3, 0.5))
	for i in 4:
		Art.part(body, Art.cone(0.07, 0.42, 4), Art.mat(Color(0.75, 0.92, 1.0), 0.15, 0.8),
			Vector3(randf_range(-0.2, 0.2), 1.0 + randf_range(0, 0.2), 0.2), Vector3(-0.7, 0, randf_range(-0.5, 0.5)))
	var head := Art.node(body, Vector3(0, 1.35, -0.05))
	Art.part(head, Art.ball(0.24, 6, 4), Art.mat(ice, 0.2, 0.25), Vector3.ZERO, Vector3(0, 0.4, 0))
	for s in [-1, 1]:
		Art.part(head, Art.ball(0.055, 6, 4), Art.glow_mat(Color(0.4, 0.95, 1.0), 5.0), Vector3(s * 0.09, 0.03, -0.21))
	Art.part(head, Art.cone(0.08, 0.35, 4), Art.mat(ice, 0.2, 0.5), Vector3(0, 0.3, 0))
	_arms(ice.darkened(0.1), 0.38, 1.1, Color(0.7, 0.9, 1.0), "shard")


## Two arms; the right one swings a weapon and drives the attack animation.
func _arms(skin: Color, x: float, y: float, weapon_col: Color, weapon: String) -> void:
	for s in [-1, 1]:
		var arm := Art.node(body, Vector3(s * x, y, -0.05))
		Art.part(arm, Art.box(0.14, 0.5, 0.14), skin, Vector3(0, -0.25, 0))
		Art.part(arm, Art.ball(0.1, 6, 4), skin.darkened(0.15), Vector3(0, -0.52, 0))
		if s != 1:
			continue
		club_arm = arm
		match weapon:
			"club":
				Art.part(arm, Art.cyl(0.07, 0.04, 0.8, 6), weapon_col, Vector3(0, -0.55, -0.35), Vector3(PI / 2 + 0.3, 0, 0))
				Art.part(arm, Art.ball(0.13, 6, 4), weapon_col.darkened(0.1), Vector3(0, -0.45, -0.72))
			"thorn":
				Art.part(arm, Art.cyl(0.03, 0.06, 0.9, 5), weapon_col, Vector3(0, -0.55, -0.38), Vector3(PI / 2 + 0.3, 0, 0))
				for i in 4:
					Art.part(arm, Art.cone(0.03, 0.15, 4), Color(0.75, 0.65, 0.45), Vector3(0.05 * (i % 2 * 2 - 1), -0.5 - i * 0.03, -0.3 - i * 0.12), Vector3(0, 0, (i % 2 * 2 - 1) * 1.3))
			"fork":
				Art.part(arm, Art.cyl(0.025, 0.025, 1.0, 5), weapon_col, Vector3(0, -0.55, -0.4), Vector3(PI / 2 + 0.3, 0, 0))
				for i in 3:
					Art.part(arm, Art.cone(0.03, 0.18, 4), Art.glow_mat(Color(1.0, 0.5, 0.15), 2.0), Vector3((i - 1) * 0.07, -0.4, -0.9), Vector3(-PI / 2 + 0.3, 0, 0))
			"shard":
				Art.part(arm, Art.cone(0.09, 0.7, 4), Art.mat(weapon_col, 0.15, 0.8), Vector3(0, -0.55, -0.4), Vector3(-PI / 2 + 0.3, 0, 0))
			"claw", "fist":
				for i in 3:
					Art.part(arm, Art.cone(0.04, 0.22, 4), weapon_col if weapon == "claw" else Art.glow_mat(Color(1.0, 0.45, 0.1), 2.5),
						Vector3((i - 1) * 0.06, -0.65, -0.06), Vector3(PI - 0.3, 0, 0))


# --- Behaviour -----------------------------------------------------------------

func take_damage(n: float) -> void:
	if dead:
		return
	hp -= n
	body.scale = Vector3.ONE * base_scale * 1.12
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3.ONE * base_scale, 0.15)
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	var c: Color = DEATH_COLOR.get(kind, Color(0.6, 0.3, 1.0))
	Fx.burst(get_parent(), global_position + Vector3(0, 0.9, 0), c, 30 if not boss else 70, 4.0, 0.09, 0.8, -3.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), c.darkened(0.6), 14, 3.0, 0.1, 0.9, -9.0, false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y - 0.2, 0.35)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead or target == null:
		return
	t += delta
	slow_t = maxf(0.0, slow_t - delta)
	for i in wings.size():
		wings[i].rotation.y = sin(t * 18.0) * 0.5 * (1 if i == 0 else -1)
	var to := target.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 0.05:
		look_at(global_position + to, Vector3.UP)
	var reach := 2.4 if boss else 1.5
	if d > reach:
		var spd := speed * (0.35 if slow_t > 0.0 else 1.0)
		global_position += to.normalized() * spd * delta
		var hop := 9.0 if kind != "cinderimp" else 13.0
		body.position.y = absf(sin(t * hop)) * (0.12 if kind != "cinderimp" else 0.25)
		body.rotation.z = sin(t * hop) * 0.08
		club_arm.rotation.x = sin(t * hop) * 0.4
	else:
		attack_cd -= delta
		club_arm.rotation.x = lerpf(club_arm.rotation.x, 0.3, delta * 5.0)
		if attack_cd <= 0.0:
			attack_cd = 1.6 if boss else 1.4
			var tw := create_tween()
			tw.tween_property(club_arm, "rotation:x", 2.4, 0.15)
			tw.tween_property(club_arm, "rotation:x", -0.4, 0.1)
			tw.tween_callback(func():
				if not dead and zone:
					zone.enemy_hits_hero(self))
	if slow_t > 0.0 and randf() < delta * 6.0:
		Fx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.6, 0.85, 1.0), 2, 1.0, 0.05, 0.5, 1.0)
