extends Node
## Oyuncu verisi, eşyalar, görevler ve kayıt. "Game" adıyla her yerden erişilir.

signal changed
signal message(text: String)

const SAVE_PATH := "user://ashkata_save.json"
const MAX_LEVEL := 99
const SLOTS := ["Kask", "Zırh", "Hançer", "Yay", "Ayakkabı", "Bilezik", "Küpe"]
const BONUS_NAMES := ["Saldırı %", "Can %", "Kritik %", "XP %", "Can çalma", "Hız %"]
const BONUS_RANGE := [[2, 10], [2, 10], [1, 6], [2, 8], [1, 5], [2, 6]]
const PLUS_CHANCE := [100, 95, 90, 80, 70, 60, 45, 35, 25]
const RARITY_NAMES := ["Sıradan", "Büyülü", "Nadir", "Efsanevi"]
const RARITY_COLORS := ["#e8e4d8", "#6aa8ff", "#ffd94a", "#ff8a2a"]
const RARITY_MULT := [1.0, 1.05, 1.15, 1.35]
const SKILL_COST := [15.0, 25.0, 30.0]
const SKILL_NAMES := ["Gölge Adımı", "Bıçak Fırtınası", "Zehir Bulutu"]
const SKILL_DESC := ["Hedefin arkasına ışınlanıp ağır vurur", "Çevrendeki herkese savrulur (yayla: ok yağmuru)", "Etrafındaki düşmanları zehirler"]
const MASTER_LV := 17
const BOOK_MAX := 26
const GRAND_MAX := 36
const INV_SIZE := 45
const POTION_PRICE := 15
const PET_PRICE := 300

const FIRST_QUESTS := [
	{"text": "Ormanda 10 Kurt avla", "kind": "Kurt", "need": 10, "lv": 1, "xp": 150, "gold": 60},
	{"text": "15 Yaban Domuzu avla", "kind": "Yaban Domuzu", "need": 15, "lv": 3, "xp": 1500, "gold": 120},
	{"text": "20 Eşkıya avla", "kind": "Eşkıya", "need": 20, "lv": 5, "xp": 5000, "gold": 200},
	{"text": "15 Ayı avla", "kind": "Ayı", "need": 15, "lv": 7, "xp": 12000, "gold": 300},
]

var level := 1
var xp := 0
var gold := 30
var potions := 3
var parts := 0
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
var skill_lv := [1, 1, 1]
var skill_points := 0
var books := [0, 0, 0]
var soul_stones := 0
var mana := 100.0
var QUESTS: Array = []


func _ready() -> void:
	QUESTS = build_quests()
	load_game()
	if equipped.is_empty() and inventory.is_empty():
		equipped["2"] = {"slot": 2, "lv": 1, "plus": 0, "bonus": []}
		equipped["3"] = {"slot": 3, "lv": 1, "plus": 0, "bonus": []}
	hp = max_hp()
	mana = max_mana()


# ---------- Seviye ----------

func xp_needed(l: int = -1) -> int:
	if l < 0:
		l = level
	return int(80.0 * pow(float(l), 2.35)) + 40


func add_xp(amount: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	var mult := 1.0 + bonus(3) / 100.0 + (0.05 if has_pet else 0.0)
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
		_: return {"atk": lv * 0.6 * m, "hp": (lv * 3.0 + 5.0) * m}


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
	return (10.0 + level * 4.0 + gear("atk")) * (1.0 + (bonus(0) + perm_atk) / 100.0)


func max_hp() -> float:
	return (100.0 + (level - 1) * 18.0 + gear("hp")) * (1.0 + bonus(1) / 100.0)


func max_mana() -> float:
	return 100.0 + (level - 1) * 4.0


func crit_chance() -> float:
	return 5.0 + bonus(2)


func heal(amount: float) -> void:
	hp = minf(max_hp(), hp + amount)


# ---------- Eşyalar ----------

func make_item(lv: int, luck: float = 1.0) -> Dictionary:
	var roll := randf() / luck
	var r := 3 if roll < 0.01 else (2 if roll < 0.08 else (1 if roll < 0.3 else 0))
	var it := {"slot": randi() % SLOTS.size(), "lv": clampi(lv, 1, MAX_LEVEL), "plus": 0, "bonus": [], "r": r}
	var count: int = [0, 1, randi_range(2, 3), 4][r]
	for i in count:
		it.bonus.append(roll_bonus())
	return it


func rarity_color(it: Dictionary) -> Color:
	return Color(RARITY_COLORS[int(it.get("r", 0))])


func item_name(it: Dictionary) -> String:
	var r := int(it.get("r", 0))
	var prefix: String = "" if r == 0 else RARITY_NAMES[r] + " "
	return "%s%s Sv%d +%d" % [prefix, SLOTS[int(it.slot)], int(it.lv), int(it.plus)]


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


func upgrade_cost(it: Dictionary) -> Array:
	var p := int(it.plus)
	return [p + 1, int(40.0 * (p + 1) * (1.0 + float(it.lv) / 10.0))]


func upgrade(key: String) -> void:
	var it: Dictionary = equipped[key]
	var p := int(it.plus)
	if p >= 9:
		return
	var cost := upgrade_cost(it)
	if parts < cost[0] or gold < cost[1]:
		message.emit("Yetersiz malzeme: %d parça, %d altın gerekir" % [cost[0], cost[1]])
		return
	parts -= cost[0]
	gold -= cost[1]
	if randi() % 100 < PLUS_CHANCE[p]:
		it.plus = p + 1
		message.emit("Başarılı! %s" % item_name(it))
	else:
		message.emit("Yükseltme başarısız oldu, malzemeler gitti")
	changed.emit()


func roll_bonus() -> Array:
	var kind := randi() % BONUS_NAMES.size()
	var r: Array = BONUS_RANGE[kind]
	return [kind, randi_range(int(r[0]), int(r[1]))]


func enchant(key: String) -> void:
	if scrolls < 1:
		message.emit("Efsun kağıdın yok. Zindanlarda düşer.")
		return
	var it: Dictionary = equipped[key]
	scrolls -= 1
	if it.bonus.size() < 5:
		it.bonus.append(roll_bonus())
	else:
		var fresh: Array = []
		for i in 5:
			fresh.append(roll_bonus())
		it.bonus = fresh
	hp = minf(hp, max_hp())
	changed.emit()


# ---------- Skiller (Metin2 usulü) ----------

## 1-16 normal, 17 = M1 ... 26 = M10, 27 = G1 ... 36 = G10
func skill_label(i: int) -> String:
	var lv: int = skill_lv[i]
	if lv < MASTER_LV:
		return str(lv)
	if lv <= BOOK_MAX:
		return "M%d" % (lv - MASTER_LV + 1)
	return "G%d" % (lv - BOOK_MAX)


func skill_mult(i: int) -> float:
	return 1.0 + 0.07 * (int(skill_lv[i]) - 1)


func skill_cost(i: int) -> float:
	return SKILL_COST[i] * (1.0 + 0.02 * (int(skill_lv[i]) - 1))


func add_skill_point(i: int) -> void:
	if skill_points <= 0 or int(skill_lv[i]) >= MASTER_LV:
		return
	skill_points -= 1
	skill_lv[i] = int(skill_lv[i]) + 1
	if int(skill_lv[i]) == MASTER_LV:
		message.emit("%s Master oldu! Artık kitapla gelişir." % SKILL_NAMES[i])
	changed.emit()


func book_chance(i: int) -> int:
	var lv: int = skill_lv[i]
	if lv < MASTER_LV or lv >= BOOK_MAX:
		return 0
	return 70 - (lv - MASTER_LV) * 6


func read_book(i: int) -> void:
	var lv: int = skill_lv[i]
	if books[i] <= 0:
		message.emit("Bu skillin kitabı yok. Metin taşlarından düşer.")
		return
	if lv < MASTER_LV:
		message.emit("Önce skill puanıyla Master (17) yapmalısın")
		return
	if lv >= BOOK_MAX:
		message.emit("Kitapla en üst seviyeye ulaştın. Ruh Taşı gerekir.")
		return
	books[i] -= 1
	if randi() % 100 < book_chance(i):
		skill_lv[i] = lv + 1
		message.emit("Kitabı okudun: %s %s" % [SKILL_NAMES[i], skill_label(i)])
	else:
		message.emit("Kitap yandı! Bir şey öğrenemedin.")
	changed.emit()


func soul_chance(i: int) -> int:
	var lv: int = skill_lv[i]
	if lv < BOOK_MAX or lv >= GRAND_MAX:
		return 0
	return 45 - (lv - BOOK_MAX) * 4


func read_soul(i: int) -> void:
	var lv: int = skill_lv[i]
	if soul_stones <= 0 or lv < BOOK_MAX or lv >= GRAND_MAX:
		return
	soul_stones -= 1
	if randi() % 100 < soul_chance(i):
		skill_lv[i] = lv + 1
		message.emit("Ruh Taşı işe yaradı: %s %s" % [SKILL_NAMES[i], skill_label(i)])
	else:
		message.emit("Ruh Taşı parçalandı...")
	changed.emit()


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
			list.append({"text": "%s: 30 %s avla" % [def.name, mob[0]], "kind": mob[0], "need": 30, "lv": lo, "xp": int(xp_needed(lo) * 0.4), "gold": lo * 25})
			var mob2: Array = def.mobs[def.mobs.size() - 1]
			list.append({"text": "%s: 30 %s avla" % [def.name, mob2[0]], "kind": mob2[0], "need": 30, "lv": lo + 5, "xp": int(xp_needed(lo + 5) * 0.4), "gold": (lo + 5) * 25})
		list.append({"text": "Seviye %d görevi: %s bossunu yen (%s)" % [hi, def.dungeon, def.boss[0]], "kind": def.boss[0], "need": 1, "lv": hi, "xp": int(xp_needed(hi) * 0.6), "gold": hi * 80, "perm": 5})
	return list


func quest() -> Dictionary:
	return QUESTS[quest_i] if quest_i < QUESTS.size() else {}


func quest_kill(kind: String) -> void:
	var q := quest()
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


func quest_text() -> String:
	var q := quest()
	if q.is_empty():
		return "Şimdilik görev yok"
	if not quest_active:
		return "Yaşlı Kam'la konuş"
	return "%s (%d/%d)" % [q.text, quest_count, int(q.need)]


# ---------- Kayıt ----------

func save_game() -> void:
	var data := {
		"v": 1, "level": level, "xp": xp, "gold": gold, "potions": potions,
		"parts": parts, "scrolls": scrolls, "weapon": weapon,
		"inventory": inventory, "equipped": equipped, "has_pet": has_pet,
		"perm_atk": perm_atk, "quest_i": quest_i, "quest_count": quest_count,
		"skill_lv": skill_lv, "skill_points": skill_points, "books": books, "soul_stones": soul_stones,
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
	parts = maxi(0, int(d.get("parts", 0)))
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
	if d.get("skill_lv") is Array and d.skill_lv.size() == 3:
		skill_lv = [clampi(int(d.skill_lv[0]), 1, GRAND_MAX), clampi(int(d.skill_lv[1]), 1, GRAND_MAX), clampi(int(d.skill_lv[2]), 1, GRAND_MAX)]
		skill_points = maxi(0, int(d.get("skill_points", 0)))
	else:
		skill_points = level - 1
	if d.get("books") is Array and d.books.size() == 3:
		books = [int(d.books[0]), int(d.books[1]), int(d.books[2])]
	soul_stones = maxi(0, int(d.get("soul_stones", 0)))
