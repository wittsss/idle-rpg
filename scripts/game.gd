extends Node
## Global game state (autoload "Game"): skills, bags, gold, world events,
## saving and offline progress.

signal changed
signal action_done(skill: String, item: String, amount: int)
signal level_up(skill: String, level: int)
signal event_changed(active: bool)
signal log_msg(text: String)

const SAVE_PATH := "user://save.json"
const MAX_LEVEL := 99
const OFFLINE_CAP := 8.0 * 3600.0
const EVENT_INTERVAL := 300.0
const EVENT_DURATION := 60.0
const CRIT_CHANCE := 0.2
const GEAR_SLOTS := ["Head", "Shoulders", "Chest", "Hands", "Legs", "Feet", "Weapon", "Trinket"]

const SKILLS := {
	"woodcutting": {"name": "Woodcutting", "zone": "Elderwood Grove", "item": "Elderwood Log",
		"interval": 3.0, "xp": 14, "color": Color(0.47, 0.78, 0.33), "verb": "Chopping an ancient elderwood"},
	"mining": {"name": "Mining", "zone": "Cinderdeep Mine", "item": "Emberstone Ore",
		"interval": 3.4, "xp": 16, "color": Color(0.96, 0.56, 0.22), "verb": "Mining emberstone"},
	"fishing": {"name": "Fishing", "zone": "Mirrorlake Shore", "item": "Silverfin Trout",
		"interval": 3.8, "xp": 18, "color": Color(0.38, 0.72, 0.96), "verb": "Fishing the still waters"},
	"combat": {"name": "Combat", "zone": "Hollowfang Crypt", "item": "Ember Shard",
		"interval": 0.0, "xp": 0, "color": Color(0.88, 0.32, 0.3), "verb": "Clearing the crypt"},
}

const ITEMS := {
	"Elderwood Log": {"value": 3, "color": Color(0.62, 0.42, 0.24)},
	"Emberstone Ore": {"value": 5, "color": Color(0.95, 0.5, 0.18)},
	"Silverfin Trout": {"value": 6, "color": Color(0.7, 0.82, 0.9)},
	"Ember Shard": {"value": 15, "color": Color(0.95, 0.3, 0.25)},
	"Stardust": {"value": 20, "color": Color(0.6, 0.8, 1.0)},
}

var hero_name := "Aldric"
var gear := {}
var xp := {}
var inventory := {}
var gold := 0
var active := "woodcutting"
var progress := 0.0
var wave := 1
var event_active := false
var event_timer := 45.0
var offline_report := {}
var save_enabled := true
var _save_timer := 0.0


func _ready() -> void:
	for k in SKILLS:
		xp[k] = 0
	var args := OS.get_cmdline_user_args()
	if args.has("--fresh"):
		save_enabled = false
	else:
		load_game()
	if args.has("--demo"):
		xp = {"woodcutting": 1900, "mining": 1100, "fishing": 600, "combat": 2600}
		inventory = {"Elderwood Log": 42, "Emberstone Ore": 17, "Silverfin Trout": 9, "Ember Shard": 3}
		gold = 318
	get_tree().set_auto_accept_quit(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		get_tree().quit()


# --- Levels -----------------------------------------------------------------

func xp_for_level(l: int) -> int:
	if l <= 1:
		return 0
	return int(round(40.0 * pow(l - 1, 2.2)))


func level(skill: String) -> int:
	var l := 1
	while l < MAX_LEVEL and xp[skill] >= xp_for_level(l + 1):
		l += 1
	return l


func level_progress(skill: String) -> float:
	var l := level(skill)
	if l >= MAX_LEVEL:
		return 1.0
	var a := xp_for_level(l)
	var b := xp_for_level(l + 1)
	return float(xp[skill] - a) / float(b - a)


func total_level() -> int:
	var t := 0
	for k in SKILLS:
		t += level(k)
	return t


func add_xp(skill: String, amount: int) -> void:
	var before := level(skill)
	if event_active:
		amount *= 2
	xp[skill] += amount
	var after := level(skill)
	if after > before:
		level_up.emit(skill, after)
		log_msg.emit("[color=#f2cf6b]%s reached level %d![/color]" % [SKILLS[skill].name, after])
	changed.emit()


func add_item(item: String, n: int = 1) -> void:
	inventory[item] = int(inventory.get(item, 0)) + n
	changed.emit()


func add_gold(n: int) -> void:
	gold += n
	changed.emit()


func sell_all() -> void:
	var total := 0
	for item in inventory:
		total += int(inventory[item]) * int(ITEMS.get(item, {"value": 1}).value)
	if total == 0:
		return
	inventory.clear()
	gold += total
	log_msg.emit("Sold your haul for [color=#f2cf6b]%d gold[/color]." % total)
	changed.emit()


# --- Combat numbers ------------------------------------------------------------

func hero_max_hp() -> float:
	return 100.0 + level("combat") * 12.0


func set_hero_name(n: String) -> void:
	n = n.strip_edges()
	if n != "" and n != hero_name:
		hero_name = n.substr(0, 20)
		changed.emit()


func hero_damage() -> float:
	return 9.0 + level("combat") * 2.5


# --- Loop ----------------------------------------------------------------------

func set_active(skill: String) -> void:
	if skill == active:
		return
	active = skill
	progress = 0.0
	changed.emit()


func start_event() -> void:
	event_active = true
	event_timer = EVENT_DURATION
	log_msg.emit("[color=#9ccfff]A Starfall Surge lights the sky! Double XP and bonus loot for 60 seconds.[/color]")
	event_changed.emit(true)


func _end_event() -> void:
	event_active = false
	event_timer = EVENT_INTERVAL
	var dust := 3 + total_level() / 4
	add_item("Stardust", dust)
	add_gold(25)
	log_msg.emit("[color=#9ccfff]The surge fades. You gather %d Stardust and 25 gold from the craters.[/color]" % dust)
	event_changed.emit(false)


func _process(delta: float) -> void:
	event_timer -= delta
	if event_timer <= 0.0:
		if event_active:
			_end_event()
		else:
			start_event()

	if active != "combat":
		var info: Dictionary = SKILLS[active]
		progress += delta / float(info.interval)
		if progress >= 1.0:
			progress -= 1.0
			var amount := 2 if event_active else 1
			add_item(info.item, amount)
			add_xp(active, int(info.xp))
			action_done.emit(active, info.item, amount)

	_save_timer += delta
	if _save_timer > 10.0:
		_save_timer = 0.0
		save_game()


# --- Save / offline progress ---------------------------------------------------

func save_game() -> void:
	if not save_enabled:
		return
	var data := {"hero_name": hero_name, "gear": gear, "xp": xp, "inventory": inventory, "gold": gold, "active": active,
		"wave": wave, "event_timer": event_timer if not event_active else EVENT_INTERVAL,
		"time": Time.get_unix_time_from_system()}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	for k in SKILLS:
		xp[k] = int(data.get("xp", {}).get(k, 0))
	for item in data.get("inventory", {}):
		inventory[item] = int(data.inventory[item])
	gold = int(data.get("gold", 0))
	hero_name = str(data.get("hero_name", hero_name))
	gear = data.get("gear", {})
	active = str(data.get("active", "woodcutting"))
	if not SKILLS.has(active):
		active = "woodcutting"
	wave = maxi(1, int(data.get("wave", 1)))
	event_timer = float(data.get("event_timer", 45.0))
	var away := clampf(Time.get_unix_time_from_system() - float(data.get("time", 0)), 0.0, OFFLINE_CAP)
	if away > 30.0:
		_apply_offline(away)


func _apply_offline(seconds: float) -> void:
	var report := {"seconds": seconds, "lines": []}
	var before := level(active)
	if active == "combat":
		var kills := int(seconds / 6.0)
		var g := kills * (3 + wave)
		var x := kills * (10 + wave * 3)
		gold += g
		xp.combat += x
		report.lines.append("Defeated %d crypt foes" % kills)
		report.lines.append("+%d gold" % g)
		report.lines.append("+%d Combat XP" % x)
	else:
		var info: Dictionary = SKILLS[active]
		var n := int(seconds / float(info.interval))
		inventory[info.item] = int(inventory.get(info.item, 0)) + n
		xp[active] += n * int(info.xp)
		report.lines.append("+%d %s" % [n, info.item])
		report.lines.append("+%d %s XP" % [n * int(info.xp), info.name])
	var after := level(active)
	if after > before:
		report.lines.append("%s %d -> %d" % [SKILLS[active].name, before, after])
	offline_report = report
