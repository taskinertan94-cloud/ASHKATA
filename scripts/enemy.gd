class_name Enemy
extends Node3D
## Canavar: bekler, oyuncuyu kovalar, hazırlanıp vurur, uzaklaşınca yuvasına döner.

## Model başına temel değerler: can, saldırı, hız, boy
const MODEL_STATS := {
	"wolf": [1.0, 1.0, 4.4, 1.3], "boar": [1.35, 1.1, 3.8, 1.4], "bear": [2.1, 1.5, 3.2, 1.4],
	"spider": [1.1, 1.2, 4.6, 0.9], "bandit": [1.25, 1.3, 3.5, 2.2], "skeleton": [1.2, 1.25, 3.6, 2.2],
	"golem": [2.2, 1.4, 2.9, 2.2], "demon": [1.5, 1.5, 3.8, 2.4], "rogue": [1.3, 1.5, 4.2, 2.2],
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


func setup(mob: Array, lv: int, role: String, difficulty: float) -> void:
	kind = mob[0]
	level = lv
	boss = role == "boss"
	elite = role == "elite"
	var model: String = mob[1]
	var col := Color(mob[2])
	var sz: float = mob[3]
	var st: Array = MODEL_STATS[model]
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
	height = float(st[3]) * (sz if model in ["wolf", "boar", "bear", "spider"] else sz * 1.0)
	reach = 1.7 * sz if not boss else 3.2
	respawn_time = 120.0 if boss else 25.0
	is_quad = model in ["wolf", "boar", "bear", "spider"]
	match model:
		"bandit":
			parts = Models.bandit(self, col, sz)
		"skeleton":
			parts = Models.skeleton(self, col, sz)
		"golem":
			parts = Models.golem(self, col, sz)
		"demon":
			parts = Models.demon(self, col, sz)
		"rogue":
			parts = Models.rogue(self, col, sz)
		_:
			parts = Models.quadruped(self, col, sz, model)
	if boss:
		Art.cyl(self, 1.9, 1.9, 0.04, Vector3(0, 0.05, 0), Color("#a0262f"), 0.8, 1.2)
	wander = home


func xp_reward() -> int:
	return int((8 + level * 6) * (15 if boss else (2 if elite else 1)))


func gold_reward() -> int:
	return int((level * 2 + randi() % (level + 3)) * (10 if boss else 1))


func take_hit(amount: float) -> void:
	hp -= amount
	flash = 0.12
	if state == 0:
		state = 1


func die() -> void:
	dead = true
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", PI / 2, 0.35)
	tw.parallel().tween_property(self, "position:y", -0.3, 0.6)
	tw.tween_callback(queue_free)


## Her karede çağrılır; oyuncuya vurduğu hasarı döndürür.
func tick(dt: float, target: Vector3, player_dead: bool) -> float:
	if dead:
		return 0.0
	var dealt := 0.0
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
	elif state == 0 and dist < aggro:
		state = 1
	elif state == 1 and (from_home > 16.0 or dist > 20.0):
		state = 2
	var moving := false
	var lunge := 0.0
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
	if is_quad:
		Models.animate_quad(parts, phase, 1.0 if moving else 0.0, lunge)
	else:
		Models.animate_humanoid(parts, phase, 1.0 if moving else 0.0, lunge)
	scale = Vector3.ONE * (1.08 if flash > 0.0 else 1.0)
	return dealt


func step_to(v: Vector3, spd: float, dt: float) -> void:
	position += v.normalized() * minf(spd * dt, v.length())
	face(v)


func face(v: Vector3) -> void:
	if v.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 0.25)
