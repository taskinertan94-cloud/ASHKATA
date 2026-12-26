class_name World
extends RefCounted
## Bölgeleri kurar: Ötüken köyü, Altay Ormanı (Sv 1-10), Kurt İni zindanı.

const GROUND_SHADER := """
shader_type spatial;
uniform vec3 c1 = vec3(0.18, 0.26, 0.11);
uniform vec3 c2 = vec3(0.30, 0.36, 0.15);
uniform vec3 path_col = vec3(0.36, 0.28, 0.18);
uniform float path_on = 1.0;
uniform float cobble = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = wp.xz;
	float v = n(p * 0.12) * 0.55 + n(p * 0.7) * 0.3 + n(p * 4.0) * 0.15;
	vec3 col = mix(c1, c2, v);
	float path = path_on * (1.0 - smoothstep(1.6, 2.8, abs(p.x + sin(p.y * 0.12) * 4.0)));
	col = mix(col, path_col * (0.75 + 0.45 * n(p * 2.5)), path);
	if (cobble > 0.5) {
		vec2 g = p * 1.15; g.x += floor(g.y) * 0.5;
		vec2 c = floor(g); vec2 f = fract(g);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float stone = smoothstep(0.03, 0.1, e);
		col = mix(vec3(0.16, 0.14, 0.12), c1 * (0.75 + 0.45 * h(c)) * (0.9 + 0.2 * v), stone);
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""

static var _shader: Shader


static func ground(root: Node3D, size: Vector2, pos: Vector3, c1: Color, c2: Color, path_on: float, cobble: float = 0.0) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GROUND_SHADER
	var m := PlaneMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	sm.set_shader_parameter("c1", Vector3(c1.r, c1.g, c1.b))
	sm.set_shader_parameter("c2", Vector3(c2.r, c2.g, c2.b))
	sm.set_shader_parameter("path_on", path_on)
	sm.set_shader_parameter("cobble", cobble)
	mi.material_override = sm
	root.add_child(mi)


static func multimesh(root: Node3D, mesh: Mesh, xforms: Array, colors: Array, rough: float = 0.9) -> void:
	if xforms.is_empty():
		return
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
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mmi.material_override = mat
	root.add_child(mmi)


## Ağaç, taş ve çimen serpiştirir. style: mix, sparse, dead, cactus, snow, pillar, shadow.
static func scatter_nature(root: Node3D, rng: RandomNumberGenerator, area: Rect2, trees: int, avoid: Callable, circles: Array, grass_tint: Color, style: String = "mix") -> void:
	var trunk_x: Array = []
	var trunk_c: Array = []
	var cone_x: Array = []
	var cone_c: Array = []
	var leaf_x: Array = []
	var leaf_c: Array = []
	var stick_x: Array = []
	var stick_c: Array = []
	var pine_a := Color("#1f3d24")
	var pine_b := Color("#2f5a2c")
	var leaf_a := Color("#3d6a2a")
	var leaf_b := Color("#6e8a2e")
	var bark := Color("#4a3322")
	var pine_ratio := 0.65
	match style:
		"sparse":
			trees = int(trees * 0.35)
			leaf_a = Color("#7a7a2a")
			leaf_b = Color("#a8902e")
			pine_ratio = 0.25
		"snow":
			pine_a = Color("#2a4a3a")
			pine_b = Color("#e8eef2")
			pine_ratio = 1.0
		"shadow":
			pine_a = Color("#2a1a3e")
			pine_b = Color("#4a2a6a")
			leaf_a = Color("#3a2050")
			leaf_b = Color("#6a3a8a")
			bark = Color("#1a1420")
	var placed := 0
	var tries := 0
	while placed < trees and tries < trees * 8:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if avoid.call(p):
			continue
		placed += 1
		var s := rng.randf_range(0.8, 1.4)
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var base := Vector3(p.x, 0, p.y)
		var shade := rng.randf()
		circles.append(Vector3(p.x, p.y, 0.55 * s))
		match style:
			"dead":
				trunk_x.append(Transform3D(yaw.scaled(Vector3(s * 0.8, s * 1.4, s * 0.8)), base + Vector3(0, 1.4 * s, 0)))
				trunk_c.append(Color("#3a3430").lerp(Color("#5a5048"), shade))
				for k in 3:
					var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.1))
					stick_x.append(Transform3D(b.scaled(Vector3(0.12, 1.3, 0.12) * s), base + Vector3(0, (1.6 + k * 0.5) * s, 0) + b.y * 0.6 * s))
					stick_c.append(Color("#3a3430"))
			"cactus":
				trunk_x.append(Transform3D(yaw.scaled(Vector3(s * 1.6, s * 1.2, s * 1.6)), base + Vector3(0, 1.2 * s, 0)))
				trunk_c.append(Color("#3f7a3a").lerp(Color("#5a8a3a"), shade))
				for side in [-1, 1]:
					stick_x.append(Transform3D(yaw.scaled(Vector3(0.22, 0.8, 0.22) * s), base + yaw.x * 0.5 * s * side + Vector3(0, 1.6 * s, 0)))
					stick_c.append(Color("#4a8a3a"))
			"pillar":
				var hgt := rng.randf_range(0.6, 2.0)
				trunk_x.append(Transform3D(yaw.scaled(Vector3(2.2, hgt * 1.5, 2.2) * s), base + Vector3(0, hgt * 1.5 * s, 0)))
				trunk_c.append(Color("#d8d2c4").lerp(Color("#b8b2a4"), shade))
			_:
				trunk_x.append(Transform3D(yaw.scaled(Vector3(s, s, s)), base + Vector3(0, 1.0 * s, 0)))
				trunk_c.append(bark.lerp(bark.darkened(0.35), rng.randf()))
				if rng.randf() < pine_ratio:
					for k in 3:
						var w := (1.7 - k * 0.42) * s
						cone_x.append(Transform3D(yaw.scaled(Vector3(w, 1.5 * s, w)), base + Vector3(0, (2.1 + k * 1.05) * s, 0)))
						cone_c.append(pine_a.lerp(pine_b, shade * 0.5 + (0.5 if style == "snow" and k == 2 else 0.0)))
				else:
					for k in 4:
						var off := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0, 0.9), rng.randf_range(-0.7, 0.7)) * s
						var r := rng.randf_range(0.9, 1.3) * s
						leaf_x.append(Transform3D(yaw.scaled(Vector3(r, r * 0.85, r)), base + Vector3(0, 2.6 * s, 0) + off))
						leaf_c.append(leaf_a.lerp(leaf_b, shade * 0.7 + k * 0.05))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.26
	trunk.height = 2.0
	trunk.radial_segments = 7
	multimesh(root, trunk, trunk_x, trunk_c)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 8
	multimesh(root, cone, cone_x, cone_c)
	var leaf := SphereMesh.new()
	leaf.radius = 1.0
	leaf.height = 2.0
	leaf.radial_segments = 8
	leaf.rings = 5
	multimesh(root, leaf, leaf_x, leaf_c)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.3
	stick.bottom_radius = 0.5
	stick.height = 1.0
	stick.radial_segments = 6
	multimesh(root, stick, stick_x, stick_c)
	var rock_x: Array = []
	var rock_c: Array = []
	var rock_a := Color("#6c6a66") if style != "cactus" else Color("#8a4a2a")
	for i in int(trees * 0.5) + 60:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if avoid.call(p):
			continue
		var sz := Vector3(rng.randf_range(0.3, 1.2), rng.randf_range(0.25, 0.7), rng.randf_range(0.3, 1.1))
		rock_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(sz), Vector3(p.x, sz.y * 0.35, p.y)))
		rock_c.append(rock_a.lerp(rock_a.lightened(0.25), rng.randf()))
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 1.4
	rock.radial_segments = 6
	rock.rings = 3
	multimesh(root, rock, rock_x, rock_c)
	var grass_x: Array = []
	var grass_c: Array = []
	for i in 4000:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if avoid.call(p):
			continue
		var g := rng.randf_range(0.6, 1.2)
		grass_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(g, g, g)), Vector3(p.x, 0.15 * g, p.y)))
		grass_c.append(grass_tint.lerp(grass_tint.lightened(0.3), rng.randf() * 0.6))
	var blade := PrismMesh.new()
	blade.size = Vector3(0.35, 0.3, 0.05)
	multimesh(root, blade, grass_x, grass_c)


static func lights(root: Node3D, positions: Array, col: Color = Color("#ffab50"), energy: float = 1.6, reach: float = 7.0) -> void:
	for p in positions:
		Art.cyl(root, 0.06, 0.08, 1.6, p + Vector3(0, 0.8, 0), Color("#3b2a1d"))
		Art.ball(root, 0.13, p + Vector3(0, 1.7, 0), col, -1.0, 3.0)
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 1.9, 0)
		l.light_color = col
		l.light_energy = energy
		l.omni_range = reach
		root.add_child(l)


static func house(root: Node3D, pos: Vector3, yaw: float, wall: Color, roof: Color) -> void:
	var h := Art.pivot(root, pos)
	h.rotation.y = yaw
	Art.box(h, Vector3(4.6, 0.4, 4.0), Vector3(0, 0.2, 0), Color("#5c5650"))
	Art.box(h, Vector3(4.2, 2.6, 3.6), Vector3(0, 1.7, 0), wall)
	for x in [-2.0, 2.0]:
		for z in [-1.7, 1.7]:
			Art.box(h, Vector3(0.22, 2.7, 0.22), Vector3(x, 1.75, z), Color("#4a3322"))
	Art.prism(h, Vector3(4.9, 1.7, 4.3), Vector3(0, 3.85, 0), roof)
	Art.box(h, Vector3(0.95, 1.7, 0.08), Vector3(0, 1.25, 1.82), Color("#3a2618"))
	for x in [-1.3, 1.3]:
		Art.box(h, Vector3(0.6, 0.55, 0.08), Vector3(x, 2.1, 1.82), Color("#f0b860"), 0.6, 0.0, 0.9)
	Art.box(h, Vector3(0.5, 1.2, 0.5), Vector3(1.4, 4.2, -0.6), Color("#5a524b"))


# ---------------- ÖTÜKEN (köy) ----------------

static func build_town(root: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var circles: Array = []
	ground(root, Vector2(140, 140), Vector3(0, -0.02, 0), Color("#2a3a1d"), Color("#3c4b22"), 0.0)
	ground(root, Vector2(38, 34), Vector3(0, 0.0, 0), Color("#7a7368"), Color("#8c8579"), 0.0, 1.0)
	# Çeşme
	Art.cyl(root, 2.4, 2.6, 0.6, Vector3(0, 0.3, 0), Color("#8a8580"))
	Art.cyl(root, 2.1, 2.1, 0.05, Vector3(0, 0.58, 0), Color("#3f86b5"), 0.1, 0.4)
	Art.cyl(root, 0.35, 0.45, 1.8, Vector3(0, 1.2, 0), Color("#9c968e"))
	Art.ball(root, 0.5, Vector3(0, 2.2, 0), Color("#5aa6d8"), 0.5, 0.6)
	circles.append(Vector3(0, 0, 2.8))
	# Demirci
	var smith := Vector3(-10, 0, -3)
	Art.box(root, Vector3(4.6, 0.2, 3.6), smith + Vector3(0, 0.1, -0.6), Color("#5b524a"))
	for x in [-2.1, 2.1]:
		Art.box(root, Vector3(0.25, 3.0, 0.25), smith + Vector3(x, 1.5, 1.0), Color("#4a3322"))
		Art.box(root, Vector3(0.25, 3.0, 0.25), smith + Vector3(x, 1.5, -2.2), Color("#4a3322"))
	Art.prism(root, Vector3(5.0, 1.2, 3.8), smith + Vector3(0, 3.6, -0.6), Color("#5a2e22"))
	Art.box(root, Vector3(1.6, 1.0, 1.2), smith + Vector3(-1.2, 0.5, -1.6), Color("#55504c"))
	Art.box(root, Vector3(1.1, 0.25, 0.8), smith + Vector3(-1.2, 1.05, -1.6), Color("#ff7a26"), 0.5, 0.0, 3.0)
	Art.box(root, Vector3(0.9, 0.35, 0.4), smith + Vector3(1.0, 0.85, 0.2), Color("#3a3b40"), 0.3, 0.9)
	Art.box(root, Vector3(0.4, 0.6, 0.3), smith + Vector3(1.0, 0.35, 0.2), Color("#2c2620"))
	var forge := OmniLight3D.new()
	forge.position = smith + Vector3(-1.2, 1.6, -1.2)
	forge.light_color = Color("#ff8a3a")
	forge.light_energy = 2.2
	forge.omni_range = 6.0
	root.add_child(forge)
	circles.append(Vector3(smith.x, smith.z - 0.8, 2.3))
	# Tüccar / iksirci
	var shop := Vector3(10, 0, -3)
	Art.box(root, Vector3(3.6, 0.9, 1.3), shop + Vector3(0, 0.45, 0), Color("#6b4528"))
	for x in [-1.7, 1.7]:
		Art.box(root, Vector3(0.18, 2.6, 0.18), shop + Vector3(x, 1.3, -0.5), Color("#4a3322"))
	var canopy := Art.box(root, Vector3(4.0, 0.12, 2.2), shop + Vector3(0, 2.6, 0.1), Color("#a23a3a"))
	canopy.rotation.x = 0.2
	var bottle_cols := [Color("#e0455a"), Color("#4fa3e0"), Color("#71d05a"), Color("#e0b84f")]
	for i in 8:
		Art.cyl(root, 0.07, 0.11, 0.3, shop + Vector3(-1.4 + i * 0.4, 1.05, 0.1), bottle_cols[i % 4], 0.2, 0.8)
	circles.append(Vector3(shop.x, shop.z, 2.0))
	# Hayvan terbiyecisi
	var pet := Vector3(-10, 0, 8)
	for i in 10:
		var a := i * TAU / 10.0
		Art.box(root, Vector3(0.15, 0.8, 0.15), pet + Vector3(cos(a) * 2.2, 0.4, sin(a) * 2.2), Color("#5c4128"))
	var fox := Art.pivot(root, pet + Vector3(0.6, 0, 0.4))
	Models.fox(fox)
	fox.rotation.y = 2.4
	circles.append(Vector3(pet.x, pet.z, 2.4))
	# Görev veren
	var elder := Vector3(10, 0, 8)
	Art.cyl(root, 1.6, 1.8, 0.25, elder + Vector3(0, 0.12, 0), Color("#6d665d"))
	Art.ball(root, 0.45, elder + Vector3(-1.3, 0.3, -0.8), Color("#e0b84f"), 0.4, 1.0)
	# NPC'ler
	var npcs := [
		{"name": "Demirci", "pos": smith + Vector3(0, 0, 1.8), "act": "smith", "cloth": Color("#5b3b26")},
		{"name": "Tüccar", "pos": shop + Vector3(0, 0, -1.4), "act": "shop", "cloth": Color("#2f5a7a")},
		{"name": "Terbiyeci", "pos": pet + Vector3(2.8, 0, 0), "act": "pet", "cloth": Color("#4f6a2c")},
		{"name": "Yaşlı Kam", "pos": elder, "act": "quest", "cloth": Color("#6a2f6a")},
	]
	for n in npcs:
		var body := Art.pivot(root, n.pos)
		Models.humanoid(body, n.cloth, Color("#c99470"), Color("#c9a043"), false)
		body.rotation.y = atan2(-n.pos.x, -n.pos.z)
		Art.label(root, n.name, n.pos + Vector3(0, 2.5, 0), 44, Color("#ffe08a"))
		circles.append(Vector3(n.pos.x, n.pos.z, 0.6))
	# Kapı
	var gate := Vector3(0, 0, -17)
	for x in [-2.6, 2.6]:
		Art.box(root, Vector3(0.9, 4.2, 0.9), gate + Vector3(x, 2.1, 0), Color("#6d665d"))
	Art.box(root, Vector3(6.4, 0.8, 1.1), gate + Vector3(0, 4.4, 0), Color("#5a3a26"))
	Art.label(root, "Harita  •  Bölgeler", gate + Vector3(0, 5.6, 0), 46)
	npcs.append({"name": "Harita", "pos": gate + Vector3(0, 0, 1.5), "act": "map"})
	circles.append(Vector3(-2.6, -17, 0.7))
	circles.append(Vector3(2.6, -17, 0.7))
	# Çit
	for i in range(-19, 20):
		for side in [-1, 1]:
			if side == 1 or absi(i) > 3:
				Art.box(root, Vector3(0.35, 1.6, 0.35), Vector3(i, 0.8, 17.5 * side), Color("#4f3a26"))
			Art.box(root, Vector3(0.35, 1.6, 0.35), Vector3(19.5 * side, 0.8, i * 0.9), Color("#4f3a26"))
	# Evler
	var roofs := [Color("#6b2f25"), Color("#3f4f6b"), Color("#5e5230")]
	var spots := [[-16, -12, 1.57], [-16, 1, 1.57], [-16, 13, 1.57], [16, -12, -1.57], [16, 1, -1.57], [16, 13, -1.57], [-6, 14, 3.14], [6, 14, 3.14], [-10, -14, 0.0], [10, -14, 0.0]]
	for i in spots.size():
		var s: Array = spots[i]
		house(root, Vector3(s[0], 0, s[1]), s[2], Color("#c9b896").darkened(rng.randf() * 0.2), roofs[i % 3])
		circles.append(Vector3(s[0], s[1], 2.8))
	lights(root, [Vector3(-3.5, 0, -15.5), Vector3(3.5, 0, -15.5), Vector3(-5, 0, 3), Vector3(5, 0, 3)])
	scatter_nature(root, rng, Rect2(-60, -60, 120, 120), 140, func(p: Vector2) -> bool: return absf(p.x) < 23 and absf(p.y) < 21, [], Color("#3d5a26"))
	return {
		"title": "ÖTÜKEN  •  Güvenli bölge",
		"bounds": Rect2(-19, -18, 38, 35),
		"circles": circles,
		"rects": [],
		"spawn": Vector3(0, 0, 5),
		"spawns": {"field": Vector3(0, 0, -14.5)},
		"npcs": npcs,
		"camps": [],
		"difficulty": 1.0,
		"safe": true,
		"env": {"bg": Color("#7fa6bf"), "amb": Color("#b7c4cf"), "amb_e": 0.55, "sun": Color("#ffe6c0"), "sun_e": 1.15},
	}


# ---------------- BÖLGELER (Sv 1-99) ----------------
# mobs: [ad, model, renk, boy]; son ikisi: elit ve boss.

const REGIONS := [
	{"name": "Altay Ormanı", "lv": [1, 10], "g1": "#22321a", "g2": "#3a4a20", "grass": "#3f5a26", "water": "#2f6f8f", "style": "mix",
		"env": ["#6f93a6", "#a9bdb0", 0.5, "#ffe2b8", 1.1], "dungeon": "Kurt İni",
		"mobs": [["Kurt", "wolf", "#7f7a73", 1.0], ["Yaban Domuzu", "boar", "#6b4a33", 1.05], ["Eşkıya", "bandit", "#6b5137", 1.0], ["Ayı", "bear", "#4a3324", 1.6]],
		"elite": ["Kara Kurt", "wolf", "#2c2a2e", 1.15], "boss": ["Ulu Kurt", "wolf", "#1d1b20", 2.6]},
	{"name": "Kuzey Bozkırı", "lv": [10, 20], "g1": "#6b6a34", "g2": "#8a8040", "grass": "#a59a4a", "water": "#3f7f8f", "style": "sparse",
		"env": ["#a8c4d8", "#d8d0b0", 0.55, "#fff0c8", 1.2], "dungeon": "Yağmacı Kampı",
		"mobs": [["Bozkır Kurdu", "wolf", "#a08a5a", 1.05], ["Yağmacı", "bandit", "#7a5a3a", 1.0], ["Yaban Boğası", "boar", "#4a3020", 1.4]],
		"elite": ["Yağmacı Başı", "bandit", "#5a2a1a", 1.2], "boss": ["Kara Han", "bandit", "#2a1a14", 2.2]},
	{"name": "Kara Bataklık", "lv": [20, 30], "g1": "#1f2a1c", "g2": "#2e3a22", "grass": "#3a4a2a", "water": "#2d4a2a", "style": "dead",
		"env": ["#4a5a4a", "#8a9a80", 0.45, "#c8d8a8", 0.8], "dungeon": "Albastı İni",
		"mobs": [["Batak Sürüngeni", "boar", "#3e5a2a", 1.1], ["Zehirli Örümcek", "spider", "#2a2230", 1.2], ["Batak Cini", "demon", "#4a7a3a", 1.0]],
		"elite": ["Kara Cin", "demon", "#2a4a22", 1.2], "boss": ["Albastı", "demon", "#2e5a2a", 2.4]},
	{"name": "Kızıl Kanyon", "lv": [30, 40], "g1": "#6e4430", "g2": "#86573a", "grass": "#a8783a", "water": "", "style": "cactus",
		"env": ["#d8a878", "#e8c8a0", 0.55, "#ffd8a0", 1.3], "dungeon": "Kızıl Mağara",
		"mobs": [["Çöl Akrebi", "spider", "#a8642a", 1.2], ["Kum Haydudu", "bandit", "#a8885a", 1.0], ["Taş Golem", "golem", "#8a7060", 1.3]],
		"elite": ["Kum Bekçisi", "golem", "#a8885a", 1.4], "boss": ["Kızıl Golem", "golem", "#a0402a", 2.6]},
	{"name": "Buzul Dağları", "lv": [40, 50], "g1": "#8e9ca6", "g2": "#b4c0c8", "grass": "#c8d4dc", "water": "#9fc4d8", "style": "snow",
		"env": ["#b8d0e0", "#c0cede", 0.5, "#f0f4ff", 0.95], "dungeon": "Buz Mağarası",
		"mobs": [["Kar Kurdu", "wolf", "#e8eef2", 1.1], ["Buz Ayısı", "bear", "#dfe8ee", 1.6], ["Yeti", "golem", "#f0f4f6", 1.4]],
		"elite": ["Buz Yetisi", "golem", "#a8d4f0", 1.5], "boss": ["Buz Devi", "golem", "#88c4f0", 2.8]},
	{"name": "Ölüler Vadisi", "lv": [50, 60], "g1": "#3a3a3a", "g2": "#4c4844", "grass": "#5a5a50", "water": "#3a4a5a", "style": "dead",
		"env": ["#4a4a58", "#8a8a9a", 0.45, "#b8b8d0", 0.8], "dungeon": "Kemik Mezarlığı",
		"mobs": [["İskelet", "skeleton", "#e8e0cc", 1.0], ["Hortlak", "demon", "#6a6a7a", 1.0], ["Kemik Kurt", "wolf", "#d8d0bc", 1.1]],
		"elite": ["Kara İskelet", "skeleton", "#5a5248", 1.2], "boss": ["Kemik Han", "skeleton", "#c8c0a8", 2.5]},
	{"name": "Yanardağ Eteği", "lv": [60, 70], "g1": "#2a1e1a", "g2": "#3c2820", "grass": "#4a2a1a", "water": "#ff5a1a", "style": "dead",
		"env": ["#3a2020", "#a87060", 0.5, "#ffb080", 1.0], "dungeon": "Kor Ocağı",
		"mobs": [["Ateş Cini", "demon", "#d84a1a", 1.0], ["Lav Golemi", "golem", "#3a2018", 1.3], ["Kor Kurt", "wolf", "#a8301a", 1.1]],
		"elite": ["Alev Cini", "demon", "#ff7a2a", 1.2], "boss": ["Kor Ejder", "bear", "#8a1a10", 2.8]},
	{"name": "Gök Tapınağı", "lv": [70, 80], "g1": "#a8a498", "g2": "#c8c4b8", "grass": "#8a9a7a", "water": "#4fa3e0", "style": "pillar",
		"env": ["#a8c8e8", "#e0e8f0", 0.6, "#ffffff", 1.2], "dungeon": "Gök Sarayı",
		"mobs": [["Tapınak Muhafızı", "golem", "#d8d0b8", 1.3], ["Gök Kurdu", "wolf", "#6a8ab8", 1.1], ["Kutsal Savaşçı", "rogue", "#e8e0c8", 1.0]],
		"elite": ["Taş Bekçi", "golem", "#9aa0a8", 1.5], "boss": ["Gök Bekçisi", "golem", "#4f7ac8", 2.8]},
	{"name": "Gölge Ormanı", "lv": [80, 90], "g1": "#221a2e", "g2": "#33264a", "grass": "#3a2a50", "water": "#2a1a4a", "style": "shadow",
		"env": ["#2a2040", "#7a6a9a", 0.45, "#c8a8ff", 0.8], "dungeon": "Gölge Sarayı",
		"mobs": [["Gölge Kurt", "wolf", "#3a2a5a", 1.1], ["Gölge Suikastçı", "rogue", "#3a2a5a", 1.0], ["Kara Ayı", "bear", "#1a1420", 1.7]],
		"elite": ["Gölge Avcısı", "rogue", "#1a1030", 1.2], "boss": ["Gölge Hanı", "demon", "#4a2a7a", 2.6]},
	{"name": "Erlik'in Kapısı", "lv": [90, 99], "g1": "#1a0f0f", "g2": "#2e1414", "grass": "#3a1a14", "water": "#ff4a10", "style": "dead",
		"env": ["#1a0a0a", "#8a5050", 0.45, "#ff8a6a", 0.9], "dungeon": "Erlik'in Tahtı",
		"mobs": [["İblis", "demon", "#a01a1a", 1.1], ["Erlik Muhafızı", "golem", "#2a1a1a", 1.4], ["Cehennem Kurdu", "wolf", "#5a0a0a", 1.2]],
		"elite": ["Kara İblis", "demon", "#3a0a0a", 1.3], "boss": ["Erlik", "demon", "#1a0a0a", 3.0]},
]


static func tr_upper(t: String) -> String:
	return t.replace("i", "İ").replace("ı", "I").to_upper()


static func path_x(z: float) -> float:
	return -sin(z * 0.12) * 4.0


static func env_of(def: Dictionary, dark: bool = false) -> Dictionary:
	var e: Array = def.env
	if dark:
		return {"bg": Color("#0c0a0d"), "amb": Color(e[1]).darkened(0.45), "amb_e": 0.35, "sun": Color(e[3]).darkened(0.3), "sun_e": 0.35}
	return {"bg": Color(e[0]), "amb": Color(e[1]), "amb_e": e[2], "sun": Color(e[3]), "sun_e": e[4]}


static func dungeon_level(ri: int) -> int:
	return int(REGIONS[ri].lv[0]) + 7 if ri == 0 else int(REGIONS[ri].lv[0]) + 6


static func build_field(root: Node3D, ri: int) -> Dictionary:
	var def: Dictionary = REGIONS[ri]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + ri * 31
	var circles: Array = []
	var rects: Array = []
	var lo := int(def.lv[0])
	var hi := int(def.lv[1])
	ground(root, Vector2(160, 160), Vector3.ZERO, Color(def.g1), Color(def.g2), 1.0)
	# Dere / lav ve köprü
	if def.water != "":
		var lava: bool = Color(def.water).r > 0.8
		var bridge_x := path_x(6.0)
		Art.box(root, Vector3(120, 0.06, 3.2), Vector3(0, 0.03, 6), Color(def.water), 0.1, 0.0, 1.6 if lava else 0.25)
		Art.box(root, Vector3(3.4, 0.3, 4.6), Vector3(bridge_x, 0.2, 6), Color("#6b4a2e") if not lava else Color("#3a3434"))
		for x in [-1.6, 1.6]:
			Art.box(root, Vector3(0.15, 0.7, 4.6), Vector3(bridge_x + x, 0.55, 6), Color("#4a3322"))
		rects.append(Rect2(-60, 4.4, 60 + bridge_x - 1.6, 3.2))
		rects.append(Rect2(bridge_x + 1.6, 4.4, 60, 3.2))
	# Kamplar: güneyde düşük, kuzeyde yüksek seviye
	var camps: Array = []
	var mobs: Array = def.mobs
	for i in 10:
		var t := i / 9.0
		var z := 38.0 - i * 8.2
		var side := -1.0 if i % 2 == 1 else 1.0
		var pos := Vector3(path_x(z) + side * rng.randf_range(8.0, 12.0), 0, z)
		var a := lo + int(t * (hi - lo) * 0.9)
		var b := mini(hi, a + 1)
		var mob: Array = mobs[mini(int(t * mobs.size()), mobs.size() - 1)]
		if i == 9:
			mob = mobs[0]
			a = hi - 1
			b = hi
		camps.append({"pos": pos, "mob": mob, "lv": [a, b], "n": 3 if mob[1] in ["bear", "golem"] else 4})
		Art.cyl(root, 0.5, 0.6, 0.3, pos + Vector3(0, 0.15, 0), Color("#3a3430"))
		Art.box(root, Vector3(0.9, 0.12, 0.9), pos + Vector3(0, 0.33, 0), Color("#ff8a3a"), 0.6, 0.0, 2.0)
	# Güney çıkışı (köy) ve kuzeyde zindan
	Art.label(root, "Ötüken", Vector3(path_x(46), 3.2, 46), 46)
	for x in [-2.4, 2.4]:
		Art.box(root, Vector3(0.7, 3.0, 0.7), Vector3(path_x(46) + x, 1.5, 46), Color("#6d665d"))
	var cave := Vector3(path_x(-46), 0, -46)
	var stone := Color(def.g1).darkened(0.2).lerp(Color("#55524e"), 0.6)
	for i in 9:
		var ang := PI * i / 8.0
		Art.ball(root, 1.5, cave + Vector3(cos(ang) * 3.4, sin(ang) * 2.6, -0.6), stone, 2.2)
	Art.box(root, Vector3(4.2, 3.0, 0.4), cave + Vector3(0, 1.4, -0.9), Color("#0b0a0c"))
	Art.label(root, "%s  (Sv %d+)" % [def.dungeon, dungeon_level(ri)], cave + Vector3(0, 5.2, 0), 46, Color("#ff9a7a"))
	circles.append(Vector3(cave.x - 3.6, cave.z, 1.5))
	circles.append(Vector3(cave.x + 3.6, cave.z, 1.5))
	lights(root, [cave + Vector3(-2.6, 0, 1.5), cave + Vector3(2.6, 0, 1.5)], Color("#ff6a3a"), 2.0, 8.0)
	var avoid := func(p: Vector2) -> bool:
		if absf(p.x - path_x(p.y)) < 3.6: return true
		if absf(p.y - 6.0) < 2.4 and def.water != "": return true
		for c in camps:
			if Vector2(c.pos.x, c.pos.z).distance_to(p) < 6.0: return true
		if p.distance_to(Vector2(cave.x, cave.z)) < 7.0: return true
		return false
	scatter_nature(root, rng, Rect2(-62, -62, 124, 124), 420, avoid, circles, Color(def.grass), def.style)
	return {
		"title": "%s  •  Sv %d-%d" % [tr_upper(def.name), lo, hi],
		"bounds": Rect2(-48, -47, 96, 94),
		"circles": circles,
		"rects": rects,
		"spawn": Vector3(path_x(42), 0, 42),
		"spawns": {"town": Vector3(path_x(42), 0, 42), "dungeon": Vector3(cave.x, 0, -42.5)},
		"npcs": [
			{"name": "Ötüken", "pos": Vector3(path_x(46), 0, 45), "act": "to_town"},
			{"name": def.dungeon, "pos": cave + Vector3(0, 0, 2.0), "act": "to_dungeon"},
		],
		"camps": camps,
		"difficulty": 1.0,
		"safe": false,
		"env": env_of(def),
	}


static func build_dungeon(root: Node3D, ri: int) -> Dictionary:
	var def: Dictionary = REGIONS[ri]
	var rng := RandomNumberGenerator.new()
	rng.seed = 23 + ri * 17
	var floor_a := Color(def.g1).darkened(0.35).lerp(Color("#3a3533"), 0.5)
	ground(root, Vector2(40, 110), Vector3.ZERO, floor_a, floor_a.lightened(0.12), 0.0, 1.0)
	var wall := Color(def.g1).darkened(0.3).lerp(Color("#4a4440"), 0.5)
	for z in range(-50, 51, 3):
		for side in [-1, 1]:
			var s := rng.randf_range(1.6, 2.8)
			Art.ball(root, s, Vector3((11.0 + rng.randf_range(0, 2.0)) * side, s * 0.4, z), wall.lerp(wall.lightened(0.2), rng.randf()), s * 1.6)
	var torches: Array = []
	for z in range(42, -50, -14):
		torches.append(Vector3(-8.5, 0, z))
		torches.append(Vector3(8.5, 0, z - 7))
	lights(root, torches, Color("#ff7a3a"), 2.4, 10.0)
	for i in 40:
		var p := Vector3(rng.randf_range(-8, 8), 0.1, rng.randf_range(-48, 48))
		Art.ball(root, rng.randf_range(0.08, 0.16), p, Color("#e8e0cc"), 0.18)
	var portal := Vector3(0, 0, 45)
	Art.cyl(root, 1.4, 1.4, 0.08, portal + Vector3(0, 0.05, 0), Color("#7fe8ff"), 0.3, 2.0)
	Art.label(root, "Çıkış", portal + Vector3(0, 2.4, 0), 44)
	var lair := Vector3(0, 0, -42)
	Art.cyl(root, 5.5, 6.0, 0.15, lair + Vector3(0, 0.07, 0), Color("#2a1416"))
	var lo := dungeon_level(ri)
	var top := int(def.lv[1])
	var camps: Array = []
	var zs := [28.0, 14.0, 0.0, -16.0]
	for i in zs.size():
		var a := mini(top, lo + i)
		camps.append({"pos": Vector3(-4.0 if i % 2 == 0 else 4.0, 0, zs[i]), "mob": def.elite, "lv": [a, mini(top, a + 1)], "n": 4 + i % 2, "elite": true})
	camps.append({"pos": lair, "mob": def.boss, "lv": [top + 2, top + 2], "n": 1, "boss": true})
	return {
		"title": "%s  •  Zindan" % tr_upper(def.dungeon),
		"bounds": Rect2(-9.5, -48, 19, 96),
		"circles": [],
		"rects": [],
		"spawn": Vector3(0, 0, 41),
		"spawns": {},
		"npcs": [{"name": "Çıkış", "pos": portal, "act": "to_field"}],
		"camps": camps,
		"difficulty": 1.25,
		"safe": false,
		"dungeon": true,
		"env": env_of(def, true),
	}
