extends Node
## Global game state (autoload "Game"): skills, bags, gold, world events,
## saving and offline progress.

signal changed
signal action_done(skill: String, item: String, amount: int)
signal level_up(skill: String, level: int)
signal event_changed(active: bool)
signal log_msg(text: String)
signal zone_opened(zone_id: String)
signal gear_dropped(item: Dictionary)

const SAVE_PATH := "user://save.json"
const MAX_LEVEL := 99
const OFFLINE_CAP := 8.0 * 3600.0
const EVENT_INTERVAL := 300.0
const EVENT_DURATION := 60.0
const CRIT_CHANCE := 0.2
const GEAR_SLOTS := ["Head", "Shoulders", "Chest", "Hands", "Legs", "Feet", "Weapon", "Trinket"]
const SLOT_NOUNS := {"Head": "Helm", "Shoulders": "Pauldrons", "Chest": "Hauberk", "Hands": "Gauntlets",
	"Legs": "Legguards", "Feet": "Boots", "Weapon": "Staff", "Trinket": "Charm"}
const SLOT_WEIGHT := {"Weapon": 1.5, "Chest": 1.2, "Trinket": 0.8}
const RARITIES := [
	{"name": "Common", "color": Color(0.85, 0.85, 0.82), "mult": 1.0},
	{"name": "Uncommon", "color": Color(0.35, 0.9, 0.35), "mult": 1.3},
	{"name": "Rare", "color": Color(0.35, 0.6, 1.0), "mult": 1.7},
	{"name": "Epic", "color": Color(0.75, 0.4, 1.0), "mult": 2.2},
]
const STAT_NAMES := {"power": "Spell power", "health": "Health", "crit": "Crit", "haste": "Haste"}
const BAG_CAP := 60
const GEAR_DROP_CHANCE := 0.08

## One gear set per combat zone. Wearing 2 or 4 pieces unlocks its bonuses.
const SETS := {
	"gravewarden": {"name": "Gravewarden", "zone": "crypt", "focus": "health",
		"bonus2": "+10% maximum health", "bonus4": "Frost Nova every 3rd cast instead of every 4th",
		"main": Color(0.5, 0.46, 0.62), "trim": Color(0.78, 0.72, 0.88), "glow": Color(0.7, 0.4, 1.0)},
	"thornweave": {"name": "Thornweave", "zone": "thornwild", "focus": "health",
		"bonus2": "Double health regeneration", "bonus4": "Thorns: attackers take 30% of the damage they deal",
		"main": Color(0.3, 0.5, 0.22), "trim": Color(0.62, 0.46, 0.25), "glow": Color(0.5, 1.0, 0.4)},
	"cinderforged": {"name": "Cinderforged", "zone": "caldera", "focus": "power",
		"bonus2": "+15% spell power", "bonus4": "Firebolts splash 40% damage onto nearby foes",
		"main": Color(0.26, 0.2, 0.2), "trim": Color(1.0, 0.5, 0.15), "glow": Color(1.0, 0.45, 0.1)},
	"rimebound": {"name": "Rimebound", "zone": "frostveil", "focus": "crit",
		"bonus2": "+8% critical strike", "bonus4": "Starcaller's Wrath every 5th cast instead of every 7th",
		"main": Color(0.42, 0.6, 0.84), "trim": Color(0.92, 0.96, 1.0), "glow": Color(0.5, 0.9, 1.0)},
}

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

## Combat zones in unlock order. Beating a zone's mini boss for the first time
## awards its unique trophy, which unlocks the next zone.
const COMBAT_ZONES := [
	{"id": "crypt", "name": "Hollowfang Crypt", "enemy": "gloomling", "foes": "gloomlings",
		"boss": "Hollowfang Brute", "drop": "Brute's Fang", "loot": "Ember Shard", "tier": 0,
		"color": Color(0.72, 0.4, 1.0), "blurb": "Cursed catacombs beneath the moor"},
	{"id": "thornwild", "name": "Thornwild Hollow", "enemy": "bramblekin", "foes": "bramblekin",
		"boss": "Old Mossback", "drop": "Heartwood Seed", "loot": "Wildheart Petal", "tier": 1,
		"color": Color(0.5, 0.85, 0.35), "blurb": "An overgrown ruin where the woods fight back"},
	{"id": "caldera", "name": "Emberfall Caldera", "enemy": "cinderimp", "foes": "cinder imps",
		"boss": "Magmaw the Molten", "drop": "Molten Core", "loot": "Cinderstone", "tier": 2,
		"color": Color(1.0, 0.5, 0.18), "blurb": "A smouldering crater of lava and ash"},
	{"id": "frostveil", "name": "Frostveil Peaks", "enemy": "frostling", "foes": "frostlings",
		"boss": "Rimeclaw", "drop": "Frozen Crown", "loot": "Rime Crystal", "tier": 3,
		"color": Color(0.6, 0.88, 1.0), "blurb": "Wind-carved ice high above the clouds"},
]
const BOSS_EVERY := 5

const ITEMS := {
	"Elderwood Log": {"value": 3, "color": Color(0.62, 0.42, 0.24)},
	"Emberstone Ore": {"value": 5, "color": Color(0.95, 0.5, 0.18)},
	"Silverfin Trout": {"value": 6, "color": Color(0.7, 0.82, 0.9)},
	"Ember Shard": {"value": 15, "color": Color(0.95, 0.3, 0.25)},
	"Stardust": {"value": 20, "color": Color(0.6, 0.8, 1.0)},
	"Wildheart Petal": {"value": 25, "color": Color(0.95, 0.5, 0.75)},
	"Cinderstone": {"value": 40, "color": Color(0.75, 0.3, 0.15)},
	"Rime Crystal": {"value": 60, "color": Color(0.65, 0.9, 1.0)},
}

var hero_name := "Aldric"
var gear := {}          # slot -> item dictionary
var gear_bag := []      # unequipped item dictionaries
var next_item_id := 1
var xp := {}
var inventory := {}
var gold := 0
var active := "woodcutting"
var progress := 0.0
var combat_zone := "crypt"
var waves := {}
var trophies := []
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
	if args.has("--gear"):
		var plan := {"Head": "rimebound", "Shoulders": "rimebound", "Chest": "rimebound", "Weapon": "rimebound",
			"Legs": "cinderforged", "Hands": "cinderforged", "Feet": "gravewarden", "Trinket": "thornweave"}
		for slot in plan:
			gear[slot] = make_item(plan[slot], slot, 32, randi_range(1, 3))
		for i in 14:
			gear_bag.append(make_item(SETS.keys().pick_random(), GEAR_SLOTS.pick_random(), randi_range(5, 40), roll_rarity(i % 4 == 0)))
	if args.has("--equip-best"):
		var before := gear_stats()
		equip_best()
		print("TEST equip_best before=", before, " after=", gear_stats(), " sets=", set_counts(), " bag=", gear_bag.size())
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


# --- Zone progression -----------------------------------------------------------

func zone_index(id: String) -> int:
	for i in COMBAT_ZONES.size():
		if COMBAT_ZONES[i].id == id:
			return i
	return 0


func zone_info(id: String) -> Dictionary:
	return COMBAT_ZONES[zone_index(id)]


func zone_unlocked(id: String) -> bool:
	var i := zone_index(id)
	return i == 0 or trophies.has(COMBAT_ZONES[i - 1].drop)


func zone_wave(id: String) -> int:
	return int(waves.get(id, 1))


func set_zone_wave(id: String, w: int) -> void:
	waves[id] = maxi(1, w)
	changed.emit()


## Wave number used for enemy strength and rewards: later zones start harder.
func effective_wave(id: String, w: int = -1) -> int:
	if w < 0:
		w = zone_wave(id)
	return w + int(zone_info(id).tier) * 10


func set_combat_zone(id: String) -> void:
	if not zone_unlocked(id):
		return
	combat_zone = id
	active = "combat"
	progress = 0.0
	changed.emit()


## Called when a zone's mini boss dies. Returns true the first time.
func award_trophy(id: String) -> bool:
	var info := zone_info(id)
	if trophies.has(info.drop):
		return false
	trophies.append(info.drop)
	log_msg.emit("[color=#f2cf6b]Trophy: %s![/color]" % info.drop)
	var i := zone_index(id)
	if i + 1 < COMBAT_ZONES.size():
		var nxt: Dictionary = COMBAT_ZONES[i + 1]
		log_msg.emit("[color=#9cff9c]New zone unlocked: %s.[/color]" % nxt.name)
		zone_opened.emit(nxt.id)
	changed.emit()
	return true


# --- Combat numbers ------------------------------------------------------------

func hero_max_hp() -> float:
	var hp: float = 100.0 + level("combat") * 12.0 + gear_stats().health
	if has_bonus("gravewarden", 2):
		hp *= 1.1
	return hp


func set_hero_name(n: String) -> void:
	n = n.strip_edges()
	if n != "" and n != hero_name:
		hero_name = n.substr(0, 20)
		changed.emit()


func hero_damage() -> float:
	var d: float = 9.0 + level("combat") * 2.5 + gear_stats().power
	if has_bonus("cinderforged", 2):
		d *= 1.15
	return d


func crit_chance() -> float:
	var c: float = CRIT_CHANCE + gear_stats().crit / 100.0
	if has_bonus("rimebound", 2):
		c += 0.08
	return minf(c, 0.6)


func haste() -> float:
	return float(gear_stats().haste) / 100.0


func cast_interval() -> float:
	return 1.0 / (1.0 + haste())


func regen() -> float:
	return 6.0 if has_bonus("thornweave", 2) else 3.0


func nova_every() -> int:
	return 3 if has_bonus("gravewarden", 4) else 4


func wrath_every() -> int:
	return 5 if has_bonus("rimebound", 4) else 7


func thorns() -> float:
	return 0.3 if has_bonus("thornweave", 4) else 0.0


func spell_color() -> Color:
	var w = gear.get("Weapon")
	return SETS[w.set].glow if w != null else Color(1.0, 0.5, 0.15)


func fire_splash() -> float:
	return 0.4 if has_bonus("cinderforged", 4) else 0.0


# --- Gear ----------------------------------------------------------------------

func rarity_color(it: Dictionary) -> Color:
	return RARITIES[int(it.rarity)].color


func item_name(it: Dictionary) -> String:
	return "%s %s" % [SETS[it.set].name, SLOT_NOUNS[it.slot]]


func item_stats_text(it: Dictionary) -> String:
	var parts := []
	for k in ["power", "health", "crit", "haste"]:
		var v := float(it.stats.get(k, 0))
		if v <= 0.0:
			continue
		if k == "crit" or k == "haste":
			parts.append("+%.1f%% %s" % [v, STAT_NAMES[k]])
		else:
			parts.append("+%d %s" % [int(v), STAT_NAMES[k]])
	return ", ".join(parts)


## Rough single number used to compare items (spell power equivalents).
func item_score(it: Dictionary) -> float:
	var s: Dictionary = it.stats
	return float(s.get("power", 0)) + float(s.get("health", 0)) / 8.5 \
		+ float(s.get("crit", 0)) * 3.5 + float(s.get("haste", 0)) * 2.3


func gear_stats() -> Dictionary:
	var out := {"power": 0.0, "health": 0.0, "crit": 0.0, "haste": 0.0}
	for slot in gear:
		var it: Dictionary = gear[slot]
		for k in out:
			out[k] += float(it.stats.get(k, 0))
	return out


func set_counts() -> Dictionary:
	var c := {}
	for slot in gear:
		var sid: String = gear[slot].set
		c[sid] = int(c.get(sid, 0)) + 1
	return c


func has_bonus(set_id: String, n: int) -> bool:
	return int(set_counts().get(set_id, 0)) >= n


func set_for_zone(zone_id: String) -> String:
	for sid in SETS:
		if SETS[sid].zone == zone_id:
			return sid
	return "gravewarden"


func make_item(set_id: String, slot: String, ilvl: int, rarity: int) -> Dictionary:
	var budget := (4.0 + ilvl * 1.2) * float(RARITIES[rarity].mult) * float(SLOT_WEIGHT.get(slot, 1.0))
	var focus: String = SETS[set_id].focus
	var w := {"power": 1.0, "health": 1.0, "crit": 0.6, "haste": 0.6}
	w[focus] = float(w[focus]) + 1.2
	if slot == "Weapon":
		w.power += 1.0
	elif slot == "Trinket":
		w.haste += 0.8
	var keys := ["power", "health", "crit", "haste"]
	var total := 0.0
	var rolls := {}
	for k in keys:
		rolls[k] = float(w[k]) * randf_range(0.4, 1.0)
		total += rolls[k]
	var stats := {}
	for k in keys:
		var share: float = budget * rolls[k] / total
		match k:
			"power": stats[k] = int(round(share * 0.35))
			"health": stats[k] = int(round(share * 3.0))
			"crit": stats[k] = snappedf(share * 0.1, 0.1)
			"haste": stats[k] = snappedf(share * 0.15, 0.1)
	var it := {"id": next_item_id, "set": set_id, "slot": slot, "rarity": rarity, "ilvl": ilvl, "stats": stats}
	next_item_id += 1
	return it


func roll_rarity(boss: bool) -> int:
	var r := randf()
	if boss:
		return 3 if r < 0.12 else (2 if r < 0.45 else 1)
	return 3 if r < 0.02 else (2 if r < 0.1 else (1 if r < 0.35 else 0))


## Called on every kill. Returns the new item, or an empty dictionary.
func try_gear_drop(zone_id: String, ew: int, boss: bool, quiet: bool = false) -> Dictionary:
	if not boss and randf() >= GEAR_DROP_CHANCE * (2.0 if event_active else 1.0):
		return {}
	var it := make_item(set_for_zone(zone_id), GEAR_SLOTS.pick_random(), ew, roll_rarity(boss))
	gear_bag.append(it)
	if gear_bag.size() > BAG_CAP:
		_trim_bag()
	if not quiet:
		log_msg.emit("Loot: [color=#%s]%s[/color] (%s, ilvl %d)" % [rarity_color(it).to_html(false), item_name(it), RARITIES[it.rarity].name, it.ilvl])
		gear_dropped.emit(it)
	changed.emit()
	return it


func item_value(it: Dictionary) -> int:
	return int(5 + item_score(it) * (1 + int(it.rarity)))


func _trim_bag() -> void:
	gear_bag.sort_custom(func(a, b): return item_score(a) > item_score(b))
	while gear_bag.size() > BAG_CAP:
		gold += item_value(gear_bag.pop_back())


func find_bag_item(id: int) -> int:
	for i in gear_bag.size():
		if int(gear_bag[i].id) == id:
			return i
	return -1


func equip(id: int) -> void:
	var i := find_bag_item(id)
	if i < 0:
		return
	var it: Dictionary = gear_bag[i]
	gear_bag.remove_at(i)
	if gear.has(it.slot):
		gear_bag.append(gear[it.slot])
	gear[it.slot] = it
	changed.emit()


func unequip(slot: String) -> void:
	if gear.has(slot):
		gear_bag.append(gear[slot])
		gear.erase(slot)
		changed.emit()


## Is this bag item better than what's in its slot?
func is_upgrade(it: Dictionary) -> bool:
	return not gear.has(it.slot) or item_score(it) > item_score(gear[it.slot])


## Picks the best piece per slot, preferring to complete set bonuses.
func equip_best() -> void:
	var pool: Array = gear_bag.duplicate()
	for slot in gear:
		pool.append(gear[slot])
	var best_choice := {}
	var best_total := -1.0
	var options := [""]
	for sid in SETS:
		options.append(sid)
	# Try "prefer set X" for each set (and no preference), keep the strongest.
	for pref in options:
		var choice := {}
		for slot in GEAR_SLOTS:
			var top = null
			var top_s := -1.0
			for it in pool:
				if it.slot != slot:
					continue
				var s := item_score(it) * (1.35 if pref != "" and it.set == pref else 1.0)
				if s > top_s:
					top_s = s
					top = it
			if top != null:
				choice[slot] = top
		var total := 0.0
		var counts := {}
		for slot in choice:
			total += item_score(choice[slot])
			counts[choice[slot].set] = int(counts.get(choice[slot].set, 0)) + 1
		for sid in counts:
			if counts[sid] >= 2:
				total *= 1.12
			if counts[sid] >= 4:
				total *= 1.2
		if total > best_total:
			best_total = total
			best_choice = choice
	var chosen_ids := {}
	for slot in best_choice:
		chosen_ids[int(best_choice[slot].id)] = true
	gear = best_choice
	gear_bag = pool.filter(func(it): return not chosen_ids.has(int(it.id)))
	changed.emit()


func sell_bag_gear() -> void:
	var total := 0
	for it in gear_bag:
		total += item_value(it)
	if total == 0:
		return
	gear_bag.clear()
	gold += total
	log_msg.emit("Sold spare gear for [color=#f2cf6b]%d gold[/color]." % total)
	changed.emit()


func _valid_item(it) -> bool:
	return typeof(it) == TYPE_DICTIONARY and SETS.has(str(it.get("set", ""))) \
		and GEAR_SLOTS.has(str(it.get("slot", ""))) and typeof(it.get("stats")) == TYPE_DICTIONARY


func _clean_item(it: Dictionary) -> Dictionary:
	return {"id": int(it.get("id", 0)), "set": str(it.set), "slot": str(it.slot),
		"rarity": clampi(int(it.get("rarity", 0)), 0, 3), "ilvl": int(it.get("ilvl", 1)), "stats": it.stats}


# --- Loop ----------------------------------------------------------------------

func activity_key() -> String:
	return "combat:" + combat_zone if active == "combat" else active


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
	var data := {"hero_name": hero_name, "gear": gear, "gear_bag": gear_bag, "next_item_id": next_item_id, "xp": xp, "inventory": inventory, "gold": gold, "active": active,
		"combat_zone": combat_zone, "waves": waves, "trophies": trophies, "event_timer": event_timer if not event_active else EVENT_INTERVAL,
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
	next_item_id = int(data.get("next_item_id", 1))
	var g = data.get("gear", {})
	if typeof(g) == TYPE_DICTIONARY:
		for slot in g:
			if _valid_item(g[slot]) and g[slot].slot == slot:
				gear[slot] = _clean_item(g[slot])
	for it in data.get("gear_bag", []):
		if _valid_item(it):
			gear_bag.append(_clean_item(it))
	active = str(data.get("active", "woodcutting"))
	if not SKILLS.has(active):
		active = "woodcutting"
	var w = data.get("waves", {})
	for k in w:
		waves[k] = maxi(1, int(w[k]))
	if data.has("wave") and not waves.has("crypt"):
		waves["crypt"] = maxi(1, int(data.wave))
	for tr in data.get("trophies", []):
		trophies.append(str(tr))
	combat_zone = str(data.get("combat_zone", "crypt"))
	if not zone_unlocked(combat_zone):
		combat_zone = "crypt"
	event_timer = float(data.get("event_timer", 45.0))
	var away := clampf(Time.get_unix_time_from_system() - float(data.get("time", 0)), 0.0, OFFLINE_CAP)
	if away > 30.0:
		_apply_offline(away)


func _apply_offline(seconds: float) -> void:
	var report := {"seconds": seconds, "lines": []}
	var before := level(active)
	if active == "combat":
		var kills := int(seconds / 6.0)
		var ew := effective_wave(combat_zone)
		var g := kills * (3 + ew)
		var x := kills * (10 + ew * 3)
		gold += g
		xp.combat += x
		report.lines.append("Defeated %d %s in %s" % [kills, zone_info(combat_zone).foes, zone_info(combat_zone).name])
		report.lines.append("+%d gold" % g)
		report.lines.append("+%d Combat XP" % x)
		var found := 0
		for i in mini(kills, 400):
			if found >= 10:
				break
			if not try_gear_drop(combat_zone, ew, false, true).is_empty():
				found += 1
		if found > 0:
			report.lines.append("+%d pieces of %s gear" % [found, SETS[set_for_zone(combat_zone)].name])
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
