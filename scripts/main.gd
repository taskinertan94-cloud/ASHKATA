extends Node3D
## Oyunun ana döngüsü: bölgeler, hareket, savaş, ganimet, etkileşim.

const CAM_OFFSET := Vector3(0, 11.5, 6.0)

var world: Node3D
var player: Node3D
var pmodel := {}
var prig: Rig
var pet_rig: Rig
var combo := 0
var pet: Node3D
var pet_model := {}
var hud: HUD
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var region := ""
var ri := 0
var shake := 0.0
var invuln := 0.0
var info := {}
var enemies: Array = []
var loots: Array = []
var arrows: Array = []
var respawns: Array = []
var target: Enemy = null
var atk_cd := 0.0
var potion_cd := 0.0
var blue_cd := 0.0
var world_boss: Enemy = null
var skill_cd := [0.0, 0.0, 0.0, 0.0, 0.0]
var stealth := 0.0
var swift := 0.0
var queue: Array = []
var mounted := false
var horse: Node3D
var horse_rig: Rig
var warned_horse := 0.0
var was_hidden := false
var attack_anim := 0.0
var walk_phase := 0.0
var save_t := 0.0
var dead := false
var busy := false
var interact: Dictionary = {}


func _ready() -> void:
	randomize()
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -32, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Dark fantasy renk ayarı: ACES, güçlü kontrast, hafif soluk renkler, parlayan büyüler
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.75
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.25
	env.adjustment_saturation = 0.85
	env.adjustment_brightness = 1.02
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	world = Node3D.new()
	add_child(world)
	player = Node3D.new()
	add_child(player)
	build_player()
	plight = OmniLight3D.new()
	plight.light_color = Color("#ffc890")
	plight.light_energy = 1.3
	plight.omni_range = 9.0
	plight.omni_attenuation = 1.4
	plight.position = Vector3(0, 3.2, 0.5)
	player.add_child(plight)
	hud = HUD.new()
	add_child(hud)
	hud.camera = cam
	hud.enemies = enemies
	hud.action.connect(_on_action)
	Game.changed.connect(refresh_weapon)
	if Game.has_pet:
		make_pet()
	refresh_weapon()
	apply_gfx()
	load_region("town", "", true)
	add_child(RotateHint.new())
	if not Game.skip_title:
		var ts := TitleScreen.new()
		hud.set_process_input(false)
		hud.visible = false
		ts.started.connect(func():
			hud.visible = true
			hud.set_process_input(true))
		add_child(ts)


## Grafik kalitesi: Düşük / Orta / Yüksek / Ultra
func apply_gfx() -> void:
	var g := Game.gfx
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][g]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.6, 0.8, 1.0, 1.0][g]
	sun.shadow_enabled = g > 0
	sun.directional_shadow_max_distance = [25.0, 40.0, 55.0, 80.0][g]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][g], true)
	env.glow_enabled = g >= 1
	env.fog_enabled = g >= 1
	cam.far = [70.0, 110.0, 150.0, 220.0][g]
	if plight:
		plight.visible = g >= 1


var sword: Node3D
var plight: OmniLight3D
var REGION_LIGHT := [0.8, 0.58, 4.6, 0.25, 0.22, 3.9, 2.8, 0.55, 7.4, 8.4]
var DUNGEON_LIGHT := 3.4
var ambient: CPUParticles3D
var detector_t := 0.0
var detector_arrow: Node3D
var detector_target: Enemy


## Karakter modeli: 0 = insan oranlı, 1 = çizgi film (KayKit)
func build_player() -> void:
	if prig and prig.root:
		prig.root.queue_free()
	prig = null
	sword = null
	for c in player.get_children():
		if not (c == horse or c == plight):
			c.queue_free()
	prig = Assets.rig(["savasci", "human", "rogue_hooded"][Game.char_style], player)
	if prig == null:
		prig = Assets.rig("rogue_hooded", player)
	if prig == null:
		pmodel = Models.assassin(player)
	elif Game.char_style == 0 and prig.anims.get("idle", "") == "r/idle":
		var sk0 := prig.root.find_children("*", "Skeleton3D", true, false)
		if not sk0.is_empty():
			var ba0 := BoneAttachment3D.new()
			ba0.bone_name = "mixamorig_RightHand"
			sk0[0].add_child(ba0)
			var sw0 := Assets.prop(ba0, "res://assets/characters/human_sword.glb", Vector3.ZERO, 0.0, 0.2 / float(Assets.def("savasci").scale))
			if sw0:
				sw0.rotation_degrees = Vector3(90, 0, 0)
				sword = sw0
	elif Game.char_style == 1 and prig.anims.get("idle", "").begins_with("HumanArmature"):
		var sk := prig.root.find_children("*", "Skeleton3D", true, false)
		if not sk.is_empty():
			var ba := BoneAttachment3D.new()
			ba.bone_name = "Palm.R"
			sk[0].add_child(ba)
			var sw := Assets.prop(ba, "res://assets/characters/human_sword.glb", Vector3.ZERO, 0.0, 0.006)
			if sw:
				sw.rotation_degrees = Vector3(-90, 0, 90)
				sword = sw
	if mounted and prig:
		prig.root.position = Vector3(0, [1.05, 1.2, 1.45][Game.char_style], -0.25)
	refresh_weapon()


## Tek elli kılıç: şövalye modelindeki kılıcı suikastçının sağ eline takar.
func attach_sword() -> void:
	if sword or prig == null or not ResourceLoader.exists("res://assets/characters/knight.glb"):
		return
	var hand := prig.root.find_child("Knife", true, false)
	var k := (load("res://assets/characters/knight.glb") as PackedScene).instantiate()
	var src := k.find_child("1H_Sword", true, false)
	if hand and src:
		for c in hand.get_children():
			if c is Node3D:
				c.visible = false
		sword = Node3D.new()
		sword.name = "Kilic"
		hand.add_child(sword)
		for c in src.get_children():
			sword.add_child(c.duplicate())
	k.free()


## Ortam parçacıkları: yaprak, polen, kar, kül, kıvılcım, ateş böceği.
func make_ambient(kind: String) -> void:
	if ambient:
		ambient.queue_free()
		ambient = null
	if Game.gfx == 0:
		return
	var styles := {
		"leaves": [Color("#c8a040"), 0.16, Vector3(0.6, -1.0, 0.3), 90],
		"pollen": [Color("#f8f0c0"), 0.06, Vector3(0.2, -0.15, 0.1), 120],
		"snow": [Color("#ffffff"), 0.1, Vector3(0.3, -1.4, 0.1), 260],
		"ash": [Color("#8a8480"), 0.08, Vector3(0.2, -0.4, 0.1), 140],
		"embers": [Color("#ff7a2a"), 0.07, Vector3(0.1, 1.0, 0.0), 120],
		"fireflies": [Color("#c8a0ff"), 0.08, Vector3(0.0, 0.1, 0.0), 80],
		"sand": [Color("#d8a070"), 0.05, Vector3(1.6, -0.1, 0.2), 160],
		"dust": [Color("#c8b8a0"), 0.04, Vector3(0.05, -0.05, 0.0), 80],
	}
	var st: Array = styles.get(kind, styles["pollen"])
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(st[1], st[1])
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = st[0]
	if kind in ["embers", "fireflies"]:
		m.emission_enabled = true
		m.emission = st[0]
		m.emission_energy_multiplier = 3.0
	p.material_override = m
	p.amount = int(int(st[3]) * (0.6 if Game.gfx == 1 else 1.0))
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22, 6, 18)
	p.direction = st[2]
	p.spread = 25.0
	p.gravity = st[2] * 0.15
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	if kind == "fireflies" or kind == "pollen":
		p.angular_velocity_min = -40.0
		p.angular_velocity_max = 40.0
	add_child(p)
	ambient = p


func refresh_weapon() -> void:
	if prig:
		attach_sword()
		prig.show_parts(["Knife"], Game.weapon == 0)
		if sword:
			sword.visible = Game.weapon == 0
		prig.show_parts(["Knife_Offhand"], false)
		prig.show_parts(["1H_Crossbow"], Game.weapon == 1)
		prig.show_parts(["2H_Crossbow", "Throwable"], false)
		return
	for d in pmodel.daggers:
		d.visible = Game.weapon == 0
	pmodel.bow.visible = Game.weapon == 1


func make_pet() -> void:
	if pet:
		return
	pet = Node3D.new()
	add_child(pet)
	pet_rig = Assets.rig("fox", pet)
	if pet_rig == null:
		pet_model = Models.fox(pet)
	pet.position = player.position + Vector3(1.2, 0, 1.2)
	pet_grow()


## Pet seviye aldıkça büyür.
func pet_grow() -> void:
	if pet:
		pet.scale = Vector3.ONE * (1.0 + Game.pet_lv * 0.02)


# ---------- Bölgeler ----------

func load_region(to: String, from: String = "", instant: bool = false) -> void:
	if busy:
		return
	busy = true
	hud.release_touches()
	if not instant:
		await hud.fade(1.0)
	for c in world.get_children():
		c.queue_free()
	enemies.clear()
	world_boss = null
	for l in loots:
		l.node.queue_free()
	loots.clear()
	for a in arrows:
		a.node.queue_free()
	arrows.clear()
	respawns.clear()
	target = null
	region = to
	match to:
		"field":
			info = World.build_field(world, ri)
		"dungeon":
			info = World.build_dungeon(world, ri)
		_:
			info = World.build_town(world)
	player.position = info.spawns.get(from, info.spawn)
	player.rotation.y = PI
	var e: Dictionary = info.env
	env.background_color = e.bg
	env.ambient_light_color = e.amb
	env.ambient_light_energy = e.amb_e
	sun.light_color = e.sun
	sun.light_energy = e.sun_e
	env.fog_light_color = e.get("fog", e.bg)
	make_ambient(info.get("ambient", "pollen"))
	env.fog_density = 0.014 if info.get("dungeon", false) else 0.011
	dark_grade(to)
	for i in info.camps.size():
		for k in int(info.camps[i].n):
			spawn_enemy(i)
	if pet:
		pet.position = player.position + Vector3(1.2, 0, 1.2)
	cam.position = player.position + CAM_OFFSET
	cam.look_at(player.position + Vector3(0, 0.8, 0))
	hud.set_region(info.title)
	detector_t = 0.0
	detector_arrow = null if detector_arrow == null else detector_arrow
	hud.map_info = info
	hud.player_ref = player
	Game.save_game()
	if not instant:
		await hud.fade(0.0)
	busy = false


## Karanlık, sinematik hava: soğuk gölgeler, sıcak güneş, koyu sisli uzaklık.
func dark_grade(to: String) -> void:
	var k := 0.85 if to == "field" else (0.3 if to == "dungeon" else 0.45)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("#56658a"), 0.35 * k)
	env.ambient_light_energy *= 1.0 - 0.45 * k
	sun.light_color = sun.light_color.lerp(Color("#ffb878"), 0.3 * k)
	sun.light_energy *= 1.0 + 0.1 * k
	env.background_color = env.background_color.darkened(0.55 * k)
	env.fog_light_color = env.fog_light_color.darkened(0.5 * k).lerp(Color("#3a4250"), 0.3 * k)
	env.fog_density *= 1.0 + 0.9 * k
	# Her haritayı aynı karanlık-sinematik parlaklığa dengele
	var m: float = DUNGEON_LIGHT if to == "dungeon" else (REGION_LIGHT[ri] if to == "field" else 0.7)
	env.ambient_light_energy *= m * 1.2
	sun.light_energy *= sqrt(m)
	env.tonemap_exposure = 1.1 * pow(m, 0.25)
	plight.light_energy = 2.2 if to == "dungeon" else (1.4 if to == "field" else 0.6)
	plight.omni_range = 13.0 if to == "dungeon" else 9.0


func spawn_enemy(ci: int) -> void:
	var c: Dictionary = info.camps[ci]
	var e := Enemy.new()
	var lv := randi_range(int(c.lv[0]), int(c.lv[1]))
	var role := "boss" if c.get("boss", false) else ("elite" if c.get("elite", false) else ("metin" if c.get("metin", false) else "mob"))
	e.setup(c.mob, lv, role, float(info.difficulty))
	var off := Vector3.ZERO if (c.get("boss", false) or c.get("metin", false)) else Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	e.home = c.pos + off
	e.position = e.home
	e.rotation.y = randf() * TAU
	e.camp = ci
	world.add_child(e)
	enemies.append(e)


# ---------- Döngü ----------

func _process(delta: float) -> void:
	if busy:
		return
	var dt := minf(delta, 0.05)
	atk_cd -= dt
	potion_cd -= dt
	blue_cd -= dt
	attack_anim = maxf(0.0, attack_anim - dt * 3.5)
	for i in 5:
		skill_cd[i] = maxf(0.0, skill_cd[i] - dt)
		hud.cooldowns[i] = skill_cd[i]
		hud.cooldown_max[i] = Game.skill_cd(i)
	stealth = maxf(0.0, stealth - dt)
	swift = maxf(0.0, swift - dt)
	warned_horse -= dt
	update_queue(dt)
	var mv: Vector2 = hud.joy_vector
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb.length() > 0.1:
		mv = kb
	if mv.length() > 1.0:
		mv = mv.normalized()
	var moving := mv.length() > 0.15 and not dead
	if moving:
		var dir := Vector3(mv.x, 0, mv.y)
		move_player(dir * speed() * mv.length() * dt)
		face(dir)
	pick_target()
	var attacking := (hud.attack_held or Input.is_key_pressed(KEY_SPACE)) and not dead
	var approached := false
	if attacking:
		approached = try_attack(dt, moving)
	walk_phase += dt * 11.0 if (moving or approached) else 0.0
	if prig:
		prig.tick(dt)
		if not dead:
			if mounted:
				prig.loop("sit")
			elif moving or approached:
				prig.loop("run", 1.15)
			else:
				prig.loop("idle")
		if (stealth > 0.0) != was_hidden:
			was_hidden = stealth > 0.0
			for mi in prig.root.find_children("*", "MeshInstance3D", true, false):
				mi.transparency = 0.6 if was_hidden else 0.0
	else:
		Models.animate_humanoid(pmodel, walk_phase, 1.0 if (moving or approached) else 0.0, attack_anim)
	Game.mana = minf(Game.max_mana(), Game.mana + (25.0 if info.get("safe", false) else 5.0) * dt)
	update_enemies(dt)
	update_arrows(dt)
	update_loot(dt)
	update_respawns(dt)
	update_pet(dt)
	update_world_boss(dt)
	update_interact()
	if info.get("safe", false) and not dead:
		Game.heal(Game.max_hp() * 0.15 * dt)
	var want := player.position + CAM_OFFSET
	cam.position = cam.position.lerp(want, minf(1.0, dt * 6.0))
	cam.look_at(cam.position - CAM_OFFSET + Vector3(0, 0.8, 0))
	invuln = maxf(0.0, invuln - dt)
	if ambient:
		ambient.position = player.position + Vector3(0, 7, 0)
	update_detector(dt)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt)
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.6
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		Game.save_game()


func speed() -> float:
	var v := 6.2 * (1.0 + Game.bonus(5) / 100.0)
	if swift > 0.0:
		v *= 1.4
	return v


func face(dir: Vector3) -> void:
	dir.y = 0
	if dir.length() > 0.01:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.z), 0.3)


func blocked(p: Vector3) -> bool:
	var b: Rect2 = info.bounds
	if not b.has_point(Vector2(p.x, p.z)):
		return true
	for r in info.rects:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


func push_out(p: Vector3) -> Vector3:
	for c in info.circles:
		var v := Vector2(p.x - c.x, p.z - c.y)
		var r: float = c.z + 0.35
		if v.length() < r and v.length() > 0.001:
			v = v.normalized() * r
			p.x = c.x + v.x
			p.z = c.y + v.y
	return p


func move_player(step: Vector3) -> void:
	var np := push_out(player.position + step)
	if not blocked(np):
		player.position = np
		return
	var nx := push_out(player.position + Vector3(step.x, 0, 0))
	if not blocked(nx):
		player.position = nx
		return
	var nz := push_out(player.position + Vector3(0, 0, step.z))
	if not blocked(nz):
		player.position = nz


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func pick_target() -> void:
	if target and is_instance_valid(target) and not target.dead and flat(target.position, player.position) < 13.0:
		hud.target = target
		return
	target = null
	var best := 12.0
	for e in enemies:
		var d := flat(e.position, player.position)
		if d < best:
			best = d
			target = e
	hud.target = target


func try_attack(dt: float, moving: bool) -> bool:
	if target == null:
		return false
	var d := flat(target.position, player.position)
	var reach := 2.3 if Game.weapon == 0 else 11.0
	if d > reach:
		if Game.weapon == 0 and not moving and d < 9.0:
			var dir := target.position - player.position
			move_player(dir.normalized() * speed() * dt)
			face(dir)
			return true
		return false
	if atk_cd > 0.0:
		return false
	face(target.position - player.position)
	attack_anim = 1.0
	if Game.weapon == 0:
		atk_cd = 0.42
		combo += 1
		if prig:
			prig.action(["attack", "attack2", "attack3", "attack4"][combo % 4], 1.7, 0.75)
		slash(player.position, player.rotation.y, Color("#e8f0ff"))
		damage(target, Game.attack_power() * randf_range(0.9, 1.1))
	else:
		atk_cd = 0.75
		if prig:
			prig.action("shoot", 1.7, 0.75)
		shoot(target, Game.attack_power() * 0.85)
	return false


func damage(e: Enemy, amount: float, col: Color = Color.WHITE) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var crit := randf() * 100.0 < Game.crit_chance()
	if crit:
		amount *= 1.8
	if stealth > 0.0:
		amount *= 3.0
		crit = true
		stealth = 0.0
	amount = roundf(amount)
	if e.state == 0 and not e.metin:
		for o in enemies:
			if o != e and o.camp == e.camp and o.state == 0 and flat(o.position, e.position) < 9.0:
				o.state = 1
	e.take_hit(amount)
	sparks(e.global_position + Vector3(0, e.height * 0.5, 0), Color("#ffd25a") if crit else Color("#ff6a4a"), 14 if crit else 8)
	var push := e.position - player.position
	push.y = 0
	if push.length() > 0.01 and not e.boss and not e.metin:
		e.position += push.normalized() * 0.25
	if crit:
		shake = maxf(shake, 0.18)
	hud.floater(e.global_position + Vector3(0, e.height, 0), str(int(amount)) + ("!" if crit else ""), Color("#ffd25a") if crit else col)
	var steal := Game.bonus(4)
	if steal > 0.0:
		Game.heal(steal)
	if e.hp <= 0.0:
		kill(e)


func kill(e: Enemy) -> void:
	if e.dead:
		return
	enemies.erase(e)
	if target == e:
		target = null
	var g := e.gold_reward()
	if g > 0:
		drop(e.position, "gold", {"n": g})
	Game.quest_kill(e.kind, e.metin)
	Game.add_xp(int(e.xp_reward() * xp_factor(e.level)))
	if e == world_boss:
		world_boss = null
		Game.boss_timer = Game.BOSS_EVERY
		Game.message.emit("Dünya bossu yenildi! Sıradaki 10 dakika sonra.")
	drop_rewards(e)
	if e.camp >= 0:
		respawns.append([e.respawn_time, e.camp])
	# ölüm efekti: koyu kan ve toz
	sparks(e.position + Vector3(0, e.height * 0.5, 0), Color("#7a0a0a"), 14, 3.5, 0.0)
	sparks(e.position + Vector3(0, 0.3, 0), Color("#5a4a3a"), 10, 2.0, 0.0)
	if e.boss or e.metin:
		flash(e.position, Color("#ff7a3a"), 4.0, 6.0)
	e.die()
	Game.changed.emit()


## Metin2 usulü seviye farkı: kendinden çok düşük canavar az XP verir.
func xp_factor(mob_lv: int) -> float:
	var diff := mob_lv - Game.level
	if diff >= 5:
		return 1.2
	if diff >= -5:
		return 1.0
	return maxf(0.03, 1.0 + (diff + 5) * 0.1)


func drop_rewards(e: Enemy) -> void:
	var dungeon: bool = info.get("dungeon", false)
	var mr := Game.mat_region(e.level)
	if e.metin:
		# Her metin: 1 Beceri Kitabı + 1 Uğur Taşı (+%10 basma şansı) + parça + 1 rastgele ek
		drop(e.position, "book", {"s": Game.random_book()})
		drop(e.position, "luck")
		drop(e.position, "part", {"r": mr})
		var roll := randf()
		if roll < 0.35:
			drop(e.position, "scroll")
		elif roll < 0.6:
			drop(e.position, "item", Game.make_item(e.level, 2.0, [0, 1, 4, 5, 6, 7].pick_random()))
		elif roll < 0.8:
			drop(e.position, "blue")
		else:
			drop(e.position, "potion")
		if e.level >= 30 and randf() < 0.2:
			drop(e.position, "switch")
		if randf() < 0.03 + e.level * 0.0005:
			drop(e.position, "soul")
		return
	if e.boss:
		# Bosslar pet parçası düşürür; değeri haritaya göre artar
		for i in 1 + (1 if randf() < 0.4 else 0) + (1 if e == world_boss else 0):
			drop(e.position, "food", {"r": ri})
		for i in 1 + randi() % 2:
			drop(e.position, "part", {"r": mr})
		if randf() < 0.3:
			drop(e.position, "book", {"s": Game.random_book()})
		if randf() < 0.15:
			drop(e.position, "soul")
		if dungeon:
			for i in 2:
				drop(e.position, "scroll")
	else:
		if randf() < 0.002:
			drop(e.position, "book", {"s": Game.random_book()})
		# Hayvanlardan parça her zaman düşmez
		var pc := (0.08 if dungeon else 0.04) * (2.5 if e.elite else 1.0)
		if randf() < pc:
			drop(e.position, "part", {"r": mr})
		if dungeon and randf() < 0.05:
			drop(e.position, "scroll")
	# Eşya düşmesi nadir: 1 yıllık oyun
	# Normal canavar %10, elit %15, zindan %12, boss %15-25
	var item_chance := (0.25 if e == world_boss else 0.15) if e.boss else (0.15 if e.elite else (0.12 if dungeon else 0.10))
	if randf() < item_chance:
		drop(e.position, "item", Game.make_item(e.level, 3.0 if e.boss else 1.0))
	if randf() < 0.025:
		drop(e.position, "potion")
	elif randf() < 0.025:
		drop(e.position, "blue")


func drop(pos: Vector3, kind: String, item: Dictionary = {}) -> void:
	var n := Node3D.new()
	world.add_child(n)
	n.position = pos + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1))
	var label := ""
	var lcol := Color("#e8e4d8")
	match kind:
		"item":
			lcol = Game.rarity_color(item)
			label = Game.item_name(item)
			Art.box(n, Vector3(0.32, 0.32, 0.32), Vector3.ZERO, lcol, 0.3, 0.6, 1.8)
			var beam := Art.cyl(n, 0.05, 0.05, 3.0, Vector3(0, 1.5, 0), lcol, 0.5, 2.0)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam.visible = int(item.get("r", 0)) >= 2
		"gold":
			lcol = Color("#ffd25a")
			label = "%d Altın" % int(item.n)
			for k in 3:
				Art.cyl(n, 0.12, 0.12, 0.04, Vector3(randf_range(-0.15, 0.15), -0.3 + k * 0.05, randf_range(-0.15, 0.15)), lcol, 0.3, 1.2)
		"book":
			label = "Beceri Kitabı: " + Game.book_name(int(item.s))
			lcol = Color("#c88aff")
			Art.box(n, Vector3(0.36, 0.1, 0.28), Vector3.ZERO, Color("#6a2a8a"), 0.6, 0.0, 1.2)
		"soul":
			label = "Ruh Taşı"
			lcol = Color("#ff6aff")
			Art.ball(n, 0.16, Vector3.ZERO, Color("#d050ff"), -1.0, 2.5)
		"part":
			label = Game.mat_name(int(item.r))
			lcol = Color("#5ac8ff")
			Art.cyl(n, 0.0, 0.18, 0.45, Vector3.ZERO, lcol, 0.2, 2.0)
		"luck":
			label = "Uğur Taşı"
			lcol = Color("#7dff9a")
			Art.ball(n, 0.17, Vector3.ZERO, Color("#3adf6a"), -1.0, 2.5)
		"food":
			label = "Boss Ruhu (%s)" % World.REGIONS[int(item.r)].name
			lcol = Color("#ffa04a")
			Art.ball(n, 0.2, Vector3.ZERO, Color("#ff7a20"), -1.0, 3.0)
		"blue":
			label = "Mavi İksir"
			lcol = Color("#7ab0ff")
			Art.ball(n, 0.16, Vector3.ZERO, Color("#3a6ae0"), -1.0, 1.4)
		"switch":
			label = "Efsun Değiştirme Kağıdı"
			lcol = Color("#9ae0ff")
			Art.cyl(n, 0.08, 0.08, 0.42, Vector3.ZERO, lcol, 0.6, 1.2).rotation.z = PI / 2
		"scroll":
			label = "Efsun Ekleme Kağıdı"
			lcol = Color("#f4ecd0")
			Art.cyl(n, 0.08, 0.08, 0.42, Vector3.ZERO, lcol, 0.6, 0.8).rotation.z = PI / 2
		_:
			label = "İksir"
			lcol = Color("#ff7a8a")
			Art.ball(n, 0.16, Vector3.ZERO, Color("#e0455a"), -1.0, 1.2)
	var tag := Art.label(n, label, Vector3(0, 0.9, 0), 30, lcol)
	tag.outline_modulate = Color(0, 0, 0, 0.9)
	loots.append({"node": n, "kind": kind, "item": item})


func update_loot(dt: float) -> void:
	var reach := 5.5 if Game.has_pet else 1.8
	for l in loots.duplicate():
		var n: Node3D = l.node
		n.rotation.y += dt * 2.0
		if flat(n.position, player.position) > reach:
			continue
		match l.kind:
			"item":
				if Game.inventory.size() >= Game.INV_SIZE:
					continue
				Game.inventory.append(l.item)
				Game.message.emit("Eşya: " + Game.item_name(l.item))
			"gold":
				Game.gold += int(l.item.n)
				hud.floater(n.position + Vector3.UP, "+%d altın" % int(l.item.n), Color("#ffd25a"))
			"book":
				Game.books[int(l.item.s)] += 1
				Game.message.emit("Beceri Kitabı: " + Game.book_name(int(l.item.s)))
			"soul":
				Game.soul_stones += 1
				Game.message.emit("Ruh Taşı!")
			"part":
				Game.mats[int(l.item.r)] += 1
				hud.floater(n.position + Vector3.UP, "+1 parça", Color("#5ac8ff"))
			"luck":
				Game.luck += 1
				Game.message.emit("Uğur Taşı! (+%10 basma şansı)")
			"food":
				Game.pet_food[int(l.item.r)] += 1
				Game.message.emit("Boss Ruhu! Petini besle.")
			"blue":
				Game.blue += 1
				hud.floater(n.position + Vector3.UP, "+1 mavi iksir", Color("#7ab0ff"))
			"scroll":
				Game.scrolls += 1
				Game.message.emit("Efsun Ekleme Kağıdı!")
			"switch":
				Game.switches += 1
				Game.message.emit("Efsun Değiştirme Kağıdı!")
			_:
				Game.potions += 1
				hud.floater(n.position + Vector3.UP, "+1 iksir", Color("#ff7a8a"))
		n.queue_free()
		loots.erase(l)
		Game.changed.emit()


func shoot(e: Enemy, amount: float, col: Color = Color("#c9975a"), on_hit: Callable = Callable()) -> void:
	var n := Node3D.new()
	world.add_child(n)
	n.position = player.position + Vector3(0, 1.3 + (0.9 if mounted else 0.0), 0)
	Art.box(n, Vector3(0.04, 0.04, 0.7), Vector3.ZERO, col, 0.5, 0.0, 0.0 if col == Color("#c9975a") else 2.5)
	Art.box(n, Vector3(0.1, 0.02, 0.12), Vector3(0, 0, -0.32), Color("#d9404f"))
	arrows.append({"node": n, "target": e, "dmg": amount, "on_hit": on_hit})


func update_arrows(dt: float) -> void:
	for a in arrows.duplicate():
		var n: Node3D = a.node
		var e = a.target
		if not is_instance_valid(e) or e.dead:
			n.queue_free()
			arrows.erase(a)
			continue
		var aim: Vector3 = e.global_position + Vector3(0, e.height * 0.5, 0)
		var v := aim - n.position
		if v.length() < 0.6:
			var cb: Callable = a.on_hit
			if cb.is_valid():
				cb.call(e)
			damage(e, a.dmg)
			n.queue_free()
			arrows.erase(a)
			continue
		n.look_at(aim)
		n.position += v.normalized() * minf(26.0 * dt, v.length())


func update_enemies(dt: float) -> void:
	for e in enemies.duplicate():
		var hit: float = e.tick(dt, player.position, dead or stealth > 0.0)
		if hit > 0.0:
			hurt(hit)
		if e.metin and e.wave_request > 0:
			e.wave_request -= 1
			metin_wave(e)
		if e.hp <= 0.0 and not e.dead:
			kill(e)


## Metin taşı vuruldukça etrafına bölgenin canavarlarını çağırır.
func metin_wave(stone: Enemy) -> void:
	if region != "field":
		return
	var mobs: Array = World.REGIONS[ri].mobs
	sparks(stone.position + Vector3(0, 2.0, 0), Color("#ff5a3a"), 24, 6.0)
	shake = maxf(shake, 0.15)
	for k in 3:
		var e := Enemy.new()
		e.setup(mobs[randi() % mobs.size()], stone.level, "mob", float(info.difficulty))
		var a := randf() * TAU
		e.home = stone.position + Vector3(cos(a), 0, sin(a)) * 3.5
		e.position = e.home
		e.camp = -1
		e.state = 1
		world.add_child(e)
		enemies.append(e)
		effect(e.position, Color("#ff5a3a"), 1.2)


func update_respawns(dt: float) -> void:
	for r in respawns.duplicate():
		r[0] -= dt
		if r[0] <= 0.0:
			respawns.erase(r)
			spawn_enemy(r[1])


func hurt(amount: float) -> void:
	if dead or invuln > 0.0:
		return
	if swift > 0.0 and randf() < 0.2:
		hud.floater(player.position + Vector3(0, 2.2, 0), "Kaçındı", Color("#9affc0"))
		return
	shake = maxf(shake, 0.12)
	Game.hp -= amount
	if prig and prig.lock <= 0.0 and randf() < 0.3:
		prig.action("hit", 1.6, 0.5)
	hud.floater(player.position + Vector3(0, 2.2, 0), "-%d" % int(amount), Color("#ff5a5a"))
	if Game.hp <= 0.0:
		die()


func die() -> void:
	set_mounted(false)
	dead = true
	Game.hp = 0.0
	Game.death_penalty()
	hud.release_touches()
	if prig:
		prig.lock = 0.0
		prig.action("death", 1.0, 99.0)
	else:
		pmodel.body.rotation.x = -PI / 2
	var here := region
	for i in range(5, 0, -1):
		hud.show_death("Öldün\n%d saniye sonra dirileceksin" % i)
		await get_tree().create_timer(1.0).timeout
	hud.show_death("")
	if prig:
		prig.lock = 0.0
		prig.loop("idle")
	else:
		pmodel.body.rotation.x = 0.0
	if region != here:
		return
	dead = false
	invuln = 2.5
	Game.hp = Game.max_hp() * 0.5
	Game.mana = Game.max_mana() * 0.5
	effect(player.position, Color("#fff2a8"), 2.2)
	Game.message.emit("Dirildin")


func update_pet(dt: float) -> void:
	if not pet:
		return
	var v := player.position + player.basis.x * 1.2 - player.basis.z * 0.8 - pet.position
	v.y = 0
	var moving := v.length() > 1.0
	if moving:
		pet.position += v.normalized() * minf(v.length(), speed() * 1.1 * dt)
		pet.rotation.y = lerp_angle(pet.rotation.y, atan2(v.x, v.z), 0.2)
	if v.length() > 15.0:
		pet.position = player.position + Vector3(1, 0, 1)
	if pet_rig:
		pet_rig.loop("run" if moving else "idle", 1.2)
	else:
		Models.animate_quad(pet_model, walk_phase * 1.3, 1.0 if moving else 0.0)


func update_interact() -> void:
	interact = {}
	var best := 3.0
	for n in info.npcs:
		var d := flat(n.pos, player.position)
		if d < best:
			best = d
			interact = n
	hud.interact_text = "" if interact.is_empty() else String(interact.name)


# ---------- Tuşlar ----------

func _on_action(id: String) -> void:
	if busy or dead:
		return
	match id:
		"weapon":
			Game.weapon = 1 - Game.weapon
			Game.hp = minf(Game.hp, Game.max_hp())
			Game.changed.emit()
		"potion":
			use_potion()
		"blue":
			use_blue()
		"detector":
			start_detector()
		"interact":
			do_interact()
		"pet_bought":
			make_pet()
		"pet_fed":
			pet_grow()
		"char":
			build_player()
		"gfx":
			apply_gfx()
			if region != "":
				load_region(region, region)
		_:
			if id.begins_with("skill"):
				cast(int(id.substr(5)))
			elif id.begins_with("travel:"):
				var to := int(id.substr(7))
				var cost := Game.teleport_cost(to)
				if Game.gold < cost:
					Game.message.emit("Işınlanmak için %d altın gerekir" % cost)
					return
				Game.gold -= cost
				ri = to
				load_region("field", region)


func use_potion() -> void:
	if Game.potions <= 0 or potion_cd > 0.0 or Game.hp >= Game.max_hp():
		return
	Game.potions -= 1
	potion_cd = 1.0
	Game.heal(Game.max_hp() * Game.RED_HEAL)
	effect(player.position, Color("#e0455a"), 1.6)
	Game.changed.emit()


func use_blue() -> void:
	if Game.blue <= 0 or blue_cd > 0.0 or Game.mana >= Game.max_mana():
		return
	Game.blue -= 1
	blue_cd = 1.0
	Game.mana = minf(Game.max_mana(), Game.mana + Game.max_mana() * Game.BLUE_MANA)
	effect(player.position, Color("#4a7ae0"), 1.6)
	Game.changed.emit()


# ---------- Dünya bossu: bulunduğun haritada 10 dakikada bir ----------

func update_world_boss(dt: float) -> void:
	if region != "field":
		hud.boss_text = ""
		return
	if world_boss and is_instance_valid(world_boss) and not world_boss.dead:
		hud.boss_text = "Dünya bossu sahada: %s" % world_boss.kind
		return
	Game.boss_timer -= dt
	hud.boss_text = "Dünya bossu: %d:%02d" % [int(Game.boss_timer) / 60, int(Game.boss_timer) % 60]
	if Game.boss_timer <= 0.0:
		spawn_world_boss()


func spawn_world_boss() -> void:
	var def: Dictionary = World.REGIONS[ri]
	var spots: Array = []
	for c in info.camps:
		if not c.get("metin", false) and not c.get("boss", false) and flat(c.pos, player.position) > 25.0:
			spots.append(c.pos)
	var pos: Vector3 = spots.pick_random() if not spots.is_empty() else player.position + Vector3(20, 0, 0)
	var e := Enemy.new()
	e.setup(def.boss, int(def.lv[1]), "boss", float(info.difficulty))
	e.home = pos + Vector3(4, 0, 4)
	e.position = e.home
	e.camp = -1
	world.add_child(e)
	enemies.append(e)
	world_boss = e
	Game.boss_timer = Game.BOSS_EVERY
	Game.message.emit("Dünya bossu ortaya çıktı: %s! Haritada kırmızı yıldız." % def.boss[0])


# ---------- Metin dedektörü ----------

func start_detector() -> void:
	var best: Enemy = null
	var bd := 1e9
	for e in enemies:
		if e.metin and not e.dead:
			var d := flat(e.position, player.position)
			if d < bd:
				bd = d
				best = e
	if best == null:
		Game.message.emit("Bu bölgede şu an metin taşı yok")
		return
	detector_target = best
	detector_t = 30.0
	if detector_arrow == null:
		detector_arrow = Node3D.new()
		add_child(detector_arrow)
		var shaft := Art.box(detector_arrow, Vector3(0.18, 0.06, 1.0), Vector3(0, 0, 0.5), Color("#ff9a3a"), 0.4, 0.0, 2.5)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var head := Art.prism(detector_arrow, Vector3(0.6, 0.6, 0.06), Vector3(0, 0, 1.2), Color("#ffb35a"))
		head.rotation.x = PI / 2
		head.material_override = Art.mat(Color("#ffb35a"), 0.4, 0.0, 2.5)
	detector_arrow.visible = true


func update_detector(dt: float) -> void:
	if detector_t <= 0.0:
		hud.detector_text = ""
		return
	detector_t -= dt
	if not is_instance_valid(detector_target) or detector_target.dead or detector_t <= 0.0:
		detector_t = 0.0
		if detector_arrow:
			detector_arrow.visible = false
		hud.detector_text = ""
		return
	var v := detector_target.position - player.position
	v.y = 0
	var d := v.length()
	if detector_arrow:
		detector_arrow.position = player.position + Vector3(0, 0.35, 0) + v.normalized() * 1.6
		detector_arrow.rotation.y = atan2(v.x, v.z)
		detector_arrow.visible = d > 5.0
	hud.detector_text = "Metin Taşı Sv%d: %d m" % [detector_target.level, int(d)]


func set_mounted(_on: bool) -> void:
	pass


# ---------- Skiller ----------

func update_queue(dt: float) -> void:
	for q in queue.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			queue.erase(q)
			var cb: Callable = q[1]
			if cb.is_valid():
				cb.call()


func skill_ready(i: int) -> bool:
	if Game.group < 0:
		Game.message.emit("Seviye %d olunca Yaşlı Kam'dan bir yol seç" % Game.GROUP_LV)
		return false
	if skill_cd[i] > 0.0:
		return false
	if info.get("safe", false):
		Game.message.emit("Köyde savaşamazsın")
		return false
	if Game.mana < Game.skill_cost(i):
		Game.message.emit("Ruh gücün yetersiz")
		return false
	Game.mana -= Game.skill_cost(i)
	skill_cd[i] = Game.skill_cd(i)
	skill_heal()
	return true


## Her skill canın %4'ünü geri verir.
func skill_heal() -> void:
	var amount := Game.max_hp() * 0.04
	Game.heal(amount)
	hud.floater(player.position + Vector3(0, 2.4, 0), "+%d" % int(amount), Color("#7ddc6a"))


func need_target(reach: float) -> bool:
	pick_target()
	if target == null or flat(target.position, player.position) > reach:
		Game.message.emit("Yakında hedef yok")
		return false
	return true


func cast(i: int) -> void:
	var needs := {0: [0, 10.0], 1: [0, 4.0], 5: [1, 12.0], 6: [1, 14.0], 7: [1, 13.0], 9: [1, 13.0]}
	var id := maxi(Game.group, 0) * 5 + i
	if needs.has(id) and Game.group >= 0 and not need_target(needs[id][1]):
		return
	if not skill_ready(i):
		return
	var p := Game.attack_power() * Game.skill_mult(i)
	match id:
		0: skill_ambush(p)
		1: skill_fast(p)
		2: skill_spin(p)
		3: skill_stealth()
		4: skill_poison_cloud(p)
		5: skill_multi(p)
		6: skill_rain(p)
		7: skill_fire(p)
		8: skill_step()
		9: skill_poison_arrow(p)


func skill_ambush(p: float) -> void:
	if prig:
		prig.action("dash", 1.8, 0.6)
	var dir := target.position - player.position
	dir.y = 0
	var dest := push_out(target.position - dir.normalized() * 1.3)
	effect(player.position, Color("#9a6cff"), 1.4)
	if not blocked(dest):
		player.position = dest
	face(dir)
	effect(player.position, Color("#9a6cff"), 1.6)
	damage(target, p * 2.6, Color("#c9a6ff"))


func skill_fast(p: float) -> void:
	var t := target
	face(t.position - player.position)
	for h in 4:
		queue.append([h * 0.13, func():
			if is_instance_valid(t) and not t.dead:
				if prig:
					prig.action(["attack", "attack2", "attack3"][h % 3], 2.4, 0.5)
				slash(player.position, player.rotation.y, Color("#ffd0d0"))
				damage(t, p * 0.75, Color("#ffd0d0"))])


func skill_spin(p: float) -> void:
	if prig:
		prig.action("spin", 1.5, 0.8)
	shake = 0.2
	effect(player.position, Color("#dfe6ee"), 3.6)
	for k in 4:
		slash(player.position, player.rotation.y + k * PI / 2, Color("#dfe6ee"))
	for e in enemies.duplicate():
		if flat(e.position, player.position) < 3.8:
			damage(e, p * 1.7)


func skill_stealth() -> void:
	stealth = 8.0
	effect(player.position, Color("#9a6cff"), 2.0)
	sparks(player.position + Vector3(0, 1.0, 0), Color("#9a6cff"), 20, 3.0)
	Game.message.emit("Görünmezsin: sonraki vuruşun 3 kat")


func skill_poison_cloud(p: float) -> void:
	if prig:
		prig.action("cast", 1.3, 0.8)
	sparks(player.position + Vector3(0, 0.5, 0), Color("#7ddc4a"), 24, 5.0)
	effect(player.position, Color("#7ddc4a"), 5.5)
	poison_area(player.position, 5.8, p * 0.45, Color("#7ddc4a"))


func poison_area(center: Vector3, radius: float, dps: float, _col: Color) -> void:
	for e in enemies:
		if flat(e.position, center) < radius:
			e.poison_t = 6.0
			e.poison_dps = dps
			if e.state == 0 and not e.metin:
				e.state = 1


func skill_multi(p: float) -> void:
	var t := target
	face(t.position - player.position)
	for h in 5:
		queue.append([h * 0.1, func():
			if is_instance_valid(t) and not t.dead:
				if prig:
					prig.action("shoot", 2.6, 0.4)
				shoot(t, p * 0.55, Color("#9adfff"))])


func skill_rain(p: float) -> void:
	if prig:
		prig.action("shoot", 1.4, 0.8)
	var center := target.position
	shake = 0.15
	effect(center, Color("#ffcf6a"), 4.0)
	sparks(center + Vector3(0, 3.0, 0), Color("#ffcf6a"), 30, 2.0)
	for e in enemies.duplicate():
		if flat(e.position, center) < 4.2:
			damage(e, p * 1.5)


func skill_fire(p: float) -> void:
	if prig:
		prig.action("shoot", 1.5, 0.7)
	face(target.position - player.position)
	shoot(target, p * 1.8, Color("#ff7a2a"), func(e):
		effect(e.position, Color("#ff7a2a"), 3.0)
		sparks(e.position + Vector3(0, 1, 0), Color("#ff7a2a"), 30, 5.0)
		shake = 0.2
		for o in enemies.duplicate():
			if o != e and flat(o.position, e.position) < 3.0:
				damage(o, p * 0.9, Color("#ffb070"))
		poison_area(e.position, 3.0, p * 0.3, Color("#ff7a2a")))


func skill_step() -> void:
	swift = 10.0
	effect(player.position, Color("#9affc0"), 2.0)
	Game.message.emit("Hafif Adım: hızlandın")


func skill_poison_arrow(p: float) -> void:
	if prig:
		prig.action("shoot", 1.5, 0.7)
	face(target.position - player.position)
	shoot(target, p * 1.1, Color("#7ddc4a"), func(e):
		effect(e.position, Color("#7ddc4a"), 3.0)
		poison_area(e.position, 3.2, p * 0.5, Color("#7ddc4a")))


## Hançer savuruşu: oyuncunun önünde parlayan yay.
func slash(pos: Vector3, yaw: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = slash_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	mi.material_override = m
	mi.position = pos + Vector3(0, 1.1, 0)
	mi.rotation = Vector3(0, yaw + randf_range(-0.3, 0.3), randf_range(-0.35, 0.35))
	world.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "rotation:y", mi.rotation.y - 1.2, 0.16)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.2)
	tw.tween_callback(mi.queue_free)


var _slash_mesh: ArrayMesh


func slash_mesh() -> ArrayMesh:
	if _slash_mesh:
		return _slash_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for i in n:
		var a0 := -1.0 + 2.0 * i / n
		var a1 := -1.0 + 2.0 * (i + 1) / n
		var w0 := sin(PI * i / n) * 0.45
		var w1 := sin(PI * (i + 1) / n) * 0.45
		var o0 := Vector3(sin(a0), 0, cos(a0)) * 1.9
		var o1 := Vector3(sin(a1), 0, cos(a1)) * 1.9
		var i0 := Vector3(sin(a0), 0, cos(a0)) * (1.9 - w0)
		var i1 := Vector3(sin(a1), 0, cos(a1)) * (1.9 - w1)
		for v in [i0, o0, o1, i0, o1, i1]:
			st.add_vertex(v)
	_slash_mesh = st.commit()
	return _slash_mesh


## Vuruş kıvılcımları.
func sparks(pos: Vector3, col: Color, amount: int = 8, spread: float = 3.0, glow: float = 3.0) -> void:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	p.mesh = mesh
	p.material_override = Art.mat(col, 0.4, 0.0, glow)
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.45
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = spread * 0.6
	p.initial_velocity_max = spread * 1.4
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.position = pos
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func effect(pos: Vector3, col: Color, radius: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.85
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = Art.mat(col, 0.4, 0.0, 2.5)
	mi.position = pos + Vector3(0, 0.3, 0)
	mi.scale = Vector3(0.3, 0.3, 0.3)
	world.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius, 0.5, radius), 0.3)
	tw.tween_callback(mi.queue_free)
	flash(pos, col, radius)


## Becerilerde renkli ışık patlaması
func flash(pos: Vector3, col: Color, radius: float = 2.0, energy: float = 4.0) -> void:
	if Game.gfx == 0:
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = maxf(4.0, radius * 2.6)
	l.position = pos + Vector3(0, 1.2, 0)
	world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.45)
	tw.tween_callback(l.queue_free)


func do_interact() -> void:
	if interact.is_empty():
		return
	match String(interact.act):
		"smith":
			hud.open_smith()
		"shop":
			hud.open_shop()
		"pet":
			hud.open_pet()
		"quest":
			hud.open_quest()
		"map":
			hud.open_map()
		"gate":
			ri = 0
			load_region("field", region)
		"to_field":
			load_region("field", region)
		"to_town":
			load_region("town", region)
		"to_dungeon":
			var need := World.dungeon_level(ri)
			if Game.level < need:
				Game.message.emit("Bu zindan için seviye %d gerekir" % need)
			else:
				load_region("dungeon", region)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save_game()
