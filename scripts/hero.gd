extends Node3D
## The player's hero: a chunky, broad-shouldered spellblade built from
## primitives, with procedural animation for idling, working, casting,
## taking hits, falling and cheering.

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
var hit_t := 0.0        # spikes to 1 when struck
var cheer_t := 0.0      # seconds of celebration left
var down := false
var t := 0.0
var blink_in := 2.0

var rig: Node3D
var head: Node3D
var eyes := []
var arm_r: Node3D
var arm_l: Node3D
var leg_l: Node3D
var leg_r: Node3D
var cape: Node3D
var cape_low: Node3D
var hand_r: Node3D
var tools := {}
var staff_orb: Node3D
var rod_tip: Node3D
var orb_light: OmniLight3D
var paint := {}         # slot -> [[mesh, role, original material]]
var follow_gear := true # recolour from Game.gear automatically
var _gear_sig := "-"


func _ready() -> void:
	_build()
	set_mode(mode)
	if follow_gear:
		Game.changed.connect(apply_gear)
		apply_gear()


func _tag(mi: MeshInstance3D, slot: String, role: String) -> MeshInstance3D:
	if not paint.has(slot):
		paint[slot] = []
	paint[slot].append([mi, role, mi.material_override])
	return mi


## Recolours each armour slot to match the set of the equipped piece.
func apply_gear() -> void:
	var sig := ""
	for slot in Game.gear:
		sig += "%s:%s:%d;" % [slot, Game.gear[slot].set, int(Game.gear[slot].rarity)]
	if sig == _gear_sig:
		return
	_gear_sig = sig
	for slot in paint:
		var it = Game.gear.get(slot)
		var st: Dictionary = Game.SETS[it.set] if it != null else {}
		var rare := int(it.rarity) if it != null else 0
		for entry in paint[slot]:
			var mi: MeshInstance3D = entry[0]
			if st.is_empty():
				mi.material_override = entry[2]
				continue
			match entry[1]:
				"main": mi.material_override = Art.mat(st.main, 0.75, 0.0)
				"trim": mi.material_override = Art.mat(st.trim, 0.5, 0.25 if rare >= 3 else 0.0)
				"glow": mi.material_override = Art.glow_mat(st.glow, 4.0)
				"halo":
					var g: Color = st.glow
					mi.material_override = Art.glow_mat(Color(g.r, g.g, g.b, 0.3), 2.0, true)
	if orb_light:
		var w = Game.gear.get("Weapon")
		orb_light.light_color = Game.SETS[w.set].glow if w != null else Color(1.0, 0.6, 0.3)


func set_mode(m: String) -> void:
	mode = m
	var tool_for := {"chop": "axe", "mine": "pick", "fish": "rod", "cast": "staff"}
	for k in tools:
		tools[k].visible = tool_for.get(m, "") == k


func cast_pulse() -> void:
	cast_t = 1.0


func hit() -> void:
	hit_t = 1.0


func cheer() -> void:
	cheer_t = 1.6


func _build() -> void:
	rig = Art.node(self)
	_build_legs()
	_build_torso()
	_build_head()
	_build_shoulders_and_arms()
	_build_back()
	_build_tools()


func _build_legs() -> void:
	leg_l = Art.node(rig, Vector3(-0.18, 0.84, 0))
	leg_r = Art.node(rig, Vector3(0.18, 0.84, 0))
	for leg in [leg_l, leg_r]:
		_tag(Art.part(leg, Art.box(0.25, 0.52, 0.29), LEATHER, Vector3(0, -0.24, 0)), "Legs", "main")
		_tag(Art.part(leg, Art.ball(0.13, 8, 5), METAL, Vector3(0, -0.44, -0.12), Vector3.ZERO, Vector3(1, 0.9, 0.7)), "Legs", "trim")
		_tag(Art.part(leg, Art.box(0.3, 0.36, 0.34), METAL, Vector3(0, -0.62, 0)), "Feet", "main")
		_tag(Art.part(leg, Art.box(0.32, 0.08, 0.36), TRIM, Vector3(0, -0.47, 0)), "Feet", "trim")
		Art.part(leg, Art.box(0.31, 0.13, 0.48), Color(0.3, 0.2, 0.12), Vector3(0, -0.79, -0.07))
		_tag(Art.part(leg, Art.box(0.33, 0.06, 0.2), TRIM, Vector3(0, -0.72, -0.2)), "Feet", "trim")


func _build_torso() -> void:
	Art.part(rig, Art.box(0.66, 0.72, 0.42), MAIL, Vector3(0, 1.2, 0))
	Art.part(rig, Art.box(0.76, 0.32, 0.48), MAIL, Vector3(0, 1.45, 0))
	Art.part(rig, Art.box(0.6, 0.34, 0.08), METAL, Vector3(0, 1.42, -0.24))
	_tag(Art.part(rig, Art.box(0.52, 0.92, 0.06), TABARD, Vector3(0, 1.06, -0.25)), "Chest", "main")
	_tag(Art.part(rig, Art.box(0.52, 0.92, 0.06), TABARD, Vector3(0, 1.06, 0.25)), "Chest", "main")
	for x in [-0.27, 0.27]:
		_tag(Art.part(rig, Art.box(0.05, 0.92, 0.07), TRIM, Vector3(x, 1.06, -0.255)), "Chest", "trim")
	_tag(Art.part(rig, Art.box(0.56, 0.05, 0.07), TRIM, Vector3(0, 0.61, -0.255)), "Chest", "trim")
	# Sunburst emblem
	Art.part(rig, Art.cyl(0.12, 0.12, 0.03, 12), TRIM, Vector3(0, 1.18, -0.29), Vector3(PI / 2, 0, 0))
	Art.part(rig, Art.cyl(0.06, 0.06, 0.04, 6), Color(0.85, 0.25, 0.15), Vector3(0, 1.18, -0.305), Vector3(PI / 2, 0, 0))
	for i in 8:
		var a := i * TAU / 8.0
		Art.part(rig, Art.box(0.03, 0.09, 0.02), TRIM, Vector3(cos(a) * 0.17, 1.18 + sin(a) * 0.17, -0.29), Vector3(0, 0, a - PI / 2))
	# Belt with buckle and pouches
	Art.part(rig, Art.box(0.72, 0.13, 0.5), LEATHER, Vector3(0, 0.88, 0))
	Art.part(rig, Art.box(0.17, 0.15, 0.05), TRIM, Vector3(0, 0.88, -0.26))
	for s in [-1, 1]:
		Art.part(rig, Art.box(0.14, 0.16, 0.1), LEATHER.lightened(0.1), Vector3(s * 0.3, 0.8, -0.2))
	# Gorget
	Art.part(rig, Art.cyl(0.2, 0.26, 0.14, 10), METAL, Vector3(0, 1.62, 0))


func _build_head() -> void:
	head = Art.node(rig, Vector3(0, 1.8, 0))
	Art.part(head, Art.ball(0.25, 12, 8), SKIN)
	Art.part(head, Art.ball(0.06, 6, 4), SKIN.darkened(0.06), Vector3(0, 0.0, -0.25))
	# Eyes (whites + pupils) and brows
	for x in [-0.085, 0.085]:
		var eye := Art.node(head, Vector3(x, 0.05, -0.21))
		Art.part(eye, Art.ball(0.04, 8, 5), Color(0.97, 0.96, 0.92))
		Art.part(eye, Art.ball(0.022, 6, 4), Color(0.18, 0.3, 0.45), Vector3(0, 0, -0.03))
		eyes.append(eye)
		Art.part(head, Art.box(0.1, 0.03, 0.04), HAIR, Vector3(x, 0.115, -0.22), Vector3(0, 0, -signf(x) * 0.18))
	# Beard, moustache and braids
	Art.part(head, Art.box(0.38, 0.24, 0.18), HAIR, Vector3(0, -0.16, -0.14))
	Art.part(head, Art.cone(0.17, 0.2, 6), HAIR, Vector3(0, -0.34, -0.16), Vector3(PI, 0, 0))
	Art.part(head, Art.box(0.26, 0.05, 0.06), HAIR.darkened(0.1), Vector3(0, -0.06, -0.24))
	for s in [-1, 1]:
		Art.part(head, Art.cyl(0.03, 0.03, 0.2, 5), HAIR, Vector3(s * 0.1, -0.44, -0.17))
		Art.part(head, Art.ball(0.035, 6, 4), TRIM, Vector3(s * 0.1, -0.55, -0.17))
	# Horned helm
	_tag(Art.part(head, Art.ball(0.29, 12, 7), METAL, Vector3(0, 0.09, 0.02), Vector3.ZERO, Vector3(1, 0.72, 1.06)), "Head", "main")
	_tag(Art.part(head, Art.cyl(0.3, 0.3, 0.06, 14), TRIM, Vector3(0, 0.1, 0.02)), "Head", "trim")
	_tag(Art.part(head, Art.box(0.06, 0.2, 0.06), METAL, Vector3(0, 0.03, -0.29)), "Head", "main")
	Art.part(head, Art.ball(0.05, 6, 4), Color(0.85, 0.25, 0.15), Vector3(0, 0.17, -0.29))
	for s in [-1, 1]:
		Art.part(head, Art.cone(0.065, 0.34, 6), Color(0.95, 0.92, 0.85), Vector3(s * 0.31, 0.22, 0.02), Vector3(0, 0, -s * 0.85))
		Art.part(head, Art.cone(0.035, 0.18, 5), Color(0.95, 0.92, 0.85), Vector3(s * 0.43, 0.4, 0.02), Vector3(0, 0, -s * 0.2))


func _build_shoulders_and_arms() -> void:
	for s in [-1, 1]:
		var p := Art.node(rig, Vector3(s * 0.47, 1.56, 0))
		_tag(Art.part(p, Art.ball(0.31, 12, 7), TRIM, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.8, 1.12)), "Shoulders", "main")
		_tag(Art.part(p, Art.cyl(0.34, 0.37, 0.08, 12), Color(0.6, 0.42, 0.18), Vector3(0, -0.12, 0)), "Shoulders", "trim")
		Art.part(p, Art.cyl(0.1, 0.1, 0.03, 8), Color(0.85, 0.25, 0.15), Vector3(s * 0.2, 0.05, -0.2), Vector3(PI / 2 - 0.3, 0, 0))
		for i in 3:
			Art.part(p, Art.cone(0.07, 0.36, 5), Color(0.92, 0.9, 0.84),
				Vector3(s * 0.08, 0.2, -0.15 + i * 0.15), Vector3(0, 0, -s * 0.35))
	arm_l = Art.node(rig, Vector3(-0.47, 1.44, 0))
	arm_r = Art.node(rig, Vector3(0.47, 1.44, 0))
	for arm in [arm_l, arm_r]:
		_tag(Art.part(arm, Art.box(0.22, 0.4, 0.24), TABARD, Vector3(0, -0.2, 0)), "Chest", "main")
		_tag(Art.part(arm, Art.box(0.26, 0.3, 0.28), METAL, Vector3(0, -0.5, 0)), "Hands", "main")
		_tag(Art.part(arm, Art.cyl(0.16, 0.16, 0.06, 8), TRIM, Vector3(0, -0.36, 0)), "Hands", "trim")
		Art.part(arm, Art.box(0.2, 0.17, 0.22), LEATHER, Vector3(0, -0.72, 0))
		Art.part(arm, Art.box(0.07, 0.1, 0.08), LEATHER.darkened(0.15), Vector3(0, -0.72, -0.13))
	hand_r = Art.node(arm_r, Vector3(0, -0.74, 0))


func _build_back() -> void:
	# Two-part cape so the lower half trails behind the upper
	cape = Art.node(rig, Vector3(0, 1.6, 0.28))
	Art.part(cape, Art.box(0.72, 0.7, 0.05), CAPE, Vector3(0, -0.35, 0))
	cape_low = Art.node(cape, Vector3(0, -0.7, 0))
	Art.part(cape_low, Art.box(0.74, 0.65, 0.05), CAPE.darkened(0.05), Vector3(0, -0.32, 0))
	Art.part(cape_low, Art.box(0.76, 0.08, 0.06), TRIM, Vector3(0, -0.64, 0))
	# Sheathed greatsword across the back
	var sword := Art.node(rig, Vector3(0, 1.2, 0.36))
	sword.rotation.z = 0.55
	Art.part(sword, Art.box(0.14, 1.3, 0.07), LEATHER.darkened(0.2), Vector3(0, -0.1, 0))
	Art.part(sword, Art.box(0.16, 0.08, 0.08), TRIM, Vector3(0, -0.7, 0))
	Art.part(sword, Art.box(0.42, 0.08, 0.1), TRIM, Vector3(0, 0.6, 0))
	Art.part(sword, Art.cyl(0.035, 0.035, 0.3, 6), LEATHER, Vector3(0, 0.79, 0))
	Art.part(sword, Art.ball(0.06, 6, 4), Color(0.85, 0.25, 0.15), Vector3(0, 0.97, 0))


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
	_tag(Art.part(staff, Art.cyl(0.04, 0.05, 2.1, 6), Color(0.3, 0.2, 0.28), Vector3(0, 0.35, -0.05)), "Weapon", "main")
	_tag(Art.part(staff, Art.cyl(0.08, 0.05, 0.2, 6), TRIM, Vector3(0, 1.35, -0.05)), "Weapon", "trim")
	for i in 3:
		var a := i * TAU / 3.0
		_tag(Art.part(staff, Art.cone(0.035, 0.32, 4), TRIM, Vector3(cos(a) * 0.1, 1.55, -0.05 + sin(a) * 0.1),
			Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)), "Weapon", "trim")
	staff_orb = Art.node(staff, Vector3(0, 1.58, -0.05))
	_tag(Art.part(staff_orb, Art.ball(0.13, 10, 6), Art.glow_mat(Color(1.0, 0.55, 0.2), 4.0)), "Weapon", "glow")
	_tag(Art.part(staff_orb, Art.ball(0.22, 10, 6), Art.glow_mat(Color(1.0, 0.45, 0.15, 0.3), 2.0, true)), "Weapon", "halo")
	var l := OmniLight3D.new()
	orb_light = l
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 1.2
	l.omni_range = 3.5
	staff_orb.add_child(l)
	tools["staff"] = staff


func _process(delta: float) -> void:
	t += delta
	cast_t = maxf(0.0, cast_t - delta * 2.5)
	yank = maxf(0.0, yank - delta * 2.0)
	hit_t = maxf(0.0, hit_t - delta * 4.0)
	cheer_t = maxf(0.0, cheer_t - delta)
	_blink(delta)
	if down:
		rig.rotation.x = lerpf(rig.rotation.x, 1.35, delta * 6.0)
		rig.position.y = lerpf(rig.position.y, 0.25, delta * 6.0)
		return

	var breathe := sin(t * 2.2)
	var r := 0.12 + breathe * 0.03
	var l := 0.08 - breathe * 0.03
	var rz := 0.1
	var lz := -0.1
	var lean := 0.0
	var dip := 0.0
	var stance := 0.04
	var head_x := 0.0
	var head_y := sin(t * 0.6) * 0.12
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
			rz = 0.35
			lz = -0.35
			lean = -0.08 + (r - 0.4) * -0.04
			stance = 0.16
			if p > 0.66 and p < 0.85:
				dip = sin((p - 0.66) / 0.19 * PI) * 0.07
			head_x = 0.25 if p > 0.6 else -0.1
			head_y = 0.0
		"fish":
			r = 0.75 + sin(t * 1.3) * 0.04 + yank * 1.2
			l = 0.55 + yank * 0.8
			rz = 0.1
			lz = -0.3
			stance = 0.1
			head_x = 0.15 - yank * 0.3
			head_y *= 0.5
		"cast":
			r = 0.55 + sin(t * 1.5) * 0.05 + cast_t * 1.3
			l = 0.25 + cast_t * 1.9
			lz = -0.25 - cast_t * 0.4
			stance = 0.14
			head_y *= 0.3
	if cheer_t > 0.0:
		var k := minf(1.0, cheer_t * 3.0)
		r = lerpf(r, 2.9, k)
		l = lerpf(l, 2.9, k)
		rz = lerpf(rz, 0.4, k)
		lz = lerpf(lz, -0.4, k)
		dip = -absf(sin(cheer_t * 8.0)) * 0.18 * k
		head_x = -0.3 * k
	# Flinch when struck
	lean -= hit_t * 0.3
	arm_r.rotation.x = r
	arm_l.rotation.x = l
	arm_r.rotation.z = rz
	arm_l.rotation.z = lz
	rig.rotation.x = lerpf(rig.rotation.x, lean, minf(1.0, delta * 20.0))
	rig.position.y = breathe * 0.015 - dip
	leg_l.rotation.z = -stance
	leg_r.rotation.z = stance
	head.rotation.x = lerpf(head.rotation.x, head_x, delta * 8.0)
	head.rotation.y = lerpf(head.rotation.y, head_y, delta * 4.0)
	cape.rotation.x = 0.12 + sin(t * 1.7) * 0.05 + hit_t * 0.3 + cheer_t * 0.2
	cape_low.rotation.x = 0.1 + sin(t * 1.7 - 0.8) * 0.08
	if staff_orb:
		staff_orb.scale = Vector3.ONE * (1.0 + sin(t * 4.0) * 0.08 + cast_t * 0.6)


func _blink(delta: float) -> void:
	blink_in -= delta
	var closed := blink_in < 0.0 and blink_in > -0.12
	for e in eyes:
		e.scale.y = 0.15 if closed else 1.0
	if blink_in <= -0.12:
		blink_in = randf_range(2.5, 5.0)
