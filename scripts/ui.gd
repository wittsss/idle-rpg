extends Control
## The whole interface, built in code: dark leather panels with gold trim,
## skill list, activity bar, bags, chronicle log, world event banner,
## floating combat text and enemy health bars.

const GOLD := Color(0.98, 0.82, 0.45)
const TEXT := Color(0.93, 0.88, 0.76)
const MUTED := Color(0.66, 0.6, 0.5)
const Fx = preload("res://scripts/fx.gd")
const HeroSheet = preload("res://scripts/hero_sheet.gd")
const BG := Color(0.075, 0.058, 0.048, 0.92)
const EDGE := Color(0.64, 0.49, 0.25)

var main
var skill_rows := {}
var zone_rows := {}
var adv_label: Label
var gold_label: Label
var hero_label: Label
var hero_sheet: PanelContainer
var hero_btn: Button
var total_label: Label
var event_panel: PanelContainer
var event_label: Label
var event_style: StyleBoxFlat
var act_title: Label
var act_bar: ProgressBar
var act_sub: Label
var hp_bar: ProgressBar
var bag_box: VBoxContainer
var log_box: RichTextLabel
var bar_layer: Control
var float_layer: Control
var enemy_bars := {}
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = _make_theme()
	bar_layer = _layer()
	float_layer = _layer()
	_build_top()
	_build_left()
	_build_bottom()
	_build_right()
	Game.changed.connect(refresh)
	Game.level_up.connect(_on_level)
	Game.action_done.connect(_on_action)
	Game.log_msg.connect(add_log)
	Game.zone_opened.connect(_on_zone_opened)
	hero_sheet = HeroSheet.new()
	hero_sheet.ui = self
	hero_sheet.visible = false
	add_child(hero_sheet)
	refresh()
	add_log("[color=#f2cf6b]Welcome to Hearthmoor.[/color] Pick an activity on the left. Your hero keeps working even while the game is closed.")
	if not Game.offline_report.is_empty():
		_show_offline()


# --- Styling ------------------------------------------------------------------

func _sb(bg: Color, border: Color, bw: int = 2, r: int = 6, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(margin)
	return s


func _make_theme() -> Theme:
	var th := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "DejaVu Serif", "serif"])
	th.default_font = f
	th.default_font_size = 15
	th.set_color("font_color", "Label", TEXT)
	var panel := _sb(BG, EDGE, 2, 8, 12)
	panel.shadow_color = Color(0, 0, 0, 0.55)
	panel.shadow_size = 10
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_stylebox("normal", "Button", _sb(Color(0.14, 0.105, 0.08, 0.95), Color(0.33, 0.25, 0.15), 1, 6, 8))
	th.set_stylebox("hover", "Button", _sb(Color(0.2, 0.15, 0.1, 0.95), Color(0.75, 0.58, 0.3), 1, 6, 8))
	th.set_stylebox("pressed", "Button", _sb(Color(0.3, 0.14, 0.09, 0.95), GOLD, 2, 6, 8))
	th.set_stylebox("hover_pressed", "Button", _sb(Color(0.34, 0.16, 0.1, 0.95), GOLD, 2, 6, 8))
	th.set_stylebox("disabled", "Button", _sb(Color(0.1, 0.08, 0.07, 0.7), Color(0.22, 0.18, 0.13), 1, 6, 8))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", GOLD)
	th.set_color("font_pressed_color", "Button", GOLD)
	th.set_stylebox("background", "ProgressBar", _sb(Color(0.03, 0.02, 0.02, 0.9), Color(0.3, 0.23, 0.14), 1, 4, 0))
	th.set_stylebox("fill", "ProgressBar", _sb(GOLD, GOLD.darkened(0.3), 0, 4, 0))
	th.set_color("default_color", "RichTextLabel", TEXT)
	return th


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(text: String, size: int = 15, color: Color = TEXT, outline: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	return l


func _bar(color: Color, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_stylebox_override("fill", _sb(color, color.lightened(0.3), 0, 4, 0))
	return b


func _header(parent: Control, text: String) -> void:
	var l := _label(text, 13, MUTED)
	l.add_theme_constant_override("line_spacing", 0)
	parent.add_child(l)


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		n.mouse_filter = MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)


# --- Layout -------------------------------------------------------------------

func _build_top() -> void:
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.045, 0.035, 0.94), EDGE, 0, 0, 10))
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_bottom = 54
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	top.add_child(hb)
	hb.add_child(_label("HEARTHMOOR", 28, GOLD, true))
	var sub := _label("an idle chronicle  ·  preview build", 14, MUTED)
	sub.size_flags_vertical = SIZE_SHRINK_CENTER
	hb.add_child(sub)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	hb.add_child(sp)
	hero_label = _label("", 17, TEXT, true)
	hero_label.size_flags_vertical = SIZE_SHRINK_CENTER
	hb.add_child(hero_label)
	hero_btn = Button.new()
	hero_btn.text = "Hero"
	hero_btn.custom_minimum_size = Vector2(80, 0)
	hero_btn.pressed.connect(toggle_hero_sheet)
	hb.add_child(hero_btn)
	gold_label = _label("", 18, GOLD, true)
	gold_label.size_flags_vertical = SIZE_SHRINK_CENTER
	hb.add_child(gold_label)
	total_label = _label("", 18, TEXT, true)
	total_label.size_flags_vertical = SIZE_SHRINK_CENTER
	hb.add_child(total_label)
	var edge := ColorRect.new()
	edge.color = EDGE
	edge.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	edge.offset_top = 54
	edge.offset_bottom = 56
	add_child(edge)

	event_panel = PanelContainer.new()
	event_style = _sb(Color(0.07, 0.07, 0.14, 0.9), Color(0.45, 0.55, 0.85), 2, 18, 8)
	event_panel.add_theme_stylebox_override("panel", event_style)
	add_child(event_panel)
	event_panel.anchor_left = 0.5
	event_panel.anchor_right = 0.5
	event_panel.offset_left = -250
	event_panel.offset_right = 250
	event_panel.offset_top = 66
	event_panel.offset_bottom = 102
	event_label = _label("", 16, Color(0.8, 0.88, 1.0), true)
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_panel.add_child(event_label)


func _build_left() -> void:
	var p := PanelContainer.new()
	add_child(p)
	p.anchor_bottom = 1.0
	p.offset_left = 12
	p.offset_top = 68
	p.offset_right = 282
	p.offset_bottom = -12
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	p.add_child(vb)
	vb.add_child(_label("SKILLS", 18, GOLD, true))
	_header(vb, "GATHERING")
	for s in ["woodcutting", "mining", "fishing"]:
		_skill_row(vb, s)
	adv_label = _label("ADVENTURE", 13, MUTED)
	vb.add_child(adv_label)
	for zi in Game.COMBAT_ZONES:
		_zone_row(vb, zi)
	_header(vb, "CRAFTING")
	var b := Button.new()
	b.text = "Crafting skills  -  coming soon"
	b.clip_text = true
	b.disabled = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 32)
	vb.add_child(b)
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_child(sp)
	vb.add_child(_label("F11  fullscreen", 12, MUTED))


func _zone_row(parent: Control, zi: Dictionary) -> void:
	var id: String = zi.id
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 54)
	b.pressed.connect(func():
		Game.set_combat_zone(id)
		refresh())
	parent.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 7)
	b.add_child(m)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	m.add_child(hb)
	var c: Color = zi.color
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(36, 36)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.add_theme_stylebox_override("panel", _sb(c.darkened(0.55), c, 2, 6, 0))
	var il := _label(str(Game.zone_index(id) + 1), 18, c.lightened(0.4), true)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(il)
	hb.add_child(icon)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var row := HBoxContainer.new()
	vb.add_child(row)
	var name_l := _label(zi.name, 14, TEXT)
	name_l.size_flags_horizontal = SIZE_EXPAND_FILL
	name_l.clip_text = true
	row.add_child(name_l)
	var wave_l := _label("", 13, GOLD)
	row.add_child(wave_l)
	var sub_l := _label("", 11, MUTED)
	sub_l.clip_text = true
	vb.add_child(sub_l)
	var bar := _bar(c, 4)
	vb.add_child(bar)
	_ignore_mouse(m)
	zone_rows[id] = {"button": b, "wave": wave_l, "sub": sub_l, "bar": bar, "name": name_l, "icon": icon}


func _skill_row(parent: Control, skill: String) -> void:
	var info: Dictionary = Game.SKILLS[skill]
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 62)
	b.pressed.connect(func():
		Game.set_active(skill)
		refresh())
	parent.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 9)
	b.add_child(m)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	m.add_child(hb)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(42, 42)
	var c: Color = info.color
	icon.add_theme_stylebox_override("panel", _sb(c.darkened(0.45), c, 2, 21, 0))
	var il := _label(str(info.name).substr(0, 1), 20, c.lightened(0.4), true)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(il)
	hb.add_child(icon)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)
	var row := HBoxContainer.new()
	vb.add_child(row)
	var name_l := _label(info.name, 16, TEXT)
	name_l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_l)
	var lvl := _label("", 16, GOLD)
	row.add_child(lvl)
	var zone_l := _label(info.zone, 12, MUTED)
	vb.add_child(zone_l)
	var bar := _bar(c, 6)
	vb.add_child(bar)
	_ignore_mouse(m)
	skill_rows[skill] = {"button": b, "lvl": lvl, "bar": bar}


func _build_bottom() -> void:
	var p := PanelContainer.new()
	add_child(p)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -310
	p.offset_right = 310
	p.offset_top = -132
	p.offset_bottom = -14
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)
	act_title = _label("", 20, GOLD, true)
	act_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(act_title)
	act_bar = _bar(GOLD, 18)
	vb.add_child(act_bar)
	hp_bar = _bar(Color(0.8, 0.18, 0.15), 12)
	vb.add_child(hp_bar)
	act_sub = _label("", 14, MUTED)
	act_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(act_sub)


func _build_right() -> void:
	var p := PanelContainer.new()
	add_child(p)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -312
	p.offset_right = -12
	p.offset_top = 68
	p.offset_bottom = -12
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_label("BAGS", 18, GOLD, true))
	bag_box = VBoxContainer.new()
	bag_box.add_theme_constant_override("separation", 4)
	vb.add_child(bag_box)
	var sell := Button.new()
	sell.text = "Sell everything"
	sell.pressed.connect(Game.sell_all)
	vb.add_child(sell)
	var sep := ColorRect.new()
	sep.color = Color(EDGE, 0.5)
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)
	vb.add_child(_label("CHRONICLE", 18, GOLD, true))
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.size_flags_vertical = SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 14)
	vb.add_child(log_box)


# --- Updates ------------------------------------------------------------------

func toggle_hero_sheet() -> void:
	hero_sheet.visible = not hero_sheet.visible


func refresh() -> void:
	var ups := 0
	for it in Game.gear_bag:
		if Game.is_upgrade(it):
			ups += 1
	hero_btn.text = "Hero  (%d upgrade%s)" % [ups, "" if ups == 1 else "s"] if ups > 0 else "Hero"
	hero_btn.add_theme_color_override("font_color", Color(0.55, 1.0, 0.5) if ups > 0 else TEXT)
	hero_label.text = "%s  ·  Combat Lv %d" % [Game.hero_name, Game.level("combat")]
	gold_label.text = "%d gold" % Game.gold
	total_label.text = "Total level %d" % Game.total_level()
	for s in skill_rows:
		var r: Dictionary = skill_rows[s]
		r.lvl.text = "Lv %d" % Game.level(s)
		r.bar.value = Game.level_progress(s) * 100.0
		r.button.set_pressed_no_signal(s == Game.active)
	for c in bag_box.get_children():
		c.queue_free()
	if Game.inventory.is_empty():
		bag_box.add_child(_label("Your bags are empty.", 14, MUTED))
	for item in Game.inventory:
		var info: Dictionary = Game.ITEMS.get(item, {"value": 1, "color": TEXT})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(22, 22)
		dot.add_theme_stylebox_override("panel", _sb(info.color.darkened(0.2), info.color.lightened(0.3), 1, 4, 0))
		row.add_child(dot)
		var n := _label(item, 15, TEXT)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(_label("x%d" % Game.inventory[item], 15, GOLD))
		bag_box.add_child(row)
	adv_label.text = "ADVENTURE   ·   Combat Lv %d" % Game.level("combat")
	for id in zone_rows:
		var zr: Dictionary = zone_rows[id]
		var zi := Game.zone_info(id)
		var open := Game.zone_unlocked(id)
		var w := Game.zone_wave(id)
		zr.button.disabled = not open
		zr.button.set_pressed_no_signal(Game.active == "combat" and Game.combat_zone == id)
		zr.name.add_theme_color_override("font_color", TEXT if open else MUTED)
		zr.icon.modulate = Color.WHITE if open else Color(0.5, 0.5, 0.5)
		if open:
			zr.wave.text = "Wave %d" % w
			var won: bool = Game.trophies.has(zi.drop)
			zr.sub.text = ("Trophy: %s" % zi.drop) if won else ("Mini boss: %s" % zi.boss)
			zr.bar.value = float((w - 1) % Game.BOSS_EVERY) / float(Game.BOSS_EVERY) * 100.0
		else:
			var prev: Dictionary = Game.COMBAT_ZONES[Game.zone_index(id) - 1]
			zr.wave.text = "Locked"
			zr.sub.text = "Defeat %s" % prev.boss
			zr.bar.value = 0
	if not Game.trophies.is_empty():
		bag_box.add_child(_label("TROPHIES  (kept, never sold)", 12, MUTED))
		for tr in Game.trophies:
			var tl := _label("  " + str(tr), 15, GOLD)
			bag_box.add_child(tl)
	var info: Dictionary = Game.SKILLS[Game.active]
	if Game.active == "combat":
		var zi := Game.zone_info(Game.combat_zone)
		act_title.text = "Fighting %s  -  %s" % [zi.foes, zi.name]
	else:
		act_title.text = "%s  -  %s" % [info.verb, info.zone]
	act_bar.add_theme_stylebox_override("fill", _sb(info.color, info.color.lightened(0.3), 0, 4, 0))
	hp_bar.visible = Game.active == "combat"


func add_log(text: String) -> void:
	if log_box == null:
		return
	log_box.append_text(text + "\n")


func floating(world_pos: Vector3, text: String, color: Color, size: int = 22) -> void:
	if main == null or main.camera == null or main.camera.is_position_behind(world_pos):
		return
	var l := _label(text, size, color, true)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(300, 0)
	float_layer.add_child(l)
	var p: Vector2 = main.camera.unproject_position(world_pos)
	l.position = p - Vector2(150, 16) + Vector2(randf_range(-14, 14), 0)
	l.scale = Vector2(0.6, 0.6)
	l.pivot_offset = Vector2(150, 16)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 70, 1.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.chain().tween_callback(l.queue_free)


func _on_action(skill: String, item: String, amount: int) -> void:
	if main and main.zone and skill == Game.active:
		var info: Dictionary = Game.ITEMS.get(item, {"color": TEXT})
		floating(main.zone.target_pos + Vector3(0, 2.0, 0), "+%d %s" % [amount, item], info.color.lightened(0.35), 20)
		floating(main.hero.global_position + Vector3(0, 2.6, 0), "+%d xp" % (Game.SKILLS[skill].xp * (2 if Game.event_active else 1)), Color(0.75, 0.9, 1.0), 16)


func _on_zone_opened(id: String) -> void:
	if main and main.hero:
		floating(main.hero.global_position + Vector3(0, 4.2, 0), "NEW ZONE UNLOCKED: %s" % Game.zone_info(id).name, Color(0.6, 1.0, 0.6), 30)
	refresh()


func _on_level(skill: String, lvl: int) -> void:
	if main and main.hero:
		main.hero.cheer()
		var hp: Vector3 = main.hero.global_position
		Fx.burst(main.zone, hp + Vector3(0, 0.3, 0), GOLD, 40, 5.0, 0.07, 1.2, 2.0)
		Fx.nova(main.zone, hp, Color(0.6, 0.45, 0.15), 1.6, 0.6)
		floating(main.hero.global_position + Vector3(0, 3.2, 0), "LEVEL UP!  %s %d" % [Game.SKILLS[skill].name, lvl], GOLD, 30)


func _show_offline() -> void:
	var r: Dictionary = Game.offline_report
	var p := PanelContainer.new()
	add_child(p)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -220
	p.offset_right = 220
	p.offset_top = -130
	p.offset_bottom = 130
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	var secs := int(r.seconds)
	vb.add_child(_label("Welcome back!", 24, GOLD, true))
	vb.add_child(_label("You were away for %dh %dm. Your hero kept at it:" % [secs / 3600, (secs % 3600) / 60], 15, TEXT))
	for line in r.lines:
		vb.add_child(_label("  -  " + str(line), 16, GOLD))
	var b := Button.new()
	b.text = "Continue"
	b.pressed.connect(p.queue_free)
	vb.add_child(b)


func _fmt(s: float) -> String:
	var i := int(ceil(s))
	return "%d:%02d" % [i / 60, i % 60]


func _process(delta: float) -> void:
	t += delta
	if Game.event_active:
		event_label.text = "STARFALL SURGE  -  2x XP and bonus loot  -  %s" % _fmt(Game.event_timer)
		var k := 0.5 + sin(t * 4.0) * 0.5
		event_style.border_color = Color(0.5, 0.7, 1.0).lerp(Color(1.0, 1.0, 1.0), k)
		event_style.bg_color = Color(0.1, 0.12, 0.3, 0.92)
		event_label.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	else:
		event_label.text = "Next world event: Starfall Surge in %s" % _fmt(Game.event_timer)
		event_style.border_color = Color(0.35, 0.4, 0.6)
		event_style.bg_color = Color(0.07, 0.07, 0.14, 0.88)
		event_label.add_theme_color_override("font_color", Color(0.7, 0.76, 0.9))

	var combat: bool = Game.active == "combat" and main and main.zone and main.zone.has_method("enemy_hits_hero")
	if combat:
		var z = main.zone
		act_bar.value = float(z.kills) / float(maxi(1, z.wave_size)) * 100.0
		hp_bar.max_value = Game.hero_max_hp()
		hp_bar.value = z.hero_hp
		var lv := Game.level("combat")
		var boss_txt: String = ("BOSS WAVE: %s" % z.info.boss) if z.is_boss_wave() else ("boss in %d" % z.waves_to_boss())
		act_sub.text = "Wave %d (%s)  ·  %d / %d foes  ·  Hero %d / %d HP  ·  Combat Lv %d" % [z.wave, boss_txt, z.kills, z.wave_size, int(z.hero_hp), int(Game.hero_max_hp()), lv]
		_update_enemy_bars(z)
	else:
		act_bar.value = Game.progress * 100.0
		var s := Game.active
		var lv := Game.level(s)
		var cur: int = Game.xp[s]
		act_sub.text = "%s Lv %d  ·  %d / %d xp  ·  every %.1fs" % [Game.SKILLS[s].name, lv, cur, Game.xp_for_level(lv + 1), Game.SKILLS[s].interval]
		_update_enemy_bars(null)


func _update_enemy_bars(z) -> void:
	var alive := {}
	if z:
		for e in z.enemies:
			if not is_instance_valid(e) or e.dead:
				continue
			alive[e] = true
			var b: ProgressBar = enemy_bars.get(e)
			if b == null:
				b = _bar(Color(0.85, 0.2, 0.15) if not e.boss else Color(1.0, 0.45, 0.1), 8)
				b.custom_minimum_size = Vector2(90 if e.boss else 64, 8)
				b.size = b.custom_minimum_size
				bar_layer.add_child(b)
				enemy_bars[e] = b
			var wp: Vector3 = e.global_position + Vector3(0, e.bar_h, 0)
			b.visible = not main.camera.is_position_behind(wp)
			b.position = main.camera.unproject_position(wp) - b.size * 0.5
			b.max_value = e.max_hp
			b.value = e.hp
	for e in enemy_bars.keys():
		if not alive.has(e):
			enemy_bars[e].queue_free()
			enemy_bars.erase(e)
