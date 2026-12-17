extends PanelContainer
## Hero sheet: editable name, a rotating 3D portrait, stats and the eight
## equipment slots that the gear-set system will fill.

const Hero = preload("res://scripts/hero.gd")

const GOLD := Color(0.98, 0.82, 0.45)
const TEXT := Color(0.93, 0.88, 0.76)
const MUTED := Color(0.66, 0.6, 0.5)

var ui
var name_edit: LineEdit
var stats_box: GridContainer
var slot_labels := {}
var portrait_hero: Node3D
var viewport: SubViewport
var t := 0.0


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -400
	offset_right = 400
	offset_top = -280
	offset_bottom = 230
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	name_edit = LineEdit.new()
	name_edit.text = Game.hero_name
	name_edit.max_length = 20
	name_edit.custom_minimum_size = Vector2(260, 0)
	name_edit.add_theme_font_size_override("font_size", 26)
	name_edit.add_theme_color_override("font_color", GOLD)
	name_edit.add_theme_stylebox_override("normal", ui._sb(Color(0, 0, 0, 0.25), Color(0.33, 0.25, 0.15), 1, 4, 6))
	name_edit.add_theme_stylebox_override("focus", ui._sb(Color(0, 0, 0, 0.35), GOLD, 1, 4, 6))
	name_edit.text_submitted.connect(func(s: String): Game.set_hero_name(s))
	name_edit.focus_exited.connect(func(): Game.set_hero_name(name_edit.text))
	top.add_child(name_edit)
	var sub: Label = ui._label("  Spellblade of Hearthmoor", 16, MUTED)
	sub.size_flags_vertical = SIZE_SHRINK_CENTER
	sub.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(sub)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): visible = false)
	top.add_child(close)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	vb.add_child(body)
	body.add_child(_portrait())

	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(220, 0)
	mid.add_theme_constant_override("separation", 6)
	body.add_child(mid)
	mid.add_child(ui._label("ATTRIBUTES", 15, GOLD, true))
	stats_box = GridContainer.new()
	stats_box.columns = 2
	stats_box.add_theme_constant_override("h_separation", 16)
	stats_box.add_theme_constant_override("v_separation", 5)
	mid.add_child(stats_box)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	right.add_child(ui._label("EQUIPMENT", 15, GOLD, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	for slot in Game.GEAR_SLOTS:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(118, 58)
		p.add_theme_stylebox_override("panel", ui._sb(Color(0.04, 0.03, 0.025, 0.9), Color(0.33, 0.25, 0.15), 1, 6, 7))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 0)
		p.add_child(sv)
		sv.add_child(ui._label(slot, 13, MUTED))
		var item: Label = ui._label("Empty", 14, Color(0.45, 0.42, 0.38))
		sv.add_child(item)
		slot_labels[slot] = item
		grid.add_child(p)

	var foot: Label = ui._label("Gear sets come in the next update: wear 2 or 4 pieces of one set to unlock its bonus.", 13, MUTED)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(foot)
	Game.changed.connect(refresh)
	refresh()


func _portrait() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._sb(Color(0.05, 0.05, 0.09, 1), Color(0.33, 0.25, 0.15), 1, 8, 0))
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = Vector2(250, 400)
	frame.add_child(c)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	c.add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.6)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	viewport.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, -35, 0)
	key.light_energy = 1.4
	key.light_color = Color(1.0, 0.9, 0.78)
	viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 1.0
	rim.light_color = Color(0.55, 0.65, 1.0)
	viewport.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.3, -5.2)
	viewport.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 1.1, 0))
	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.85
	cyl.height = 0.16
	cyl.radial_segments = 16
	pedestal.mesh = cyl
	pedestal.material_override = preload("res://scripts/art.gd").mat(Color(0.35, 0.32, 0.36))
	pedestal.position = Vector3(0, -0.08, 0)
	viewport.add_child(pedestal)
	portrait_hero = Hero.new()
	portrait_hero.mode = "cast"
	viewport.add_child(portrait_hero)
	return frame


func refresh() -> void:
	if not name_edit.has_focus():
		name_edit.text = Game.hero_name
	for c in stats_box.get_children():
		c.queue_free()
	var rows := [
		["Combat level", str(Game.level("combat"))],
		["Health", str(int(Game.hero_max_hp()))],
		["Spell power", str(int(Game.hero_damage()))],
		["Critical strike", "%d%%" % int(Game.CRIT_CHANCE * 100)],
		["", ""],
		["Woodcutting", str(Game.level("woodcutting"))],
		["Mining", str(Game.level("mining"))],
		["Fishing", str(Game.level("fishing"))],
		["Total level", str(Game.total_level())],
		["Gold", str(Game.gold)],
	]
	for r in rows:
		stats_box.add_child(ui._label(r[0], 15, MUTED))
		stats_box.add_child(ui._label(r[1], 15, GOLD if r[1] != "" else TEXT))
	for slot in slot_labels:
		var g = Game.gear.get(slot)
		slot_labels[slot].text = str(g) if g else "Empty"


func _process(delta: float) -> void:
	if visible and portrait_hero:
		t += delta
		portrait_hero.rotation.y = sin(t * 0.5) * 0.6
		if fmod(t, 3.0) < delta:
			portrait_hero.cast_pulse()
