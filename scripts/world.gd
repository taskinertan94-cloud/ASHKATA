class_name World
extends RefCounted
## Bölgeleri kurar: Ötüken köyü, 10 açık bölge (Sv 1-99) ve her birinin zindanı.

const GROUND_SHADER := """
shader_type spatial;
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D b_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D p_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float path_on = 1.0;
uniform float tex_scale = 0.2;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = wp.xz;
	vec2 uv = p * tex_scale;
	vec2 uv2 = p * tex_scale * 0.37 + vec2(0.31, 0.17);
	float m = smoothstep(0.38, 0.62, n(p * 0.06) * 0.7 + n(p * 0.23) * 0.3);
	vec3 a = mix(texture(a_tex, uv).rgb, texture(a_tex, uv2).rgb, 0.4);
	vec3 b = mix(texture(b_tex, uv * 0.9).rgb, texture(b_tex, uv2 * 1.1).rgb, 0.4);
	vec3 col = mix(a, b, m) * tint;
	vec3 nrm = mix(texture(a_nor, uv).rgb, texture(b_nor, uv * 0.9).rgb, m);
	float d = abs(p.x + sin(p.y * 0.06) * 10.0) + (n(p * 0.7) - 0.5) * 1.4;
	float path = path_on * (1.0 - smoothstep(1.5, 2.9, d));
	col = mix(col, texture(p_tex, uv * 1.25).rgb, path);
	nrm = mix(nrm, texture(p_nor, uv * 1.25).rgb, path);
	col *= 0.8 + 0.35 * n(p * 0.05);
	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = 0.93;
}
"""

const NAT := "res://assets/nature/"
const VIL := "res://assets/village/"

static var _shader: Shader
static var _tex := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := "res://assets/textures/%s.jpg" % name
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


static func ground(root: Node3D, size: Vector2, pos: Vector3, a: String, b: String, p: String, tint: Color = Color.WHITE, path_on: float = 1.0, scale: float = 0.2) -> void:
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
	for pair in [["a", a], ["b", b], ["p", p]]:
		sm.set_shader_parameter(pair[0] + "_tex", tex(pair[1] + "_diff"))
		sm.set_shader_parameter(pair[0] + "_nor", tex(pair[1] + "_nor"))
	sm.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	sm.set_shader_parameter("path_on", path_on)
	sm.set_shader_parameter("tex_scale", scale)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Hazır modelin parçalarını çok sayıda kopya olarak çizer (hızlı).
static func instances(root: Node3D, path: String, xforms: Array, shadows: bool = true) -> void:
	if xforms.is_empty():
		return
	for part in Assets.parts(path):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i] * part[1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


## Ağaç, kaya, çalı ve çimen serpiştirir.
static func scatter(root: Node3D, rng: RandomNumberGenerator, area: Rect2, count: int, avoid: Callable, circles: Array, trees: Array, style: String) -> void:
	var by_path := {}
	var placed := 0
	var tries := 0
	var base_count := count
	count = int(count * float(Game.TREE_F[Game.gfx]))
	while placed < count and tries < count * 8:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if avoid.call(p):
			continue
		placed += 1
		var tn: String = trees[rng.randi() % trees.size()]
		var path: String = tn if tn.begins_with("proc:") else NAT + tn + ".glb"
		var s := rng.randf_range(1.5, 2.3)
		if path.contains("Cactus"):
			s *= 1.4
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, 0, p.y))
		var key := chunk_key(path, p)
		if not by_path.has(key):
			by_path[key] = []
		by_path[key].append(xf)
		circles.append(Vector3(p.x, p.y, 0.35 * s))
	for key in by_path:
		instances(root, key.get_slice("|", 0), by_path[key])
	var rocks := ["proc:rock_0", "proc:rock_1", "proc:rock_2", "proc:rockm_3", "proc:rockm_4", "proc:rockm_5"]
	# Sık, koyu orman altı: eğrelti benzeri bitkiler, az çiçek
	var bushes := ["Bush_1", "Bush_2", "Plant_1", "Plant_2", "Plant_1", "proc:stump_0"]
	var grass := ["Grass", "Grass_2", "Grass_Short", "Grass", "Plant_1", "Grass_2", "Flowers"]
	var under := 1.3
	match style:
		"snow":
			rocks = ["proc:rocks_0", "proc:rocks_1", "proc:rocks_2"]
			bushes = ["Bush_Snow_1", "proc:stump_1"]
			grass = []
		"cactus":
			rocks = ["proc:rock_6", "proc:rock_7", "proc:rock_8"]
			bushes = ["Cactus_1", "Plant_2"]
			grass = ["Grass_Short"]
		"dead":
			bushes = ["proc:stump_1", "proc:stump_0", "Plant_1"]
			grass = ["Grass_Short", "Grass_2"]
			under = 0.6
	if style == "snow" or style == "cactus":
		under = 0.6
	scatter_set(root, rng, area, avoid, rocks, int(base_count * 0.5), 0.7, 1.9, circles, 0.6)
	scatter_set(root, rng, area, avoid, bushes, int(count * under), 1.0, 2.2, [], 0.0)
	if not grass.is_empty():
		scatter_set(root, rng, area, avoid, grass, int(base_count * 5 * float(Game.GRASS_F[Game.gfx])), 0.7, 1.3, [], 0.0, false)


static func scatter_set(root: Node3D, rng: RandomNumberGenerator, area: Rect2, avoid: Callable, names: Array, count: int, smin: float, smax: float, circles: Array, crad: float, shadows: bool = true) -> void:
	var by_path := {}
	for i in count:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if avoid.call(p):
			continue
		var nm: String = names[rng.randi() % names.size()]
		var path: String = nm if nm.begins_with("proc:") else NAT + nm + ".glb"
		var s := rng.randf_range(smin, smax)
		var key := chunk_key(path, p)
		if not by_path.has(key):
			by_path[key] = []
		by_path[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, 0, p.y)))
		if crad > 0.0:
			circles.append(Vector3(p.x, p.y, crad * s))
	for key in by_path:
		instances(root, key.get_slice("|", 0), by_path[key], shadows)


## Büyük haritada görünmeyen parçalar çizilmesin diye 40 m'lik bölgelere ayırır.
static func chunk_key(path: String, p: Vector2) -> String:
	return "%s|%d_%d" % [path, int(floor(p.x / 40.0)), int(floor(p.y / 40.0))]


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


static func water(root: Node3D, size: Vector3, pos: Vector3, col: Color, lava: bool) -> void:
	var m := BoxMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec3 col = vec3(0.2, 0.4, 0.5);
uniform float lava = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float w = sin(p.x * 1.3 + TIME * 1.6) * 0.5 + sin(p.y * 2.1 - TIME * 1.1 + p.x * 0.4) * 0.5;
	float w2 = sin(p.x * 3.7 - TIME * 2.3 + p.y * 1.7);
	ALBEDO = col * (0.75 + 0.15 * w + 0.1 * w2);
	ROUGHNESS = mix(0.08, 0.6, lava);
	METALLIC = mix(0.3, 0.0, lava);
	EMISSION = col * lava * (1.4 + 0.6 * w);
	NORMAL_MAP = normalize(vec3(0.5 + 0.12 * w, 0.5 + 0.12 * w2, 1.0));
}
"""
	sm.shader = sh
	sm.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	sm.set_shader_parameter("lava", 1.0 if lava else 0.0)
	mi.material_override = sm
	root.add_child(mi)


static func npc(root: Node3D, model: String, pos: Vector3, tint: Color = Color.WHITE) -> void:
	var body := Art.pivot(root, pos)
	body.rotation.y = atan2(-pos.x, -pos.z)
	var r := Assets.rig(model, body, tint)
	if r == null:
		Models.humanoid(body, tint, Color("#c99470"), Color("#c9a043"), false)


# ---------------- ÖTÜKEN (köy) ----------------

static func build_town(root: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var circles: Array = []
	ground(root, Vector2(140, 140), Vector3(0, -0.02, 0), "grass", "forest", "dirt", Color.WHITE, 0.0)
	ground(root, Vector2(38, 34), Vector3.ZERO, "cobble", "cobble", "cobble", Color("#e0d8cc"), 0.0, 0.32)
	# Çeşme
	Art.cyl(root, 2.4, 2.6, 0.6, Vector3(0, 0.3, 0), Color("#8a8580"))
	water(root, Vector3(4.0, 0.05, 4.0), Vector3(0, 0.58, 0), Color("#3f86b5"), false)
	Art.cyl(root, 0.35, 0.45, 1.8, Vector3(0, 1.2, 0), Color("#9c968e"))
	circles.append(Vector3(0, 0, 2.8))
	# Demirci
	var smith := Vector3(-10, 0, -3)
	if Assets.prop(root, VIL + "Blacksmith.glb", smith + Vector3(0.5, 0, -1.2), PI / 2, 1.5) == null:
		Art.box(root, Vector3(4, 3, 3), smith + Vector3(0, 1.5, -1.2), Color("#6b4528"))
	Art.box(root, Vector3(0.9, 0.35, 0.4), smith + Vector3(1.6, 0.85, 1.0), Color("#3a3b40"), 0.3, 0.9)
	Art.box(root, Vector3(0.4, 0.6, 0.3), smith + Vector3(1.6, 0.35, 1.0), Color("#2c2620"))
	var forge := OmniLight3D.new()
	forge.position = smith + Vector3(-0.5, 1.8, 0.0)
	forge.light_color = Color("#ff8a3a")
	forge.light_energy = 2.4
	forge.omni_range = 7.0
	root.add_child(forge)
	circles.append(Vector3(smith.x, smith.z - 1.2, 2.8))
	# Tüccar
	var shop := Vector3(10, 0, -3)
	Assets.prop(root, VIL + "MarketStand_1.glb", shop + Vector3(0, 0, 0), -PI / 2, 2.6)
	Assets.prop(root, VIL + "MarketStand_2.glb", shop + Vector3(2.4, 0, 1.8), -PI / 2, 2.6)
	for i in 4:
		Assets.prop(root, VIL + ("Barrel.glb" if i % 2 == 0 else "Crate.glb"), shop + Vector3(-2.0 + i * 0.7, 0, -2.2), rng.randf() * TAU, 5.0)
	circles.append(Vector3(shop.x, shop.z, 1.8))
	circles.append(Vector3(shop.x + 2.4, shop.z + 1.8, 1.2))
	# Terbiyeci (ahır)
	var pet := Vector3(-10, 0, 8)
	Assets.prop(root, VIL + "Stable.glb", pet + Vector3(-1.5, 0, 1.5), PI / 2, 1.3)
	Assets.prop(root, VIL + "Hay.glb", pet + Vector3(1.0, 0, -1.6), 0.4, 6.0)
	var fox := Art.pivot(root, pet + Vector3(1.4, 0, 0.6))
	fox.rotation.y = 2.4
	if Assets.rig("fox", fox) == null:
		Models.fox(fox)
	circles.append(Vector3(pet.x - 1.5, pet.z + 1.5, 2.6))
	# Görev veren: kamp ateşi
	var elder := Vector3(10, 0, 8)
	Assets.prop(root, VIL + "Bonfire_Lit.glb", elder + Vector3(-1.6, 0, -1.0), 0.0, 3.0)
	var fire := OmniLight3D.new()
	fire.position = elder + Vector3(-1.6, 1.0, -1.0)
	fire.light_color = Color("#ff9a40")
	fire.light_energy = 2.0
	fire.omni_range = 6.0
	root.add_child(fire)
	Assets.prop(root, VIL + "Bell_Tower.glb", Vector3(14, 0, 12), -2.3, 1.5)
	circles.append(Vector3(14, 12, 2.0))
	Assets.prop(root, VIL + "Well.glb", Vector3(-4, 0, 11), 0.5, 2.0)
	circles.append(Vector3(-4, 11, 1.2))
	Assets.prop(root, VIL + "Cart.glb", Vector3(5, 0, 12), 1.2, 2.2)
	circles.append(Vector3(5, 12, 1.2))
	# NPC'ler
	var npcs := [
		{"name": "Demirci", "pos": smith + Vector3(1.4, 0, 2.2), "act": "smith", "model": "barbarian"},
		{"name": "Tüccar", "pos": shop + Vector3(-1.6, 0, 0), "act": "shop", "model": "rogue"},
		{"name": "Terbiyeci", "pos": pet + Vector3(2.6, 0, 0.4), "act": "pet", "model": "knight"},
		{"name": "Işınlayıcı", "pos": Vector3(4.5, 0, -12.5), "act": "map", "model": "mage", "tint": Color("#a0b8ff")},
		{"name": "Yaşlı Kam", "pos": elder, "act": "quest", "model": "mage"},
	]
	for n in npcs:
		npc(root, n.model, n.pos, n.get("tint", Color.WHITE))
		Art.label(root, n.name, n.pos + Vector3(0, 2.6, 0), 44, Color("#ffe08a"))
		circles.append(Vector3(n.pos.x, n.pos.z, 0.6))
	# Kapı ve nöbetçiler
	var gate := Vector3(0, 0, -17)
	for x in [-2.6, 2.6]:
		Art.box(root, Vector3(0.9, 4.2, 0.9), gate + Vector3(x, 2.1, 0), Color("#6d665d"))
		npc(root, "knight", gate + Vector3(x * 1.5, 0, 1.0))
		circles.append(Vector3(x * 1.5, -16, 0.6))
	Art.box(root, Vector3(6.4, 0.8, 1.1), gate + Vector3(0, 4.4, 0), Color("#5a3a26"))
	Art.label(root, "Altay Ormanı  (Sv 1-10)", gate + Vector3(0, 5.6, 0), 46)
	npcs.append({"name": "Altay Ormanı", "pos": gate + Vector3(0, 0, 1.5), "act": "gate"})
	circles.append(Vector3(-2.6, -17, 0.7))
	circles.append(Vector3(2.6, -17, 0.7))
	# Çit
	for i in range(-9, 10):
		for side in [-1, 1]:
			if side == 1 or absi(i) > 1:
				Assets.prop(root, VIL + "Fence.glb", Vector3(i * 2.0, 0, 17.5 * side), 0.0, 2.5)
			Assets.prop(root, VIL + "Fence.glb", Vector3(19.5 * side, 0, i * 1.85), PI / 2, 2.5)
	# Evler
	var homes := ["House_1", "House_2", "House_3", "Inn"]
	var spots := [[-16, -12, PI / 2], [-16, 1, PI / 2], [-16, 13, PI / 2], [16, -12, -PI / 2], [16, 1, -PI / 2], [-6, 14, PI], [6, 14, PI], [-10, -14, 0.0], [10, -14, 0.0]]
	for i in spots.size():
		var sp: Array = spots[i]
		var kind: String = homes[i % homes.size()]
		Assets.prop(root, VIL + kind + ".glb", Vector3(sp[0], 0, sp[1]), sp[2], 1.25 if kind == "Inn" else 1.7)
		circles.append(Vector3(sp[0], sp[1], 2.7))
	lights(root, [Vector3(-3.5, 0, -15.5), Vector3(3.5, 0, -15.5), Vector3(-5, 0, 3), Vector3(5, 0, 3)])
	scatter(root, rng, Rect2(-60, -60, 120, 120), 150, func(p: Vector2) -> bool: return absf(p.x) < 23 and absf(p.y) < 21, [], REGIONS[0].trees, "mix")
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
		"ambient": "pollen",
		"env": {"bg": Color("#7fa6bf"), "amb": Color("#b7c4cf"), "amb_e": 0.55, "sun": Color("#ffe6c0"), "sun_e": 1.15, "fog": Color("#8aa0a8")},
	}


# ---------------- BÖLGELER (Sv 1-99) ----------------
# mobs: [ad, model, renk, boy]; elit ve boss ayrı.

const REGIONS := [
	{"name": "Altay Ormanı", "lv": [1, 10], "g1": "#22321a", "g2": "#3a4a20", "grass": "#3f5a26", "water": "#2f6f8f", "style": "mix",
		"env": ["#6f93a6", "#a9bdb0", 0.5, "#ffe2b8", 1.1], "dungeon": "Kurt İni",
		"mobs": [["Kurt", "wolf", "", 1.0], ["Azgın Geyik", "stag", "", 1.0], ["Eşkıya", "rogue", "#c8a888", 1.0], ["Yaban Boğası", "bull", "", 1.0]],
		"elite": ["Kara Kurt", "wolf", "#55505a", 1.15], "boss": ["Ulu Kurt", "wolf", "#3a3640", 2.6], "tex": ["grass", "forest", "dirt"], "tex_tint": "#ffffff", "trees": ["CommonTree_1", "CommonTree_2", "CommonTree_3", "PineTree_1", "PineTree_2", "PineTree_3", "BirchTree_1", "BirchTree_2"]},
	{"name": "Kuzey Bozkırı", "lv": [10, 20], "g1": "#6b6a34", "g2": "#8a8040", "grass": "#a59a4a", "water": "#3f7f8f", "style": "sparse",
		"env": ["#a8c4d8", "#d8d0b0", 0.55, "#fff0c8", 1.2], "dungeon": "Yağmacı Kampı",
		"mobs": [["Bozkır Kurdu", "wolf", "#d8c090", 1.05], ["Yağmacı", "barbarian", "", 1.0], ["Yaban Boğası", "bull", "#8a6a4a", 1.1]],
		"elite": ["Yağmacı Başı", "barbarian", "#d08070", 1.2], "boss": ["Kara Han", "knight", "#605048", 2.2], "tex": ["grass", "dirt", "dirt"], "tex_tint": "#d8c070", "trees": ["BirchTree_Autumn_1", "BirchTree_Autumn_2", "CommonTree_Autumn_1", "CommonTree_Autumn_2"]},
	{"name": "Kara Bataklık", "lv": [20, 30], "g1": "#1f2a1c", "g2": "#2e3a22", "grass": "#3a4a2a", "water": "#2d4a2a", "style": "dead",
		"env": ["#4a5a4a", "#8a9a80", 0.45, "#c8d8a8", 0.8], "dungeon": "Albastı İni",
		"mobs": [["Batak Kurbağası", "frog", "#8aa870", 1.2], ["Zehirli Örümcek", "spider", "", 1.0], ["Batak Yılanı", "snake", "#90b070", 1.2]],
		"elite": ["Kara Örümcek", "spider", "#605870", 1.4], "boss": ["Albastı", "mage", "#80b070", 2.4], "tex": ["mud", "forest", "mud"], "tex_tint": "#ffffff", "trees": ["proc:dtree_0", "proc:dtree_1", "proc:dtree_2", "proc:dtree_3", "Willow_1"]},
	{"name": "Kızıl Kanyon", "lv": [30, 40], "g1": "#6e4430", "g2": "#86573a", "grass": "#a8783a", "water": "", "style": "cactus",
		"env": ["#d8a878", "#e8c8a0", 0.55, "#ffd8a0", 1.3], "dungeon": "Kızıl Mağara",
		"mobs": [["Kum Örümceği", "spider", "#e0a070", 1.0], ["Kum Haydudu", "rogue", "#e0c090", 1.0], ["Çöl Sıçanı", "rat", "#e0b080", 1.4]],
		"elite": ["Kum Bekçisi", "knight", "#e0c090", 1.2], "boss": ["Kızıl Dev", "barbarian", "#e07050", 2.6], "tex": ["sand", "rock", "sand"], "tex_tint": "#ffffff", "trees": ["Cactus_1", "Cactus_2", "Cactus_3", "CactusFlowers_2", "proc:dtree_4"]},
	{"name": "Buzul Dağları", "lv": [40, 50], "g1": "#8e9ca6", "g2": "#b4c0c8", "grass": "#c8d4dc", "water": "#9fc4d8", "style": "snow",
		"env": ["#b8d0e0", "#a8b8c8", 0.38, "#e8eef8", 0.75], "dungeon": "Buz Mağarası",
		"mobs": [["Kar Kurdu", "wolf", "#f0f4ff", 1.1], ["Buz Geyiği", "stag", "#d8e8ff", 1.1], ["Buz Barbarı", "barbarian", "#c8d8f0", 1.0]],
		"elite": ["Buz Şövalyesi", "knight", "#a8c8f0", 1.2], "boss": ["Buz Devi", "knight", "#88b0f0", 2.8], "tex": ["snow", "rock", "snow"], "tex_tint": "#c8ced8", "trees": ["PineTree_Snow_1", "PineTree_Snow_2", "PineTree_Snow_3", "CommonTree_Snow_1", "BirchTree_Snow_1"]},
	{"name": "Ölüler Vadisi", "lv": [50, 60], "g1": "#3a3a3a", "g2": "#4c4844", "grass": "#5a5a50", "water": "#3a4a5a", "style": "dead",
		"env": ["#4a4a58", "#8a8a9a", 0.45, "#b8b8d0", 0.8], "dungeon": "Kemik Mezarlığı",
		"mobs": [["İskelet", "skeleton_minion", "", 1.0], ["İskelet Okçu", "skeleton_rogue", "", 1.0], ["İskelet Büyücü", "skeleton_mage", "", 1.0]],
		"elite": ["İskelet Savaşçı", "skeleton_warrior", "", 1.2], "boss": ["Kemik Han", "skeleton_warrior", "#e8d8b0", 2.5], "tex": ["ash", "dirt", "rock"], "tex_tint": "#c0c0c8", "trees": ["proc:dtree_2", "proc:dtree_3", "proc:dtree_4", "proc:dtree_5", "proc:dtree_0"]},
	{"name": "Yanardağ Eteği", "lv": [60, 70], "g1": "#2a1e1a", "g2": "#3c2820", "grass": "#4a2a1a", "water": "#ff5a1a", "style": "dead",
		"env": ["#3a2020", "#a87060", 0.5, "#ffb080", 1.0], "dungeon": "Kor Ocağı",
		"mobs": [["Kor Kurt", "wolf", "#ff8060", 1.1], ["Ateş Cini", "mage", "#ff7040", 1.0], ["Lav Arısı", "wasp", "#ff8040", 1.2]],
		"elite": ["Alev Barbarı", "barbarian", "#ff6040", 1.2], "boss": ["Kor Boğası", "bull", "#c03020", 2.6], "tex": ["ash", "rock", "ash"], "tex_tint": "#8a7c72", "trees": ["proc:dtree_3", "proc:dtree_1", "proc:dtree_0"]},
	{"name": "Gök Tapınağı", "lv": [70, 80], "g1": "#a8a498", "g2": "#c8c4b8", "grass": "#8a9a7a", "water": "#4fa3e0", "style": "pillar",
		"env": ["#a8c8e8", "#e0e8f0", 0.6, "#ffffff", 1.2], "dungeon": "Gök Sarayı",
		"mobs": [["Tapınak Muhafızı", "knight", "#f0f0ff", 1.0], ["Gök Kurdu", "wolf", "#90b0ff", 1.1], ["Kutsal Büyücü", "mage", "#f0f0ff", 1.0]],
		"elite": ["Taş Bekçi", "knight", "#a0a8b8", 1.3], "boss": ["Gök Bekçisi", "knight", "#6090ff", 2.8], "tex": ["grass", "cobble", "cobble"], "tex_tint": "#b0c8a0", "trees": ["BirchTree_1", "BirchTree_2", "BirchTree_3"]},
	{"name": "Gölge Ormanı", "lv": [80, 90], "g1": "#221a2e", "g2": "#33264a", "grass": "#3a2a50", "water": "#2a1a4a", "style": "shadow",
		"env": ["#2a2040", "#7a6a9a", 0.45, "#c8a8ff", 0.8], "dungeon": "Gölge Sarayı",
		"mobs": [["Gölge Kurt", "wolf", "#8060c0", 1.1], ["Gölge Suikastçı", "rogue", "#7050a8", 1.0], ["Gölge Örümceği", "spider", "#8060c0", 1.2]],
		"elite": ["Gölge Avcısı", "skeleton_rogue", "#9070d0", 1.2], "boss": ["Gölge Hanı", "mage", "#7040c0", 2.6], "tex": ["forest", "mud", "mud"], "tex_tint": "#9080c0", "trees": ["PineTree_1", "PineTree_2", "PineTree_3", "proc:dtree_1"]},
	{"name": "Erlik'in Kapısı", "lv": [90, 99], "g1": "#1a0f0f", "g2": "#2e1414", "grass": "#3a1a14", "water": "#ff4a10", "style": "dead",
		"env": ["#1a0a0a", "#8a5050", 0.45, "#ff8a6a", 0.9], "dungeon": "Erlik'in Tahtı",
		"mobs": [["Cehennem Kurdu", "wolf", "#a03030", 1.2], ["İblis", "barbarian", "#c04040", 1.1], ["Erlik Muhafızı", "skeleton_warrior", "#d06050", 1.2]],
		"elite": ["Kara İblis", "knight", "#502020", 1.3], "boss": ["Erlik", "skeleton_warrior", "#ff4030", 3.0], "tex": ["ash", "sand", "ash"], "tex_tint": "#d08070", "trees": ["proc:dtree_2", "proc:dtree_5", "proc:dtree_1"]},
]


static func tr_upper(t: String) -> String:
	return t.replace("i", "İ").replace("ı", "I").to_upper()


static func path_x(z: float) -> float:
	return -sin(z * 0.06) * 10.0


static func env_of(def: Dictionary, dark: bool = false) -> Dictionary:
	var e: Array = def.env
	if dark:
		return {"bg": Color("#0c0a0d"), "amb": Color(e[1]).darkened(0.2), "amb_e": 0.75, "sun": Color(e[3]).darkened(0.2), "sun_e": 0.6, "fog": Color("#1a1418")}
	return {"bg": Color(e[0]), "amb": Color(e[1]), "amb_e": e[2], "sun": Color(e[3]), "sun_e": e[4], "fog": Color(e[0]).darkened(0.15)}


static func ambient_of(def: Dictionary) -> String:
	match String(def.style):
		"snow": return "snow"
		"cactus": return "sand"
		"shadow": return "fireflies"
		"dead":
			return "embers" if def.water != "" and Color(def.water).r > 0.8 else "ash"
		"sparse": return "leaves"
	return "leaves"


static func dungeon_level(ri: int) -> int:
	return int(REGIONS[ri].lv[0]) + 7 if ri == 0 else int(REGIONS[ri].lv[0]) + 6


const HALF := 96.0


static func build_field(root: Node3D, ri: int) -> Dictionary:
	var def: Dictionary = REGIONS[ri]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + ri * 31
	var circles: Array = []
	var rects: Array = []
	var lo := int(def.lv[0])
	var hi := int(def.lv[1])
	var t: Array = def.tex
	ground(root, Vector2(HALF * 2.8, HALF * 2.8), Vector3.ZERO, t[0], t[1], t[2], Color(def.tex_tint), 1.0)
	var river_z := 20.0
	if def.water != "":
		var lava: bool = Color(def.water).r > 0.8
		var bridge_x := path_x(river_z)
		water(root, Vector3(HALF * 2.6, 0.06, 4.0), Vector3(0, 0.03, river_z), Color(def.water), lava)
		Art.box(root, Vector3(3.6, 0.3, 5.6), Vector3(bridge_x, 0.2, river_z), Color("#6b4a2e") if not lava else Color("#3a3434"))
		for x in [-1.7, 1.7]:
			Art.box(root, Vector3(0.15, 0.7, 5.6), Vector3(bridge_x + x, 0.55, river_z), Color("#4a3322"))
		rects.append(Rect2(-HALF - 10, river_z - 2.0, HALF + 10 + bridge_x - 1.7, 4.0))
		rects.append(Rect2(bridge_x + 1.7, river_z - 2.0, HALF + 10, 4.0))
	# Kamplar: güneyde (köy tarafı) düşük, kuzeyde yüksek seviye
	var camps: Array = []
	var mobs: Array = def.mobs
	var fire_lights: Array = []
	for i in 20:
		var f := i / 19.0
		var z := HALF - 10.0 - i * 9.0
		var side := -1.0 if i % 2 == 1 else 1.0
		var pos := Vector3(path_x(z) + side * rng.randf_range(11.0, 30.0), 0, z + rng.randf_range(-3, 3))
		if absf(pos.z - river_z) < 6.0:
			pos.z += 8.0
		var a := lo + int(f * (hi - lo) * 0.92)
		var b := mini(hi, a + 1)
		var mob: Array = mobs[mini(int(f * mobs.size()), mobs.size() - 1)]
		if i >= 18:
			mob = mobs[i % mobs.size()]
			a = hi - 1
			b = hi
		camps.append({"pos": pos, "mob": mob, "lv": [a, b], "n": 3 if mob[1] in ["bull", "knight"] else 4})
		Assets.prop(root, VIL + "Bonfire_Lit.glb", pos, 0.0, 2.6)
		# Kamp çadırları ve sandıklar
		var cloth := Color(def.g2).lerp(Color("#8a4a3a"), 0.5)
		for tside in [-1, 1]:
			var tp := pos + Vector3(tside * 3.4, 0, -2.6 + rng.randf_range(-0.6, 0.6))
			var tent := Art.prism(root, Vector3(2.4, 1.9, 2.8), tp + Vector3(0, 0.95, 0), cloth.darkened(rng.randf() * 0.25))
			tent.rotation.y = rng.randf_range(-0.4, 0.4)
			Art.box(root, Vector3(0.6, 1.1, 0.05), tp + Vector3(0, 0.55, 1.41), Color("#2a1e18"))
			circles.append(Vector3(tp.x, tp.z, 1.4))
		Assets.prop(root, VIL + "Crate.glb", pos + Vector3(2.2, 0, 1.8), rng.randf() * TAU, 5.0)
		Assets.prop(root, VIL + "Barrel.glb", pos + Vector3(-2.0, 0, 2.0), 0.0, 5.0)
		if i % 2 == 0:
			fire_lights.append(pos)
	for p in fire_lights:
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 1.2, 0)
		l.light_color = Color("#ff8a3a")
		l.light_energy = 1.4
		l.omni_range = 6.0
		root.add_child(l)
	# Metin taşları: haritanın belirli yerlerinde
	var metin_spots := [[0.1, -1], [0.28, 1], [0.45, -1], [0.62, 1], [0.8, -1], [0.95, 1]]
	for ms in metin_spots:
		var f: float = ms[0]
		var z := HALF - 14.0 - f * (HALF * 2.0 - 30.0)
		var pos := Vector3(path_x(z) + float(ms[1]) * rng.randf_range(34.0, 48.0), 0, z)
		pos.x = clampf(pos.x, -HALF + 6, HALF - 6)
		# Metinler bölgenin canavarlarından yüksek seviyeli
		var lv := mini(99, lo + 4 + int(f * (hi - lo + 2)))
		camps.append({"pos": pos, "mob": ["Metin Taşı", "metin", "", 1.0], "lv": [lv, lv], "n": 1, "metin": true})
		circles.append(Vector3(pos.x, pos.z, 1.4))
	# Yol kenarında eski Türk balbalları
	for i in 8:
		var bz := HALF - 20.0 - i * (HALF * 2.0 - 40.0) / 7.0
		var side := 5.5 if i % 2 == 0 else -5.5
		var bp := Vector3(path_x(bz) + side, 0, bz)
		var bpart: Array = Assets.parts("proc:balbal_%d" % (i % 3))
		if not bpart.is_empty():
			var bm := MeshInstance3D.new()
			bm.mesh = bpart[0][0]
			bm.position = bp
			bm.rotation.y = -PI / 2.0 if side > 0 else PI / 2.0
			bm.scale = Vector3.ONE * 1.15
			root.add_child(bm)
			circles.append(Vector3(bp.x, bp.z, 0.6))
	# Güney çıkışı (köy) ve kuzeyde zindan
	var south := HALF - 2.0
	Art.label(root, "Ötüken", Vector3(path_x(south), 3.2, south), 46)
	for x in [-2.4, 2.4]:
		Art.box(root, Vector3(0.7, 3.0, 0.7), Vector3(path_x(south) + x, 1.5, south), Color("#6d665d"))
	var cave := Vector3(path_x(-HALF + 2), 0, -HALF + 2)
	var stone := Color(def.g1).darkened(0.2).lerp(Color("#55524e"), 0.6)
	for i in 9:
		var ang := PI * i / 8.0
		var rock := Assets.prop(root, NAT + "Rock_%d.glb" % (1 + i % 3), cave + Vector3(cos(ang) * 3.6, -0.3, -0.6 + sin(ang) * 0.2), rng.randf() * TAU, 4.5)
		if rock == null:
			Art.ball(root, 1.5, cave + Vector3(cos(ang) * 3.4, sin(ang) * 2.6, -0.6), stone, 2.2)
	Art.box(root, Vector3(4.2, 3.0, 0.4), cave + Vector3(0, 1.4, -0.9), Color("#0b0a0c"))
	Art.label(root, "%s  (Sv %d+)" % [def.dungeon, dungeon_level(ri)], cave + Vector3(0, 5.2, 0), 46, Color("#ff9a7a"))
	circles.append(Vector3(cave.x - 3.6, cave.z, 1.5))
	circles.append(Vector3(cave.x + 3.6, cave.z, 1.5))
	lights(root, [cave + Vector3(-2.6, 0, 1.5), cave + Vector3(2.6, 0, 1.5)], Color("#ff6a3a"), 2.0, 8.0)
	var avoid := func(p: Vector2) -> bool:
		if absf(p.x - path_x(p.y)) < 4.0: return true
		if absf(p.y - river_z) < 3.0 and def.water != "": return true
		for c in camps:
			if Vector2(c.pos.x, c.pos.z).distance_to(p) < 6.5: return true
		if p.distance_to(Vector2(cave.x, cave.z)) < 7.0: return true
		return false
	scatter(root, rng, Rect2(-HALF - 14, -HALF - 14, HALF * 2 + 28, HALF * 2 + 28), 1100, avoid, circles, def.trees, def.style)
	return {
		"title": "%s  •  Sv %d-%d" % [tr_upper(def.name), lo, hi],
		"bounds": Rect2(-HALF, -HALF + 1, HALF * 2, HALF * 2 - 2),
		"circles": circles,
		"rects": rects,
		"spawn": Vector3(path_x(HALF - 5), 0, HALF - 5),
		"spawns": {"town": Vector3(path_x(HALF - 5), 0, HALF - 5), "dungeon": Vector3(cave.x, 0, cave.z + 3.5)},
		"npcs": [
			{"name": "Ötüken", "pos": Vector3(path_x(south), 0, south - 1), "act": "to_town"},
			{"name": def.dungeon, "pos": cave + Vector3(0, 0, 2.0), "act": "to_dungeon"},
		],
		"camps": camps,
		"difficulty": 1.0,
		"safe": false,
		"ambient": ambient_of(def),
		"env": env_of(def),
	}


static func build_dungeon(root: Node3D, ri: int) -> Dictionary:
	var def: Dictionary = REGIONS[ri]
	var rng := RandomNumberGenerator.new()
	rng.seed = 23 + ri * 17
	ground(root, Vector2(40, 110), Vector3.ZERO, "cobble", "rock", "rock", Color(def.g2).lerp(Color("#a09890"), 0.6), 0.0, 0.3)
	for z in range(-50, 51, 3):
		for side in [-1, 1]:
			var s := rng.randf_range(4.0, 6.5)
			var pos := Vector3((11.0 + rng.randf_range(0, 2.0)) * side, -0.3, z)
			if Assets.prop(root, NAT + "Rock_%d.glb" % (1 + rng.randi() % 3), pos, rng.randf() * TAU, s) == null:
				Art.ball(root, s * 0.4, pos, Color("#4a4440"), s * 0.6)
	var torches: Array = []
	for z in range(42, -50, -14):
		torches.append(Vector3(-8.5, 0, z))
		torches.append(Vector3(8.5, 0, z - 7))
	lights(root, torches, Color("#ff7a3a"), 2.6, 11.0)
	for i in 30:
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
		"ambient": "dust",
		"env": env_of(def, true),
	}
