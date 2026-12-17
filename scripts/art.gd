extends RefCounted
## Shared art helpers: hand-painted style materials, chunky low-poly meshes,
## reusable props and environment presets. Everything is built in code so the
## look stays consistent and fully original.

static var _noise_tex: NoiseTexture2D
static var _mats := {}


static func noise_tex() -> NoiseTexture2D:
	if _noise_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.03
		n.fractal_octaves = 4
		var g := Gradient.new()
		g.set_color(0, Color(0.7, 0.68, 0.66))
		g.set_color(1, Color(1, 1, 1))
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = n
		t.color_ramp = g
		_noise_tex = t
	return _noise_tex


## Painted, slightly mottled material (the core of the hand-painted look).
static func mat(c: Color, rough: float = 0.9, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [c.to_html(), rough, glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = noise_tex()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## Material driven by vertex / instance colours (terrain, scattered foliage).
static func vc_mat() -> StandardMaterial3D:
	if _mats.has("vc"):
		return _mats["vc"]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = noise_tex()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	m.roughness = 0.95
	_mats["vc"] = m
	return m


## Unshaded glowing material for magic, fire and sparks (HDR colour -> bloom).
static func glow_mat(c: Color, energy: float = 3.0, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy, c.a)
	m.vertex_color_use_as_albedo = true
	if additive or c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


# --- Mesh primitives -----------------------------------------------------------

static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func cyl(top: float, bottom: float, h: float, seg: int = 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func cone(r: float, h: float, seg: int = 7) -> CylinderMesh:
	return cyl(0.0, r, h, seg)


static func ball(r: float, seg: int = 10, rings: int = 6) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func part(parent: Node, mesh: Mesh, c, pos: Vector3 = Vector3.ZERO,
		rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = c if c is Material else mat(c)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func node(parent: Node, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


static func vary(c: Color, amt: float = 0.06) -> Color:
	var d := randf_range(-amt, amt)
	return Color(clampf(c.r + d, 0, 1), clampf(c.g + d, 0, 1), clampf(c.b + d * 0.6, 0, 1), c.a)


# --- Props -------------------------------------------------------------------

## Broad, chunky deciduous tree with a big blobby canopy.
static func tree(parent: Node, pos: Vector3, s: float, leaf: Color) -> Node3D:
	var n := node(parent, pos)
	n.scale = Vector3.ONE * s
	n.rotation.y = randf() * TAU
	var bark := vary(Color(0.42, 0.28, 0.17), 0.04)
	part(n, cyl(0.22, 0.4, 2.7, 7), bark, Vector3(0, 1.3, 0), Vector3(0, 0, randf_range(-0.07, 0.07)))
	for i in 4:
		var a := i * TAU / 4.0 + randf() * 0.5
		part(n, cyl(0.05, 0.17, 0.8, 5), bark, Vector3(cos(a) * 0.33, 0.12, sin(a) * 0.33),
			Vector3(sin(a) * 1.15, 0, -cos(a) * 1.15))
	var br := randf() * TAU
	part(n, cyl(0.06, 0.13, 1.3, 5), bark, Vector3(cos(br) * 0.35, 2.3, sin(br) * 0.35),
		Vector3(sin(br) * 0.8, 0, -cos(br) * 0.8))
	for i in 6:
		var o := Vector3(randf_range(-0.95, 0.95), randf_range(2.8, 3.9), randf_range(-0.95, 0.95))
		if i == 0:
			o = Vector3(0, 3.6, 0)
		var r := randf_range(1.0, 1.4)
		part(n, ball(r, 9, 6), vary(leaf, 0.07), o, Vector3(randf(), randf(), randf()), Vector3(1, 0.82, 1))
	return n


static func pine(parent: Node, pos: Vector3, s: float, leaf: Color) -> Node3D:
	var n := node(parent, pos)
	n.scale = Vector3.ONE * s
	part(n, cyl(0.14, 0.24, 1.6, 6), Color(0.36, 0.24, 0.15), Vector3(0, 0.8, 0))
	for i in 4:
		var r := 1.6 - i * 0.33
		part(n, cone(r, 1.6, 7), vary(leaf, 0.05), Vector3(0, 1.6 + i * 0.85, 0), Vector3(0, randf() * TAU, 0))
	return n


static func rock(parent: Node, pos: Vector3, s: float, c: Color) -> MeshInstance3D:
	var r := part(parent, ball(1.0, 6, 4), vary(c, 0.04), pos,
		Vector3(randf() * 0.5, randf() * TAU, randf() * 0.5),
		Vector3(s * randf_range(0.85, 1.3), s * randf_range(0.55, 0.9), s * randf_range(0.85, 1.3)))
	r.position.y -= s * 0.15
	return r


static func mushroom(parent: Node, pos: Vector3, s: float) -> void:
	var n := node(parent, pos)
	n.scale = Vector3.ONE * s
	part(n, cyl(0.07, 0.1, 0.3, 6), Color(0.92, 0.88, 0.78), Vector3(0, 0.15, 0))
	part(n, ball(0.22, 8, 4), Color(0.82, 0.2, 0.15), Vector3(0, 0.32, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	for i in 4:
		var a := randf() * TAU
		part(n, ball(0.035, 5, 3), Color(1, 0.96, 0.88), Vector3(cos(a) * 0.13, 0.4, sin(a) * 0.13))


## Many small copies of one mesh in a single draw call.
static func scatter(parent: Node, mesh: Mesh, xforms: Array, colors: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = vc_mat()
	parent.add_child(mmi)
	return mmi


## Vertex-coloured terrain built from a zone's height function.
static func terrain(zone: Node3D, size: float, res: int, col_fn: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / res
	var half := size * 0.5
	var pts := []
	for i in res + 1:
		var row := []
		for j in res + 1:
			var x := -half + i * step
			var z := -half + j * step
			row.append(Vector3(x, zone.height(x, z), z))
		pts.append(row)
	var cols := []
	for i in res + 1:
		var row := []
		for j in res + 1:
			row.append(col_fn.call(pts[i][j]))
		cols.append(row)
	for i in res:
		for j in res:
			var quad := [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]
			for q in quad:
				st.set_color(cols[q[0]][q[1]])
				st.add_vertex(pts[q[0]][q[1]])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = vc_mat()
	return mi


# --- Environments --------------------------------------------------------------

static func env(top: Color, horizon: Color, ground: Color, fog: Color, fog_density: float,
		ambient: float) -> Environment:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_bottom_color = ground
	sky_mat.ground_horizon_color = horizon
	sky_mat.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = ambient
	_common(e, fog, fog_density)
	return e


static func _common(e: Environment, fog: Color, fog_density: float) -> void:
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	e.fog_light_color = fog
	e.fog_density = fog_density
	e.fog_sky_affect = 0.15
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 1.6
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.06
