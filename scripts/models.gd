class_name Models
extends RefCounted
## Karakter ve canavar modelleri (basit parçalardan). Yüz yönü +Z.


static func humanoid(root: Node3D, cloth: Color, skin: Color, accent: Color, hood: bool = false, s: float = 1.0, hair: bool = true) -> Dictionary:
	var body := Art.pivot(root, Vector3.ZERO)
	body.scale = Vector3.ONE * s
	var legs: Array = []
	for side in [-1, 1]:
		var hip := Art.pivot(body, Vector3(0.13 * side, 0.82, 0))
		Art.capsule(hip, 0.1, 0.8, Vector3(0, -0.38, 0), cloth.darkened(0.4))
		Art.box(hip, Vector3(0.17, 0.12, 0.3), Vector3(0, -0.76, 0.05), Color("#2a1f18"))
		legs.append(hip)
	Art.capsule(body, 0.25, 0.8, Vector3(0, 1.17, 0), cloth)
	Art.box(body, Vector3(0.52, 0.1, 0.34), Vector3(0, 0.93, 0), accent)
	var arms: Array = []
	for side in [-1, 1]:
		var sh := Art.pivot(body, Vector3(0.33 * side, 1.42, 0))
		Art.capsule(sh, 0.085, 0.62, Vector3(0, -0.28, 0), cloth.darkened(0.12))
		Art.ball(sh, 0.075, Vector3(0, -0.6, 0), skin)
		arms.append(sh)
	Art.ball(body, 0.17, Vector3(0, 1.72, 0), skin)
	if hood:
		Art.ball(body, 0.215, Vector3(0, 1.75, -0.02), cloth.darkened(0.25))
		var tip := Art.cyl(body, 0.0, 0.13, 0.3, Vector3(0, 1.86, -0.2), cloth.darkened(0.25))
		tip.rotation.x = -1.0
		Art.box(body, Vector3(0.26, 0.2, 0.06), Vector3(0, 1.72, 0.18), Color("#0d0b10"))
		for side in [-1, 1]:
			Art.ball(body, 0.025, Vector3(0.06 * side, 1.75, 0.215), Color("#7fe8ff"), -1.0, 3.0)
	elif hair:
		Art.ball(body, 0.18, Vector3(0, 1.8, -0.02), Color("#3a2a1e"), 0.22)
	return {"body": body, "legs": legs, "arms": arms}


static func assassin(root: Node3D) -> Dictionary:
	var p := humanoid(root, Color("#2b2a33"), Color("#d6a27c"), Color("#8e2430"), true)
	var body: Node3D = p.body
	var cape := Art.box(body, Vector3(0.5, 0.95, 0.05), Vector3(0, 1.0, -0.27), Color("#5e1a24"))
	cape.rotation.x = 0.12
	Art.box(body, Vector3(0.34, 0.12, 0.3), Vector3(0, 1.5, 0.05), Color("#8e2430"))
	Art.cyl(body, 0.07, 0.07, 0.6, Vector3(0.12, 1.35, -0.25), Color("#4a3426")).rotation.z = 0.35
	var daggers: Array = []
	for arm in p.arms:
		var d := Art.pivot(arm, Vector3(0, -0.62, 0.05))
		Art.box(d, Vector3(0.05, 0.05, 0.16), Vector3(0, 0, 0), Color("#3b2a20"))
		Art.box(d, Vector3(0.16, 0.03, 0.03), Vector3(0, 0, 0.09), Color("#c9a043"), 0.4, 0.8)
		Art.box(d, Vector3(0.035, 0.015, 0.4), Vector3(0, 0, 0.3), Color("#dfe6ee"), 0.25, 0.9)
		daggers.append(d)
	var bow := Art.pivot(p.arms[0], Vector3(0, -0.6, 0.08))
	for i in 7:
		var a := -1.1 + i * 0.367
		var seg := Art.box(bow, Vector3(0.04, 0.05, 0.2), Vector3(0, sin(a) * 0.55, cos(a) * 0.14), Color("#6b4528"))
		seg.rotation.x = -a
	Art.box(bow, Vector3(0.01, 1.05, 0.01), Vector3(0, 0, -0.02), Color("#e8e2d0"))
	p["daggers"] = daggers
	p["bow"] = bow
	return p


static func bandit(root: Node3D, col: Color = Color("#6b5137"), s: float = 1.0) -> Dictionary:
	var p := humanoid(root, col, Color("#c99470"), col.darkened(0.45), false, s)
	var blade := Art.pivot(p.arms[1], Vector3(0, -0.62, 0.05))
	Art.box(blade, Vector3(0.05, 0.04, 0.75), Vector3(0, 0, 0.4), Color("#b9c0c6"), 0.3, 0.8)
	Art.box(blade, Vector3(0.2, 0.04, 0.04), Vector3(0, 0, 0.02), Color("#5a3d22"))
	Art.box(p.body, Vector3(0.32, 0.12, 0.08), Vector3(0, 1.68, 0.16), Color("#3c2a1c"))
	return p


static func skeleton(root: Node3D, col: Color, s: float) -> Dictionary:
	var p := humanoid(root, col.darkened(0.15), col, col.darkened(0.5), false, s, false)
	for side in [-1, 1]:
		Art.ball(p.body, 0.045, Vector3(0.065 * side, 1.74, 0.15), Color("#ff3a2a"), -1.0, 2.5)
	for i in 4:
		Art.box(p.body, Vector3(0.44, 0.03, 0.3), Vector3(0, 1.0 + i * 0.12, 0.02), col.darkened(0.3))
	var blade := Art.pivot(p.arms[1], Vector3(0, -0.62, 0.05))
	Art.box(blade, Vector3(0.05, 0.04, 0.7), Vector3(0, 0, 0.36), Color("#8a8a80"), 0.4, 0.7)
	return p


static func golem(root: Node3D, col: Color, s: float) -> Dictionary:
	var p := humanoid(root, col, col.lightened(0.1), col.darkened(0.35), false, s, false)
	for side in [-1, 1]:
		Art.box(p.body, Vector3(0.36, 0.34, 0.4), Vector3(0.38 * side, 1.5, 0), col.darkened(0.15))
		Art.box(p.arms[(side + 1) / 2], Vector3(0.24, 0.3, 0.24), Vector3(0, -0.6, 0), col.darkened(0.25))
		Art.ball(p.body, 0.04, Vector3(0.06 * side, 1.74, 0.16), Color("#ffb03a"), -1.0, 3.0)
	Art.box(p.body, Vector3(0.6, 0.5, 0.4), Vector3(0, 1.25, 0.05), col.darkened(0.1))
	return p


static func demon(root: Node3D, col: Color, s: float) -> Dictionary:
	var p := humanoid(root, col, col.lightened(0.15), Color("#1a0a0a"), false, s, false)
	for side in [-1, 1]:
		var horn := Art.cyl(p.body, 0.0, 0.06, 0.3, Vector3(0.11 * side, 1.92, 0.0), Color("#e8dcc0"))
		horn.rotation.z = -0.4 * side
		Art.ball(p.body, 0.035, Vector3(0.065 * side, 1.75, 0.15), Color("#ffe03a"), -1.0, 3.0)
		var wing := Art.box(p.body, Vector3(0.7, 0.5, 0.03), Vector3(0.45 * side, 1.5, -0.28), col.darkened(0.4))
		wing.rotation.z = 0.5 * side
	return p


static func rogue(root: Node3D, col: Color, s: float) -> Dictionary:
	var p := humanoid(root, col, Color("#c99470"), Color("#8a8aa0"), true, s)
	for arm in p.arms:
		var d := Art.pivot(arm, Vector3(0, -0.62, 0.05))
		Art.box(d, Vector3(0.035, 0.015, 0.45), Vector3(0, 0, 0.25), Color("#c8d0e0"), 0.25, 0.9)
	return p


static func quadruped(root: Node3D, col: Color, s: float, kind: String) -> Dictionary:
	var b := Art.pivot(root, Vector3.ZERO)
	b.scale = Vector3.ONE * s
	var dark := col.darkened(0.3)
	var long := 1.1 if kind != "bear" else 0.9
	var thick := 0.27 if kind == "wolf" else 0.36
	if kind == "spider":
		long = 0.5
		thick = 0.34
	var body := Art.capsule(b, thick, long, Vector3(0, 0.66, -0.05), col)
	body.rotation.x = PI / 2
	Art.ball(b, thick * 1.08, Vector3(0, 0.72, 0.3), col)
	var head := Art.pivot(b, Vector3(0, 0.88, 0.62))
	Art.ball(head, 0.2 if kind != "bear" else 0.25, Vector3.ZERO, col)
	var snout := Art.box(head, Vector3(0.16, 0.14, 0.26), Vector3(0, -0.04, 0.2), dark)
	Art.box(head, Vector3(0.07, 0.06, 0.05), Vector3(0, 0.0, 0.34), Color("#141012"))
	for side in [-1, 1]:
		Art.ball(head, 0.035, Vector3(0.09 * side, 0.05, 0.16), Color("#ffd23e") if kind != "boar" else Color("#2b1508"), -1.0, 1.5 if kind != "boar" else 0.0)
		if kind == "wolf":
			Art.cyl(head, 0.0, 0.06, 0.16, Vector3(0.1 * side, 0.2, -0.02), dark)
		elif kind == "bear":
			Art.ball(head, 0.07, Vector3(0.14 * side, 0.18, -0.02), dark)
		else:
			Art.cyl(head, 0.0, 0.05, 0.12, Vector3(0.11 * side, 0.17, 0.0), dark)
			var tusk := Art.cyl(head, 0.0, 0.025, 0.14, Vector3(0.07 * side, -0.08, 0.3), Color("#efe7d4"))
			tusk.rotation.x = -0.6
	if kind == "boar":
		snout.scale = Vector3(1.2, 1.2, 0.8)
		Art.box(b, Vector3(0.08, 0.14, 0.9), Vector3(0, 1.0, 0.0), dark)
	var legs: Array = []
	if kind == "spider":
		for i in 8:
			var side := -1 if i < 4 else 1
			var hip := Art.pivot(b, Vector3(0.25 * side, 0.6, 0.3 - (i % 4) * 0.2))
			var leg := Art.capsule(hip, 0.05, 0.8, Vector3(0.3 * side, -0.25, 0), dark)
			leg.rotation.z = 0.9 * side
			legs.append(hip)
		return {"body": b, "legs": legs, "head": head}
	for z in [0.36, -0.42]:
		for side in [-1, 1]:
			var hip := Art.pivot(b, Vector3(0.17 * side * (1.3 if kind == "bear" else 1.0), 0.55, z))
			Art.capsule(hip, 0.07 if kind == "wolf" else 0.1, 0.55, Vector3(0, -0.26, 0), dark)
			legs.append(hip)
	if kind == "wolf":
		var tail := Art.capsule(b, 0.07, 0.55, Vector3(0, 0.78, -0.75), col)
		tail.rotation.x = -0.9
	return {"body": b, "legs": legs, "head": head}


static func fox(root: Node3D) -> Dictionary:
	var p := quadruped(root, Color("#d8742e"), 0.45, "wolf")
	Art.ball(p.body, 0.1, Vector3(0, 0.55, -1.0), Color("#f4eee2"))
	return p


static func animate_humanoid(p: Dictionary, phase: float, amount: float, attack: float = 0.0) -> void:
	var swing := sin(phase) * 0.75 * amount
	p.legs[0].rotation.x = swing
	p.legs[1].rotation.x = -swing
	p.arms[0].rotation.x = -swing * 0.8
	p.arms[1].rotation.x = swing * 0.8
	p.body.position.y = absf(sin(phase)) * 0.06 * amount
	if attack > 0.0:
		var t := 1.0 - attack
		p.arms[1].rotation.x = lerpf(-2.2, 0.6, t)
		p.arms[0].rotation.x = lerpf(0.4, -1.6, t)


static func animate_quad(p: Dictionary, phase: float, amount: float, lunge: float = 0.0) -> void:
	for i in p.legs.size():
		var dir := 1.0 if i == 0 or i == 3 else -1.0
		p.legs[i].rotation.x = sin(phase) * 0.7 * amount * dir
	p.body.position.y = absf(sin(phase * 2.0)) * 0.04 * amount
	p.body.position.z = lunge * 0.4
	p.head.rotation.x = -lunge * 0.4
