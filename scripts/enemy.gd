class_name Enemy
extends Node3D
## Canavar: bekler, oyuncuyu kovalar, hazırlanıp vurur, uzaklaşınca yuvasına döner.

## Model başına: can, saldırı, hız, can çubuğu yüksekliği, menzil
const MODEL_STATS := {
	"wolf": [1.0, 1.0, 4.6, 1.2, 1.6], "stag": [1.3, 1.1, 4.2, 1.8, 1.9], "bull": [1.6, 1.3, 3.8, 1.6, 2.0],
	"spider": [1.1, 1.2, 4.4, 0.9, 1.7], "frog": [0.9, 1.0, 3.4, 0.8, 1.4], "rat": [0.8, 0.9, 4.8, 0.6, 1.2],
	"snake": [1.0, 1.3, 3.2, 0.9, 1.6], "wasp": [0.8, 1.1, 5.0, 1.6, 1.4],
	"rogue": [1.2, 1.4, 4.0, 2.1, 1.6], "barbarian": [1.5, 1.4, 3.6, 2.2, 1.8], "knight": [1.9, 1.3, 3.2, 2.3, 1.8],
	"mage": [1.1, 1.6, 3.4, 2.2, 1.7], "skeleton_minion": [1.0, 1.1, 3.8, 1.7, 1.5], "skeleton_rogue": [1.1, 1.3, 4.2, 2.1, 1.6],
	"skeleton_mage": [1.0, 1.5, 3.4, 2.1, 1.7], "skeleton_warrior": [1.6, 1.4, 3.4, 1.8, 1.7],
}

var kind := "Kurt"
var level := 1
var boss := false
var elite := false
var camp := 0
var home := Vector3.ZERO
var max_hp := 50.0
var hp := 50.0
var atk := 8.0
var speed := 4.0
var height := 1.4
var reach := 1.7
var dead := false
var respawn_time := 25.0
var state := 0
var attack_cd := 1.0
var windup := 0.0
var phase := 0.0
var wander := Vector3.ZERO
var wander_t := 0.0
var poison_t := 0.0
var poison_dps := 0.0
var flash := 0.0
var parts := {}
var is_quad := true
var rig: Rig
var metin := false
var aggressive := false
var wave_request := 0
var next_wave := 0.75
var runes: Node3D
var attack_anim_played := false


func setup(mob: Array, lv: int, role: String, difficulty: float) -> void:
	kind = mob[0]
	level = lv
	boss = role == "boss"
	elite = role == "elite"
	aggressive = role == "elite" or role == "boss"
	var model: String = mob[1]
	if role == "metin":
		build_metin(lv, difficulty)
		return
	var sz: float = mob[3]
	var st: Array = MODEL_STATS.get(model, [1.0, 1.0, 4.0, 1.6, 1.6])
	var hp_m: float = st[0]
	var atk_m: float = st[1]
	if role == "elite":
		hp_m *= 1.3
		atk_m *= 1.2
	elif boss:
		hp_m = 16.0
		atk_m = 2.4
	max_hp = (40.0 + lv * 28.0) * hp_m * difficulty
	hp = max_hp
	atk = (6.0 + lv * 3.2) * atk_m * difficulty
	speed = float(st[2]) * (0.95 if boss else 1.0)
	height = float(st[3]) * sz
	reach = float(st[4]) * sz if not boss else float(st[4]) * sz * 0.8
	respawn_time = 120.0 if boss else 25.0
	var tint := Color(mob[2]) if String(mob[2]) != "" else Color.WHITE
	rig = Assets.rig(model, self, tint, sz)
	if rig == null:
		parts = Models.quadruped(self, tint, sz, "wolf")
	if boss:
		var ring := Art.cyl(self, 1.2 * sz, 1.2 * sz, 0.04, Vector3(0, 0.05, 0), Color("#a0262f"), 0.8, 1.6)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wander = home


## Metin taşı: hareket etmez, vuruldukça etrafına canavar çağırır.
func build_metin(lv: int, difficulty: float) -> void:
	metin = true
	max_hp = (60.0 + lv * 40.0) * 7.0 * difficulty
	hp = max_hp
	atk = 0.0
	height = 3.6
	reach = 0.0
	respawn_time = 180.0
	# Yüzü oyulmuş kaba gri kaya + seviyesine göre renkli parıltı
	# her metin seviyesine göre farklı renkte parlar
	var palette := [Color("#3affc0"), Color("#4aa8ff"), Color("#c45aff"), Color("#ff4a5a"), Color("#ff9a3a"), Color("#ffe04a")]
	var glow_col: Color = palette[int(lv / 2) % palette.size()]
	add_child(metin_rock(lv))
	# yerdeki parıltı
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5.2, 5.2)
	disc.mesh = pm
	disc.position.y = 0.05
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.material_override = aura_mat(glow_col, false)
	add_child(disc)
	# taşın arkasındaki hale
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(4.4, 5.2)
	halo.mesh = qm
	halo.position.y = 1.9
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.material_override = aura_mat(glow_col, true)
	add_child(halo)
	runes = Art.pivot(self, Vector3.ZERO)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.4, 0)
	glow.light_color = glow_col
	glow.light_energy = 2.2
	glow.omni_range = 7.5
	add_child(glow)


static var _rock_cache := {}


## Gürültüyle bozulmuş uzun bir kaya; ön yüzünde oyuk göz ve ağız.
static func metin_rock(seed_lv: int) -> MeshInstance3D:
	var key := seed_lv % 5
	var mi := MeshInstance3D.new()
	if _rock_cache.has(key):
		mi.mesh = _rock_cache[key]
		return mi
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 20
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 17 + key * 13
	noise.frequency = 0.9
	noise.fractal_octaves = 4
	for vi in verts.size():
		var v := verts[vi]
		var n := v.normalized()
		var d := 1.0 + noise.get_noise_3dv(n * 1.7) * 0.38
		# yüz: önde göz çukurları ve ağız
		var face := Vector3(0, 0.25, 1).normalized()
		for eye in [Vector3(-0.34, 0.42, 0.88), Vector3(0.34, 0.42, 0.88)]:
			var e: Vector3 = eye.normalized()
			d -= 0.2 * exp(-pow(n.distance_to(e) / 0.17, 2.0))
		d -= 0.13 * exp(-pow(n.distance_to(Vector3(0, -0.05, 1).normalized()) / 0.2, 2.0))
		d += 0.08 * exp(-pow(n.distance_to(Vector3(0, 0.2, 1).normalized()) / 0.12, 2.0))
		var w := v * d
		w = Vector3(w.x * 0.85, w.y * 1.95, w.z * 0.75)
		w.y += 1.95
		# alt kısmı genişlet, tepe biraz eğik
		var t := clampf(w.y / 3.9, 0.0, 1.0)
		w.x *= 1.15 - 0.35 * t
		w.z *= 1.15 - 0.35 * t
		w.x += t * t * 0.25
		verts[vi] = w
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(tmp, 0)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/rock_diff.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/rock_nor.jpg")
	mat.normal_scale = 1.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.9, 0.9, 0.9)
	mat.albedo_color = Color("#9a9aa4")
	mat.roughness = 0.9
	mesh.surface_set_material(0, mat)
	_rock_cache[key] = mesh
	mi.mesh = mesh
	return mi


static func aura_mat(col: Color, billboard: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color;
uniform bool bb;
void vertex() {
	if (bb) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d * (bb ? vec2(1.0, 0.85) : vec2(1.0)));
	float ring = bb ? smoothstep(0.5, 0.15, r) * 0.28 : smoothstep(0.5, 0.18, r) * (0.75 + 0.25 * sin(TIME * 2.5));
	ALBEDO = col.rgb * 0.9;
	ALPHA = ring;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("bb", billboard)
	return m


func xp_reward() -> int:
	if metin:
		return int((8 + level * 6) * 12)
	return int((8 + level * 6) * (15 if boss else (2 if elite else 1)))


func gold_reward() -> int:
	var base := level + randi() % (level / 2 + 2)
	if metin:
		return base * 4
	if boss:
		return base * 6
	# Her canavar az az altın verir
	return maxi(1, base / 2)


func take_hit(amount: float) -> void:
	hp -= amount
	flash = 0.12
	if state == 0:
		state = 1
	if metin:
		while next_wave > 0.0 and hp / max_hp <= next_wave:
			wave_request += 1
			next_wave -= 0.25
		return
	if rig and windup <= 0.0 and not boss and hp > 0.0 and randf() < 0.5:
		rig.action("hit", 1.4, 0.6)


func die() -> void:
	dead = true
	var tw := create_tween()
	if metin:
		tw.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.5)
		tw.tween_callback(queue_free)
		return
	if rig and rig.has("death"):
		rig.lock = 0.0
		rig.action("death", 1.0, 2.0)
		tw.tween_interval(1.6)
		tw.tween_property(self, "position:y", -1.2, 1.2)
	else:
		tw.tween_property(self, "rotation:z", PI / 2, 0.35)
		tw.parallel().tween_property(self, "position:y", -0.3, 0.6)
	tw.tween_callback(queue_free)


## Her karede çağrılır; oyuncuya vurduğu hasarı döndürür.
func tick(dt: float, target: Vector3, player_dead: bool) -> float:
	if dead:
		return 0.0
	var dealt := 0.0
	if metin:
		flash = maxf(0.0, flash - dt)
		if poison_t > 0.0:
			poison_t -= dt
			hp -= poison_dps * dt
		runes.rotation.y += dt * 0.6
		scale = Vector3.ONE * (1.04 if flash > 0.0 else 1.0)
		return 0.0
	attack_cd -= dt
	flash = maxf(0.0, flash - dt)
	if poison_t > 0.0:
		poison_t -= dt
		hp -= poison_dps * dt
	var to_player := target - position
	to_player.y = 0
	var dist := to_player.length()
	var from_home := Vector2(position.x - home.x, position.z - home.z).length()
	var aggro := 9.0 if boss else 7.0
	if player_dead:
		state = 2
	elif state == 0 and dist < aggro and aggressive:
		state = 1
	elif state == 1 and (from_home > 16.0 or dist > 20.0):
		state = 2
	var moving := false
	var lunge := 0.0
	if rig:
		rig.tick(dt)
	if windup > 0.0:
		windup -= dt
		lunge = 1.0 - windup / 0.55
		face(to_player)
		if windup <= 0.0:
			if dist < reach + 0.9 and not player_dead:
				dealt = atk * randf_range(0.85, 1.15)
			attack_cd = 1.5 if not boss else 1.9
	elif state == 1:
		if dist > reach:
			step_to(to_player, speed, dt)
			moving = true
		elif attack_cd <= 0.0:
			windup = 0.55
			if rig:
				rig.action("attack", 1.1, 1.0)
	elif state == 2:
		var back := home - position
		back.y = 0
		if back.length() < 0.6:
			state = 0
			hp = minf(max_hp, hp + max_hp * 0.5)
		else:
			step_to(back, speed * 1.3, dt)
			moving = true
			hp = minf(max_hp, hp + max_hp * 0.3 * dt)
	else:
		wander_t -= dt
		if wander_t <= 0.0:
			wander_t = randf_range(2.0, 5.0)
			wander = home + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		var w := wander - position
		w.y = 0
		if w.length() > 0.4:
			step_to(w, speed * 0.35, dt)
			moving = true
	phase += dt * (10.0 if moving else 0.0)
	if rig:
		if moving:
			rig.loop("run" if state != 0 else "walk", 1.0)
		else:
			rig.loop("idle")
	elif not parts.is_empty():
		Models.animate_quad(parts, phase, 1.0 if moving else 0.0, lunge)
	scale = Vector3.ONE * (1.06 if flash > 0.0 else 1.0)
	return dealt


func step_to(v: Vector3, spd: float, dt: float) -> void:
	position += v.normalized() * minf(spd * dt, v.length())
	face(v)


func face(v: Vector3) -> void:
	if v.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 0.25)
