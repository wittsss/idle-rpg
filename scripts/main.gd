extends Node
## Root of the game: owns the camera, sun, hero, current zone and UI, and
## swaps zones when the player picks a different activity.

const Hero = preload("res://scripts/hero.gd")
const UI = preload("res://scripts/ui.gd")
const Fx = preload("res://scripts/fx.gd")
const ZONES := {
	"woodcutting": preload("res://scripts/zones/grove.gd"),
	"mining": preload("res://scripts/zones/mine.gd"),
	"fishing": preload("res://scripts/zones/lake.gd"),
	"combat:crypt": preload("res://scripts/zones/crypt.gd"),
	"combat:thornwild": preload("res://scripts/zones/thornwild.gd"),
	"combat:caldera": preload("res://scripts/zones/caldera.gd"),
	"combat:frostveil": preload("res://scripts/zones/frostveil.gd"),
}

var world_env: WorldEnvironment
var sun: DirectionalLight3D
var camera: Camera3D
var hero
var zone
var ui
var current := ""
var t := 0.0
var meteor_cd := 0.5
var cam_pos := Vector3.ZERO

var _shot_path := ""
var _shot_wait := 4.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--zone="):
			var z := a.get_slice("=", 1)
			Game.active = z.get_slice(":", 0)
			if z.contains(":"):
				Game.combat_zone = z.get_slice(":", 1)
		elif a.begins_with("--shot="):
			_shot_path = a.get_slice("=", 1)
		elif a.begins_with("--wave="):
			Game.waves[Game.combat_zone] = int(a.get_slice("=", 1))
		elif a.begins_with("--speed="):
			Engine.time_scale = float(a.get_slice("=", 1))
		elif a.begins_with("--wait="):
			_shot_wait = float(a.get_slice("=", 1))
	var open_sheet := args.has("--hero")
	if args.has("--unlock-all"):
		for zi in Game.COMBAT_ZONES:
			Game.trophies.append(zi.drop)
	if args.has("--event"):
		Game.start_event()

	world_env = WorldEnvironment.new()
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 52.0
	camera.far = 600.0
	add_child(camera)
	hero = Hero.new()
	add_child(hero)

	var layer := CanvasLayer.new()
	add_child(layer)
	ui = UI.new()
	ui.main = self
	layer.add_child(ui)

	Game.changed.connect(_on_changed)
	switch_zone(Game.activity_key())
	for a in args:
		if a.begins_with("--style="):
			var sp: Node = load("res://scenes/debug/style_preview.gd").new()
			sp.set("style", a.get_slice("=", 1))
			sp.set("main", self)
			add_child(sp)
	if open_sheet:
		ui.toggle_hero_sheet()
	if args.has("--levelup"):
		get_tree().create_timer(_shot_wait - 0.5).timeout.connect(func(): Game.level_up.emit(Game.active, Game.level(Game.active)))


func _on_changed() -> void:
	if Game.activity_key() != current:
		switch_zone(Game.activity_key())


func switch_zone(skill: String) -> void:
	current = skill
	if zone:
		zone.queue_free()
	zone = ZONES[skill].new()
	zone.main = self
	add_child(zone)
	zone.build()
	world_env.environment = zone.make_env()
	sun.rotation_degrees = zone.sun_rot
	sun.light_color = zone.sun_color
	sun.light_energy = zone.sun_energy
	hero.down = false
	hero.position = zone.hero_pos
	hero.set_mode(zone.hero_mode)
	var to: Vector3 = zone.target_pos - zone.hero_pos
	hero.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	cam_pos = _cam_target()
	camera.position = cam_pos


func _focus() -> Vector3:
	return zone.hero_pos + zone.focus_offset


func _cam_target() -> Vector3:
	var off: Vector3 = zone.cam_offset.rotated(Vector3.UP, sin(t * 0.07) * 0.14)
	return zone.hero_pos + off


func _process(delta: float) -> void:
	t += delta
	cam_pos = cam_pos.lerp(_cam_target(), clampf(delta * 2.0, 0.0, 1.0))
	camera.position = cam_pos + Vector3(0, sin(t * 0.5) * 0.04, 0)
	camera.look_at(_focus(), Vector3.UP)

	if Game.event_active:
		meteor_cd -= delta
		if meteor_cd <= 0.0:
			meteor_cd = randf_range(0.35, 0.9)
			var p: Vector3 = zone.hero_pos + Vector3(randf_range(-12, 12), 0, randf_range(-16, -3))
			p.y = zone.height(p.x, p.z)
			var z = zone
			Fx.meteor(zone, p, Color(0.55, 0.75, 1.0), func():
				if is_instance_valid(z) and z.has_method("meteor_strike"):
					z.meteor_strike(p))

	if _shot_path != "":
		_shot_wait -= delta
		if _shot_wait <= 0.0:
			var img := get_viewport().get_texture().get_image()
			if _shot_path.ends_with(".png"):
				img.save_png(_shot_path)
			print("TEST trophies=", Game.trophies, " waves=", Game.waves, " unlocked_thornwild=", Game.zone_unlocked("thornwild"))
			print("TEST gear_bag=", Game.gear_bag.size(), " equipped=", Game.gear.size(), " hp=", int(Game.hero_max_hp()), " dmg=", int(Game.hero_damage()))
			_shot_path = ""
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
