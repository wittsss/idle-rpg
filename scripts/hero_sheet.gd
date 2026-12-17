extends PanelContainer
## Hero sheet: editable name, a rotating 3D portrait, stats and the eight
## equipment slots, active set bonuses and the gear bag.

const Hero = preload("res://scripts/hero.gd")

const GOLD := Color(0.98, 0.82, 0.45)
const TEXT := Color(0.93, 0.88, 0.76)
const MUTED := Color(0.66, 0.6, 0.5)

var ui
var name_edit: LineEdit
var stats_box: GridContainer
var slot_labels := {}
var sets_box: VBoxContainer
var bag_list: VBoxContainer
var bag_title: Label
var sell_btn: Button
var _bag_sig := "-"
var portrait_hero: Node3D
var viewport: SubViewport
var t := 0.0


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -590
	offset_right = 590
	offset_top = -310
	offset_bottom = 290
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
	body.add_theme_constant_override("separation", 16)
	vb.add_child(body)
	body.add_child(_portrait())

	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(250, 0)
	mid.add_theme_constant_override("separation", 6)
	body.add_child(mid)
	mid.add_child(ui._label("ATTRIBUTES", 15, GOLD, true))
	stats_box = GridContainer.new()
	stats_box.columns = 2
	stats_box.add_theme_constant_override("h_separation", 16)
	stats_box.add_theme_constant_override("v_separation", 4)
	mid.add_child(stats_box)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	mid.add_child(gap)
	mid.add_child(ui._label("SET BONUSES", 15, GOLD, true))
	sets_box = VBoxContainer.new()
	sets_box.add_theme_constant_override("separation", 2)
	mid.add_child(sets_box)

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
		p.custom_minimum_size = Vector2(170, 62)
		p.add_theme_stylebox_override("panel", ui._sb(Color(0.04, 0.03, 0.025, 0.9), Color(0.33, 0.25, 0.15), 1, 6, 7))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 0)
		p.add_child(sv)
		sv.add_child(ui._label(slot, 12, MUTED))
		var item: Label = ui._label("Empty", 14, Color(0.45, 0.42, 0.38))
		item.mouse_filter = Control.MOUSE_FILTER_PASS
		sv.add_child(item)
		var st: Label = ui._label("", 11, MUTED)
		sv.add_child(st)
		slot_labels[slot] = [item, st, p]
		grid.add_child(p)

	var bagcol := VBoxContainer.new()
	bagcol.add_theme_constant_override("separation", 6)
	bagcol.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(bagcol)
	bag_title = ui._label("GEAR BAG", 15, GOLD, true)
	bagcol.add_child(bag_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bagcol.add_child(scroll)
	bag_list = VBoxContainer.new()
	bag_list.size_flags_horizontal = SIZE_EXPAND_FILL
	bag_list.add_theme_constant_override("separation", 4)
	scroll.add_child(bag_list)
	var btns := HBoxContainer.new()
	bagcol.add_child(btns)
	var best := Button.new()
	best.text = "Equip best"
	best.pressed.connect(Game.equip_best)
	btns.add_child(best)
	sell_btn = Button.new()
	sell_btn.pressed.connect(Game.sell_bag_gear)
	btns.add_child(sell_btn)

	var foot: Label = ui._label("Each combat zone drops pieces of its own set. Bosses always drop one. Wear 2 or 4 pieces of a set to unlock its bonuses. Click a bag item to equip it.", 13, MUTED)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(foot)
	Game.changed.connect(refresh)
	visibility_changed.connect(refresh)
	refresh()


func _portrait() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._sb(Color(0.05, 0.05, 0.09, 1), Color(0.33, 0.25, 0.15), 1, 8, 0))
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = Vector2(230, 440)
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
	if not visible:
		return
	if not name_edit.has_focus():
		name_edit.text = Game.hero_name
	for c in stats_box.get_children():
		c.queue_free()
	var gs := Game.gear_stats()
	var rows := [
		["Combat level", str(Game.level("combat"))],
		["Health", str(int(Game.hero_max_hp()))],
		["Spell power", str(int(Game.hero_damage()))],
		["Critical strike", "%.1f%%" % (Game.crit_chance() * 100.0)],
		["Haste", "%.1f%%" % (Game.haste() * 100.0)],
		["Casts per second", "%.2f" % (1.0 / Game.cast_interval())],
		["Regeneration", "%d / sec" % int(Game.regen())],
		["Gear score", str(int(_gear_score()))],
	]
	for r in rows:
		stats_box.add_child(ui._label(r[0], 14, MUTED))
		stats_box.add_child(ui._label(r[1], 14, GOLD))
	_refresh_sets()
	for slot in slot_labels:
		var lbls: Array = slot_labels[slot]
		var it = Game.gear.get(slot)
		if it == null:
			lbls[0].text = "Empty"
			lbls[0].add_theme_color_override("font_color", Color(0.45, 0.42, 0.38))
			lbls[1].text = ""
			lbls[2].tooltip_text = ""
		else:
			lbls[0].text = Game.item_name(it)
			lbls[0].add_theme_color_override("font_color", Game.rarity_color(it))
			lbls[1].text = "ilvl %d  ·  %s" % [int(it.ilvl), Game.RARITIES[int(it.rarity)].name]
			lbls[2].tooltip_text = _tip(it)
	var total := 0
	for it in Game.gear_bag:
		total += Game.item_value(it)
	sell_btn.text = "Sell spare gear (%d gold)" % total
	sell_btn.disabled = Game.gear_bag.is_empty()
	bag_title.text = "GEAR BAG  %d / %d" % [Game.gear_bag.size(), Game.BAG_CAP]
	var sig := ""
	for it in Game.gear_bag:
		sig += str(int(it.id)) + ","
	for slot in Game.gear:
		sig += slot + str(int(Game.gear[slot].id)) + ";"
	if sig != _bag_sig:
		_bag_sig = sig
		_refresh_bag()


func _gear_score() -> float:
	var sc := 0.0
	for slot in Game.gear:
		sc += Game.item_score(Game.gear[slot])
	return sc


func _tip(it: Dictionary) -> String:
	return "%s\n%s %s  ·  item level %d\n%s" % [Game.item_name(it), Game.RARITIES[int(it.rarity)].name,
		Game.SETS[it.set].name, int(it.ilvl), Game.item_stats_text(it)]


func _refresh_sets() -> void:
	for c in sets_box.get_children():
		c.queue_free()
	var counts := Game.set_counts()
	if counts.is_empty():
		var l: Label = ui._label("No set pieces equipped yet.", 13, MUTED)
		sets_box.add_child(l)
		return
	for sid in Game.SETS:
		var n := int(counts.get(sid, 0))
		if n == 0:
			continue
		var st: Dictionary = Game.SETS[sid]
		sets_box.add_child(ui._label("%s  (%d/8)" % [st.name, n], 14, st.trim.lerp(Color.WHITE, 0.2), true))
		for need in [2, 4]:
			var on: bool = n >= need
			var l: Label = ui._label("(%d) %s" % [need, st["bonus%d" % need]], 12,
				Color(0.55, 1.0, 0.5) if on else Color(0.5, 0.47, 0.42))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(250, 0)
			sets_box.add_child(l)


func _refresh_bag() -> void:
	for c in bag_list.get_children():
		c.queue_free()
	var items: Array = Game.gear_bag.duplicate()
	items.sort_custom(func(a, b):
		var ua := Game.is_upgrade(a)
		var ub := Game.is_upgrade(b)
		if ua != ub:
			return ua
		return Game.item_score(a) > Game.item_score(b))
	if items.is_empty():
		bag_list.add_child(ui._label("Empty. Fight in a combat zone to find gear.", 13, MUTED))
		return
	for it in items:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.tooltip_text = _tip(it)
		var id := int(it.id)
		b.pressed.connect(func(): Game.equip(id))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 8
		v.offset_top = 3
		b.add_child(v)
		var up := Game.is_upgrade(it)
		var n: Label = ui._label(("▲ " if up else "") + Game.item_name(it) + "  ·  ilvl %d" % int(it.ilvl), 14, Game.rarity_color(it))
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(n)
		var st: Label = ui._label(it.slot + "  ·  " + Game.item_stats_text(it), 11, Color(0.55, 1.0, 0.5) if up else MUTED)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.clip_text = true
		v.add_child(st)
		bag_list.add_child(b)


func _process(delta: float) -> void:
	if visible and portrait_hero:
		t += delta
		portrait_hero.rotation.y = sin(t * 0.5) * 0.6
		if fmod(t, 3.0) < delta:
			portrait_hero.cast_pulse()
