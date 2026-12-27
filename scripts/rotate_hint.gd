class_name RotateHint
extends CanvasLayer
## Telefon dik tutulunca "yan çevir" uyarısı gösterir; oyun yatay oynanır.

var box: ColorRect
var icon: Control
var t := 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	box = ColorRect.new()
	box.color = Color("#070405")
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(box)
	icon = Control.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_icon)
	box.add_child(icon)
	var l := Label.new()
	l.text = "Telefonunu yan çevir"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.offset_top = 260
	var f: Font = load("res://assets/fonts/DejaVuSerif-Bold.ttf")
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color("#e8c47a"))
	box.add_child(l)
	box.visible = false


func _process(delta: float) -> void:
	var s := box.get_viewport_rect().size
	var portrait := s.y > s.x * 1.05
	box.visible = portrait
	if portrait:
		t += delta
		icon.queue_redraw()


func _draw_icon() -> void:
	var s := icon.size
	var c := s / 2.0 - Vector2(0, 40)
	var a := -sin(clampf(fmod(t, 2.2) / 1.2, 0.0, 1.0) * PI / 2.0) * PI / 2.0
	var w := 120.0
	var h := 220.0
	var pts := PackedVector2Array()
	for p in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h), Vector2(-w, -h)]:
		pts.append(c + (p / 2.0).rotated(a))
	icon.draw_polyline(pts, Color("#e8c47a"), 8.0, true)
	icon.draw_circle(c + Vector2(0, h / 2.0 - 18).rotated(a), 8.0, Color("#e8c47a"))
	icon.draw_arc(c, 175.0, -PI * 0.85, -PI * 0.55, 24, Color("#d98a2a"), 6.0, true)
