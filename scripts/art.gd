class_name Art
extends RefCounted
## Basit 3D parça yardımcıları. Malzemeler önbelleğe alınır.

static var _mats := {}


static func mat(c: Color, rough: float = 0.85, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, emit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m


static func add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rough: float = 0.85, metal: float = 0.0, emit: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c, rough, metal, emit)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


static func box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rough: float = 0.85, metal: float = 0.0, emit: float = 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, pos, c, rough, metal, emit)


static func ball(parent: Node3D, radius: float, pos: Vector3, c: Color, height: float = -1.0, emit: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0 if height < 0.0 else height
	m.radial_segments = 16
	m.rings = 8
	return add(parent, m, pos, c, 0.8, 0.0, emit)


static func cyl(parent: Node3D, top: float, bottom: float, h: float, pos: Vector3, c: Color, rough: float = 0.85, emit: float = 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 12
	m.rings = 1
	return add(parent, m, pos, c, rough, 0.0, emit)


static func capsule(parent: Node3D, radius: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(h, radius * 2.0)
	m.radial_segments = 12
	m.rings = 4
	return add(parent, m, pos, c)


static func prism(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return add(parent, m, pos, c)


static func label(parent: Node3D, text: String, pos: Vector3, size: int = 40, col: Color = Color("#f3e6c4")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.pixel_size = 0.01
	l.outline_size = 10
	l.modulate = col
	l.no_depth_test = true
	parent.add_child(l)
	return l
