class_name TitleScreen
extends CanvasLayer
## Açılış ekranı: bronz maske, kor kıvılcımları, şimşek, yere çarpan ASHKATA yazısı.

signal started

const GOLD := Color("#d9b25f")
var root: Control
var mask: TextureRect
var title: Label
var sub: Label
var tap: Label
var flash: ColorRect
var slash: ColorRect
var t := 0.0
var ready_to_start := false
var leaving := false
var shake := 0.0
var next_bolt := 3.5
var font: Font
var bar_bg: ColorRect
var bar_fill: ColorRect
var bar_frame: Panel
var tip_i := 0
const TIPS := [
	"Metin taşları her kırılışta beceri kitabı ve Uğur Taşı düşürür.",
	"Uğur Taşı demircide basma şansını %10 artırır.",
	"Her haritada 10 dakikada bir dünya bossu çıkar.",
	"Boss Ruhu ile petini besle, seninle birlikte güçlensin.",
	"Kendinden çok düşük canavarlar az deneyim verir.",
	"Seviye 5'te Yaşlı Kam'dan yolunu seç: Kılıç ya da Okçuluk.",
]


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/DejaVuSerif-Bold.ttf")
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_input)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("#050304")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	# Kızıl duman ışığı
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gs := Shader.new()
	gs.code = """shader_type canvas_item;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.62)) * vec2(1.9, 1.0);
	float n = sin(UV.x * 9.0 + TIME * 0.6) * sin(UV.y * 7.0 - TIME * 0.4) * 0.08;
	float g = smoothstep(0.75, 0.0, length(d) + n);
	COLOR = vec4(0.55, 0.08, 0.03, g * 0.55);
}"""
	var gm := ShaderMaterial.new()
	gm.shader = gs
	glow.material = gm
	root.add_child(glow)
	mask = TextureRect.new()
	mask.texture = load("res://assets/ui/title_mask.jpg")
	mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mask.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.modulate = Color(1, 1, 1, 0)
	var ms := Shader.new()
	ms.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float e = smoothstep(0.5, 0.3, length(UV - vec2(0.5, 0.45)));
	COLOR = vec4(c.rgb * (0.55 + 0.6 * e), c.a * COLOR.a * smoothstep(0.0, 0.25, e + 0.1));
}"""
	var mm := ShaderMaterial.new()
	mm.shader = ms
	mask.material = mm
	root.add_child(mask)
	# Kor kıvılcımları
	var embers := CPUParticles2D.new()
	embers.amount = 90
	embers.lifetime = 5.0
	embers.preprocess = 4.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(700, 10)
	embers.direction = Vector2(0, -1)
	embers.spread = 25.0
	embers.gravity = Vector2(20, -10)
	embers.initial_velocity_min = 40.0
	embers.initial_velocity_max = 120.0
	embers.scale_amount_min = 2.5
	embers.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
	ramp.set_color(1, Color(0.9, 0.15, 0.05, 0.0))
	embers.color_ramp = ramp
	embers.name = "embers"
	root.add_child(embers)
	slash = ColorRect.new()
	slash.color = Color(1.0, 0.85, 0.6, 0.0)
	slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(slash)
	title = Label.new()
	title.text = "ASHKATA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color("#e8c47a"))
	title.add_theme_color_override("font_outline_color", Color("#1a0a04"))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(0.6, 0.1, 0.0, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.modulate.a = 0.0
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	sub = Label.new()
	sub.text = "—  BOZKIRIN  GÖLGESİ  —"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", font)
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#e0bd7a"))
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.modulate.a = 0.0
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sub)
	tap = Label.new()
	tap.text = "Yükleniyor..."
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tap.add_theme_font_override("font", font)
	tap.add_theme_font_size_override("font_size", 15)
	tap.add_theme_color_override("font_color", Color("#f1e6cc"))
	tap.add_theme_constant_override("outline_size", 6)
	tap.add_theme_color_override("font_outline_color", Color.BLACK)
	tap.modulate.a = 0.0
	tap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tap)
	bar_frame = Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.05, 0.03, 0.03, 0.9)
	fs.border_color = Color("#8a6a3a")
	fs.set_border_width_all(2)
	fs.set_corner_radius_all(3)
	bar_frame.add_theme_stylebox_override("panel", fs)
	bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_frame)
	bar_fill = ColorRect.new()
	bar_fill.color = Color("#d98a2a")
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_fill)
	bar_frame.modulate.a = 0.0
	bar_fill.modulate.a = 0.0
	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 0.95, 0.85, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	# Stüdyo açılış videosu (Chapo Game Studio)
	vcover = ColorRect.new()
	vcover.color = Color.BLACK
	vcover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vcover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vcover)
	video = VideoStreamPlayer.new()
	video.stream = load("res://assets/video/chapo.ogv")
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vcover.add_child(video)
	video.finished.connect(end_intro)
	web_intro = OS.has_feature("web")
	if web_intro:
		# Webde video yükleme sırasında HTML'de oynuyor; burada tekrar oynatma
		video.stream = null
		vcover.color = Color(0, 0, 0, 1)
	if video.stream == null and not web_intro:
		intro = false
		vcover.visible = false
	get_viewport().size_changed.connect(place)
	place()


func place() -> void:
	var s := root.get_viewport_rect().size
	if video:
		# 16:9 videoyu ekrana sığdır, taşan kısım siyahla birleşir
		var vs := Vector2(1280, 720) * minf(s.x / 1280.0, s.y / 720.0)
		video.size = vs
		video.position = (s - vs) / 2.0
	var h := s.y * 0.98
	mask.size = Vector2(h, h)
	mask.pivot_offset = mask.size / 2.0
	mask.position = Vector2((s.x - h) / 2.0, s.y * 0.01)
	title.size = Vector2(s.x, 110)
	title.pivot_offset = title.size / 2.0
	title.position = Vector2(0, s.y * 0.64)
	sub.size = Vector2(s.x, 30)
	sub.position = Vector2(0, s.y * 0.64 + 98)
	tap.size = Vector2(s.x, 24)
	tap.position = Vector2(0, s.y - 58)
	var bw := minf(520.0, s.x * 0.5)
	bar_frame.size = Vector2(bw, 12)
	bar_frame.position = Vector2((s.x - bw) / 2.0, s.y - 28)
	var em: CPUParticles2D = root.get_node("embers")
	em.position = Vector2(s.x / 2.0, s.y + 10)
	em.emission_rect_extents = Vector2(s.x / 2.0, 10)
	slash.size = Vector2(s.x * 1.3, 5)
	slash.pivot_offset = slash.size / 2.0
	slash.position = Vector2(-s.x * 0.15, s.y * 0.64 + 54)
	slash.rotation = -0.08


var warm := 0
var intro := true
var intro_t := 0.0
var video: VideoStreamPlayer
var vcover: ColorRect
var web_intro := false


func _process(delta: float) -> void:
	# Telefonda ilk kareler takılabilir: saat ileri fırlamasın
	if intro and web_intro:
		# HTML'deki Chapo videosu kalkana kadar bekle
		intro_t += minf(delta, 1.0 / 30.0)
		var gone = JavaScriptBridge.eval("document.getElementById('chapo')==null", true)
		if gone == true or intro_t > 12.0:
			end_intro()
		return
	if intro:
		# ilk ağır kareler geçince oynat, yoksa video bir anda biter
		warm += 1
		if warm < 8:
			return
		if warm == 8:
			video.play()
			return
		intro_t += minf(delta, 1.0 / 30.0)
		# video takılır ya da açılmazsa yine de devam et
		if intro_t > 6.0 or (intro_t > 1.5 and not video.is_playing()):
			end_intro()
		return
	warm += 1
	if warm < 6:
		return
	t += minf(delta, 1.0 / 30.0)
	if leaving:
		return
	# 1) maske karanlıktan yavaşça belirir ve hafifçe yaklaşır
	mask.modulate.a = clampf(t / 1.6, 0.0, 1.0)
	mask.scale = Vector2.ONE * (1.12 - 0.08 * clampf(t / 8.0, 0.0, 1.0))
	# 2) 1.5. saniyede başlık sertçe çarpar
	if t >= 1.5:
		var k := clampf((t - 1.5) / 0.18, 0.0, 1.0)
		title.modulate.a = k
		title.scale = Vector2.ONE * lerpf(2.6, 1.0, ease(k, 0.4))
		if k >= 1.0 and shake == 0.0 and not ready_to_start:
			shake = 0.45
			bolt(0.8)
			slash.color.a = 1.0
			ready_to_start = true
	if slash.color.a > 0.0:
		slash.color.a = maxf(0.0, slash.color.a - delta * 2.5)
		slash.scale.x = 1.0 + (1.0 - slash.color.a) * 0.3
	if t >= 2.1:
		sub.modulate.a = clampf((t - 2.1) / 0.8, 0.0, 1.0)
	# Yükleme çubuğu: dolunca oyun kendiliğinden açılır
	var p := clampf((t - 0.4) / 4.6, 0.0, 1.0)
	p = 1.0 - pow(1.0 - p, 1.6)
	var vis := clampf((t - 0.3) / 0.5, 0.0, 1.0)
	bar_frame.modulate.a = vis
	bar_fill.modulate.a = vis
	tap.modulate.a = vis
	bar_fill.position = bar_frame.position + Vector2(2, 2)
	bar_fill.size = Vector2((bar_frame.size.x - 4) * p, bar_frame.size.y - 4)
	bar_fill.color = Color("#b8501a").lerp(Color("#ffc85a"), p)
	tip_i = int(t / 2.6) % TIPS.size()
	tap.text = "%s   %d%%" % [TIPS[tip_i], int(p * 100)] if p < 1.0 else "Hazır"
	if p >= 1.0 and ready_to_start and t > 5.3:
		start()
		return
	# sarsıntı
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		var amp := shake * 26.0
		root.position = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		if shake == 0.0:
			root.position = Vector2.ZERO
	# uzak şimşek
	if t > next_bolt:
		next_bolt = t + randf_range(4.0, 7.0)
		bolt(0.35)
	flash.color.a = maxf(0.0, flash.color.a - delta * 3.0)


func end_intro() -> void:
	if not intro:
		return
	intro = false
	warm = 0
	video.stop()
	var tw := create_tween()
	tw.tween_property(vcover, "modulate:a", 0.0, 0.5)
	tw.tween_callback(vcover.hide)


func bolt(power: float) -> void:
	flash.color.a = power
	var tw := create_tween()
	tw.tween_interval(0.08)
	tw.tween_callback(func(): flash.color.a = power * 0.6)


func _on_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not pressed or leaving:
		return
	if intro:
		end_intro()
		return
	if not ready_to_start:
		t = maxf(t, 1.5)
		return
	start()


func start() -> void:
	leaving = true
	bolt(1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "modulate:a", 0.0, 0.7)
	tw.tween_property(mask, "scale", Vector2.ONE * 1.4, 0.7)
	tw.tween_property(title, "scale", Vector2.ONE * 1.3, 0.7)
	tw.chain().tween_callback(func():
		started.emit()
		queue_free())
