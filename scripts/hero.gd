extends Node3D
## The player's hero: a hand-painted model built in Blender
## (tools/blender/build_hero.py -> assets/models/hero.glb) and animated
## procedurally by rotating its joints: idling, working, casting, taking
## hits, falling and cheering. Equipped gear shows as tinted armour pieces.

const Art = preload("res://scripts/art.gd")
const MODEL := preload("res://assets/models/hero/hero.glb")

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
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var forearm_l: Node3D
var forearm_r: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var cape: Node3D
var cape_low: Node3D
var hand_r: Node3D
var eyes := []
var tools := {}
var staff_orb: Node3D
var rod_tip: Node3D
var orb_light: OmniLight3D
var pieces := []        # [mesh, slot, role]
var hide_with := []     # [mesh, slot]
var follow_gear := true # recolour from Game.gear automatically
var _gear_sig := "-"


func _ready() -> void:
	_build()
	set_mode(mode)
	if follow_gear:
		Game.changed.connect(apply_gear)
	apply_gear()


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


func _n(root: Node, n: String) -> Node3D:
	return root.find_child(n, true, false) as Node3D


func _build() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	rig = _n(model, "rig")
	hips = _n(model, "hips")
	torso = _n(model, "torso")
	head = _n(model, "head")
	arm_l = _n(model, "arm_l")
	arm_r = _n(model, "arm_r")
	forearm_l = _n(model, "forearm_l")
	forearm_r = _n(model, "forearm_r")
	shoulder_l = _n(model, "shoulder_l")
	shoulder_r = _n(model, "shoulder_r")
	leg_l = _n(model, "leg_l")
	leg_r = _n(model, "leg_r")
	shin_l = _n(model, "shin_l")
	shin_r = _n(model, "shin_r")
	cape = _n(model, "cape")
	cape_low = _n(model, "cape_low")
	hand_r = _n(model, "grip_r")
	eyes = [_n(model, "eyes_l"), _n(model, "eyes_r")]
	for k in ["staff", "axe", "pick"]:
		var tool := _n(model, "tool_" + k)
		tool.reparent(hand_r, false)
		tool.transform = Transform3D.IDENTITY
		tools[k] = tool
	tools.staff.rotation.x = -0.6
	staff_orb = _n(tools.staff, "staff_orb")
	_build_rod()
	_build_orb()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat and mat.metallic < 0.05:
			mat.metallic_specular = 0.12
			mat.roughness = 1.0
		var parts: PackedStringArray = mi.name.split("_")
		if parts[0] == "g" and parts.size() >= 3:
			pieces.append([mi, parts[1], parts[2]])
		elif parts[0] == "hideon" and parts.size() >= 2:
			hide_with.append([mi, parts[1]])


func _build_rod() -> void:
	var wood := Color(0.45, 0.3, 0.16)
	var rod := Art.node(hand_r)
	var rod_dir := Vector3(0, 0.55, -1).normalized()
	var rod_len := 2.6
	var rod_mesh := Art.part(rod, Art.cyl(0.012, 0.035, rod_len, 6), wood, rod_dir * rod_len * 0.5)
	rod_mesh.rotation.x = -(PI / 2 - atan2(rod_dir.y, -rod_dir.z))
	Art.part(rod, Art.cyl(0.06, 0.06, 0.1, 10), Color(0.6, 0.6, 0.62), Vector3(0, 0.05, -0.1), Vector3(PI / 2, 0, 0))
	rod_tip = Art.node(rod, rod_dir * rod_len)
	tools["rod"] = rod


func _build_orb() -> void:
	pieces.append([Art.part(staff_orb, Art.ball(0.1, 12, 8), Art.glow_mat(Color(1.0, 0.55, 0.2), 4.0)), "Weapon", "glow"])
	pieces.append([Art.part(staff_orb, Art.ball(0.18, 12, 8), Art.glow_mat(Color(1.0, 0.45, 0.15, 0.3), 2.0, true)), "Weapon", "halo"])
	orb_light = OmniLight3D.new()
	orb_light.light_color = Color(1.0, 0.6, 0.3)
	orb_light.light_energy = 1.2
	orb_light.omni_range = 3.5
	staff_orb.add_child(orb_light)


static func _boost(c: Color, k: float) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))


## Shows the armour pieces of equipped slots, tinted with their set's colours.
func apply_gear() -> void:
	var sig := ""
	for slot in Game.gear:
		sig += "%s:%s:%d;" % [slot, Game.gear[slot].set, int(Game.gear[slot].rarity)]
	if sig == _gear_sig:
		return
	_gear_sig = sig
	for p in pieces:
		var mi: MeshInstance3D = p[0]
		var slot: String = p[1]
		var role: String = p[2]
		var it = Game.gear.get(slot)
		var st: Dictionary = Game.SETS[it.set] if it != null else {}
		if role == "glow" or role == "halo":
			var g: Color = st.glow if it != null else Color(1.0, 0.5, 0.18)
			if role == "glow":
				mi.material_override = Art.glow_mat(g, 4.0)
			else:
				mi.material_override = Art.glow_mat(Color(g.r, g.g, g.b, 0.3), 2.0, true)
			continue
		# The staff is always carried; other pieces only appear when equipped.
		mi.visible = it != null or slot == "Weapon"
		if it == null:
			mi.material_override = null
			continue
		var base: Material = mi.mesh.surface_get_material(0)
		if base == null:
			continue
		var m := base.duplicate() as StandardMaterial3D
		match role:
			"main": m.albedo_color = _boost(Color.WHITE.lerp(st.main, 0.8), 1.25)
			"trim": m.albedo_color = _boost(st.trim, 1.05)
			"cloth": m.albedo_color = _boost(st.main.lerp(Color.WHITE, 0.25), 1.15)
		if role == "trim" and int(it.rarity) >= 3:
			m.emission_enabled = true
			m.emission = st.glow * 0.35
		mi.material_override = m
	for h in hide_with:
		h[0].visible = not Game.gear.has(h[1])
	if orb_light:
		var w = Game.gear.get("Weapon")
		orb_light.light_color = Game.SETS[w.set].glow if w != null else Color(1.0, 0.6, 0.3)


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
	var r := 0.1 + breathe * 0.03     # right arm forward swing
	var l := 0.06 - breathe * 0.03
	var rz := 0.12
	var lz := -0.12
	var er := 0.25                     # elbow bends
	var el := 0.2
	var lean := 0.0
	var dip := 0.0
	var stance := 0.05
	var twist := 0.0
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
			rz = 0.3
			lz = -0.3
			er = 0.35 if p < 0.6 else 0.1
			el = er
			lean = -0.08 + (r - 0.4) * -0.04
			stance = 0.16
			twist = (r - 1.5) * 0.06
			if p > 0.66 and p < 0.85:
				dip = sin((p - 0.66) / 0.19 * PI) * 0.07
			head_x = 0.25 if p > 0.6 else -0.1
			head_y = 0.0
		"fish":
			r = 0.75 + sin(t * 1.3) * 0.04 + yank * 1.2
			l = 0.55 + yank * 0.8
			rz = 0.1
			lz = -0.3
			er = 0.5
			el = 0.7
			stance = 0.1
			head_x = 0.15 - yank * 0.3
			head_y *= 0.5
		"cast":
			r = 0.45 + sin(t * 1.5) * 0.05 + cast_t * 1.2
			l = 0.25 + cast_t * 1.9
			lz = -0.25 - cast_t * 0.4
			er = 0.55 - cast_t * 0.3
			el = 0.35 - cast_t * 0.3
			stance = 0.14
			twist = -cast_t * 0.15
			head_y *= 0.3
	if cheer_t > 0.0:
		var k := minf(1.0, cheer_t * 3.0)
		r = lerpf(r, 2.9, k)
		l = lerpf(l, 2.9, k)
		rz = lerpf(rz, 0.4, k)
		lz = lerpf(lz, -0.4, k)
		er = lerpf(er, 0.1, k)
		el = lerpf(el, 0.1, k)
		dip = -absf(sin(cheer_t * 8.0)) * 0.18 * k
		head_x = -0.3 * k
	# Flinch when struck
	lean -= hit_t * 0.3
	arm_r.rotation = Vector3(r, 0, rz)
	arm_l.rotation = Vector3(l, 0, lz)
	forearm_r.rotation.x = er
	forearm_l.rotation.x = el
	# Pauldrons follow the arms part of the way so they don't clip.
	shoulder_r.rotation = Vector3(minf(r, 1.6) * 0.3, 0, rz * 0.5)
	shoulder_l.rotation = Vector3(minf(l, 1.6) * 0.3, 0, lz * 0.5)
	rig.rotation.x = lerpf(rig.rotation.x, lean, minf(1.0, delta * 20.0))
	rig.position.y = breathe * 0.012 - dip
	torso.rotation.y = lerpf(torso.rotation.y, twist, delta * 8.0)
	leg_l.rotation = Vector3(dip * 1.5, 0, -stance)
	leg_r.rotation = Vector3(dip * 1.5, 0, stance)
	shin_l.rotation.x = -0.06 - dip * 3.0
	shin_r.rotation.x = -0.06 - dip * 3.0
	head.rotation.x = lerpf(head.rotation.x, head_x, delta * 8.0)
	head.rotation.y = lerpf(head.rotation.y, head_y, delta * 4.0)
	cape.rotation.x = 0.1 + sin(t * 1.7) * 0.04 + hit_t * 0.3 + cheer_t * 0.2
	cape_low.rotation.x = 0.08 + sin(t * 1.7 - 0.8) * 0.07
	if staff_orb:
		staff_orb.scale = Vector3.ONE * (1.0 + sin(t * 4.0) * 0.08 + cast_t * 0.6)


func _blink(delta: float) -> void:
	blink_in -= delta
	var closed := blink_in < 0.0 and blink_in > -0.12
	for e in eyes:
		if e:
			e.scale.y = 0.1 if closed else 1.0
	if blink_in <= -0.12:
		blink_in = randf_range(2.5, 5.0)
