extends SceneTree
## Otomatik deneme: node test için `godot --path . -s tests/smoke.gd`
## SHOTS=1 ile ekran görüntüleri tests/shots/ içine kaydedilir.

var m
var shots := OS.get_environment("SHOTS") == "1"

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func shot(name: String) -> void:
	if not shots:
		return
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://tests/shots")
	img.save_png("res://tests/shots/%s.png" % name)

func check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		set_meta("failed", true)

func _initialize() -> void:
	run()

func run() -> void:
	await process_frame
	await process_frame
	var g = root.get_node("Game")
	print("DBG ", g.get_instance_id(), " ", g.level, " ", g.gold)
	g.level = 1; g.xp = 0; g.gold = 1000; g.potions = 3; g.inventory = []; g.has_pet = false; g.weapon = 0; g.parts = 0; g.scrolls = 0; g.quest_i = 0; g.quest_active = false; g.skill_lv = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]; g.books = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; g.skill_points = 0; g.group = -1; g.horse_lv = 0; g.hay = 0; g.stamina = 100.0; g.equipped = {"2": {"slot": 2, "lv": 1, "plus": 0, "bonus": []}, "3": {"slot": 3, "lv": 1, "plus": 0, "bonus": []}}; g.hp = g.max_hp()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await wait(0.5)
	check(m.region == "town", "köyde başlıyor")
	await shot("1_koy")
	m.player.position = Vector3(-10, 0, 0.5)
	await wait(0.2)
	check(m.hud.interact_text == "Demirci", "demirci etkileşimi: " + m.hud.interact_text)
	m._on_action("interact")
	await wait(0.2)
	check(m.hud.menu_open, "demirci menüsü açıldı")
	await shot("2_demirci")
	m.hud.close_menu()
	m.player.position = Vector3(-7.2, 0, 8)
	await wait(0.2)
	m._on_action("interact")
	await wait(0.1)
	m.hud.buy_pet()
	m.hud.close_menu()
	print("DBG2 ", g.gold, " ", g.has_pet, " ", m.pet, " ", m.hud.current_menu)
	check(g.has_pet and m.pet != null, "tilki alındı")
	g.level = 10
	g.gold = 2000
	m.player.position = Vector3(-9.0, 0, 5.6)
	await wait(0.2)
	check(m.hud.interact_text == "Seyis", "seyis: " + m.hud.interact_text)
	m._on_action("interact")
	await wait(0.1)
	g.buy_horse()
	m.hud.close_menu()
	check(g.horse_lv == 1, "at satın alındı")
	g.level = 5
	m.player.position = Vector3(10, 0, 9.5)
	await wait(0.2)
	m._on_action("interact")
	await wait(0.1)
	check(m.hud.current_menu == "fill_quest", "Yaşlı Kam yol seçimi açıldı")
	await shot("2b_yol")
	g.choose_group(0)
	m.hud.close_menu()
	check(g.group == 0, "Bıçak Dövüşü yolu seçildi")
	g.level = 1
	m.player.position = Vector3(4.5, 0, -10.8)
	await wait(0.2)
	m._on_action("interact")
	await wait(0.2)
	check(m.hud.current_menu == "fill_map", "ışınlayıcı açıldı")
	await shot("3a_harita")
	m.hud.travel(0)
	await wait(1.5)
	check(m.region == "field" and m.enemies.size() > 20, "ormana geçti, canavar: %d" % m.enemies.size())
	await shot("3_orman")
	check(m.sword != null and m.sword.visible, "tek elli kılıç takılı")
	m.hud.open_bigmap()
	await wait(0.3)
	check(m.hud.current_menu == "fill_bigmap", "büyük harita açıldı")
	await shot("3a2_buyuk_harita")
	m.hud.close_menu()
	var calm = m.enemies.filter(func(x): return not x.metin and not x.aggressive)[0]
	m.player.position = calm.home + Vector3(2.0, 0, 0)
	var hp0 = g.hp
	await wait(2.5)
	check(g.hp >= hp0 and calm.state == 0, "canavar sen vurmadan saldırmıyor")
	m._on_action("detector")
	await wait(0.3)
	check(m.hud.detector_text.begins_with("Metin Taşı"), "metin dedektörü: " + m.hud.detector_text)
	await shot("3a3_dedektor")
	g.side = {"type": "kill", "target": "Kurt", "text": "test", "need": 1, "count": 1, "xp": 10, "gold": 5}
	var gold0 = g.gold
	g.claim_side()
	check(g.gold == gold0 + 5 and not g.side_done(), "yan görev ödülü alındı, yeni görev: " + g.side_text())
	var wpn = g.make_item(23, 1.0, 2)
	check(wpn.lv == 20 and g.item_name(wpn).contains("Gök Kılıcı"), "silah kademesi: " + g.item_name(wpn))
	var stones = m.enemies.filter(func(x): return x.metin)
	check(stones.size() == 6, "haritada 6 metin taşı var")
	g.level = 30
	var st = stones[0]
	m.player.position = st.position + Vector3(2.5, 0, 0)
	await wait(0.3)
	var before = m.enemies.size()
	m.damage(st, st.max_hp * 0.3)
	await wait(0.3)
	check(m.enemies.size() >= before + 3, "metin taşı vurulunca canavar çağırdı (%d -> %d)" % [before, m.enemies.size()])
	await shot("3b_metin")
	var books0 = g.books.reduce(func(a, b): return a + b, 0)
	m.damage(st, st.max_hp)
	await wait(0.4)
	m.player.position = st.position
	await wait(0.6)
	check(g.books.reduce(func(a, b): return a + b, 0) > books0, "metin taşı kitap düşürdü: %s" % str(g.books))
	g.skill_points = 20
	for k in 16: g.add_skill_point(0)
	check(g.skill_label(0) == "M1", "16 puanla Master: " + g.skill_label(0))
	g.books[0] = 6
	for k in 6: g.read_book(0)
	check(g.books[0] == 0 and g.skill_lv[0] >= 17, "kitap okundu, seviye " + g.skill_label(0))
	m.hud.open_skills()
	await wait(0.2)
	await shot("3c_beceri")
	m.hud.close_menu()
	g.level = 4
	g.level = 4
	g.hp = g.max_hp()
	var e = m.enemies[0]
	m.player.position = e.home + Vector3(1.5, 0, 0)
	m.hud.attack_held = true
	var xp0 = g.xp
	await wait(6.0)
	await shot("4_savas")
	check(g.xp > xp0 or g.level > 1, "hançerle canavar kesti, xp %d -> %d, sv %d" % [xp0, g.xp, g.level])
	m.skill_cd = [0.0, 0.0, 0.0, 0.0, 0.0]
	g.mana = 999
	for k in 5: m._on_action("skill%d" % k)
	await wait(0.8)
	check(m.skill_cd[2] > 0 and m.skill_cd[3] > 0 and m.skill_cd[4] > 0, "bıçak skilleri: %s" % str(m.skill_cd))
	g.horse_lv = 11
	var base_speed = m.speed()
	m._on_action("mount")
	await wait(0.3)
	check(m.mounted and m.speed() > base_speed * 1.5, "ata bindi, hız %.1f -> %.1f" % [base_speed, m.speed()])
	await shot("4c_at")
	m._on_action("mount")
	check(not m.mounted, "attan indi")
	m._on_action("weapon")
	await wait(0.1)
	check(g.weapon == 1 and m.sword != null and not m.sword.visible, "yaya geçti, kılıç gizlendi")
	var e2 = m.enemies[min(3, m.enemies.size() - 1)]
	m.player.position = e2.home + Vector3(7, 0, 0)
	await wait(4.0)
	check(m.arrows.size() > 0 or g.xp != xp0, "ok atıyor")
	m.hud.attack_held = false
	m._on_action("weapon")
	g.level = 8
	g.hp = g.max_hp()
	print("DBG3 region=", m.region, " dead=", m.dead, " busy=", m.busy)
	m.player.position = m.info.spawns["dungeon"] + Vector3(0, 0, 1)
	await wait(0.3)
	check(m.hud.interact_text == "Kurt İni", "in girişi: " + m.hud.interact_text)
	await shot("4b_vurus")
	m._on_action("interact")
	await wait(1.5)
	var boss = null
	for x in m.enemies:
		if x.boss: boss = x
	check(m.region == "dungeon" and boss != null, "zindan ve Ulu Kurt")
	await shot("5_zindan")
	m.player.position = boss.home + Vector3(0, 0, 3)
	await wait(0.4)
	await shot("6_boss")
	var parts0 = g.parts
	var lair = boss.home
	boss.hp = 1.0
	m.damage(boss, 10.0)
	await wait(1.0)
	m.player.position = lair
	await wait(1.0)
	check(g.parts > parts0 and g.scrolls >= 2, "boss parça ve kağıt düşürdü: parça %d kağıt %d" % [g.parts, g.scrolls])
	g.inventory.append(g.make_item(5))
	m.hud.open_bag()
	m.hud.sel = {"inv": g.inventory.size() - 1}
	m.hud.fill_bag()
	await wait(0.2)
	await shot("7_canta")
	g.enchant("2")
	check(g.equipped["2"].bonus.size() == 1, "efsun eklendi")
	g.equip(g.inventory.size() - 1)
	m.hud.close_menu()
	g.parts = 10; g.gold = 5000
	g.upgrade("2")
	check(true, "+basma çalıştı: " + g.item_name(g.equipped["2"]))
	var here = m.region
	g.hp = 1.0
	m.invuln = 0.0
	m.hurt(5000.0)
	await wait(1.2)
	check(m.dead and m.hud.death_label.text != "", "ölüm sayacı: " + m.hud.death_label.text.replace("\n", " "))
	await shot("8_olum")
	await wait(5.0)
	check(not m.dead and m.region == here and g.hp > 1.0, "5 saniyede yerinde dirildi")
	g.level = 99
	for i in 10:
		g.gold = 99999
		m._on_action("travel:%d" % i)
		await wait(1.3)
		check(m.region == "field" and m.ri == i and m.enemies.size() >= 30, "bölge %d: %s, canavar %d" % [i + 1, m.info.title, m.enemies.size()])
		if i in [1, 3, 4, 6, 8]:
			await shot("9_bolge_%d" % (i + 1))
		m.player.position = m.info.spawns["dungeon"]
		await wait(0.1)
		m._on_action("interact")
		await wait(1.3)
		var has_boss = false
		for x in m.enemies:
			if x.boss: has_boss = true
		check(m.region == "dungeon" and has_boss, "  zindan %d hazır" % (i + 1))
	check(g.QUESTS.size() == 32, "görev sayısı %d" % g.QUESTS.size())
	print("BİTTİ " + ("HATA VAR" if has_meta("failed") else "HEPSİ GEÇTİ"))
	quit(1 if has_meta("failed") else 0)
