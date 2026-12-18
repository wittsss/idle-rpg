extends Node
## Art-style mockups: run the game with --style=NAME to re-skin everything.
##   painted   the current look (no changes)
##   toon      cel shading with ink outlines
##   lowpoly   clean flat colours, no texture noise
##   storybook watercolour wash, ink edges, paper grain
##   grim      desaturated, contrasty dark fantasy
##   retro     chunky pixels with dithered colour (late-90s 3D)

var style := "painted"
var main: Node
var _avg := {}


func _ready() -> void:
	if style == "painted":
		return
	get_tree().node_added.connect(func(n: Node): if n is GeometryInstance3D: _style_node.call_deferred(n))
	await get_tree().process_frame
	await get_tree().process_frame
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		_style_node(n)
	_style_env()
	_overlay()


func _avg_color(t: Texture2D) -> Color:
	if _avg.has(t):
		return _avg[t]
	var img := t.get_image()
	var c := Color(0.7, 0.7, 0.7)
	if img:
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		c = img.get_pixel(0, 0)
	_avg[t] = c
	return c


func _restyle(m: BaseMaterial3D, big: bool, sz: float) -> BaseMaterial3D:
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return m
	var cards := m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if cards and style in ["toon", "lowpoly", "storybook"]:
		var c := m.duplicate() as BaseMaterial3D
		c.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON if style == "toon" else c.diffuse_mode
		return c
	var n := m.duplicate() as BaseMaterial3D
	match style:
		"toon":
			n.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			n.specular_mode = BaseMaterial3D.SPECULAR_TOON
			n.roughness = 0.9
			if n.albedo_texture and not n.uv1_triplanar:
				pass
			elif n.albedo_texture:
				n.albedo_texture = null  # flat fills read better with toon bands
			n.albedo_color = n.albedo_color * Color(1.12, 1.12, 1.12)
			if not big:
				var o := StandardMaterial3D.new()
				o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				o.cull_mode = BaseMaterial3D.CULL_FRONT
				o.grow = true
				o.grow_amount = clampf(sz * 0.012, 0.018, 0.06)
				o.albedo_color = Color(0.06, 0.04, 0.05)
				n.next_pass = o
		"lowpoly":
			if n.albedo_texture:
				if not n.uv1_triplanar:
					n.albedo_color = n.albedo_color * _avg_color(n.albedo_texture) * Color(1.35, 1.35, 1.35)
				n.albedo_texture = null
			n.roughness = 1.0
			n.metallic = 0.0
			n.metallic_specular = 0.1
		"retro":
			n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			n.uv1_scale = n.uv1_scale * 0.5
			n.metallic_specular = 0.2
		"grim":
			n.roughness = minf(n.roughness, 0.75)
		"storybook":
			n.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			n.metallic_specular = 0.05
			n.roughness = 1.0
	return n


func _style_node(g: GeometryInstance3D) -> void:
	if not is_instance_valid(g) or g.has_meta("styled") or g is CPUParticles3D or g is GPUParticles3D:
		return
	g.set_meta("styled", true)
	var big := g.get_aabb().size.length() > 25.0 or g is MultiMeshInstance3D
	if OS.get_cmdline_user_args().has("--style-debug"):
		print("STYLE ", g.name, " big=", big, " ov=", g.material_override, " aabb=", g.get_aabb().size)
	_style_override(g, big)
	if false:
		g.material_override = _restyle(g.material_override, big, g.get_aabb().size.length())
	elif g is MeshInstance3D and g.mesh:
		var mi := g as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D:
				mi.set_surface_override_material(i, _restyle(m, big, g.get_aabb().size.length()))


var _made := {}
var _rescan := 0.0


func _style_override(g: GeometryInstance3D, big: bool) -> void:
	var m := g.material_override
	if m is BaseMaterial3D and not _made.has(m):
		var n := _restyle(m, big, g.get_aabb().size.length())
		_made[n] = true
		g.material_override = n


func _process(delta: float) -> void:
	_rescan += delta
	if style == "painted" or _rescan < 0.5:
		return
	_rescan = 0.0
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if n.has_meta("styled"):
			_style_override(n, n.get_aabb().size.length() > 25.0)


func _style_env() -> void:
	var we: WorldEnvironment = main.world_env
	var e: Environment = we.environment
	if e == null:
		return
	e = e.duplicate()
	we.environment = e
	match style:
		"toon":
			e.adjustment_saturation = 1.35
			e.ssao_intensity = 0.6
			e.ambient_light_energy *= 1.15
		"lowpoly":
			e.adjustment_saturation = 1.1
			e.ssao_intensity = 2.2
			e.ambient_light_energy *= 1.2
		"grim":
			e.adjustment_saturation = 0.55
			e.adjustment_contrast = 1.28
			e.adjustment_brightness = 0.82
			e.ambient_light_energy *= 0.55
			e.fog_light_color = Color(0.35, 0.38, 0.42)
			e.fog_density = 0.85
			e.fog_depth_begin = 8.0
			e.fog_depth_end = 70.0
			main.sun.light_color = Color(0.85, 0.88, 1.0)
			main.sun.light_energy *= 0.8
		"storybook":
			e.adjustment_saturation = 0.95
			e.adjustment_brightness = 1.08
			e.ssao_intensity = 0.8
			e.ambient_light_energy *= 1.25
		"retro":
			e.ssao_enabled = false
			e.glow_intensity = 0.5
			e.adjustment_saturation = 1.2


const POST := {
	"storybook": """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 wob = (vec2(vn(SCREEN_UV * 90.0), vn(SCREEN_UV * 90.0 + 7.0)) - 0.5) * px * 5.0;
	vec2 uv = SCREEN_UV + wob;
	vec3 c = vec3(0.0);
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++)
		c += texture(screen, uv + vec2(float(i), float(j)) * px * 1.6).rgb;
	c /= 25.0;
	c = floor(c * 7.0 + 0.5) / 7.0 * 0.55 + c * 0.45;
	float gx = lum(texture(screen, uv + vec2(px.x * 1.5, 0)).rgb) - lum(texture(screen, uv - vec2(px.x * 1.5, 0)).rgb);
	float gy = lum(texture(screen, uv + vec2(0, px.y * 1.5)).rgb) - lum(texture(screen, uv - vec2(0, px.y * 1.5)).rgb);
	float edge = smoothstep(0.08, 0.3, length(vec2(gx, gy)));
	c = mix(c, c * vec3(0.35, 0.28, 0.25), edge * 0.85);
	float paper = vn(SCREEN_UV / px / 3.0) * 0.5 + vn(SCREEN_UV / px / 11.0) * 0.5;
	c *= mix(0.88, 1.04, paper);
	c = mix(c, vec3(0.96, 0.9, 0.78), 0.12);
	COLOR = vec4(c, 1.0);
}""",
	"retro": """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
const float PIX = 4.0;
void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / PIX);
	vec2 uv = (cell * PIX + PIX * 0.5) * SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen, uv).rgb;
	int bx = int(mod(cell.x, 4.0));
	int by = int(mod(cell.y, 4.0));
	float bayer[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
	float d = (bayer[by * 4 + bx] / 16.0 - 0.5) / 12.0;
	c = floor((c + d) * 12.0 + 0.5) / 12.0;
	COLOR = vec4(c, 1.0);
}""",
	"grim": """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec2 d = SCREEN_UV - 0.5;
	float v = smoothstep(0.85, 0.25, length(d * vec2(1.25, 1.0)));
	c *= mix(0.45, 1.0, v);
	c = mix(c, c * vec3(0.92, 0.97, 1.08), 0.6);
	COLOR = vec4(c, 1.0);
}""",
}


func _overlay() -> void:
	if not POST.has(style):
		return
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = POST[style]
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	layer.add_child(r)
