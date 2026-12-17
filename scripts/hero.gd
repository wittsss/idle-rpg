extends Node3D
## The player's hero: a chunky, broad-shouldered adventurer built from
## primitives, with procedural animation for each activity.

const Art = preload("res://scripts/art.gd")

const SKIN := Color(0.93, 0.72, 0.56)
const TABARD := Color(0.17, 0.3, 0.66)
const TRIM := Color(0.96, 0.74, 0.3)
const MAIL := Color(0.5, 0.5, 0.52)
const METAL := Color(0.74, 0.7, 0.62)
const LEATHER := Color(0.42, 0.26, 0.14)
const CAPE := Color(0.64, 0.12, 0.1)
const HAIR := Color(0.55, 0.3, 0.14)

var mode := "idle"      # idle, chop, mine, fish, cast
var swing := 0.0        # 0..1 phase supplied by the zone
var cast_t := 0.0       # spikes to 1 when a spell goes off
var yank := 0.0         # spikes to 1 when a fish is pulled in
var down := false
var t := 0.0

var rig: Node3D
var arm_r: Node3D
var arm_l: Node3D
var leg_l: Node3D
var leg_r: Node3D
var cape: Node3D
var hand_r: Node3D
var tools := {}
var staff_orb: Node3D
var rod_tip: Node3D


func _ready() -> void:
	_build()
	set_mode(mode)


func set_mode(m: String) -> void:
	mode = m
	var tool_for := {"chop": "axe", "mine": "pick", "fish": "rod", "cast": "staff"}
	for k in tools:
		tools[k].visible = tool_for.get(m, "") == k


func cast_pulse() -> void:
	cast_t = 1.0


func _build() -> void:
	rig = Art.node(self)
	# Legs
	leg_l = Art.node(rig, Vector3(-0.18, 0.84, 0))
	leg_r = Art.node(rig, Vector3(0.18, 0.84, 0))
	for leg in [leg_l, leg_r]:
		Art.part(leg, Art.box(0.25, 0.52, 0.29), LEATHER, Vector3(0, -0.24, 0))
		Art.part(leg, Art.box(0.3, 0.36, 0.34), METAL, Vector3(0, -0.62, 0))
		Art.part(leg, Art.box(0.31, 0.13, 0.46), Color(0.3, 0.2, 0.12), Vector3(0, -0.79, -0.07))
		Art.part(leg, Art.box(0.32, 0.08, 0.36), TRIM, Vector3(0, -0.45, 0))
	# Torso
	Art.part(rig, Art.box(0.66, 0.72, 0.42), MAIL, Vector3(0, 1.2, 0))
	Art.part(rig, Art.box(0.74, 0.3, 0.46), MAIL, Vector3(0, 1.45, 0))
	Art.part(rig, Art.box(0.52, 0.9, 0.06), TABARD, Vector3(0, 1.08, -0.23))
	Art.part(rig, Art.box(0.52, 0.9, 0.06), TABARD, Vector3(0, 1.08, 0.23))
	for x in [-0.27, 0.27]:
		Art.part(rig, Art.box(0.05, 0.9, 0.07), TRIM, Vector3(x, 1.08, -0.235))
	Art.part(rig, Art.cyl(0.12, 0.12, 0.03, 12), TRIM, Vector3(0, 1.25, -0.27), Vector3(PI / 2, 0, 0))
	Art.part(rig, Art.cyl(0.06, 0.06, 0.04, 6), Color(0.85, 0.25, 0.15), Vector3(0, 1.25, -0.285), Vector3(PI / 2, 0, 0))
	Art.part(rig, Art.box(0.7, 0.13, 0.46), LEATHER, Vector3(0, 0.88, 0))
	Art.part(rig, Art.box(0.16, 0.14, 0.05), TRIM, Vector3(0, 0.88, -0.24))
	# Head
	var head := Art.node(rig, Vector3(0, 1.78, 0))
	Art.part(head, Art.ball(0.25, 10, 7), SKIN, Vector3.ZERO)
	Art.part(head, Art.box(0.34, 0.22, 0.16), HAIR, Vector3(0, -0.14, -0.15))
	Art.part(head, Art.box(0.3, 0.06, 0.1), HAIR, Vector3(0, -0.01, -0.22))
	for x in [-0.08, 0.08]:
		Art.part(head, Art.ball(0.035, 6, 4), Color(0.12, 0.08, 0.06), Vector3(x, 0.05, -0.22))
	Art.part(head, Art.ball(0.29, 10, 6), METAL, Vector3(0, 0.08, 0.02), Vector3.ZERO, Vector3(1, 0.72, 1.05))
	Art.part(head, Art.box(0.06, 0.18, 0.06), METAL, Vector3(0, 0.02, -0.27))
	Art.part(head, Art.box(0.62, 0.06, 0.06), TRIM, Vector3(0, 0.12, -0.02), Vector3(0, 0, 0))
	for s in [-1, 1]:
		Art.part(head, Art.cone(0.06, 0.32, 5), Color(0.95, 0.92, 0.85), Vector3(s * 0.3, 0.2, 0.02), Vector3(0, 0, -s * 0.9))
	# Pauldrons: big and chunky, the signature of the silhouette
	for s in [-1, 1]:
		var p := Art.node(rig, Vector3(s * 0.46, 1.55, 0))
		Art.part(p, Art.ball(0.3, 10, 6), TRIM, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.8, 1.1))
		Art.part(p, Art.cyl(0.33, 0.36, 0.08, 10), Color(0.6, 0.42, 0.18), Vector3(0, -0.12, 0))
		for i in 3:
			Art.part(p, Art.cone(0.07, 0.34, 5), Color(0.9, 0.88, 0.82),
				Vector3(s * 0.08, 0.2, -0.15 + i * 0.15), Vector3(0, 0, -s * 0.35))
	# Arms
	arm_l = Art.node(rig, Vector3(-0.46, 1.44, 0))
	arm_r = Art.node(rig, Vector3(0.46, 1.44, 0))
	for arm in [arm_l, arm_r]:
		Art.part(arm, Art.box(0.22, 0.4, 0.24), TABARD, Vector3(0, -0.2, 0))
		Art.part(arm, Art.box(0.25, 0.3, 0.27), METAL, Vector3(0, -0.5, 0))
		Art.part(arm, Art.ball(0.13, 8, 5), LEATHER, Vector3(0, -0.7, 0))
	hand_r = Art.node(arm_r, Vector3(0, -0.72, 0))
	# Cape
	cape = Art.node(rig, Vector3(0, 1.58, 0.26))
	Art.part(cape, Art.box(0.7, 1.3, 0.05), CAPE, Vector3(0, -0.65, 0))
	Art.part(cape, Art.box(0.72, 0.08, 0.06), TRIM, Vector3(0, -1.3, 0))
	_build_tools()


func _build_tools() -> void:
	var wood := Color(0.5, 0.33, 0.18)
	# Axe
	var axe := Art.node(hand_r)
	Art.part(axe, Art.cyl(0.04, 0.045, 1.05, 6), wood, Vector3(0, 0, -0.35), Vector3(PI / 2, 0, 0))
	Art.part(axe, Art.box(0.07, 0.36, 0.3), METAL, Vector3(0, -0.14, -0.78))
	Art.part(axe, Art.box(0.08, 0.06, 0.32), TRIM, Vector3(0, 0.05, -0.78))
	tools["axe"] = axe
	# Pickaxe
	var pick := Art.node(hand_r)
	Art.part(pick, Art.cyl(0.04, 0.045, 1.05, 6), wood, Vector3(0, 0, -0.35), Vector3(PI / 2, 0, 0))
	Art.part(pick, Art.box(0.08, 0.1, 0.1), TRIM, Vector3(0, 0, -0.85))
	Art.part(pick, Art.cone(0.06, 0.45, 5), METAL, Vector3(0, -0.24, -0.85), Vector3(PI, 0, 0))
	Art.part(pick, Art.cone(0.06, 0.35, 5), METAL, Vector3(0, 0.2, -0.85))
	tools["pick"] = pick
	# Fishing rod
	var rod := Art.node(hand_r)
	var rod_dir := Vector3(0, 0.55, -1).normalized()
	var rod_len := 2.6
	var rod_mesh := Art.part(rod, Art.cyl(0.012, 0.035, rod_len, 5), wood, rod_dir * rod_len * 0.5)
	rod_mesh.rotation.x = -(PI / 2 - atan2(rod_dir.y, -rod_dir.z))
	Art.part(rod, Art.cyl(0.07, 0.07, 0.1, 8), METAL, Vector3(0, 0.05, -0.1), Vector3(PI / 2, 0, 0))
	rod_tip = Art.node(rod, rod_dir * rod_len)
	tools["rod"] = rod
	# Staff
	var staff := Art.node(hand_r)
	staff.rotation.x = -0.6
	Art.part(staff, Art.cyl(0.04, 0.05, 2.1, 6), Color(0.3, 0.2, 0.28), Vector3(0, 0.35, -0.05))
	Art.part(staff, Art.cyl(0.08, 0.05, 0.2, 6), TRIM, Vector3(0, 1.35, -0.05))
	for i in 3:
		var a := i * TAU / 3.0
		Art.part(staff, Art.cone(0.035, 0.32, 4), TRIM, Vector3(cos(a) * 0.1, 1.55, -0.05 + sin(a) * 0.1),
			Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
	staff_orb = Art.node(staff, Vector3(0, 1.58, -0.05))
	Art.part(staff_orb, Art.ball(0.13, 10, 6), Art.glow_mat(Color(1.0, 0.55, 0.2), 4.0))
	Art.part(staff_orb, Art.ball(0.22, 10, 6), Art.glow_mat(Color(1.0, 0.45, 0.15, 0.3), 2.0, true))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 1.2
	l.omni_range = 3.5
	staff_orb.add_child(l)
	tools["staff"] = staff


func _process(delta: float) -> void:
	t += delta
	cast_t = maxf(0.0, cast_t - delta * 2.5)
	yank = maxf(0.0, yank - delta * 2.0)
	if down:
		rig.rotation.x = lerpf(rig.rotation.x, 1.35, delta * 6.0)
		rig.position.y = lerpf(rig.position.y, 0.25, delta * 6.0)
		return
	rig.rotation.x = lerpf(rig.rotation.x, 0.0, delta * 6.0)
	rig.position.y = sin(t * 2.2) * 0.015
	cape.rotation.x = 0.12 + sin(t * 1.7) * 0.05
	var r := 0.12 + sin(t * 2.2) * 0.03
	var l := 0.08 - sin(t * 2.2) * 0.03
	var lean := 0.0
	match mode:
		"chop", "mine":
			var p := swing
			if p < 0.6:
				r = lerpf(0.4, 2.75, ease(p / 0.6, 0.5))
			elif p < 0.74:
				r = lerpf(2.75, 0.7, (p - 0.6) / 0.14)
			else:
				r = lerpf(0.7, 0.4, (p - 0.74) / 0.26)
			l = r * 0.92
			lean = -0.08 + (r - 0.4) * -0.04
			arm_l.rotation.z = -0.35
			arm_r.rotation.z = 0.35
		"fish":
			r = 0.75 + sin(t * 1.3) * 0.04 + yank * 1.2
			l = 0.55 + yank * 0.8
			arm_l.rotation.z = -0.3
			arm_r.rotation.z = 0.1
		"cast":
			r = 0.55 + sin(t * 1.5) * 0.05 + cast_t * 1.3
			l = 0.25 + cast_t * 1.9
			arm_l.rotation.z = -0.25 - cast_t * 0.4
			arm_r.rotation.z = 0.1
		_:
			arm_l.rotation.z = -0.1
			arm_r.rotation.z = 0.1
	arm_r.rotation.x = r
	arm_l.rotation.x = l
	rig.rotation.x = lean
	leg_l.rotation.x = 0.0
	leg_r.rotation.x = 0.0
	if staff_orb:
		staff_orb.scale = Vector3.ONE * (1.0 + sin(t * 4.0) * 0.08 + cast_t * 0.6)
