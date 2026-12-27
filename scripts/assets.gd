class_name Assets
extends RefCounted
## Hazır (CC0) modeller: KayKit karakterleri ve Quaternius hayvan/köy/doğa paketleri.

const HUMAN := {
	"idle": "Idle", "walk": "Walking_A", "run": "Running_A",
	"attack": "1H_Melee_Attack_Chop", "attack2": "1H_Melee_Attack_Slice_Diagonal",
	"hit": "Hit_A", "death": "Death_A", "cast": "Spellcast_Shoot", "cheer": "Cheer", "talk": "Interact",
}
const PLAYER := {
	"idle": "Idle", "walk": "Walking_A", "run": "Running_A",
	"attack": "1H_Melee_Attack_Slice_Diagonal", "attack2": "1H_Melee_Attack_Chop", "attack3": "1H_Melee_Attack_Stab", "attack4": "1H_Melee_Attack_Slice_Horizontal",
	"shoot": "1H_Ranged_Shoot", "dash": "Dodge_Forward", "spin": "2H_Melee_Attack_Spinning",
	"cast": "Spellcast_Shoot", "hit": "Hit_A", "death": "Death_A", "cheer": "Cheer", "sit": "Sit_Chair_Idle",
}


const HUMAN_PLAYER := {
	"idle": "HumanArmature|Idle_swordRight", "walk": "HumanArmature|Walking", "run": "HumanArmature|Run_swordRight",
	"attack": "HumanArmature|Run_swordAttack", "attack2": "HumanArmature|swordAttackJump", "attack3": "HumanArmature|Run_swordAttack", "attack4": "HumanArmature|swordAttackJump",
	"shoot": "HumanArmature|Run_swordAttack", "dash": "HumanArmature|Roll_sword", "spin": "HumanArmature|swordAttackJump",
	"cast": "HumanArmature|swordAttackJump", "hit": "", "death": "HumanArmature|Death", "cheer": "HumanArmature|Jump", "sit": "HumanArmature|Idle",
}


## Aktarılmış animasyon kütüphanesi ("r/idle" gibi) için durum -> isim eşlemesi
static func lib_anims(keys: Array) -> Dictionary:
	var d := {}
	for k in keys:
		d[k] = "r/" + k
	return d


static func animal(prefix: String, attack: String) -> Dictionary:
	return {"idle": prefix + "Idle", "walk": prefix + "Walk", "run": prefix + "Gallop",
		"attack": prefix + attack, "hit": prefix + "Idle_HitReact_Left", "death": prefix + "Death"}


static func critter(prefix: String, run: String = "Walk") -> Dictionary:
	return {"idle": prefix + "Idle", "walk": prefix + "Walk", "run": prefix + run,
		"attack": prefix + "Attack", "hit": "", "death": prefix + "Death"}


static func models() -> Dictionary:
	return {
		"savasci": {"path": "res://assets/characters/savasci.glb", "scale": 1.7, "library": "res://assets/characters/savasci_anims.res", "anims": lib_anims(["idle", "walk", "run", "attack", "attack2", "attack3", "attack4", "shoot", "cast", "spin", "hit", "death", "dash", "cheer", "sit"])},
		"human": {"path": "res://assets/characters/human_knight.glb", "scale": 0.42, "anims": HUMAN_PLAYER, "colors": {"Armor": Color("#4a1820"), "Boots": Color("#1e1614")}},
		"rogue_hooded": {"path": "res://assets/characters/rogue_hooded.glb", "scale": 0.7, "anims": PLAYER},
		"rogue": {"path": "res://assets/characters/rogue.glb", "scale": 0.7, "anims": HUMAN},
		"barbarian": {"path": "res://assets/characters/barbarian.glb", "scale": 0.72, "anims": HUMAN},
		"knight": {"path": "res://assets/characters/knight.glb", "scale": 0.72, "anims": HUMAN},
		"mage": {"path": "res://assets/characters/mage.glb", "scale": 0.7, "anims": HUMAN},
		"skeleton_minion": {"path": "res://assets/characters/skeleton_minion.glb", "scale": 0.7, "anims": HUMAN},
		"skeleton_rogue": {"path": "res://assets/characters/skeleton_rogue.glb", "scale": 0.7, "anims": HUMAN},
		"skeleton_mage": {"path": "res://assets/characters/skeleton_mage.glb", "scale": 0.7, "anims": HUMAN},
		"skeleton_warrior": {"path": "res://assets/characters/skeleton_warrior.glb", "scale": 0.72, "anims": HUMAN},
		"wolf": {"path": "res://assets/animals/wolf.glb", "scale": 0.38, "anims": animal("AnimalArmature|", "Attack")},
		"horse": {"path": "res://assets/animals/horse.glb", "scale": 0.55, "anims": animal("AnimalArmature|", "Attack_Headbutt")},
		"horse_white": {"path": "res://assets/animals/horse_white.glb", "scale": 0.58, "anims": animal("AnimalArmature|", "Attack_Headbutt")},
		"fox": {"path": "res://assets/animals/fox.glb", "scale": 0.22, "anims": animal("AnimalArmature|", "Attack")},
		"stag": {"path": "res://assets/animals/stag.glb", "scale": 0.36, "anims": animal("AnimalArmature|", "Attack_Headbutt")},
		"bull": {"path": "res://assets/animals/bull.glb", "scale": 0.3, "anims": animal("AnimalArmature|", "Attack_Headbutt")},
		"spider": {"path": "res://assets/animals/spider.glb", "scale": 0.36, "anims": critter("SpiderArmature|Spider_")},
		"frog": {"path": "res://assets/animals/frog.glb", "scale": 0.45, "anims": {"idle": "FrogArmature|Frog_Idle", "walk": "FrogArmature|Frog_Jump", "run": "FrogArmature|Frog_Jump", "attack": "FrogArmature|Frog_Attack", "hit": "", "death": "FrogArmature|Frog_Death"}},
		"rat": {"path": "res://assets/animals/rat.glb", "scale": 0.55, "anims": critter("RatArmature|Rat_", "Run")},
		"snake": {"path": "res://assets/animals/snake_angry.glb", "scale": 0.5, "anims": {"idle": "SnakeArmature|Snake_Idle", "walk": "SnakeArmature|Snake_Walk", "run": "SnakeArmature|Snake_Walk", "attack": "SnakeArmature|Snake_Attack", "hit": "", "death": ""}},
		"wasp": {"path": "res://assets/animals/wasp.glb", "scale": 0.4, "anims": {"idle": "WaspArmature|Wasp_Flying", "walk": "WaspArmature|Wasp_Flying", "run": "WaspArmature|Wasp_Flying", "attack": "WaspArmature|Wasp_Attack", "hit": "", "death": "WaspArmature|Wasp_Death"}},
	}


static var _models: Dictionary = {}
static var _tints := {}
static var _parts := {}


static func def(key: String) -> Dictionary:
	if _models.is_empty():
		_models = models()
	return _models.get(key, {})


## Animasyonlu modeli oluşturur. Bulunamazsa null döner.
static func rig(key: String, parent: Node3D, tint: Color = Color.WHITE, size: float = 1.0) -> Rig:
	var d := def(key)
	if d.is_empty() or not ResourceLoader.exists(d.path):
		return null
	var scene := load(d.path) as PackedScene
	if scene == null:
		return null
	var n := scene.instantiate() as Node3D
	n.scale = Vector3.ONE * float(d.scale) * size
	parent.add_child(n)
	if tint != Color.WHITE:
		tint_node(n, tint)
	if d.has("colors"):
		color_materials(n, d.colors)
	var r := Rig.new()
	r.root = n
	r.anims = d.anims
	var players := n.find_children("*", "AnimationPlayer", true, false)
	if d.has("library") and ResourceLoader.exists(d.library):
		var ap := AnimationPlayer.new()
		n.add_child(ap)
		ap.root_node = NodePath("..")
		ap.add_animation_library("r", load(d.library))
		players = [ap]
	if not players.is_empty():
		r.ap = players[0]
		for s in ["idle", "walk", "run", "spin", "sit"]:
			var nm: String = r.anims.get(s, "")
			if nm != "" and r.ap.has_animation(nm):
				r.ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	r.loop("idle")
	return r


## Malzemeleri adına göre yeniden renklendirir (ör. "Armor" -> bordo).
static func color_materials(n: Node, colors: Dictionary) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var base := m.get_active_material(i)
			if base is BaseMaterial3D and colors.has(base.resource_name):
				var dup := base.duplicate() as BaseMaterial3D
				dup.albedo_color = colors[base.resource_name]
				m.set_surface_override_material(i, dup)


static func tint_node(n: Node, tint: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var base := m.get_active_material(i)
			if not base is BaseMaterial3D:
				continue
			var key := "%d|%s" % [base.get_instance_id(), tint.to_html()]
			if not _tints.has(key):
				var dup := base.duplicate() as BaseMaterial3D
				dup.albedo_color = dup.albedo_color * tint
				_tints[key] = dup
			m.set_surface_override_material(i, _tints[key])


## Statik model: yere yerleştirir. size = istenen yükseklik (metre).
static func prop(parent: Node3D, path: String, pos: Vector3, yaw: float = 0.0, scale: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var n := scene.instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n


## MultiMesh için modelin mesh parçaları ve yerel dönüşümleri.
static func parts(path: String) -> Array:
	if _parts.has(path):
		return _parts[path]
	var out: Array = []
	if path.begins_with("proc:"):
		out = Proc.parts(path)
	elif ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene:
			var n := scene.instantiate()
			_collect(n, Transform3D.IDENTITY, out)
			n.free()
	_parts[path] = out
	return out


static func _collect(n: Node, xf: Transform3D, out: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([(n as MeshInstance3D).mesh, t])
	for c in n.get_children():
		_collect(c, t, out)
