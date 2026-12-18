extends RefCounted
## Shared art helpers: hand-painted style materials, chunky low-poly meshes,
## reusable props and environment presets. Everything is built in code so the
## look stays consistent and fully original.

static var _noise_tex: NoiseTexture2D
static var _mats := {}
static var _tex := {}
## Texture kind used by part() when it is given a plain colour; zones set it
## around a block of building code (e.g. "planks" for a dock) and reset it.
static var kind := "paint"


## Hand-painted tileable textures made by tools/gen_textures.py:
## paint, ground, rock, bark, planks, flagstone, foliage, leaves.
static func tex(kind: String) -> Texture2D:
	if not _tex.has(kind):
		_tex[kind] = load("res://assets/textures/%s.png" % kind)
	return _tex[kind]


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
static func mat(c: Color, rough: float = 0.9, glow: float = 0.0, kind: String = "paint") -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f_%s" % [c.to_html(), rough, glow, kind]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex(kind)
	m.uv1_triplanar = true
	var sc := {"paint": 0.45, "rock": 0.28, "bark": 0.6, "planks": 0.35, "flagstone": 0.2, "foliage": 0.5, "ground": 0.25}
	m.uv1_scale = Vector3.ONE * float(sc.get(kind, 0.45))
	m.roughness = rough
	m.metallic_specular = 0.25
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## Material driven by vertex / instance colours (terrain, scattered foliage).
static func vc_mat(k: String = "ground") -> StandardMaterial3D:
	if _mats.has("vc_" + k):
		return _mats["vc_" + k]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex(k)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (0.15 if k == "ground" else 0.3)
	m.roughness = 1.0
	m.metallic_specular = 0.15
	_mats["vc_" + k] = m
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
	mi.material_override = c if c is Material else mat(c, 0.9, 0.0, kind)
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
	var bark := mat(vary(Color(0.5, 0.36, 0.24), 0.04), 1.0, 0.0, "bark")
	part(n, cyl(0.22, 0.42, 2.7, 9), bark, Vector3(0, 1.3, 0), Vector3(0, 0, randf_range(-0.07, 0.07)))
	for i in 4:
		var a := i * TAU / 4.0 + randf() * 0.5
		part(n, cyl(0.05, 0.19, 0.85, 6), bark, Vector3(cos(a) * 0.33, 0.12, sin(a) * 0.33),
			Vector3(sin(a) * 1.15, 0, -cos(a) * 1.15))
	for i in 2:
		var br := randf() * TAU
		part(n, cyl(0.05, 0.13, 1.4, 6), bark, Vector3(cos(br) * 0.35, 2.2 + i * 0.4, sin(br) * 0.35),
			Vector3(sin(br) * 0.85, 0, -cos(br) * 0.85))
	var blobs := []
	for i in 6:
		var o := Vector3(randf_range(-0.95, 0.95), randf_range(2.8, 3.9), randf_range(-0.95, 0.95))
		if i == 0:
			o = Vector3(0, 3.6, 0)
		blobs.append([o, randf_range(1.0, 1.4)])
	canopy(n, blobs, leaf, Vector3(0, 3.3, 0))
	return n


## Leafy crown: dark painted cores wrapped in alpha-cut leaf cards, built as a
## single mesh. Card normals point away from the crown centre so the whole
## canopy shades like one soft volume.
static func canopy(n: Node3D, blobs: Array, leaf: Color, center: Vector3, cards_per: int = 9) -> void:
	for b in blobs:
		part(n, ball(b[1] * 0.82, 10, 7), mat(vary(leaf.darkened(0.25), 0.05), 1.0, 0.0, "foliage"), b[0],
			Vector3(randf(), randf(), randf()), Vector3(1, 0.85, 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blobs:
		var o: Vector3 = b[0]
		var r: float = b[1]
		for k in cards_per:
			var dir := Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)).normalized()
			var p := o + dir * r * randf_range(0.55, 0.85)
			var basis := Basis.from_euler(Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.5, 0.5)))
			var h := r * randf_range(0.7, 0.95)
			var nrm := ((p - center).normalized() + Vector3.UP * 0.4).normalized()
			var col := vary(Color.WHITE, 0.08)
			var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			var vs := []
			for c in corners:
				vs.append(p + basis.x * c.x * h + basis.y * c.y * h)
			for idx in [0, 1, 2, 0, 2, 3]:
				var c: Vector2 = corners[idx]
				st.set_color(col)
				st.set_normal(nrm)
				st.set_uv(Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
				st.add_vertex(vs[idx])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = leaf_mat(leaf)
	n.add_child(mi)


static func leaf_mat(c: Color) -> StandardMaterial3D:
	var key := "leaf_" + c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex("leaves")
	m.albedo_color = c.lightened(0.15)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.roughness = 1.0
	m.metallic_specular = 0.1
	_mats[key] = m
	return m


static func pine(parent: Node, pos: Vector3, s: float, leaf: Color) -> Node3D:
	var n := node(parent, pos)
	n.scale = Vector3.ONE * s
	n.rotation.y = randf() * TAU
	part(n, cyl(0.14, 0.26, 1.6, 7), mat(Color(0.46, 0.33, 0.22), 1.0, 0.0, "bark"), Vector3(0, 0.8, 0))
	for i in 4:
		var r := 1.6 - i * 0.33
		var tier := part(n, cone(r, 1.6, 9), mat(vary(leaf, 0.05), 1.0, 0.0, "foliage"), Vector3(0, 1.6 + i * 0.85, 0),
			Vector3(0, randf() * TAU, 0))
		tier.scale = Vector3(1, 1, 1)
		# drooping lower rim of each tier
		part(n, cyl(r * 0.92, r * 1.04, 0.18, 9), mat(vary(leaf.darkened(0.15), 0.05), 1.0, 0.0, "foliage"),
			Vector3(0, 1.6 + i * 0.85 - 0.75, 0), Vector3(0, randf() * TAU, 0))
	return n


static func rock(parent: Node, pos: Vector3, s: float, c: Color) -> MeshInstance3D:
	var r := part(parent, ball(1.0, 7, 5), mat(vary(c, 0.04), 1.0, 0.0, "rock"), pos,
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
static func scatter(parent: Node, mesh: Mesh, xforms: Array, colors: Array, k: String = "ground") -> MultiMeshInstance3D:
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
	mmi.material_override = vc_mat(k)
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
			# Clockwise seen from above (Godot front faces), so the ground faces up.
			var quad := [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]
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
	# Depth fog that starts well past the hero: distant scenery fades into
	# the zone's haze while the foreground keeps its full painted colour.
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_density = clampf(fog_density * 70.0, 0.25, 0.9)
	e.fog_depth_begin = 18.0
	e.fog_depth_end = 110.0
	e.fog_depth_curve = 1.3
	e.fog_sky_affect = 0.15
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 1.6
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.06
