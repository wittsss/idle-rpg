extends Node3D
## Base class for an activity zone: terrain, lighting, camera framing and the
## hook between the idle timer and the hero's animation.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

var main
var hero_pos := Vector3.ZERO
var hero_mode := "idle"
var target_pos := Vector3(0, 0, -2)
var cam_offset := Vector3(6.2, 3.3, -2.6)
var focus_offset := Vector3(0, 1.4, -1.1)
var sun_color := Color(1.0, 0.9, 0.75)
var sun_energy := 1.4
var sun_rot := Vector3(-45, -40, 0)
var swings := 2
var impact_at := 0.68
var noise := FastNoiseLite.new()
var amp := 1.4
var flat_r := 7.0
var _last := 0.0


func height(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var f := smoothstep(flat_r, flat_r * 2.6, d)
	var hills := pow(maxf(0.0, d - 32.0) / 14.0, 2.0) * 5.0
	return noise.get_noise_2d(x, z) * amp * (0.2 + f) + hills


func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p.x, p.z), p.z)


## Random point on the ground in a ring, avoiding the camera's line of sight.
func ring_point(rmin: float, rmax: float) -> Vector3:
	for i in 20:
		var a := randf() * TAU
		var r := randf_range(rmin, rmax)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if blocks_view(p):
			continue
		return ground(p)
	return ground(Vector3(-rmax, 0, -rmax))


## True if a prop at p would sit between the camera and the hero.
func blocks_view(p: Vector3, margin: float = 3.5) -> bool:
	var a := Vector2(hero_pos.x + cam_offset.x, hero_pos.z + cam_offset.z) * 1.6
	var b := Vector2(hero_pos.x + focus_offset.x, hero_pos.z + focus_offset.z)
	var q := Vector2(p.x, p.z)
	var ab := b - a
	var tt := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return q.distance_to(a + ab * tt) < margin


func grass(count: int, rmin: float, rmax: float, base: Color, alt: Color) -> void:
	var xf := []
	var cols := []
	var m := Art.cone(0.045, 0.3, 3)
	for i in count:
		var a := randf() * TAU
		var r := sqrt(randf()) * (rmax - rmin) + rmin
		var p := ground(Vector3(cos(a) * r, 0, sin(a) * r))
		var s := randf_range(0.6, 1.4)
		var b := Basis(Vector3.UP, randf() * TAU).rotated(Vector3.RIGHT, randf_range(-0.25, 0.25)).scaled(Vector3(s, s * randf_range(0.8, 1.5), s))
		xf.append(Transform3D(b, p + Vector3(0, 0.15 * s, 0)))
		cols.append(base.lerp(alt, randf()))
	Art.scatter(self, m, xf, cols)


func flowers(count: int, rmin: float, rmax: float, palette: Array) -> void:
	var xf := []
	var cols := []
	for i in count:
		var a := randf() * TAU
		var r := randf_range(rmin, rmax)
		var p := ground(Vector3(cos(a) * r, 0, sin(a) * r))
		xf.append(Transform3D(Basis().scaled(Vector3.ONE * randf_range(0.7, 1.3)), p + Vector3(0, 0.12, 0)))
		cols.append(palette[randi() % palette.size()])
	Art.scatter(self, Art.ball(0.07, 6, 3), xf, cols)


func build() -> void:
	pass


func make_env() -> Environment:
	return null


func on_impact() -> void:
	pass


func on_action(_item: String, _amount: int) -> void:
	pass


func _ready() -> void:
	Game.action_done.connect(_on_action_done)


func _on_action_done(skill: String, item: String, amount: int) -> void:
	if skill == Game.active:
		on_action(item, amount)


func _process(_delta: float) -> void:
	if hero_mode == "cast" or main == null:
		return
	var p := fmod(Game.progress * swings, 1.0)
	main.hero.swing = p
	if _last < impact_at and p >= impact_at:
		on_impact()
	_last = p
