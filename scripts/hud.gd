class_name HUD
extends CanvasLayer
## Ekran: can/XP, dokunmatik joystick ve tuşlar, menüler (çanta, demirci, tüccar...).

signal action(name: String)

const GOLD := Color("#d9b25f")
const INK := Color("#f1e6cc")

var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var joy_vector := Vector2.ZERO
var attack_held := false
var attack_index := -1
var cooldowns := [0.0, 0.0, 0.0, 0.0, 0.0]
var cooldown_max := [1.0, 1.0, 1.0, 1.0, 1.0]
var page := 0
var interact_text := ""
var menu_open := false
var camera: Camera3D
var enemies: Array = []
var target = null
var floaters: Array = []
var skill_names := ["Gölge\nAdımı", "Bıçak\nFırtınası", "Zehir"]

var root: Control
var overlay: Control
var stats: Label
var res_label: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var region_label: Label
var msg_label: Label
var quest_label: Label
var weapon_btn: Button
var fade_rect: ColorRect
var panel: PanelContainer
var panel_box: VBoxContainer
var panel_title: Label
var msg_t := 0.0
var death_label: Label
var player_ref: Node3D
var map_info: Dictionary = {}
var tex := {}
var sel := {}
var skill_btn: Button
var fps_label: Label
var detector_text := ""
var quest_main: Button
var quest_side: Button
var current_menu := ""
var boss_text := ""
var qbox: VBoxContainer
var use_luck := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = make_theme()
	add_child(root)
	for n in ["icon_radar", "item_7", "item_hay", "icon_stealth", "icon_multi", "icon_fire", "icon_step", "icon_horse", "item_0", "item_1", "item_2", "item_3", "item_4", "item_5", "item_6", "item_potion", "item_part", "item_scroll", "item_book", "item_soul", "orb_red", "orb_blue", "orb_empty", "frame_orb", "frame_skill", "icon_attack", "icon_shadow", "icon_storm", "icon_rain", "icon_poison", "icon_potion", "icon_talk", "icon_potion_blue", "item_potion_blue", "item_luck", "item_food"]:
		var path := "res://assets/ui/%s.png" % n
		tex[n] = load(path) if ResourceLoader.exists(path) else null
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = "shader_type canvas_item; void fragment(){ vec2 d = UV - 0.5; float v = smoothstep(0.3, 0.85, length(d * vec2(1.15, 1.0))); COLOR = vec4(0.02, 0.0, 0.01, v * 0.72); }"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vignette.material = vm
	root.add_child(vignette)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)
	var top := VBoxContainer.new()
	top.position = Vector2(178, 12)
	top.custom_minimum_size = Vector2(220, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var col := top
	col.add_theme_constant_override("separation", 3)
	stats = Label.new()
	stats.add_theme_constant_override("outline_size", 5)
	stats.add_theme_font_size_override("font_size", 15)
	col.add_child(stats)
	hp_bar = bar(Color("#b8323a"))
	xp_bar = bar(Color("#c9a043"))
	xp_bar.custom_minimum_size.y = 7
	col.add_child(xp_bar)
	res_label = Label.new()
	res_label.add_theme_font_size_override("font_size", 13)
	res_label.add_theme_constant_override("outline_size", 4)
	col.add_child(res_label)
	quest_label = Label.new()
	# Görevler altta ortada: beceri tuşlarından uzak
	qbox = VBoxContainer.new()
	qbox.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	qbox.offset_left = 232
	qbox.offset_right = -430
	qbox.offset_top = -104
	qbox.offset_bottom = -6
	qbox.alignment = BoxContainer.ALIGNMENT_END
	qbox.add_theme_constant_override("separation", 4)
	root.add_child(qbox)
	quest_main = quest_button(qbox, func():
		if Game.quest_done(): Game.claim_main()
		else: open_quest())
	quest_side = quest_button(qbox, func():
		if Game.side_done(): Game.claim_side()
		else: show_message(Game.side_text()))
	region_label = Label.new()
	region_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	region_label.offset_top = 10
	region_label.offset_bottom = 40
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.add_theme_constant_override("outline_size", 5)
	root.add_child(region_label)
	msg_label = Label.new()
	msg_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	msg_label.offset_top = 64
	msg_label.offset_bottom = 96
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.add_theme_color_override("font_color", Color("#ffe08a"))
	msg_label.add_theme_constant_override("outline_size", 6)
	root.add_child(msg_label)
	var right := HBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -500
	right.offset_right = -150
	right.offset_top = 8
	right.offset_bottom = 52
	right.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(right)
	skill_btn = Button.new()
	skill_btn.custom_minimum_size = Vector2(92, 44)
	skill_btn.pressed.connect(open_skills)
	right.add_child(skill_btn)
	weapon_btn = Button.new()
	weapon_btn.custom_minimum_size = Vector2(80, 44)
	weapon_btn.pressed.connect(func(): action.emit("weapon"))
	right.add_child(weapon_btn)
	var opt := Button.new()
	opt.text = "Ayar"
	opt.custom_minimum_size = Vector2(70, 44)
	opt.pressed.connect(open_settings)
	right.add_child(opt)
	var bag := Button.new()
	bag.text = "Çanta"
	bag.custom_minimum_size = Vector2(80, 44)
	bag.pressed.connect(open_bag)
	right.add_child(bag)
	fps_label = Label.new()
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	fps_label.offset_top = 34
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_constant_override("outline_size", 4)
	root.add_child(fps_label)
	death_label = Label.new()
	death_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.add_theme_font_size_override("font_size", 34)
	death_label.add_theme_color_override("font_color", Color("#ff8a7a"))
	death_label.add_theme_constant_override("outline_size", 10)
	root.add_child(death_label)
	build_panel()
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)
	Game.changed.connect(refresh)
	Game.message.connect(show_message)
	refresh()
	if OS.has_feature("web"):
		# iPhone çentiği: ekran tam dolsun, tuşlar güvenli alanda kalsın
		var timer := Timer.new()
		timer.wait_time = 0.5
		timer.autostart = true
		timer.process_mode = Node.PROCESS_MODE_ALWAYS
		timer.timeout.connect(apply_safe_area)
		add_child(timer)
		apply_safe_area.call_deferred()


var safe_last := Vector3.ZERO


func apply_safe_area() -> void:
	var raw = JavaScriptBridge.eval("window.ashSafe?window.ashSafe():''", true)
	if not raw is String:
		return
	var v: PackedStringArray = raw.split(",")
	if v.size() < 4 or float(v[3]) <= 0.0:
		return
	var k := get_viewport().get_visible_rect().size.x / float(v[3])
	set_insets(Vector3(float(v[0]), float(v[1]), float(v[2])) * k)


## x: sol, y: sağ, z: alt boşluk (oyun birimi)
func set_insets(m: Vector3) -> void:
	if m.is_equal_approx(safe_last):
		return
	safe_last = m
	root.offset_left = m.x
	root.offset_right = -m.y
	root.offset_bottom = -m.z
	# karartmalar ekranın tamamını kaplamaya devam etsin
	for c in [root.get_child(0), death_label, fade_rect]:
		c.offset_left = -m.x
		c.offset_right = m.y
		c.offset_bottom = m.z
	overlay.queue_redraw()


func quest_button(parent: Control, fn: Callable) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color("#ffe08a"))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b


func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.07, 0.06, 0.08, 0.82)
	panel_style.border_color = Color(GOLD, 0.7)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(10)
	t.set_stylebox("panel", "PanelContainer", panel_style)
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color("#2a2230")
	btn.border_color = GOLD
	btn.set_border_width_all(2)
	btn.set_corner_radius_all(8)
	btn.set_content_margin_all(8)
	var btn_p := btn.duplicate()
	btn_p.bg_color = Color("#4a3a52")
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("hover", "Button", btn)
	t.set_stylebox("pressed", "Button", btn_p)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_outline_color", "Label", Color.BLACK)
	return t


func bar(c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(230, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = c
	fg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func refresh() -> void:
	stats.text = "SUİKASTÇI  Sv %d" % Game.level
	xp_bar.max_value = Game.xp_needed()
	xp_bar.value = Game.xp
	res_label.text = "Altın %d  •  Kırmızı %d  •  Mavi %d  •  Uğur Taşı %d" % [Game.gold, Game.potions, Game.blue, Game.luck]
	weapon_btn.text = "Kılıç" if Game.weapon == 0 else "Yay"
	skill_btn.text = "Beceri" + (" (%d)" % Game.skill_points if Game.skill_points > 0 else "")
	skill_btn.add_theme_color_override("font_color", Color("#ffe08a") if Game.skill_points > 0 else INK)
	quest_main.text = Game.quest_text()
	quest_side.text = "Yan görev: " + Game.side_text()
	for qb in [[quest_main, Game.quest_done()], [quest_side, Game.side_done()]]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.1, 0.25, 0.1, 0.85) if qb[1] else Color(0.05, 0.04, 0.06, 0.6)
		st.border_color = Color("#7ddc6a") if qb[1] else Color(GOLD, 0.5)
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(6)
		for k in ["normal", "hover", "pressed"]:
			qb[0].add_theme_stylebox_override(k, st)
	if menu_open and current_menu != "":
		call(current_menu)


func _process(delta: float) -> void:
	hp_bar.max_value = Game.max_hp()
	hp_bar.value = Game.hp
	stats.text = "SUİKASTÇI  •  Seviye %d" % Game.level
	if msg_t > 0.0:
		msg_t -= delta
		msg_label.modulate.a = clampf(msg_t, 0.0, 1.0)
	for f in floaters:
		f.t += delta
	floaters = floaters.filter(func(f): return f.t < 0.9)
	fps_label.visible = Game.show_fps
	if Game.show_fps:
		fps_label.text = "FPS %d  •  Grafik: %s" % [Engine.get_frames_per_second(), Game.GFX_NAMES[Game.gfx]]
	overlay.queue_redraw()


func show_message(text: String) -> void:
	msg_label.text = text
	msg_t = 3.0


func show_death(t: String) -> void:
	death_label.text = t


func set_region(title: String) -> void:
	region_label.text = title


func floater(pos: Vector3, text: String, col: Color) -> void:
	floaters.append({"p": pos, "text": text, "col": col, "t": 0.0})


func fade(to: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", to, 0.35)
	await tw.finished


# ---------- Dokunmatik ----------

func layout() -> Dictionary:
	var s := overlay.size
	var c := Vector2(s.x - 90, s.y - 90)
	var d := {"attack": [c, 62.0]}
	# Büyük beceri tuşları, araları açık
	var angles := [166.0, 194.0, 222.0, 250.0, 278.0]
	for i in 5:
		var a := deg_to_rad(angles[i])
		d["skill%d" % i] = [c + Vector2(cos(a), sin(a)) * 166.0, 38.0]
	d["potion"] = [Vector2(s.x - 322, s.y - 38), 28.0]
	d["blue"] = [Vector2(s.x - 386, s.y - 38), 28.0]
	d["detector"] = [Vector2(s.x - 158, 150), 24.0]
	if interact_text != "":
		d["interact"] = [Vector2(s.x - 352, s.y - 150), 38.0]
	return d


func button_at(p: Vector2) -> String:
	var d := layout()
	for id in d:
		if p.distance_to(d[id][0]) <= float(d[id][1]) + 8.0:
			return id
	return ""


func _input(event: InputEvent) -> void:
	if menu_open:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# dokunuşu güvenli alan kaymasına göre tuş koordinatına çevir
		event = event.duplicate()
		event.position -= overlay.global_position
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and t.position.distance_to(Vector2(overlay.size.x - 74, 76)) < 64.0:
			open_bigmap()
			return
		if t.pressed:
			var b := button_at(t.position)
			if b == "attack":
				attack_held = true
				attack_index = t.index
			elif b != "":
				action.emit(b)
			elif qbox.get_global_rect().has_point(t.position + overlay.global_position):
				pass
			elif t.position.x < overlay.size.x * 0.5 and t.position.y > 120 and joy_index == -1:
				joy_index = t.index
				joy_origin = t.position
				joy_pos = t.position
				joy_vector = Vector2.ZERO
		else:
			if t.index == joy_index:
				joy_index = -1
				joy_vector = Vector2.ZERO
			if t.index == attack_index:
				attack_index = -1
				attack_held = false
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		if dr.index == joy_index:
			joy_pos = dr.position
			var v := joy_pos - joy_origin
			if v.length() > 64.0:
				joy_origin = joy_pos - v.normalized() * 64.0
				v = joy_pos - joy_origin
			joy_vector = v / 64.0


func release_touches() -> void:
	joy_index = -1
	joy_vector = Vector2.ZERO
	attack_index = -1
	attack_held = false


func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	if camera:
		for e in enemies:
			if not is_instance_valid(e) or e.dead:
				continue
			var top: Vector3 = e.global_position + Vector3(0, e.height, 0)
			if camera.is_position_behind(top) or camera.global_position.distance_to(top) > 34.0:
				continue
			var p := camera.unproject_position(top)
			var w := 90.0 if e.boss else 54.0
			var ratio := clampf(e.hp / e.max_hp, 0.0, 1.0)
			overlay.draw_rect(Rect2(p - Vector2(w / 2, 0), Vector2(w, 6)), Color(0, 0, 0, 0.7))
			overlay.draw_rect(Rect2(p - Vector2(w / 2, 0), Vector2(w * ratio, 6)), Color("#d8404a") if e != target else Color("#ff6a4a"))
			var name_txt := "%s Sv%d" % [e.kind, e.level]
			overlay.draw_string_outline(font, p + Vector2(-60, -4), name_txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, 4, Color.BLACK)
			overlay.draw_string(font, p + Vector2(-60, -4), name_txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color("#ffcf9a") if e.boss else INK)
		for f in floaters:
			if camera.is_position_behind(f.p):
				continue
			var fp := camera.unproject_position(f.p) + Vector2(0, -40.0 * f.t)
			var c: Color = f.col
			c.a = 1.0 - f.t / 0.9
			overlay.draw_string_outline(font, fp + Vector2(-50, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 20, 5, Color(0, 0, 0, c.a))
			overlay.draw_string(font, fp + Vector2(-50, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 20, c)
	if menu_open:
		return
	var s := overlay.size
	var base := joy_origin if joy_index >= 0 else Vector2(130, s.y - 110)
	overlay.draw_circle(base, 64, Color(0, 0, 0, 0.28))
	overlay.draw_arc(base, 64, 0, TAU, 40, Color(GOLD, 0.6), 2.0)
	var knob := base + joy_vector * 64.0
	overlay.draw_circle(knob, 26, Color(GOLD, 0.55))
	draw_orb(Vector2(62, 64), 50.0, "orb_red", Game.hp / maxf(1.0, Game.max_hp()), "%d" % int(Game.hp))
	draw_orb(Vector2(140, 92), 30.0, "orb_blue", Game.mana / maxf(1.0, Game.max_mana()), "%d" % int(Game.mana))
	draw_minimap(Vector2(s.x - 74, 76), 62.0)
	if boss_text != "":
		overlay.draw_string_outline(font, Vector2(s.x - 330, 212), boss_text, HORIZONTAL_ALIGNMENT_RIGHT, 320, 13, 5, Color.BLACK)
		overlay.draw_string(font, Vector2(s.x - 330, 212), boss_text, HORIZONTAL_ALIGNMENT_RIGHT, 320, 13, Color("#ff9a7a"))
	var d := layout()
	var icons := {"attack": "icon_attack", "potion": "icon_potion", "interact": "icon_talk", "blue": "icon_potion_blue", "detector": "icon_radar"}
	for i in 5:
		icons["skill%d" % i] = Game.skill(i)[4] if Game.group >= 0 else ""
	for id in d:
		var c: Vector2 = d[id][0]
		var r: float = d[id][1]
		var ic: Texture2D = tex.get(icons.get(id, ""))
		if ic:
			overlay.draw_texture_rect(ic, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.95) if not (id == "attack" and attack_held) else Color(1.3, 1.1, 1.1))
		else:
			overlay.draw_circle(c, r, Color(0.08, 0.06, 0.1, 0.62))
		var fr: Texture2D = tex.get("frame_skill")
		if fr:
			overlay.draw_texture_rect(fr, Rect2(c - Vector2(r, r) * 1.08, Vector2(r, r) * 2.16), false)
		else:
			overlay.draw_arc(c, r, 0, TAU, 40, GOLD, 2.5)
		var txt := ""
		var size := 12
		if id.begins_with("skill") and Game.group < 0:
			txt = "?"
			size = 18
		elif id.begins_with("skill"):
			var i := int(id.substr(5))
			var lack: bool = Game.mana < Game.skill_cost(i)
			if cooldowns[i] > 0.0 or lack:
				overlay.draw_circle(c, r * 0.86, Color(0, 0, 0, 0.6))
			if cooldowns[i] > 0.0:
				overlay.draw_arc(c, r * 0.9, -PI / 2, -PI / 2 + TAU * (cooldowns[i] / cooldown_max[i]), 32, Color("#7fe8ff"), 4.0)
				txt = str(ceili(cooldowns[i]))
				size = 22
		elif id == "potion":
			txt = str(Game.potions)
			size = 14
		elif id == "blue":
			txt = str(Game.blue)
			size = 14
		elif id == "detector" and detector_text != "":
			overlay.draw_string_outline(font, c + Vector2(-110, r + 15), detector_text, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, 5, Color.BLACK)
			overlay.draw_string(font, c + Vector2(-110, r + 15), detector_text, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, Color("#ffb35a"))
		elif id == "interact":
			overlay.draw_string_outline(font, c + Vector2(-70, r + 16), interact_text, HORIZONTAL_ALIGNMENT_CENTER, 140, 14, 5, Color.BLACK)
			overlay.draw_string(font, c + Vector2(-70, r + 16), interact_text, HORIZONTAL_ALIGNMENT_CENTER, 140, 14, Color("#ffe08a"))
		if txt != "":
			var pos := c + Vector2(-r, size * 0.35) if not (id == "potion" or id == "blue") else c + Vector2(-r, r * 0.95)
			overlay.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, 5, Color.BLACK)
			overlay.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, INK)


func draw_orb(c: Vector2, r: float, kind: String, f: float, label: String) -> void:
	f = clampf(f, 0.0, 1.0)
	var rect := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var empty: Texture2D = tex.get("orb_empty")
	var full: Texture2D = tex.get(kind)
	if empty and full:
		overlay.draw_texture_rect(empty, rect, false)
		var h := 256.0
		overlay.draw_texture_rect_region(full, Rect2(rect.position.x, rect.position.y + (1.0 - f) * rect.size.y, rect.size.x, f * rect.size.y), Rect2(0, (1.0 - f) * h, 256, f * h))
	else:
		overlay.draw_circle(c, r, Color(0.6, 0.1, 0.1) if kind == "orb_red" else Color(0.1, 0.2, 0.7))
	var fr: Texture2D = tex.get("frame_orb")
	if fr:
		overlay.draw_texture_rect(fr, Rect2(c - Vector2(r, r) * 1.12, Vector2(r, r) * 2.24), false)
	var font := ThemeDB.fallback_font
	var size := 16 if r > 40 else 12
	overlay.draw_string_outline(font, c + Vector2(-r, size * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, 5, Color.BLACK)
	overlay.draw_string(font, c + Vector2(-r, size * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, INK)


func draw_minimap(c: Vector2, r: float) -> void:
	overlay.draw_circle(c, r, Color(0.04, 0.035, 0.05, 0.78))
	if player_ref == null or map_info.is_empty():
		return
	var k := r / 34.0
	var pp := player_ref.position
	var to_map := func(w: Vector3) -> Vector2:
		return c + Vector2(w.x - pp.x, w.z - pp.z) * k
	var b: Rect2 = map_info.get("bounds", Rect2())
	var corners := [Vector3(b.position.x, 0, b.position.y), Vector3(b.end.x, 0, b.position.y), Vector3(b.end.x, 0, b.end.y), Vector3(b.position.x, 0, b.end.y)]
	for i in 4:
		var p1: Vector2 = to_map.call(corners[i])
		var p2: Vector2 = to_map.call(corners[(i + 1) % 4])
		if p1.distance_to(c) < r and p2.distance_to(c) < r:
			overlay.draw_line(p1, p2, Color(GOLD, 0.4), 1.5)
	for n in map_info.get("npcs", []):
		var mp: Vector2 = to_map.call(n.pos)
		if mp.distance_to(c) < r - 4:
			var act: String = n.act
			overlay.draw_circle(mp, 4.0, Color("#7fe8ff") if act.begins_with("to_") or act == "map" else Color("#ffd94a"))
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			var mp: Vector2 = to_map.call(e.position)
			if mp.distance_to(c) < r - 3:
				overlay.draw_circle(mp, 4.5 if e.boss else 2.5, Color("#ff4a3a") if not e.boss else Color("#ff9a2a"))
			elif e.boss and e.camp < 0:
				# dünya bossu uzaktaysa kenarda gösterge
				var dirv: Vector2 = (mp - c).normalized()
				overlay.draw_circle(c + dirv * (r - 6), 5.0, Color("#ff2a2a"))
	var yaw := player_ref.rotation.y
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(fwd.y, -fwd.x)
	overlay.draw_colored_polygon(PackedVector2Array([c + fwd * 7.0, c - fwd * 4.0 + side * 4.0, c - fwd * 4.0 - side * 4.0]), Color.WHITE)
	overlay.draw_arc(c, r, 0, TAU, 48, GOLD, 3.0)
	var fr: Texture2D = tex.get("frame_orb")
	if fr:
		overlay.draw_texture_rect(fr, Rect2(c - Vector2(r, r) * 1.1, Vector2(r, r) * 2.2), false)


# ---------- Menüler ----------

func build_panel() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 70
	panel.offset_right = -70
	panel.offset_top = 24
	panel.offset_bottom = -24
	panel.hide()
	root.add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	panel_title = Label.new()
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_title.add_theme_font_size_override("font_size", 22)
	panel_title.add_theme_color_override("font_color", GOLD)
	head.add_child(panel_title)
	var close := Button.new()
	close.text = "Kapat"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect(close_menu)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	panel_box = VBoxContainer.new()
	panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_box.add_theme_constant_override("separation", 6)
	scroll.add_child(panel_box)


func open_menu(title: String, fn: String) -> void:
	current_menu = fn
	menu_open = true
	release_touches()
	get_tree().paused = true
	panel_title.text = title
	panel.show()
	for c in panel_box.get_children():
		c.queue_free()


func close_menu() -> void:
	panel.hide()
	menu_open = false
	current_menu = ""
	get_tree().paused = false
	Game.save_game()


func text(t: String, c: Color = INK, size: int = 16) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_size_override("font_size", size)
	panel_box.add_child(l)
	return l


func row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	panel_box.add_child(r)
	return r


func row_text(r: HBoxContainer, t: String, c: Color = INK) -> void:
	var l := Label.new()
	l.text = t
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", c)
	r.add_child(l)


func row_btn(r: Control, t: String, fn: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 44)
	b.disabled = not enabled
	b.pressed.connect(fn)
	r.add_child(b)
	return b


func open_bag() -> void:
	sel = {}
	open_menu("Envanter", "fill_bag")
	fill_bag()


func slot_cell(icon: String, border: Color, count: int, on_press: Callable, selected: bool = false, empty: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(54, 54)
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.1, 0.08, 0.1, 0.95) if not selected else Color(0.3, 0.22, 0.12, 0.95)
	st.border_color = border if not selected else Color("#ffe08a")
	st.set_border_width_all(2 if not selected else 3)
	st.set_corner_radius_all(4)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st)
	b.pressed.connect(on_press)
	var t: Texture2D = tex.get(icon)
	if t and not empty:
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 5
		tr.offset_top = 5
		tr.offset_right = -5
		tr.offset_bottom = -5
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	elif t:
		var ghost := TextureRect.new()
		ghost.texture = t
		ghost.modulate = Color(1, 1, 1, 0.18)
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ghost.offset_left = 10
		ghost.offset_top = 10
		ghost.offset_right = -10
		ghost.offset_bottom = -10
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ghost)
	if count > 1:
		var l := Label.new()
		l.text = str(count)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_constant_override("outline_size", 4)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		l.offset_left = -30
		l.offset_top = -20
		l.offset_right = -4
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	return b


func stacks() -> Array:
	var out: Array = []
	if Game.potions > 0: out.append(["potion", "item_potion", Game.potions, "Kırmızı İksir", "Canının %%%d'sini doldurur." % int(Game.RED_HEAL * 100)])
	if Game.blue > 0: out.append(["blue", "item_potion_blue", Game.blue, "Mavi İksir", "Ruh gücünün %%%d'ini doldurur (beceriler için)." % int(Game.BLUE_MANA * 100)])
	for r in 10:
		if Game.mats[r] > 0:
			out.append(["mat%d" % r, "item_part", Game.mats[r], Game.mat_name(r), "Sv %d-%d eşyaları basmak için. Her + daha fazla parça ister." % [r * 10 + 1, r * 10 + 10]])
	if Game.luck > 0: out.append(["luck", "item_luck", Game.luck, "Uğur Taşı", "Basarken kullanırsan şansı %%%d artırır. Metinlerden düşer." % Game.LUCK_BONUS])
	for r in 10:
		if Game.pet_food[r] > 0:
			out.append(["food%d" % r, "item_food", Game.pet_food[r], "Boss Ruhu: " + World.REGIONS[r].name, "Petine ver: tanesi %d pet deneyimi." % Game.food_xp(r)])
	if Game.scrolls > 0: out.append(["scroll", "item_scroll", Game.scrolls, "Efsun Ekleme Kağıdı", "Eşyaya yeni bir efsun ekler (en fazla 5)."])
	if Game.switches > 0: out.append(["switch", "item_scroll", Game.switches, "Efsun Değiştirme Kağıdı", "Eşyanın efsunlarını yeniden çevirir."])
	for i in 10:
		if Game.books[i] > 0:
			out.append(["book%d" % i, "item_book", Game.books[i], "Beceri Kitabı: " + Game.book_name(i), "Master olan skilli bir kademe yükseltir. Yanabilir!"])
	if Game.soul_stones > 0: out.append(["soul", "item_soul", Game.soul_stones, "Ruh Taşı", "M10 skilli Büyük Usta (G) yapar."])
	return out


func fill_bag() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	text("Saldırı %d   •   Can %d   •   Ruh %d   •   Kritik %%%d   •   Altın %d" % [int(Game.attack_power()), int(Game.max_hp()), int(Game.max_mana()), int(Game.crit_chance()), Game.gold], GOLD, 15)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	panel_box.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 250
	body.add_child(left)
	var lt := Label.new()
	lt.text = "Kuşanılanlar"
	lt.add_theme_color_override("font_color", GOLD)
	left.add_child(lt)
	var eq := GridContainer.new()
	eq.columns = 3
	left.add_child(eq)
	for slot in [0, 6, 7, 2, 1, 3, 5, 4, -1]:
		if slot < 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(54, 54)
			eq.add_child(gap)
			continue
		var key := str(slot)
		var it: Dictionary = Game.equipped.get(key, {})
		var has := not it.is_empty()
		var border := Game.rarity_color(it) if has else Color("#4a4048")
		var picked: bool = sel.get("eq", "") == key
		eq.add_child(slot_cell("item_%d" % slot, border, 0, func(): sel = {"eq": key}; fill_bag(), picked, not has))
	var right := VBoxContainer.new()
	body.add_child(right)
	var rt := Label.new()
	var head := HBoxContainer.new()
	right.add_child(head)
	rt.text = "Çanta  %d/%d   " % [Game.inventory.size(), Game.INV_SIZE]
	rt.add_theme_color_override("font_color", GOLD)
	head.add_child(rt)
	for pg in 2:
		var pb := Button.new()
		pb.text = ["I", "II"][pg]
		pb.custom_minimum_size = Vector2(46, 32)
		pb.disabled = page == pg
		pb.pressed.connect(func(): page = pg; sel = {}; fill_bag())
		head.add_child(pb)
	var grid := GridContainer.new()
	grid.columns = 9
	right.add_child(grid)
	var cells := 0
	var all: Array = []
	for st in stacks():
		all.append(["stack", st])
	for i in Game.inventory.size():
		all.append(["inv", i])
	for idx in range(page * 54, mini(all.size(), page * 54 + 54)):
		var entry: Array = all[idx]
		if entry[0] == "stack":
			var st: Array = entry[1]
			var id: String = st[0]
			grid.add_child(slot_cell(st[1], Color("#8a7a5a"), int(st[2]), func(): sel = {"stack": id}; fill_bag(), sel.get("stack", "") == id))
		else:
			var i: int = entry[1]
			var it: Dictionary = Game.inventory[i]
			grid.add_child(slot_cell("item_%d" % int(it.slot), Game.rarity_color(it), 0, func(): sel = {"inv": i}; fill_bag(), sel.get("inv", -1) == i))
		cells += 1
	for st in []:
		var id: String = st[0]
		grid.add_child(slot_cell(st[1], Color("#8a7a5a"), int(st[2]), func(): sel = {"stack": id}; fill_bag(), sel.get("stack", "") == id))
		cells += 1
	while cells < 54:
		grid.add_child(slot_cell("", Color("#3a3238"), 0, func(): pass, false, true))
		cells += 1
	# Seçili eşyanın ayrıntısı
	var info_box := PanelContainer.new()
	info_box.custom_minimum_size = Vector2(250, 0)
	info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(info_box)
	var col := VBoxContainer.new()
	info_box.add_child(col)
	var title := Label.new()
	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 6)
	acts.add_theme_constant_override("v_separation", 6)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 15)
	desc.add_theme_font_size_override("font_size", 13)
	col.add_child(title)
	col.add_child(desc)
	col.add_child(acts)
	if sel.has("inv") and int(sel.inv) < Game.inventory.size():
		var i: int = sel.inv
		var it: Dictionary = Game.inventory[i]
		title.text = Game.item_name(it)
		title.add_theme_color_override("font_color", Game.rarity_color(it))
		var ok := int(it.lv) <= Game.level
		desc.text = "%s  •  %s\n%s\n%s%s" % [Game.SLOTS[int(it.slot)], Game.RARITY_NAMES[int(it.get("r", 0))], Game.item_desc(it), Game.item_compare(it), "" if ok else "\nGereken seviye: %d" % int(it.lv)]
		row_btn(acts, "Kuşan", func(): Game.equip(i); sel = {}, ok)
		row_btn(acts, "Sat (%d)" % Game.sell_price(it), func(): Game.sell(i); sel = {})
	elif sel.has("eq") and Game.equipped.has(sel.eq):
		var key: String = sel.eq
		var it: Dictionary = Game.equipped[key]
		title.text = Game.item_name(it) + ("" if Game.is_active(int(it.slot)) else "  (şu an kullanılmıyor)")
		title.add_theme_color_override("font_color", Game.rarity_color(it))
		desc.text = "%s  •  %s\n%s" % [Game.SLOTS[int(it.slot)], Game.RARITY_NAMES[int(it.get("r", 0))], Game.item_desc(it)]
		row_btn(acts, "Efsun ekle (%d)" % Game.scrolls, func(): Game.enchant(key), Game.scrolls > 0 and it.bonus.size() < 5)
		row_btn(acts, "Efsun değiştir (%d)" % Game.switches, func(): Game.switch_bonus(key), Game.switches > 0 and not it.bonus.is_empty())
	elif sel.has("stack"):
		var id: String = sel.stack
		for st in stacks():
			if st[0] == id:
				title.text = st[3]
				desc.text = st[4]
		if id.begins_with("book") or id == "soul":
			row_btn(acts, "Beceri penceresinde oku", open_skills)
		elif id == "potion":
			row_btn(acts, "İç", func(): action.emit("potion"); fill_bag(), Game.hp < Game.max_hp())
		elif id == "blue":
			row_btn(acts, "İç", func(): action.emit("blue"); fill_bag(), Game.mana < Game.max_mana())
		elif id.begins_with("food"):
			var fr := int(id.substr(4))
			row_btn(acts, "Pete ver", func(): Game.feed_pet(fr); action.emit("pet_fed"), Game.has_pet)
	else:
		title.text = "Bir eşyaya dokun"
		desc.text = "Özellikleri burada görünür.\nKenarlık: beyaz sıradan, mavi büyülü, sarı nadir, turuncu efsanevi."


func open_smith() -> void:
	open_menu("Demirci", "fill_smith")
	fill_smith()


func fill_smith() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	var have: Array = []
	for r in 10:
		if Game.mats[r] > 0:
			have.append("%s %d" % [World.REGIONS[r].name, Game.mats[r]])
	text("Eşyalar +0 gelir, +9'a kadar basarım. Her eşya kendi seviyesinin bölge parçasını ister; her + daha fazla parça ister.\nParçalar: %s  •  Altın %d" % [", ".join(have) if not have.is_empty() else "yok", Game.gold], INK, 14)
	var lr := row()
	row_text(lr, "Uğur Taşı: %d  (basma şansı +%%%d, metinlerden düşer)" % [Game.luck, Game.LUCK_BONUS], Color("#7dff9a"))
	var cb := CheckButton.new()
	cb.text = "Kullan"
	cb.button_pressed = use_luck and Game.luck > 0
	cb.disabled = Game.luck <= 0
	cb.toggled.connect(func(on): use_luck = on; fill_smith())
	lr.add_child(cb)
	var items: Array = []
	for slot in Game.SLOTS.size():
		if Game.equipped.has(str(slot)):
			items.append(["eq", str(slot)])
	for i in Game.inventory.size():
		items.append(["inv", i])
	for entry in items:
		var it: Dictionary = Game.equipped[entry[1]] if entry[0] == "eq" else Game.inventory[entry[1]]
		var r := row()
		row_text(r, "%s%s\n%s" % [Game.item_name(it), "  (kuşanılı)" if entry[0] == "eq" else "", Game.item_desc(it)], Game.rarity_color(it))
		if int(it.plus) >= 9:
			row_btn(r, "En üst seviye", func(): pass, false)
		else:
			var cost := Game.upgrade_cost(it)
			var luck_on: bool = use_luck and Game.luck > 0
			var label := "+%d bas\n%d %s, %d altın, %%%d" % [int(it.plus) + 1, cost[0], World.REGIONS[cost[2]].name, cost[1], Game.upgrade_chance(it, luck_on)]
			var e: Array = entry
			row_btn(r, label, func():
				if e[0] == "eq": Game.upgrade(e[1], luck_on)
				else: Game.upgrade_inv(e[1], luck_on)
				if Game.luck <= 0: use_luck = false
				fill_smith(), Game.can_upgrade(it))


func open_shop() -> void:
	open_menu("Tüccar", "fill_shop")
	fill_shop()


func fill_shop() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	text("Altın %d  •  Kırmızı %d  •  Mavi %d" % [Game.gold, Game.potions, Game.blue])
	var r := row()
	row_text(r, "Kırmızı iksir: canının %%%d'sini doldurur" % int(Game.RED_HEAL * 100))
	row_btn(r, "1 al (%d)" % Game.POTION_PRICE, func(): buy_potion(1), Game.gold >= Game.POTION_PRICE)
	row_btn(r, "10 al (%d)" % (Game.POTION_PRICE * 10), func(): buy_potion(10), Game.gold >= Game.POTION_PRICE * 10)
	var rb := row()
	row_text(rb, "Mavi iksir: ruh gücünün %%%d'ini doldurur" % int(Game.BLUE_MANA * 100), Color("#9ac0ff"))
	row_btn(rb, "1 al (%d)" % Game.BLUE_PRICE, func(): buy_blue(1), Game.gold >= Game.BLUE_PRICE)
	row_btn(rb, "10 al (%d)" % (Game.BLUE_PRICE * 10), func(): buy_blue(10), Game.gold >= Game.BLUE_PRICE * 10)
	text("Silah ve zırh satmıyorum; onları canavarlardan, metin taşlarından ve bosslardan düşüreceksin.", Color("#b8ac98"), 13)
	if not Game.inventory.is_empty():
		var total := 0
		for it in Game.inventory:
			total += Game.sell_price(it)
		var r2 := row()
		row_text(r2, "Envanterdeki %d eşyayı sat" % Game.inventory.size())
		row_btn(r2, "Hepsini sat (%d)" % total, sell_all)


func buy_potion(n: int) -> void:
	var cost := Game.POTION_PRICE * n
	if Game.gold >= cost:
		Game.gold -= cost
		Game.potions += n
		Game.changed.emit()


func buy_blue(n: int) -> void:
	var cost := Game.BLUE_PRICE * n
	if Game.gold >= cost:
		Game.gold -= cost
		Game.blue += n
		Game.changed.emit()


func sell_all() -> void:
	while not Game.inventory.is_empty():
		Game.sell(0)


func open_pet() -> void:
	open_menu("Terbiyeci", "fill_pet")
	fill_pet()


func fill_pet() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	if not Game.has_pet:
		text("Bu tilki yavrusu yanında gezer, ganimeti uzaktan toplar ve seninle birlikte güçlenir. Bosslardan düşen Boss Ruhu ile beslersen seviye atlar (en fazla %d).\nFiyat: %d altın (sende %d)" % [Game.PET_MAX, Game.PET_PRICE, Game.gold])
		row_btn(row(), "Satın al", buy_pet, Game.gold >= Game.PET_PRICE)
		return
	text("Tilki  •  Seviye %d/%d  •  Deneyim %d/%d" % [Game.pet_lv, Game.PET_MAX, Game.pet_xp, Game.pet_xp_needed()], GOLD, 18)
	text("Verdiği güç: XP +%%%.1f  •  Saldırı +%%%.1f  •  Can +%%%.1f" % [Game.pet_bonus("xp"), Game.pet_bonus("atk"), Game.pet_bonus("hp")])
	text("Boss Ruhu her haritada 10 dakikada bir çıkan dünya bossundan ve zindan bosslarından düşer. Üst haritaların ruhu çok daha fazla deneyim verir.", Color("#b8ac98"), 13)
	var any := false
	for r in 10:
		if Game.pet_food[r] > 0:
			any = true
			var rr := row()
			var fr := r
			row_text(rr, "Boss Ruhu (%s) x%d  •  tanesi %d deneyim" % [World.REGIONS[r].name, Game.pet_food[r], Game.food_xp(r)], Color("#ffb070"))
			row_btn(rr, "Hepsini ver", func(): Game.feed_pet(fr); action.emit("pet_fed"), Game.pet_lv < Game.PET_MAX)
	if not any:
		text("Elinde Boss Ruhu yok.", Color("#8a8070"))


func buy_pet() -> void:
	if Game.gold >= Game.PET_PRICE and not Game.has_pet:
		Game.gold -= Game.PET_PRICE
		Game.has_pet = true
		Game.changed.emit()
		action.emit("pet_bought")


func open_quest() -> void:
	open_menu("Yaşlı Kam", "fill_quest")
	fill_quest()


func fill_quest() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	if Game.group < 0 and Game.level >= Game.GROUP_LV:
		text("Seviye %d oldun evlat. Hangi yolu seçeceksin? Bu seçim kalıcıdır." % Game.GROUP_LV, GOLD, 18)
		for g in 2:
			var gr: Dictionary = Game.GROUPS[g]
			var names: Array = []
			for sk in gr.skills:
				names.append(sk[0])
			var r := row()
			row_text(r, "%s (%s)\n%s" % [gr.name, "tek elli kılıç" if int(gr.weapon) == 0 else "yay", ", ".join(names)])
			row_btn(r, "Bu yolu seç", func(): Game.choose_group(g))
		return
	var q := Game.quest()
	if q.is_empty():
		text("Şimdilik sana verecek görevim yok. Kuzey bozkırları yakında açılacak.")
		return
	var reward := "Ödül: %d XP, %d altın" % [int(q.xp), int(q.gold)]
	if q.has("perm"):
		reward += ", kalıcı +%%%d saldırı" % int(q.perm)
	if not Game.quest_active:
		if Game.level < int(q.lv):
			text("Sıradaki görev için seviye %d olmalısın." % int(q.lv))
			return
		text(q.text, GOLD, 18)
		text(reward)
		row_btn(row(), "Görevi kabul et", Game.accept_quest)
	elif Game.quest_count >= int(q.need):
		text("Aferin, görevi tamamladın.", GOLD, 18)
		text(reward)
		row_btn(row(), "Ödülü al", Game.finish_quest)
	else:
		text(q.text, GOLD, 18)
		text("İlerleme: %d/%d" % [Game.quest_count, int(q.need)])
		text(reward)


func open_map() -> void:
	open_menu("Işınlayıcı: nereye gitmek istersin?", "fill_map")
	fill_map()


func fill_map() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	for i in World.REGIONS.size():
		var def: Dictionary = World.REGIONS[i]
		var lo := int(def.lv[0])
		var r := row()
		var open := Game.level >= lo
		var cost := Game.teleport_cost(i)
		row_text(r, "%s   Sv %d-%d\nZindan: %s (Sv %d+)  •  Boss: %s" % [def.name, lo, int(def.lv[1]), def.dungeon, World.dungeon_level(i), def.boss[0]], INK if open else Color("#8a8070"))
		var label := ("Işınlan (%d altın)" % cost if cost > 0 else "Işınlan") if open else "Sv %d gerekli" % lo
		row_btn(r, label, func(): travel(i), open and Game.gold >= cost)


func travel(i: int) -> void:
	close_menu()
	action.emit("travel:%d" % i)


func open_skills() -> void:
	open_menu("Beceriler", "fill_skills")
	fill_skills()


func fill_skills() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	if Game.group < 0:
		text("Henüz bir yol seçmedin. Seviye %d olunca köydeki Yaşlı Kam'dan Bıçak Dövüşü ya da Okçuluk yolunu seç. Biriken puanların bekliyor: %d" % [Game.GROUP_LV, Game.skill_points], GOLD, 16)
		return
	var books_here: Array = []
	for i in 5:
		books_here.append(str(Game.books[Game.k(i)]))
	text("%s  •  Beceri puanı: %d  •  Kitaplar: %s  •  Ruh Taşı: %d" % [Game.GROUPS[Game.group].name, Game.skill_points, " / ".join(books_here), Game.soul_stones], GOLD, 15)
	text("Her seviyede 1 puan. 17'de Master (M1); kitapla M10'a, Ruh Taşıyla G10'a, en sonda P'ye çıkar. Kitap ve taş yanabilir!", Color("#b8ac98"), 13)
	for i in 5:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		panel_box.add_child(r)
		var ic := TextureRect.new()
		ic.texture = tex.get(Game.skill(i)[4])
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var lv: int = Game.skill_lv[Game.k(i)]
		var grade := "Normal" if lv < Game.MASTER_LV else ("Master" if lv <= Game.BOOK_MAX else ("Büyük Usta" if lv <= Game.GRAND_MAX else "Kusursuz Usta"))
		var col := INK if lv < Game.MASTER_LV else (Color("#6aa8ff") if lv <= Game.BOOK_MAX else (Color("#ff8a2a") if lv <= Game.GRAND_MAX else Color("#ff5ae0")))
		row_text(r, "%s   [%s]  %s\n%s  •  Güç %%%d  •  Ruh %d  •  %d sn" % [Game.skill_name(i), Game.skill_label(i), grade, Game.skill(i)[1], int(Game.skill_mult(i) * 100), int(Game.skill_cost(i)), int(Game.skill_cd(i))], col)
		if lv < Game.MASTER_LV:
			row_btn(r, "+1 Puan", func(): Game.add_skill_point(i), Game.skill_points > 0)
		elif lv < Game.BOOK_MAX:
			row_btn(r, "Kitap (%d) %%%d" % [Game.books[Game.k(i)], Game.book_chance(i)], func(): Game.read_book(i), Game.books[Game.k(i)] > 0)
		elif lv < Game.PERFECT:
			row_btn(r, "Ruh Taşı (%d) %%%d" % [Game.soul_stones, Game.soul_chance(i)], func(): Game.read_soul(i), Game.soul_stones > 0)
		else:
			row_btn(r, "Kusursuz", func(): pass, false)


func open_settings() -> void:
	open_menu("Ayarlar", "fill_settings")
	fill_settings()


func fill_settings() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	text("Grafik kalitesi: %s" % Game.GFX_NAMES[Game.gfx], GOLD, 18)
	text("Telefonda dene: FPS 30'un üstündeyse akıcıdır. Ultra en yüksek gölge, kenar yumuşatma, çözünürlük, ağaç ve çimen yoğunluğudur; kasarsa bir alt kademeye in.", Color("#b8ac98"), 13)
	var r := row()
	for g in 4:
		row_btn(r, Game.GFX_NAMES[g], func(): set_gfx(g), Game.gfx != g)
	text("Karakter görünümü", GOLD, 16)
	var rc := row()
	row_btn(rc, "Türk Savaşçısı", func(): set_char(0), Game.char_style != 0)
	row_btn(rc, "Bordo zırhlı", func(): set_char(1), Game.char_style != 1)
	row_btn(rc, "Kukuletalı (çizgi film)", func(): set_char(2), Game.char_style != 2)
	var r2 := row()
	row_btn(r2, "FPS göstergesi: " + ("açık" if Game.show_fps else "kapalı"), func(): Game.show_fps = not Game.show_fps; fill_settings())


func set_char(c: int) -> void:
	Game.char_style = c
	Game.save_game()
	close_menu()
	action.emit("char")


func set_gfx(g: int) -> void:
	Game.gfx = g
	Game.save_game()
	close_menu()
	action.emit("gfx")


# ---------- Büyük harita ----------

func open_bigmap() -> void:
	open_menu(String(map_info.get("title", "Harita")), "fill_bigmap")
	fill_bigmap()


func fill_bigmap() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	var cv := Control.new()
	cv.custom_minimum_size = Vector2(maxf(400.0, panel.size.x - 40.0), maxf(300.0, panel.size.y - 110.0))
	cv.draw.connect(func(): draw_bigmap(cv))
	panel_box.add_child(cv)
	text("Sarı: NPC ve çıkışlar   •   Kırmızı: canavar kampları   •   Turuncu: metin taşları   •   Beyaz ok: sen", Color("#b8ac98"), 12)


func draw_bigmap(cv: Control) -> void:
	if map_info.is_empty():
		return
	var font := ThemeDB.fallback_font
	var b: Rect2 = map_info.bounds
	var size := cv.size
	var k := minf(size.x / b.size.x, size.y / b.size.y) * 0.96
	var origin := size / 2.0 - (b.position + b.size / 2.0) * k
	var mp := func(w: Vector3) -> Vector2:
		return origin + Vector2(w.x, w.z) * k
	var rect := Rect2(origin + b.position * k, b.size * k)
	cv.draw_rect(rect, Color(0.12, 0.16, 0.09, 0.95))
	cv.draw_rect(rect, GOLD, false, 2.0)
	var town: bool = map_info.get("safe", false)
	if not town and not map_info.get("dungeon", false):
		var pts := PackedVector2Array()
		var z := b.position.y
		while z <= b.end.y:
			pts.append(mp.call(Vector3(World.path_x(z), 0, z)))
			z += 2.0
		cv.draw_polyline(pts, Color("#8a6a44"), maxf(3.0, 4.0 * k))
	for r in map_info.get("rects", []):
		var rr: Rect2 = r
		var clip := rr.intersection(b)
		cv.draw_rect(Rect2(origin + clip.position * k, clip.size * k), Color("#2f6f8f"))
	if town:
		for c in map_info.get("circles", []):
			if c.z > 1.5:
				cv.draw_circle(mp.call(Vector3(c.x, 0, c.y)), c.z * k, Color(0.45, 0.4, 0.34, 0.9))
	for camp in map_info.get("camps", []):
		var p: Vector2 = mp.call(camp.pos)
		var lv: Array = camp.lv
		if camp.get("metin", false):
			var d := 7.0
			cv.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]), Color("#ff8a2a"))
			cv.draw_string_outline(font, p + Vector2(-50, -10), "Metin Sv%d" % int(lv[0]), HORIZONTAL_ALIGNMENT_CENTER, 100, 11, 4, Color.BLACK)
			cv.draw_string(font, p + Vector2(-50, -10), "Metin Sv%d" % int(lv[0]), HORIZONTAL_ALIGNMENT_CENTER, 100, 11, Color("#ffb070"))
		else:
			var boss: bool = camp.get("boss", false)
			cv.draw_circle(p, 7.0 if boss else 5.0, Color("#ff9a2a") if boss else Color("#d8404a"))
			var label := "%s Sv%d" % [camp.mob[0], int(lv[0])] if not boss else "BOSS: %s" % camp.mob[0]
			cv.draw_string_outline(font, p + Vector2(-60, -8), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, 4, Color.BLACK)
			cv.draw_string(font, p + Vector2(-60, -8), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, INK)
	for n in map_info.get("npcs", []):
		var p: Vector2 = mp.call(n.pos)
		cv.draw_circle(p, 6.0, Color("#ffd94a"))
		cv.draw_string_outline(font, p + Vector2(-60, 18), n.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, 4, Color.BLACK)
		cv.draw_string(font, p + Vector2(-60, 18), n.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color("#ffe08a"))
	if player_ref:
		var c: Vector2 = mp.call(player_ref.position)
		var yaw := player_ref.rotation.y
		var fwd := Vector2(sin(yaw), cos(yaw))
		var side := Vector2(fwd.y, -fwd.x)
		cv.draw_colored_polygon(PackedVector2Array([c + fwd * 10.0, c - fwd * 6.0 + side * 6.0, c - fwd * 6.0 - side * 6.0]), Color.WHITE)
		cv.draw_arc(c, 12.0, 0, TAU, 24, Color(1, 1, 1, 0.6), 1.5)
