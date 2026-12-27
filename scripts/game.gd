extends Node
## Oyuncu verisi, eşyalar, görevler ve kayıt. "Game" adıyla her yerden erişilir.

signal changed
signal message(text: String)

const SAVE_PATH := "user://ashkata_save.json"
const MAX_LEVEL := 99
const SLOTS := ["Kask", "Zırh", "Kılıç", "Yay", "Ayakkabı", "Bilezik", "Küpe", "Kolye"]
const BONUS_NAMES := ["Saldırı %", "Can %", "Kritik %", "XP %", "Can çalma", "Hız %"]
const BONUS_RANGE := [[2, 10], [2, 10], [1, 6], [2, 8], [1, 5], [2, 6]]
const PLUS_CHANCE := [100, 90, 80, 70, 60, 50, 40, 30, 20]
## +basma için gereken bölge parçası sayısı (her + daha fazla ister)
const PLUS_PARTS := [1, 2, 3, 4, 5, 7, 9, 12, 15]
const LUCK_BONUS := 10
const RED_HEAL := 0.2
const BLUE_MANA := 0.45
const BLUE_PRICE := 12
const PET_MAX := 40
const BOSS_EVERY := 600.0
const RARITY_NAMES := ["Sıradan", "Büyülü", "Nadir", "Efsanevi"]
const RARITY_COLORS := ["#e8e4d8", "#6aa8ff", "#ffd94a", "#ff8a2a"]
const RARITY_MULT := [1.0, 1.05, 1.15, 1.35]
## Metin2 usulü iki yol; her yolda 5 skill: [ad, açıklama, ruh, bekleme, ikon]
const GROUPS := [
	{"name": "Kılıç Dövüşü", "weapon": 0, "skills": [
		["Pusu", "Hedefin arkasına geçip ağır vurur", 15.0, 6.0, "icon_shadow"],
		["Hızlı Saldırı", "Hedefe 4 seri darbe", 18.0, 7.0, "icon_attack"],
		["Bıçak Çevirme", "Çevrendeki herkese savrulur", 25.0, 8.0, "icon_storm"],
		["Kamuflaj", "8 sn görünmez olursun; sonraki vuruş 3 kat", 30.0, 20.0, "icon_stealth"],
		["Zehirli Bulut", "Etrafındaki düşmanları zehirler", 30.0, 12.0, "icon_poison"]]},
	{"name": "Okçuluk", "weapon": 1, "skills": [
		["Tekrarlanan Atış", "Hedefe 5 hızlı ok", 15.0, 6.0, "icon_multi"],
		["Ok Yağmuru", "Bölgeye ok yağdırır", 25.0, 8.0, "icon_rain"],
		["Ateşli Ok", "Patlayan ateşli ok; yakar", 25.0, 9.0, "icon_fire"],
		["Hafif Adım", "10 sn %40 hız ve %20 kaçınma", 20.0, 18.0, "icon_step"],
		["Zehirli Ok", "Hedefi ve yanındakileri zehirler", 25.0, 10.0, "icon_poison"]]},
]
const GROUP_LV := 5
const MASTER_LV := 17
const BOOK_MAX := 26
const GRAND_MAX := 36
const PERFECT := 37
const INV_SIZE := 90
## Her 5 seviyede bir silah (Sv 1, 5, 10 ... 95)
const SWORD_NAMES := ["Kısa Kılıç", "Demir Kılıç", "Bozkır Palası", "Kurt Dişi", "Gök Kılıcı", "Ötüken Kılıcı", "Börü Kılıcı", "Alp Kılıcı", "Han Kılıcı", "Albastı Kılıcı", "Ulu Kılıç", "Kemik Kılıç", "Kor Kılıcı", "Buz Kılıcı", "Gök Bekçisi", "Gölge Kılıcı", "Tulpar Kılıcı", "Umay Kılıcı", "Erlik Kılıcı", "Tengri Kılıcı"]
const BOW_NAMES := ["Kısa Yay", "Av Yayı", "Bozkır Yayı", "Kurt Yayı", "Gök Yayı", "Ötüken Yayı", "Börü Yayı", "Alp Yayı", "Han Yayı", "Albastı Yayı", "Ulu Yay", "Kemik Yay", "Kor Yayı", "Buz Yayı", "Kartal Yayı", "Gölge Yayı", "Tulpar Yayı", "Umay Yayı", "Erlik Yayı", "Tengri Yayı"]
const GFX_NAMES := ["Düşük", "Orta", "Yüksek", "Ultra"]
const TREE_F := [0.5, 0.8, 1.0, 1.35]
const GRASS_F := [0.25, 0.6, 1.0, 1.8]
const POTION_PRICE := 15
const PET_PRICE := 300

const FIRST_QUESTS := [
	{"text": "Ormanda 10 Kurt avla", "kind": "Kurt", "need": 10, "lv": 1, "xp": 40, "gold": 60},
	{"text": "15 Yaban Domuzu avla", "kind": "Yaban Domuzu", "need": 15, "lv": 3, "xp": 180, "gold": 120},
	{"text": "20 Eşkıya avla", "kind": "Eşkıya", "need": 20, "lv": 5, "xp": 520, "gold": 200},
	{"text": "15 Ayı avla", "kind": "Ayı", "need": 15, "lv": 7, "xp": 1100, "gold": 300},
]

var level := 1
var xp := 0
var gold := 30
var potions := 3
var parts := 0  # eski kayıtlar için; artık mats kullanılıyor
var mats := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var luck := 0
var blue := 3
var pet_lv := 1
var pet_xp := 0
var pet_food := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var boss_timer := BOSS_EVERY
var scrolls := 0
var weapon := 0
var inventory: Array = []
var equipped := {}
var has_pet := false
var perm_atk := 0
var quest_i := 0
var quest_count := 0
var quest_active := false
var hp := 100.0
var group := -1
var skill_lv := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
var skill_points := 0
var books := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var soul_stones := 0
var gfx := 1
var side := {}
var char_style := 0
var switches := 0
var show_fps := true
var mana := 100.0
var QUESTS: Array = []
var skip_title := false


func _ready() -> void:
	QUESTS = build_quests()
	load_game()
	if equipped.is_empty() and inventory.is_empty():
		equipped["2"] = {"slot": 2, "lv": 1, "plus": 0, "bonus": []}
		equipped["3"] = {"slot": 3, "lv": 1, "plus": 0, "bonus": []}
	hp = max_hp()
	mana = max_mana()
	if side.is_empty():
		new_side_quest()


# ---------- Seviye ----------

func xp_needed(l: int = -1) -> int:
	if l < 0:
		l = level
	return int(80.0 * pow(float(l), 2.35)) + 40


func add_xp(amount: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	var mult := 1.0 + bonus(3) / 100.0 + pet_bonus("xp") / 100.0
	xp += int(round(amount * mult))
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		gained += 1
	if gained > 0:
		skill_points += gained
		hp = max_hp()
		mana = max_mana()
		message.emit("Seviye %d!" % level)
	changed.emit()
	return gained


func death_penalty() -> void:
	xp = maxi(0, xp - int(xp_needed() * 0.05))
	changed.emit()


# ---------- Güç ----------

func is_active(slot: int) -> bool:
	if slot == 2:
		return weapon == 0
	if slot == 3:
		return weapon == 1
	return true


func item_stats(it: Dictionary) -> Dictionary:
	var m := (1.0 + 0.12 * float(it.plus)) * float(RARITY_MULT[int(it.get("r", 0))])
	var lv := float(it.lv)
	match int(it.slot):
		0: return {"atk": 0.0, "hp": (lv * 6.0 + 10.0) * m}
		1: return {"atk": 0.0, "hp": (lv * 10.0 + 20.0) * m}
		2: return {"atk": (lv * 3.0 + 6.0) * m, "hp": 0.0}
		3: return {"atk": (lv * 2.6 + 5.0) * m, "hp": 0.0}
		4: return {"atk": 0.0, "hp": (lv * 4.0 + 8.0) * m}
		5: return {"atk": (lv * 1.0 + 2.0) * m, "hp": 0.0}
		6: return {"atk": lv * 0.6 * m, "hp": (lv * 3.0 + 5.0) * m}
		_: return {"atk": lv * 0.5 * m, "hp": (lv * 4.0 + 6.0) * m}


func gear(stat: String) -> float:
	var total := 0.0
	for key in equipped:
		var it: Dictionary = equipped[key]
		if is_active(int(it.slot)):
			total += float(item_stats(it)[stat])
	return total


func bonus(kind: int) -> float:
	var total := 0.0
	for key in equipped:
		var it: Dictionary = equipped[key]
		if not is_active(int(it.slot)):
			continue
		for b in it.bonus:
			if int(b[0]) == kind:
				total += float(b[1])
	return total


func attack_power() -> float:
	return (10.0 + level * 4.0 + gear("atk")) * (1.0 + (bonus(0) + perm_atk + pet_bonus("atk")) / 100.0)


func max_hp() -> float:
	return (100.0 + (level - 1) * 18.0 + gear("hp")) * (1.0 + (bonus(1) + pet_bonus("hp")) / 100.0)


func max_mana() -> float:
	return 100.0 + (level - 1) * 4.0


func crit_chance() -> float:
	return 5.0 + bonus(2)


func heal(amount: float) -> void:
	hp = minf(max_hp(), hp + amount)


# ---------- Eşyalar ----------

static func tier_level(lv: int) -> int:
	return maxi(1, int(lv / 5) * 5)


func make_item(lv: int, luck: float = 1.0, slot: int = -1) -> Dictionary:
	var roll := randf() / luck
	var r := 3 if roll < 0.01 else (2 if roll < 0.08 else (1 if roll < 0.3 else 0))
	var s := slot if slot >= 0 else randi() % SLOTS.size()
	var ilv := clampi(lv, 1, MAX_LEVEL)
	if s == 2 or s == 3:
		ilv = tier_level(ilv)
	var it := {"slot": s, "lv": ilv, "plus": 0, "bonus": [], "r": r}
	var count: int = [0, 1, randi_range(2, 3), 4][r]
	for i in count:
		it.bonus.append(roll_bonus())
	return it


func rarity_color(it: Dictionary) -> Color:
	return Color(RARITY_COLORS[int(it.get("r", 0))])


func item_name(it: Dictionary) -> String:
	var r := int(it.get("r", 0))
	var prefix: String = "" if r == 0 else RARITY_NAMES[r] + " "
	var base: String = SLOTS[int(it.slot)]
	if int(it.slot) == 2:
		base = SWORD_NAMES[clampi(int(it.lv) / 5, 0, 19)]
	elif int(it.slot) == 3:
		base = BOW_NAMES[clampi(int(it.lv) / 5, 0, 19)]
	return "%s%s Sv%d +%d" % [prefix, base, int(it.lv), int(it.plus)]


func item_desc(it: Dictionary) -> String:
	var s := item_stats(it)
	var parts_txt: Array = []
	if s.atk > 0.0:
		parts_txt.append("Saldırı %d" % int(s.atk))
	if s.hp > 0.0:
		parts_txt.append("Can %d" % int(s.hp))
	for b in it.bonus:
		parts_txt.append("%s %d" % [BONUS_NAMES[int(b[0])], int(b[1])])
	return ", ".join(parts_txt)


## Kuşanılı eşyayla karşılaştırma: "Saldırı +12, Can -30" gibi.
func item_compare(it: Dictionary) -> String:
	var key := str(int(it.slot))
	var mine := item_stats(it)
	var cur := {"atk": 0.0, "hp": 0.0}
	if equipped.has(key):
		cur = item_stats(equipped[key])
	var out: Array = []
	for stat in [["atk", "Saldırı"], ["hp", "Can"]]:
		var d := int(mine[stat[0]] - cur[stat[0]])
		if d != 0:
			out.append("%s %s%d" % [stat[1], "+" if d > 0 else "", d])
	return "Kuşanılıya göre: " + (", ".join(out) if not out.is_empty() else "aynı")


func equip(index: int) -> void:
	var it: Dictionary = inventory[index]
	if int(it.lv) > level:
		message.emit("Bu eşya için seviye %d gerekir" % int(it.lv))
		return
	inventory.remove_at(index)
	var key := str(int(it.slot))
	if equipped.has(key):
		inventory.append(equipped[key])
	equipped[key] = it
	hp = minf(hp, max_hp())
	changed.emit()


func sell_price(it: Dictionary) -> int:
	return int((int(it.lv) * 4 + int(it.plus) * 10 + it.bonus.size() * 15) * (1 + int(it.get("r", 0))))


func sell(index: int) -> void:
	gold += sell_price(inventory[index])
	inventory.remove_at(index)
	changed.emit()


## Eşyanın seviyesine göre hangi bölgenin parçası gerekir (Sv1-10 → 0, 11-20 → 1 ...)
static func mat_region(lv: int) -> int:
	return clampi(int((lv - 1) / 10), 0, 9)


func mat_name(r: int) -> String:
	return "%s Parçası" % World.REGIONS[r].name


## [parça sayısı, altın, parça bölgesi]
func upgrade_cost(it: Dictionary) -> Array:
	var p := mini(int(it.plus), 8)
	return [PLUS_PARTS[p], int(40.0 * (p + 1) * (1.0 + float(it.lv) / 10.0)), mat_region(int(it.lv))]


func upgrade_chance(it: Dictionary, use_luck: bool) -> int:
	return mini(100, PLUS_CHANCE[mini(int(it.plus), 8)] + (LUCK_BONUS if use_luck and luck > 0 else 0))


func can_upgrade(it: Dictionary) -> bool:
	var cost := upgrade_cost(it)
	return int(it.plus) < 9 and mats[cost[2]] >= cost[0] and gold >= cost[1]


func upgrade_item(it: Dictionary, use_luck: bool = false) -> void:
	var p := int(it.plus)
	if p >= 9:
		return
	var cost := upgrade_cost(it)
	if mats[cost[2]] < cost[0] or gold < cost[1]:
		message.emit("Yetersiz: %d %s, %d altın gerekir" % [cost[0], mat_name(cost[2]), cost[1]])
		return
	var chance := upgrade_chance(it, use_luck)
	mats[cost[2]] -= cost[0]
	gold -= cost[1]
	if use_luck and luck > 0:
		luck -= 1
	if randi() % 100 < chance:
		it.plus = p + 1
		message.emit("Başarılı! %s" % item_name(it))
	else:
		message.emit("Yükseltme başarısız oldu, malzemeler gitti")
	hp = minf(hp, max_hp())
	changed.emit()


func upgrade(key: String, use_luck: bool = false) -> void:
	upgrade_item(equipped[key], use_luck)


func upgrade_inv(index: int, use_luck: bool = false) -> void:
	upgrade_item(inventory[index], use_luck)


func roll_bonus() -> Array:
	var kind := randi() % BONUS_NAMES.size()
	var r: Array = BONUS_RANGE[kind]
	return [kind, randi_range(int(r[0]), int(r[1]))]


## Efsun Ekleme Kağıdı: eşyaya yeni bir efsun ekler (en fazla 5).
func enchant(key: String) -> void:
	var it: Dictionary = equipped[key]
	if scrolls < 1 or it.bonus.size() >= 5:
		message.emit("Efsun Ekleme Kağıdın yok ya da eşya dolu (5 efsun)")
		return
	scrolls -= 1
	it.bonus.append(roll_bonus())
	hp = minf(hp, max_hp())
	changed.emit()


## Efsun Değiştirme Kağıdı: mevcut efsunların hepsini yeniden çevirir.
func switch_bonus(key: String) -> void:
	var it: Dictionary = equipped[key]
	if switches < 1 or it.bonus.is_empty():
		message.emit("Efsun Değiştirme Kağıdın yok ya da eşyada efsun yok")
		return
	switches -= 1
	var fresh: Array = []
	for i in it.bonus.size():
		fresh.append(roll_bonus())
	it.bonus = fresh
	hp = minf(hp, max_hp())
	changed.emit()


func weapon_price(lv: int) -> int:
	return lv * lv * 3 + 40


func buy_weapon(slot: int, lv: int) -> void:
	var price := weapon_price(lv)
	if gold < price or inventory.size() >= INV_SIZE:
		return
	gold -= price
	var it := {"slot": slot, "lv": lv, "plus": 0, "bonus": [], "r": 0}
	inventory.append(it)
	message.emit("Satın aldın: " + item_name(it))
	changed.emit()


# ---------- Skiller (Metin2 usulü) ----------

func k(i: int) -> int:
	return maxi(group, 0) * 5 + i


func skill(i: int) -> Array:
	return GROUPS[maxi(group, 0)].skills[i]


func skill_name(i: int) -> String:
	return skill(i)[0]


func choose_group(g: int) -> void:
	if group >= 0 or level < GROUP_LV:
		return
	group = g
	weapon = int(GROUPS[g].weapon)
	message.emit("%s yolunu seçtin!" % GROUPS[g].name)
	changed.emit()


## 1-16 normal, 17 = M1 ... 26 = M10, 27 = G1 ... 36 = G10, 37 = P
func skill_label(i: int) -> String:
	var lv: int = skill_lv[k(i)]
	if lv < MASTER_LV:
		return str(lv)
	if lv <= BOOK_MAX:
		return "M%d" % (lv - MASTER_LV + 1)
	if lv <= GRAND_MAX:
		return "G%d" % (lv - BOOK_MAX)
	return "P"


func skill_mult(i: int) -> float:
	return 1.0 + 0.07 * (int(skill_lv[k(i)]) - 1)


func skill_cost(i: int) -> float:
	return float(skill(i)[2]) * (1.0 + 0.02 * (int(skill_lv[k(i)]) - 1))


func skill_cd(i: int) -> float:
	return float(skill(i)[3]) * (1.0 - 0.006 * (int(skill_lv[k(i)]) - 1))


func add_skill_point(i: int) -> void:
	if group < 0 or skill_points <= 0 or int(skill_lv[k(i)]) >= MASTER_LV:
		return
	skill_points -= 1
	skill_lv[k(i)] = int(skill_lv[k(i)]) + 1
	if int(skill_lv[k(i)]) == MASTER_LV:
		message.emit("%s Master oldu! Artık kitapla gelişir." % skill_name(i))
	changed.emit()


func book_chance(i: int) -> int:
	var lv: int = skill_lv[k(i)]
	if lv < MASTER_LV or lv >= BOOK_MAX:
		return 0
	return 70 - (lv - MASTER_LV) * 6


func read_book(i: int) -> void:
	var lv: int = skill_lv[k(i)]
	if books[k(i)] <= 0:
		message.emit("Bu skillin kitabı yok. Metin taşlarından düşer.")
		return
	if lv < MASTER_LV:
		message.emit("Önce skill puanıyla Master (17) yapmalısın")
		return
	if lv >= BOOK_MAX:
		message.emit("Kitapla en üst seviyeye ulaştın. Ruh Taşı gerekir.")
		return
	books[k(i)] -= 1
	if randi() % 100 < book_chance(i):
		skill_lv[k(i)] = lv + 1
		message.emit("Kitabı okudun: %s %s" % [skill_name(i), skill_label(i)])
	else:
		message.emit("Kitap yandı! Bir şey öğrenemedin.")
	changed.emit()


func soul_chance(i: int) -> int:
	var lv: int = skill_lv[k(i)]
	if lv < BOOK_MAX or lv >= PERFECT:
		return 0
	if lv == GRAND_MAX:
		return 15
	return 45 - (lv - BOOK_MAX) * 4


func read_soul(i: int) -> void:
	var lv: int = skill_lv[k(i)]
	if soul_stones <= 0 or lv < BOOK_MAX or lv >= PERFECT:
		return
	soul_stones -= 1
	if randi() % 100 < soul_chance(i):
		skill_lv[k(i)] = lv + 1
		message.emit("Ruh Taşı işe yaradı: %s %s" % [skill_name(i), skill_label(i)])
	else:
		message.emit("Ruh Taşı parçalandı...")
	changed.emit()


## Kitap düşerken seçilen yolun skillerinden biri gelir.
func random_book() -> int:
	return maxi(group, 0) * 5 + randi() % 5


func book_name(idx: int) -> String:
	return GROUPS[idx / 5].skills[idx % 5][0]


# ---------- Pet ----------

func pet_xp_needed() -> int:
	return int(60.0 * pow(float(pet_lv), 1.7))


## Boss parçasının pete verdiği deneyim, haritaya göre artar.
static func food_xp(r: int) -> int:
	return int(20.0 * pow(float(r + 1), 1.6))


func pet_bonus(kind: String) -> float:
	if not has_pet:
		return 0.0
	match kind:
		"xp": return 3.0 + pet_lv * 0.2
		"atk": return pet_lv * 0.5
		"hp": return pet_lv * 0.5
	return 0.0


func feed_pet(r: int, n: int = -1) -> void:
	if not has_pet or pet_food[r] <= 0:
		return
	var count: int = int(pet_food[r]) if n < 0 else mini(n, int(pet_food[r]))
	var ups := 0
	for i in count:
		if pet_lv >= PET_MAX:
			break
		pet_food[r] -= 1
		pet_xp += food_xp(r)
		while pet_lv < PET_MAX and pet_xp >= pet_xp_needed():
			pet_xp -= pet_xp_needed()
			pet_lv += 1
			ups += 1
	if ups > 0:
		message.emit("Petin seviye atladı: %d" % pet_lv)
	hp = minf(hp, max_hp())
	changed.emit()


func feed_pet_all() -> void:
	for r in 10:
		feed_pet(r)


func teleport_cost(ri: int) -> int:
	return 0 if ri == 0 else int(World.REGIONS[ri].lv[0]) * 15


# ---------- Görevler ----------

## Her bölgede bir av görevi ve her 10 seviyede bir boss görevi (kalıcı +%5 saldırı).
func build_quests() -> Array:
	var list: Array = FIRST_QUESTS.duplicate(true)
	for i in World.REGIONS.size():
		var def: Dictionary = World.REGIONS[i]
		var lo := int(def.lv[0])
		var hi := int(def.lv[1])
		if i > 0:
			var mob: Array = def.mobs[0]
			list.append({"text": "%s: 30 %s avla" % [def.name, mob[0]], "kind": mob[0], "need": 30, "lv": lo, "xp": int(xp_needed(lo) * 0.12), "gold": lo * 25})
			var mob2: Array = def.mobs[def.mobs.size() - 1]
			list.append({"text": "%s: 30 %s avla" % [def.name, mob2[0]], "kind": mob2[0], "need": 30, "lv": lo + 5, "xp": int(xp_needed(lo + 5) * 0.12), "gold": (lo + 5) * 25})
		list.append({"text": "Seviye %d görevi: %s bossunu yen (%s)" % [hi, def.dungeon, def.boss[0]], "kind": def.boss[0], "need": 1, "lv": hi, "xp": int(xp_needed(hi) * 0.2), "gold": hi * 80, "perm": 5})
	return list


func quest() -> Dictionary:
	return QUESTS[quest_i] if quest_i < QUESTS.size() else {}


func quest_kill(kind: String, metin: bool = false) -> void:
	side_progress(kind, metin)
	var q := quest()
	if not quest_active and not q.is_empty() and level >= int(q.lv):
		quest_active = true
		quest_count = 0
	if quest_active and not q.is_empty() and q.kind == kind and quest_count < int(q.need):
		quest_count += 1
		if quest_count >= int(q.need):
			message.emit("Görev tamam! Yaşlı Kam'a dön.")
		changed.emit()


func accept_quest() -> void:
	quest_active = true
	quest_count = 0
	changed.emit()


func finish_quest() -> void:
	var q := quest()
	gold += int(q.gold)
	perm_atk += int(q.get("perm", 0))
	quest_active = false
	quest_count = 0
	quest_i += 1
	add_xp(int(q.xp))
	message.emit("Ödül alındı!")
	changed.emit()


func quest_done() -> bool:
	var q := quest()
	return quest_active and not q.is_empty() and quest_count >= int(q.need)


func quest_text() -> String:
	var q := quest()
	if q.is_empty():
		return "Ana görev: şimdilik yok"
	if not quest_active and level < int(q.lv):
		return "Ana görev: Sv %d olunca açılır" % int(q.lv)
	if quest_done():
		return "✓ %s\nÖdülü almak için dokun" % q.text
	return "%s (%d/%d)" % [q.text, quest_count, int(q.need)]


func claim_main() -> void:
	if quest_done():
		finish_quest()


# ---------- Otomatik yan görevler ----------

func new_side_quest() -> void:
	var ri := 0
	for i in World.REGIONS.size():
		if level >= int(World.REGIONS[i].lv[0]):
			ri = i
	var def: Dictionary = World.REGIONS[ri]
	if randf() < 0.3:
		var n := 2 + level / 30
		side = {"type": "metin", "target": "", "text": "%s: %d metin taşı kır" % [def.name, n], "need": n, "count": 0, "xp": int(xp_needed() * 0.03), "gold": level * 8}
	else:
		var mob: Array = def.mobs[randi() % def.mobs.size()]
		var n := 20 + level / 2
		side = {"type": "kill", "target": mob[0], "text": "%d %s avla" % [n, mob[0]], "need": n, "count": 0, "xp": int(xp_needed() * 0.02), "gold": level * 5}
	changed.emit()


func side_progress(kind: String, metin: bool) -> void:
	if side.is_empty() or int(side.count) >= int(side.need):
		return
	if (side.type == "metin" and metin) or (side.type == "kill" and side.target == kind):
		side.count = int(side.count) + 1
		if int(side.count) >= int(side.need):
			message.emit("Yan görev tamam! Ödül için görev yazısına dokun.")
		changed.emit()


func side_done() -> bool:
	return not side.is_empty() and int(side.count) >= int(side.need)


func side_text() -> String:
	if side.is_empty():
		return ""
	if side_done():
		return "✓ %s\nÖdülü almak için dokun" % side.text
	return "%s (%d/%d)" % [side.text, int(side.count), int(side.need)]


func claim_side() -> void:
	if not side_done():
		return
	gold += int(side.gold)
	var xp_gain := int(side.xp)
	message.emit("Yan görev ödülü: %d XP, %d altın" % [xp_gain, int(side.gold)])
	new_side_quest()
	add_xp(xp_gain)


# ---------- Kayıt ----------

func save_game() -> void:
	var data := {
		"v": 1, "level": level, "xp": xp, "gold": gold, "potions": potions,
		"mats": mats, "luck": luck, "blue": blue, "pet_lv": pet_lv, "pet_xp": pet_xp, "pet_food": pet_food, "boss_timer": boss_timer, "scrolls": scrolls, "weapon": weapon,
		"inventory": inventory, "equipped": equipped, "has_pet": has_pet,
		"perm_atk": perm_atk, "quest_i": quest_i, "quest_count": quest_count,
		"skill_lv": skill_lv, "skill_points": skill_points, "books": books, "soul_stones": soul_stones,
		"side": side,
		"gfx": gfx, "show_fps": show_fps, "switches": switches, "char_style": char_style,
		"group": group,
		"quest_active": quest_active,
	}
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(tmp, SAVE_PATH)


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not d is Dictionary:
		return
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(d.get("xp", 0)))
	gold = maxi(0, int(d.get("gold", 0)))
	potions = maxi(0, int(d.get("potions", 0)))
	if d.get("mats") is Array:
		for i in mini(10, d.mats.size()):
			mats[i] = maxi(0, int(d.mats[i]))
	else:
		mats[0] = maxi(0, int(d.get("parts", 0)))
	if d.get("pet_food") is Array:
		for i in mini(10, d.pet_food.size()):
			pet_food[i] = maxi(0, int(d.pet_food[i]))
	luck = maxi(0, int(d.get("luck", 0)))
	blue = maxi(0, int(d.get("blue", 3)))
	pet_lv = clampi(int(d.get("pet_lv", 1)), 1, PET_MAX)
	pet_xp = maxi(0, int(d.get("pet_xp", 0)))
	boss_timer = clampf(float(d.get("boss_timer", BOSS_EVERY)), 0.0, BOSS_EVERY)
	scrolls = maxi(0, int(d.get("scrolls", 0)))
	weapon = clampi(int(d.get("weapon", 0)), 0, 1)
	if d.get("inventory") is Array:
		inventory = d.inventory
	if d.get("equipped") is Dictionary:
		equipped = d.equipped
	has_pet = bool(d.get("has_pet", false))
	perm_atk = int(d.get("perm_atk", 0))
	quest_i = int(d.get("quest_i", 0))
	quest_count = int(d.get("quest_count", 0))
	quest_active = bool(d.get("quest_active", false))
	group = clampi(int(d.get("group", -1)), -1, 1)
	if d.get("skill_lv") is Array and d.skill_lv.size() == 10:
		for i in 10:
			skill_lv[i] = clampi(int(d.skill_lv[i]), 1, PERFECT)
		skill_points = maxi(0, int(d.get("skill_points", 0)))
	else:
		skill_points = level - 1
	if d.get("books") is Array:
		for i in mini(10, d.books.size()):
			books[i] = maxi(0, int(d.books[i]))
	gfx = clampi(int(d.get("gfx", 1)), 0, 3)
	if d.get("side") is Dictionary:
		side = d.side
	switches = maxi(0, int(d.get("switches", 0)))
	char_style = clampi(int(d.get("char_style", 0)), 0, 2)
	show_fps = bool(d.get("show_fps", true))
	soul_stones = maxi(0, int(d.get("soul_stones", 0)))
