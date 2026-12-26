class_name Rig
extends RefCounted
## Animasyon oynatıcı: döngü (bekle/yürü/koş) ve tek seferlik hareketler (saldırı, büyü, ölüm).

var root: Node3D
var ap: AnimationPlayer
var anims: Dictionary = {}
var lock := 0.0
var current := ""


func has(state: String) -> bool:
	var nm: String = anims.get(state, "")
	return ap != null and nm != "" and ap.has_animation(nm)


func loop(state: String, speed: float = 1.0) -> void:
	if lock > 0.0 or not has(state):
		return
	var nm: String = anims[state]
	if current != nm:
		ap.play(nm, 0.18, speed)
		current = nm
	ap.speed_scale = speed


## Tek seferlik hareket; süresini döndürür.
func action(state: String, speed: float = 1.0, hold: float = 0.85) -> float:
	if not has(state):
		return 0.0
	var nm: String = anims[state]
	ap.speed_scale = 1.0
	ap.play(nm, 0.08, speed)
	ap.seek(0.0, true)
	current = nm
	lock = ap.get_animation(nm).length / speed * hold
	return lock


func tick(dt: float) -> void:
	lock = maxf(0.0, lock - dt)


func show_parts(names: Array, visible: bool) -> void:
	if root == null:
		return
	for n in names:
		var node := root.find_child(n, true, false)
		if node:
			node.visible = visible
