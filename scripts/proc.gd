class_name Proc
## Kodla üretilen modeller: kayalar, kuru ağaçlar, kütükler, balballar.
## Assets.parts() "proc:ad_tohum" yollarını buradan alır.

static var _mats := {}


static func parts(path: String) -> Array:
	var spec := path.substr(5)
	var kind := spec.get_slice("_", 0)
	var sd := int(spec.get_slice("_", 1))
	var mesh: Mesh = null
	match kind:
		"rock": mesh = rock(sd, "")
		"rockm": mesh = rock(sd, "moss")
		"rocks": mesh = rock(sd, "snow")
		"dtree": mesh = dead_tree(sd)
		"stump": mesh = stump(sd)
		"balbal": mesh = balbal(sd)
	if mesh == null:
		return []
	var xf := Transform3D.IDENTITY.scaled(Vector3.ONE * 0.55) if kind == "stump" else Transform3D.IDENTITY
	return [[mesh, xf]]


static func mat(name: String) -> StandardMaterial3D:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/rock_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/rock_nor.jpg")
	m.uv1_triplanar = true
	m.roughness = 0.92
	m.vertex_color_use_as_albedo = true
	match name:
		"rock":
			m.uv1_scale = Vector3(0.7, 0.7, 0.7)
			m.normal_scale = 1.5
		"bark":
			m.uv1_scale = Vector3(1.6, 0.5, 1.6)
			m.normal_scale = 2.0
		"stone":
			m.uv1_scale = Vector3(1.0, 1.0, 1.0)
			m.normal_scale = 1.2
	_mats[name] = m
	return m


## Gürültüyle bozulmuş, yere oturan kaya. Yosunlu ya da karlı olabilir.
static func rock(sd: int, top: String) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 22
	sm.rings = 14
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(verts.size())
	var noise := FastNoiseLite.new()
	noise.seed = 101 + sd * 37
	noise.frequency = 1.1
	noise.fractal_octaves = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7 + 3
	var sx := rng.randf_range(0.8, 1.4)
	var sz := rng.randf_range(0.7, 1.2)
	var sy := rng.randf_range(0.75, 1.15)
	var base := Color("#8a8a8e").lerp(Color("#7a7064"), rng.randf())
	for i in verts.size():
		var n := verts[i].normalized()
		var d := 1.0 + noise.get_noise_3dv(n * 1.6) * 0.42
		# keskin kırık yüzeyler
		d = lerpf(d, snappedf(d, 0.12), 0.35)
		var w := n * d
		w = Vector3(w.x * sx, maxf(w.y, -0.25) * sy, w.z * sz)
		w.y += 0.18 * sy
		verts[i] = w
		var up := clampf(n.y * 1.4 + noise.get_noise_3dv(n * 4.0) * 0.6, 0.0, 1.0)
		var c := base.darkened(0.25 * (1.0 - clampf(n.y + 0.5, 0.0, 1.0)))
		if top == "moss":
			c = c.lerp(Color("#4a6a2a"), smoothstep(0.35, 0.8, up))
		elif top == "snow":
			c = c.lerp(Color("#e8eef4"), smoothstep(0.3, 0.7, up))
		cols[i] = c
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	return _finish(arr, mat("rock"))


static func _finish(arr: Array, m: Material) -> Mesh:
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(tmp, 0)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh


## Halka halka tüp: dal ve gövdeler için.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, col_a: Color, col_b: Color, sides: int = 7) -> void:
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dir: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := dir.cross(Vector3.FORWARD if absf(dir.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(dir).normalized()
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(p + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		var t0 := float(i) / (rings.size() - 1)
		var t1 := float(i + 1) / (rings.size() - 1)
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k2]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][k2]
			for v in [[a, t0], [b, t0], [c, t1], [b, t0], [d, t1], [c, t1]]:
				st.set_color(col_a.lerp(col_b, float(v[1])))
				st.add_vertex(v[0])


static func _branch(st: SurfaceTool, rng: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, radius: float, depth: int) -> void:
	var pts: Array = [start]
	var radii: Array = [radius]
	var p := start
	var d := dir
	var segs := 5
	for i in segs:
		d = (d + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.1, 0.25), rng.randf_range(-0.35, 0.35))).normalized()
		p += d * (length / segs)
		pts.append(p)
		radii.append(radius * (1.0 - float(i + 1) / segs * 0.78))
	_tube(st, pts, radii, Color("#4a3a2e"), Color("#5e4c3c"), 7 if depth < 2 else 5)
	if depth >= 3:
		return
	var n := rng.randi_range(2, 3)
	for b in n:
		var at := rng.randi_range(2, segs)
		var bd: Vector3 = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.6), rng.randf_range(-1, 1)) * 0.9).normalized()
		_branch(st, rng, pts[at], bd, length * rng.randf_range(0.5, 0.7), float(radii[at]) * 0.8, depth + 1)


## Yapraksız, kıvrık dallı kuru ağaç.
static func dead_tree(sd: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + sd * 53
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# kökler
	for r in 5:
		var a := TAU * r / 5 + rng.randf() * 0.5
		var rd := Vector3(cos(a), -0.15, sin(a)).normalized()
		_tube(st, [Vector3(0, 0.35, 0), Vector3(cos(a) * 0.45, 0.1, sin(a) * 0.45), Vector3(cos(a) * 0.9, -0.05, sin(a) * 0.9)], [0.2, 0.11, 0.04], Color("#3e3026"), Color("#4a3a2e"), 6)
	_branch(st, rng, Vector3(0, -0.1, 0), Vector3(rng.randf_range(-0.1, 0.1), 1, rng.randf_range(-0.1, 0.1)).normalized(), rng.randf_range(3.0, 4.0), 0.3, 0)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat("bark"))
	return mesh


## Kesilmiş, kökleri görünen kütük.
static func stump(sd: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + sd * 19
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := rng.randf_range(0.5, 0.9)
	_tube(st, [Vector3(0, 0, 0), Vector3(0, h * 0.5, 0), Vector3(0, h, 0)], [0.55, 0.5, 0.48], Color("#3e3026"), Color("#55443a"), 10)
	# üst kesik yüz
	for k in 10:
		var a := TAU * k / 10
		var b := TAU * (k + 1) / 10
		st.set_color(Color("#a8865a"))
		st.add_vertex(Vector3(0, h, 0))
		st.set_color(Color("#7a5a3a"))
		st.add_vertex(Vector3(cos(a) * 0.48, h, sin(a) * 0.48))
		st.add_vertex(Vector3(cos(b) * 0.48, h, sin(b) * 0.48))
	for r in 4:
		var a := TAU * r / 4 + rng.randf()
		_tube(st, [Vector3(cos(a) * 0.3, 0.3, sin(a) * 0.3), Vector3(cos(a) * 0.8, 0.05, sin(a) * 0.8), Vector3(cos(a) * 1.1, -0.05, sin(a) * 1.1)], [0.22, 0.12, 0.04], Color("#3e3026"), Color("#4a3a2e"), 6)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat("bark"))
	return mesh


## Eski Türk balbalı: yüzü oyulmuş dikili taş.
static func balbal(sd: int) -> Mesh:
	var sm := CylinderMesh.new()
	sm.top_radius = 0.32
	sm.bottom_radius = 0.38
	sm.height = 1.0
	sm.radial_segments = 36
	sm.rings = 48
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(verts.size())
	var noise := FastNoiseLite.new()
	noise.seed = 300 + sd
	noise.frequency = 2.0
	for i in verts.size():
		var v := verts[i]
		var y := v.y + 0.5
		var n := Vector3(v.x, 0, v.z).normalized()
		var r := Vector2(v.x, v.z).length()
		var face := maxf(0.0, n.z)
		r *= 1.0 + noise.get_noise_3dv(v * 3.0) * 0.12
		# baş: üstte yuvarlak
		# yassı taş levha: omuz, boyun girintisi ve düz başlık
		if y > 0.8:
			r *= lerpf(0.82, 0.7, (y - 0.8) / 0.2)
		r *= 1.0 - 0.12 * exp(-pow((y - 0.8) / 0.03, 2.0))
		# yüz: göz, burun, bıyık
		var fx := v.x
		var eyes := exp(-pow((y - 0.7) / 0.04, 2.0)) * (exp(-pow((fx - 0.1) / 0.05, 2.0)) + exp(-pow((fx + 0.1) / 0.05, 2.0)))
		var nose := exp(-pow((y - 0.62) / 0.06, 2.0)) * exp(-pow(fx / 0.04, 2.0))
		var mus := exp(-pow((y - 0.55) / 0.025, 2.0)) * exp(-pow(fx / 0.14, 2.0))
		var arms := exp(-pow((y - 0.38) / 0.05, 2.0)) * exp(-pow(fx / 0.2, 2.0))
		r += face * (-eyes * 0.09 + nose * 0.1 + mus * 0.07 + arms * 0.06)
		verts[i] = Vector3(n.x * r * 1.15, y * 1.8, n.z * r * 0.6)
		cols[i] = Color("#8a8680").darkened(0.5 * eyes * face)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	return _finish(arr, mat("stone"))
