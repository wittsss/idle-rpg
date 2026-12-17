extends Node3D
## Gloomling: a hunched crypt creature with glowing eyes. Bosses are bigger,
## horned and armoured.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const TINTS := [Color(0.42, 0.32, 0.55), Color(0.35, 0.45, 0.32), Color(0.3, 0.36, 0.5)]

var zone
var target: Node3D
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
var body: Node3D
var club_arm: Node3D


func setup(is_boss: bool, wave: int) -> void:
	boss = is_boss
	max_hp = (22.0 + wave * 9.0) * (6.0 if boss else 1.0)
	hp = max_hp
	damage = (2.5 + wave * 0.8) * (2.5 if boss else 1.0)
	speed = 1.2 if boss else randf_range(1.5, 2.1)
	t = randf() * 10.0
	_build()


func _build() -> void:
	var skin: Color = Color(0.5, 0.16, 0.14) if boss else TINTS[randi() % TINTS.size()]
	var eye := Color(1.0, 0.25, 0.15) if boss else Color(0.75, 1.0, 0.3)
	body = Art.node(self)
	if boss:
		body.scale = Vector3.ONE * 1.9
		bar_h = 3.6
	# legs
	for s in [-1, 1]:
		Art.part(body, Art.box(0.18, 0.42, 0.2), skin.darkened(0.25), Vector3(s * 0.18, 0.21, 0))
		Art.part(body, Art.box(0.22, 0.1, 0.3), skin.darkened(0.4), Vector3(s * 0.18, 0.04, -0.06))
	# hunched torso + belly
	Art.part(body, Art.ball(0.42, 10, 6), skin, Vector3(0, 0.78, 0.05), Vector3(0.35, 0, 0), Vector3(1, 1.05, 0.9))
	Art.part(body, Art.ball(0.3, 8, 5), skin.lightened(0.25), Vector3(0, 0.7, -0.2), Vector3.ZERO, Vector3(1, 1, 0.6))
	Art.part(body, Art.box(0.6, 0.14, 0.5), Color(0.35, 0.24, 0.15), Vector3(0, 0.5, 0))
	# head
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
	# arms with club
	for s in [-1, 1]:
		var arm := Art.node(body, Vector3(s * 0.42, 0.95, -0.05))
		Art.part(arm, Art.box(0.14, 0.5, 0.14), skin, Vector3(0, -0.25, 0))
		Art.part(arm, Art.ball(0.1, 6, 4), skin.darkened(0.15), Vector3(0, -0.52, 0))
		if s == 1:
			club_arm = arm
			Art.part(arm, Art.cyl(0.07, 0.04, 0.8, 6), Color(0.42, 0.28, 0.16), Vector3(0, -0.55, -0.35), Vector3(PI / 2 + 0.3, 0, 0))
			Art.part(arm, Art.ball(0.13, 6, 4), Color(0.36, 0.24, 0.14), Vector3(0, -0.45, -0.72))
			for i in 3:
				Art.part(arm, Art.cone(0.03, 0.12, 4), Color(0.75, 0.75, 0.75), Vector3(0, -0.35 + i * -0.08, -0.72 - (i - 1) * 0.08), Vector3(-PI / 2, 0, 0))


func take_damage(n: float) -> void:
	if dead:
		return
	hp -= n
	var tw := create_tween()
	body.scale = body.scale * 1.12
	tw.tween_property(body, "scale", Vector3.ONE * (1.9 if boss else 1.0), 0.15)
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	Fx.burst(get_parent(), global_position + Vector3(0, 0.9, 0), Color(0.6, 0.3, 1.0), 30, 4.0, 0.09, 0.8, -3.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(0.2, 0.15, 0.25), 14, 3.0, 0.1, 0.9, -9.0, false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y - 0.2, 0.35)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead or target == null:
		return
	t += delta
	slow_t = maxf(0.0, slow_t - delta)
	var to := target.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 0.05:
		look_at(global_position + to, Vector3.UP)
	var reach := 2.2 if boss else 1.5
	if d > reach:
		var spd := speed * (0.35 if slow_t > 0.0 else 1.0)
		global_position += to.normalized() * spd * delta
		body.position.y = absf(sin(t * 9.0)) * 0.12
		body.rotation.z = sin(t * 9.0) * 0.08
		club_arm.rotation.x = sin(t * 9.0) * 0.4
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
