extends Node
## ui_kit.gd — Tema Dark Slate & pembuat kontrol UI (autoload "UIKit").

# Palet (hex > float)
const C_BG := Color(0.059, 0.090, 0.165)  # #0f172a
const C_PANEL := Color(0.118, 0.161, 0.231)  # #1e293b
const C_PANEL2 := Color(0.153, 0.204, 0.286)  # #273449
const C_LINE := Color(0.200, 0.255, 0.333)  # #334155
const C_TEXT := Color(0.886, 0.910, 0.941)  # #e2e8f0
const C_MUTED := Color(0.580, 0.639, 0.722)  # #94a3b8
const C_ACCENT := Color(0.220, 0.741, 0.973)  # #38bdf8
const C_OK := Color(0.133, 0.773, 0.369)  # #22c55e
const C_WARN := Color(0.961, 0.620, 0.043)  # #f59e0b
const C_DANGER := Color(0.937, 0.267, 0.267)  # #ef4444
const C_AMBER := Color(0.984, 0.749, 0.141)  # #fbbf24

var theme: Theme

func _ready() -> void:
	theme = _build_theme()

# ---------------------------------------------------------------- TEMA
func _sb(bg: Color, radius: int = 10, border: Color = C_LINE, margin: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border.a > 0.0:
		sb.set_border_width_all(1)
		sb.border_color = border
	sb.set_content_margin_all(margin)
	return sb

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15

	# Label
	t.set_color("font_color", "Label", C_TEXT)
	t.set_font_size("font_size", "Label", 15)

	# Button
	t.set_stylebox("normal", "Button", _sb(C_PANEL2, 10, C_LINE, 9))
	t.set_stylebox("hover", "Button", _sb(C_LINE, 10, C_ACCENT, 9))
	t.set_stylebox("pressed", "Button", _sb(C_ACCENT.darkened(0.35), 10, C_ACCENT, 9))
	t.set_stylebox("disabled", "Button", _sb(C_PANEL.darkened(0.15), 10, C_LINE.darkened(0.3), 9))
	t.set_stylebox("focus", "Button", _sb(C_LINE, 10, C_ACCENT, 9))
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", C_MUTED.darkened(0.2))
	t.set_font_size("font_size", "Button", 14)

	# Panel
	t.set_stylebox("panel", "PanelContainer", _sb(C_PANEL, 14, C_LINE, 14))
	t.set_stylebox("panel", "Panel", _sb(C_PANEL, 14, C_LINE, 14))

	# LineEdit
	t.set_stylebox("normal", "LineEdit", _sb(C_BG, 10, C_LINE, 10))
	t.set_stylebox("focus", "LineEdit", _sb(C_BG, 10, C_ACCENT, 10))
	t.set_color("font_color", "LineEdit", C_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", C_MUTED)
	t.set_color("caret_color", "LineEdit", C_ACCENT)

	# ProgressBar
	var bg_bar := StyleBoxFlat.new()
	bg_bar.bg_color = C_BG
	bg_bar.set_corner_radius_all(6)
	var fill_bar := StyleBoxFlat.new()
	fill_bar.bg_color = C_ACCENT
	fill_bar.set_corner_radius_all(6)
	t.set_stylebox("background", "ProgressBar", bg_bar)
	t.set_stylebox("fill", "ProgressBar", fill_bar)
	t.set_color("font_color", "ProgressBar", C_TEXT)
	t.set_font_size("font_size", "ProgressBar", 12)

	# ScrollContainer
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("panel", "ScrollContainer", sc)

	# Separator
	var sep := StyleBoxLine.new()
	sep.color = C_LINE
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)

	t.set_color("default_color", "RichTextLabel", C_TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", 14)

	return t

func apply(root: Control) -> void:
	if root != null:
		root.theme = theme

# ---------------------------------------------------------------- WIDGET
func label(teks: String, ukuran: int = 15, warna: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## Label satu baris (aman dipakai di dalam HBox / PanelContainer yang menyusut).
func label1(teks: String, ukuran: int = 15, warna: Color = C_TEXT) -> Label:
	var l := label(teks, ukuran, warna)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func title(teks: String, ukuran: int = 22) -> Label:
	return label(teks, ukuran, C_TEXT)

func muted(teks: String, ukuran: int = 13) -> Label:
	return label(teks, ukuran, C_MUTED)

func rich(teks: String, ukuran: int = 14) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = teks
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", ukuran)
	r.add_theme_color_override("default_color", C_TEXT)
	return r

func panel(bg: Color = C_PANEL, radius: int = 14, border: bool = true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, radius, C_LINE if border else Color(0, 0, 0, 0), 14))
	return p

func card(bg: Color = C_PANEL2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, 12, C_LINE, 12))
	return p

func button(teks: String, cb: Callable = Callable(), aksen := false) -> Button:
	var b := Button.new()
	b.text = teks
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	if aksen:
		b.add_theme_stylebox_override("normal", _sb(C_ACCENT.darkened(0.55), 10, C_ACCENT, 9))
		b.add_theme_stylebox_override("hover", _sb(C_ACCENT.darkened(0.35), 10, C_ACCENT, 9))
		b.add_theme_stylebox_override("pressed", _sb(C_ACCENT.darkened(0.7), 10, C_ACCENT, 9))
		b.add_theme_color_override("font_color", Color.WHITE)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

func danger_button(teks: String, cb: Callable = Callable()) -> Button:
	var b := button(teks, cb)
	b.add_theme_stylebox_override("normal", _sb(C_DANGER.darkened(0.6), 10, C_DANGER, 9))
	b.add_theme_stylebox_override("hover", _sb(C_DANGER.darkened(0.4), 10, C_DANGER, 9))
	b.add_theme_stylebox_override("pressed", _sb(C_DANGER.darkened(0.7), 10, C_DANGER, 9))
	return b

func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

func spacer(tinggi: int = 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, tinggi)
	return c

func hline() -> HSeparator:
	return HSeparator.new()

func scroll(isi: Control, tinggi_min: int = 0) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if tinggi_min > 0:
		s.custom_minimum_size = Vector2(0, tinggi_min)
	isi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(isi)
	return s

func bar(nilai: float, maks: float, warna: Color, tinggi: int = 14) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = maxf(1.0, maks)
	p.value = clampf(nilai, 0.0, maks)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, tinggi)
	var fill := StyleBoxFlat.new()
	fill.bg_color = warna
	fill.set_corner_radius_all(6)
	p.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = C_BG
	bg.set_corner_radius_all(6)
	p.add_theme_stylebox_override("background", bg)
	return p

func badge(teks: String, warna: Color = C_ACCENT) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _sb(warna.darkened(0.65), 8, warna, 5)
	p.add_theme_stylebox_override("panel", sb)
	var l := label1(teks, 12, warna)
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p

## Latar gelap transparan layar penuh untuk modal/panel.
func backdrop(warna: Color = Color(0.0, 0.0, 0.0, 0.6)) -> ColorRect:
	var r := ColorRect.new()
	r.color = warna
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r

# ---------------------------------------------------------------- FORMAT
func rupiah(nilai: int) -> String:
	var negatif := nilai < 0
	var s := str(absi(nilai))
	var hasil := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		hasil = s[i] + hasil
		c += 1
		if c % 3 == 0 and i > 0:
			hasil = "." + hasil
	return ("-Rp " if negatif else "Rp ") + hasil

func persen(nilai: float, maks: float) -> String:
	if maks <= 0.0:
		return "0%"
	return "%d%%" % int(round(nilai / maks * 100.0))

# ---------------------------------------------------------------- TOAST
func _toast_host(layer: CanvasLayer) -> VBoxContainer:
	var ada := layer.get_node_or_null("ToastHost")
	if ada is VBoxContainer:
		return ada
	var host := VBoxContainer.new()
	host.name = "ToastHost"
	host.add_theme_constant_override("separation", 8)
	host.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.offset_left = -280
	host.offset_right = 280
	host.offset_top = 14
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.alignment = BoxContainer.ALIGNMENT_BEGIN
	layer.add_child(host)
	return host

func toast(layer: CanvasLayer, teks: String, jenis: String = "info") -> void:
	if layer == null or not is_instance_valid(layer):
		return
	var warna := C_ACCENT
	match jenis:
		"ok":
			warna = C_OK
		"warn":
			warna = C_WARN
		"error":
			warna = C_DANGER
		_:
			warna = C_ACCENT
	var host := _toast_host(layer)
	var kotak := PanelContainer.new()
	kotak.add_theme_stylebox_override("panel", _sb(C_PANEL, 10, warna, 10))
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(teks, 13, C_TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(l)
	host.add_child(kotak)
	var tw := kotak.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(kotak, "modulate:a", 0.0, 0.45)
	tw.tween_callback(kotak.queue_free)
