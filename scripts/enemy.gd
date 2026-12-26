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
	var col := Color("#2a2430")
	Art.cyl(self, 1.3, 1.6, 0.4, Vector3(0, 0.2, 0), Color("#4a4440"))
	var body := Art.cyl(self, 0.55, 0.95, 3.0, Vector3(0, 1.8, 0), col, 0.4)
	body.rotation.y = 0.4
	Art.cyl(self, 0.0, 0.55, 0.7, Vector3(0, 3.65, 0), col, 0.4)
	runes = Art.pivot(self, Vector3.ZERO)
	for i in 6:
		var a := i * TAU / 6.0
		var r := Art.box(runes, Vector3(0.12, 0.5, 0.04), Vector3(cos(a) * 0.82, 1.4 + (i % 2) * 0.9, sin(a) * 0.82), Color("#ff5a3a"), 0.4, 0.0, 3.0)
		r.rotation.y = -a
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.2, 0)
	glow.light_color = Color("#ff6a3a")
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	add_child(glow)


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
