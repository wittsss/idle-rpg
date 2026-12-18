extends Node3D
## Debug turntable: godot --path . res://scenes/debug/hero_view.tscn -- --gear --shot=out.png [--yaw=0.6]

const Hero = preload("res://scripts/hero.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.36, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.7)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, -5.6), Vector3(0, 1.0, 0))
	var count := 3
	for i in count:
		var h = Hero.new()
		h.follow_gear = false
		h.mode = ["idle", "cast", "chop"][i]
		h.position = Vector3((i - 1) * 1.35, 0, 0)
		h.rotation.y = [0.0, 0.5, -0.4][i]
		add_child(h)
	var yaw := 0.0
	var shot := ""
	for a in args:
		if a.begins_with("--shot="):
			shot = a.substr(7)
	await get_tree().create_timer(1.5).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(shot)
	get_tree().quit()
