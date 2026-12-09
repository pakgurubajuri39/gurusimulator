class_name TouchControls
extends CanvasLayer
## touch_controls.gd — Kontrol layar sentuh: joystick virtual, tombol Aksi (E), Lari,
## putar kamera. Menyalurkan input lewat InputMap agar sama dengan keyboard.

signal aksi_ditekan

const R_DASAR := 70.0
const R_KNOB := 30.0

var _akar: Control
var _dasar: Control
var _knob: Control
var _id_jari := -1
var _pusat := Vector2.ZERO
var _lari_aktif := false
var _b_lari: Button
var _terlihat_paksa := false

static func perlu_sentuh() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var hasil: Variant = JavaScriptBridge.eval("(('ontouchstart' in window) || navigator.maxTouchPoints > 0) ? 1 : 0")
		return int(hasil) == 1
	return false

func _ready() -> void:
	layer = 12
	_akar = Control.new()
	_akar.theme = UIKit.theme
	_akar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_akar)

	# Joystick (kiri bawah)
	_dasar = Control.new()
	_dasar.custom_minimum_size = Vector2(R_DASAR * 2, R_DASAR * 2)
	_dasar.size = Vector2(R_DASAR * 2, R_DASAR * 2)
	_dasar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(_dasar)
	_dasar.draw.connect(func():
		_dasar.draw_circle(Vector2(R_DASAR, R_DASAR), R_DASAR, Color(1, 1, 1, 0.10))
		_dasar.draw_arc(Vector2(R_DASAR, R_DASAR), R_DASAR, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0))
	_knob = Control.new()
	_knob.size = Vector2(R_KNOB * 2, R_KNOB * 2)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(_knob)
	_knob.draw.connect(func():
		_knob.draw_circle(Vector2(R_KNOB, R_KNOB), R_KNOB, Color(0.22, 0.74, 0.97, 0.55)))

	# Tombol aksi kanan bawah
	var b_aksi := _tombol("E", 84, Color(0.13, 0.77, 0.37, 0.85))
	b_aksi.pressed.connect(_tekan_aksi)
	b_aksi.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b_aksi.offset_left = -112
	b_aksi.offset_top = -190
	b_aksi.offset_right = -28
	b_aksi.offset_bottom = -106
	_akar.add_child(b_aksi)

	_b_lari = _tombol("Lari", 60, Color(0.3, 0.35, 0.45, 0.8))
	_b_lari.toggle_mode = true
	_b_lari.toggled.connect(_toggle_lari)
	_b_lari.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_b_lari.offset_left = -190
	_b_lari.offset_top = -160
	_b_lari.offset_right = -126
	_b_lari.offset_bottom = -106
	_akar.add_child(_b_lari)

	for par in [["<", -190.0, "kamera_kiri"], [">", -126.0, "kamera_kanan"]]:
		var b := _tombol(str(par[0]), 50, Color(0.3, 0.35, 0.45, 0.8))
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = float(par[1])
		b.offset_top = -224
		b.offset_right = float(par[1]) + 58.0
		b.offset_bottom = -170
		var aksi: String = str(par[2])
		b.button_down.connect(func(): Input.action_press(aksi))
		b.button_up.connect(func(): Input.action_release(aksi))
		_akar.add_child(b)

	get_viewport().size_changed.connect(_tata)
	_tata()

func _tombol(teks: String, ukuran: int, warna: Color) -> Button:
	var b := Button.new()
	b.text = teks
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = warna
	sb.set_corner_radius_all(ukuran / 2)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.5)
	for n in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(n, sb)
	var sb2 := sb.duplicate() as StyleBoxFlat
	sb2.bg_color = warna.lightened(0.3)
	b.add_theme_stylebox_override("pressed", sb2)
	return b

func _tata() -> void:
	var v := get_viewport().get_visible_rect().size
	_pusat = Vector2(R_DASAR + 36.0, v.y - R_DASAR - 100.0)
	_dasar.position = _pusat - Vector2(R_DASAR, R_DASAR)
	_taruh_knob(Vector2.ZERO)

func _taruh_knob(offset: Vector2) -> void:
	_knob.position = _pusat + offset - Vector2(R_KNOB, R_KNOB)

func _tekan_aksi() -> void:
	var ev := InputEventAction.new()
	ev.action = "interaksi"
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev2 := InputEventAction.new()
	ev2.action = "interaksi"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	aksi_ditekan.emit()

func _toggle_lari(on: bool) -> void:
	_lari_aktif = on
	if on:
		Input.action_press("lari")
	else:
		Input.action_release("lari")

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed and _id_jari == -1:
			# Area joystick: separuh kiri bawah layar
			var v := get_viewport().get_visible_rect().size
			if e.position.x < v.x * 0.45 and e.position.y > v.y * 0.35:
				_id_jari = e.index
				_pusat = e.position.clamp(Vector2(R_DASAR + 8, R_DASAR + 8), v - Vector2(R_DASAR + 8, R_DASAR + 8))
				_dasar.position = _pusat - Vector2(R_DASAR, R_DASAR)
				_gerak(e.position)
		elif not e.pressed and e.index == _id_jari:
			_lepas()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _id_jari:
			_gerak(d.position)

func _gerak(pos: Vector2) -> void:
	var off := pos - _pusat
	if off.length() > R_DASAR:
		off = off.normalized() * R_DASAR
	_taruh_knob(off)
	var kuat := off / R_DASAR
	_set_aksi("gerak_kanan", maxf(kuat.x, 0.0))
	_set_aksi("gerak_kiri", maxf(-kuat.x, 0.0))
	_set_aksi("gerak_belakang", maxf(kuat.y, 0.0))
	_set_aksi("gerak_depan", maxf(-kuat.y, 0.0))

func _set_aksi(aksi: String, kuat: float) -> void:
	if kuat > 0.15:
		Input.action_press(aksi, kuat)
	else:
		Input.action_release(aksi)

func _lepas() -> void:
	_id_jari = -1
	for a in ["gerak_kanan", "gerak_kiri", "gerak_belakang", "gerak_depan"]:
		Input.action_release(a)
	_tata()

func _exit_tree() -> void:
	for a in ["gerak_kanan", "gerak_kiri", "gerak_belakang", "gerak_depan", "kamera_kiri", "kamera_kanan", "lari"]:
		Input.action_release(a)
