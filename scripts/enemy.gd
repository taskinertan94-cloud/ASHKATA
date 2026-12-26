class_name Enemy
extends Node3D
## Canavar: bekler, oyuncuyu kovalar, hazırlanıp vurur, uzaklaşınca yuvasına döner.

const SPECIES := {
	"Kurt": {"model": "wolf", "col": "#7f7a73", "s": 1.0, "hp": 1.0, "atk": 1.0, "speed": 4.4, "h": 1.3},
	"Yaban Domuzu": {"model": "boar", "col": "#6b4a33", "s": 1.05, "hp": 1.35, "atk": 1.1, "speed": 3.8, "h": 1.4},
	"Eşkıya": {"model": "bandit", "col": "", "s": 1.0, "hp": 1.25, "atk": 1.3, "speed": 3.5, "h": 2.2},
	"Ayı": {"model": "bear", "col": "#4a3324", "s": 1.6, "hp": 2.1, "atk": 1.5, "speed": 3.2, "h": 2.2},
	"Kara Kurt": {"model": "wolf", "col": "#2c2a2e", "s": 1.15, "hp": 1.6, "atk": 1.35, "speed": 4.6, "h": 1.5},
	"Ulu Kurt": {"model": "wolf", "col": "#1d1b20", "s": 2.6, "hp": 16.0, "atk": 2.4, "speed": 4.2, "h": 3.2},
}

var kind := "Kurt"
var level := 1
var boss := false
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


func setup(k: String, lv: int, is_boss: bool, difficulty: float) -> void:
	kind = k
	level = lv
	boss = is_boss
	var d: Dictionary = SPECIES[k]
	max_hp = (40.0 + lv * 28.0) * float(d.hp) * difficulty
	hp = max_hp
	atk = (6.0 + lv * 3.2) * float(d.atk) * difficulty
	speed = float(d.speed)
	height = float(d.h)
	reach = 1.7 * float(d.s) if not boss else 3.2
	respawn_time = 120.0 if boss else 25.0
	match String(d.model):
		"bandit":
			parts = Models.bandit(self)
			is_quad = false
		"bear":
			parts = Models.quadruped(self, Color(d.col), float(d.s), "bear")
		"boar":
			parts = Models.quadruped(self, Color(d.col), float(d.s), "boar")
		_:
			parts = Models.quadruped(self, Color(d.col), float(d.s), "wolf")
	if boss:
		var ring := Art.cyl(self, 1.9, 1.9, 0.04, Vector3(0, 0.05, 0), Color("#a0262f"), 0.8, 1.2)
		ring.scale = Vector3(1, 1, 1)
	wander = home


func xp_reward() -> int:
	return int((8 + level * 6) * (15 if boss else 1) * (1.3 if kind == "Kara Kurt" else 1.0))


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
