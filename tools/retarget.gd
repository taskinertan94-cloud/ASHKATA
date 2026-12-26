extends SceneTree
## KayKit animasyonlarını Mixamo iskeletli bir modele aktarır (yön hizalamalı dünya uzayı aktarımı).
## Kullanım: godot --headless --path . -s tools/retarget.gd -- <hedef.glb> <çıktı.res>

const MAP := {
	"hips": "Hips", "spine": "Spine", "chest": "Spine2", "head": "Head",
	"upperarm.l": "LeftArm", "lowerarm.l": "LeftForeArm", "hand.l": "LeftHand",
	"upperarm.r": "RightArm", "lowerarm.r": "RightForeArm", "hand.r": "RightHand",
	"upperleg.l": "LeftUpLeg", "lowerleg.l": "LeftLeg", "foot.l": "LeftFoot", "toes.l": "LeftToeBase",
	"upperleg.r": "RightUpLeg", "lowerleg.r": "RightLeg", "foot.r": "RightFoot", "toes.r": "RightToeBase",
}
## Yön hizalaması için her kemiğin "çocuğu"
const CHILD := {
	"hips": "spine", "spine": "chest", "chest": "head",
	"upperarm.l": "lowerarm.l", "lowerarm.l": "hand.l", "upperarm.r": "lowerarm.r", "lowerarm.r": "hand.r",
	"upperleg.l": "lowerleg.l", "lowerleg.l": "foot.l", "foot.l": "toes.l",
	"upperleg.r": "lowerleg.r", "lowerleg.r": "foot.r", "foot.r": "toes.r",
}
const ANIMS := {
	"idle": "Idle", "walk": "Walking_A", "run": "Running_A",
	"attack": "1H_Melee_Attack_Slice_Diagonal", "attack2": "1H_Melee_Attack_Chop", "attack3": "1H_Melee_Attack_Stab", "attack4": "1H_Melee_Attack_Slice_Horizontal",
	"shoot": "1H_Ranged_Shoot", "cast": "Spellcast_Shoot", "spin": "2H_Melee_Attack_Spinning",
	"hit": "Hit_A", "death": "Death_A", "dash": "Dodge_Forward", "cheer": "Cheer", "sit": "Sit_Chair_Idle",
}
const LOOP := ["idle", "walk", "run", "spin", "sit"]
const FPS := 30.0

var prefix := "mixamorig_"


func _initialize() -> void:
	run()


func run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var target_path: String = args[0] if args.size() > 0 else "res://assets/characters/savasci.glb"
	var out_path: String = args[1] if args.size() > 1 else "res://assets/characters/savasci_anims.res"
	var src_root := (load("res://assets/characters/rogue_hooded.glb") as PackedScene).instantiate()
	var tgt_root := (load(target_path) as PackedScene).instantiate()
	root.add_child(src_root)
	root.add_child(tgt_root)
	await process_frame
	var ss: Skeleton3D = src_root.find_children("*", "Skeleton3D", true, false)[0]
	var ts: Skeleton3D = tgt_root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = src_root.find_children("*", "AnimationPlayer", true, false)[0]
	if ts.find_bone(prefix + "Hips") < 0:
		prefix = "mixamorig:"
	var s_basis := ss.global_transform.basis
	var t_xf := ts.global_transform
	# Dinlenme pozları (dünya uzayı)
	var s_rest := {}
	for i in ss.get_bone_count():
		s_rest[ss.get_bone_name(i)] = ss.global_transform * ss.get_bone_global_rest(i)
	var t_rest := {}
	for i in ts.get_bone_count():
		t_rest[i] = t_xf * ts.get_bone_global_rest(i)
	# Hizalama dönüşleri: hedefin dinlenme yönünü kaynağınkine çevirir
	var align := {}
	for s_name in MAP:
		var ti := ts.find_bone(prefix + MAP[s_name])
		var a := Quaternion.IDENTITY
		if CHILD.has(s_name):
			var tc := ts.find_bone(prefix + MAP[CHILD[s_name]])
			var d_t: Vector3 = (t_rest[tc].origin - t_rest[ti].origin).normalized()
			var d_s: Vector3 = (s_rest[CHILD[s_name]].origin - s_rest[s_name].origin).normalized()
			if d_t.length() > 0.5 and d_s.length() > 0.5:
				a = Quaternion(d_t, d_s)
		align[s_name] = a
	var s_hips_h: float = s_rest["hips"].origin.y
	var ti_hips := ts.find_bone(prefix + "Hips")
	var t_hips_h: float = t_rest[ti_hips].origin.y
	var ratio := t_hips_h / maxf(0.001, s_hips_h)
	print("kalça yüksekliği kaynak=%.3f hedef=%.3f oran=%.3f" % [s_hips_h, t_hips_h, ratio])
	var skel_path := String(tgt_root.get_path_to(ts))
	var lib := AnimationLibrary.new()
	var t_inv := t_xf.affine_inverse()
	for key in ANIMS:
		var src_name: String = ANIMS[key]
		if not ap.has_animation(src_name):
			print("YOK: ", src_name)
			continue
		var src_anim := ap.get_animation(src_name)
		var length := src_anim.length
		var anim := Animation.new()
		anim.length = length
		anim.loop_mode = Animation.LOOP_LINEAR if key in LOOP else Animation.LOOP_NONE
		var tracks := {}
		for i in ts.get_bone_count():
			var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr, "%s:%s" % [skel_path, ts.get_bone_name(i)])
			tracks[i] = tr
		var pos_tr := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pos_tr, "%s:%s" % [skel_path, ts.get_bone_name(ti_hips)])
		ap.play(src_name)
		var frames := maxi(2, int(ceil(length * FPS)) + 1)
		for f in frames:
			var t := minf(length, f / FPS)
			ap.seek(t, true)
			ss.force_update_all_bone_transforms()
			var world := {}
			for s_name in MAP:
				var sp := ss.global_transform * ss.get_bone_global_pose(ss.find_bone(s_name))
				var ti := ts.find_bone(prefix + MAP[s_name])
				var q_s := Quaternion(sp.basis.orthonormalized())
				var q_sr := Quaternion(Basis(s_rest[s_name].basis).orthonormalized())
				var q_tr := Quaternion(Basis(t_rest[ti].basis).orthonormalized())
				world[ti] = q_s * q_sr.inverse() * align[s_name] * q_tr
				if s_name == "hips":
					var delta: Vector3 = (sp.origin - s_rest["hips"].origin) * ratio
					var p_world: Vector3 = t_rest[ti].origin + delta
					anim.position_track_insert_key(pos_tr, t, (t_inv * p_world))
			# Eşlenmeyen kemikler dinlenme açısını korur; yerel dönüşleri hesapla
			var memo := {}
			for i in ts.get_bone_count():
				var q_world := world_rot(i, ts, world, memo, t_xf)
				var parent := ts.get_bone_parent(i)
				var q_parent := Quaternion(t_xf.basis.orthonormalized()) if parent < 0 else world_rot(parent, ts, world, memo, t_xf)
				var q_local := (q_parent.inverse() * q_world).normalized()
				anim.rotation_track_insert_key(tracks[i], t, q_local)
		lib.add_animation(key, anim)
		print("aktarıldı: %s <- %s (%.2f sn)" % [key, src_name, length])
	var err := ResourceSaver.save(lib, out_path, ResourceSaver.FLAG_COMPRESS)
	print("kaydedildi: ", out_path, " hata=", err)
	quit()


func world_rot(i: int, ts: Skeleton3D, world: Dictionary, memo: Dictionary, t_xf: Transform3D) -> Quaternion:
	if memo.has(i):
		return memo[i]
	var q: Quaternion
	if world.has(i):
		q = world[i]
	else:
		var parent := ts.get_bone_parent(i)
		var q_parent := Quaternion(t_xf.basis.orthonormalized()) if parent < 0 else world_rot(parent, ts, world, memo, t_xf)
		q = q_parent * Quaternion(ts.get_bone_rest(i).basis.orthonormalized())
	memo[i] = q
	return q
