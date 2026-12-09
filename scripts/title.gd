class_name TitleScreen
extends Control
## title.gd — Layar judul dengan latar dekoratif prosedural + Pembuatan Karakter.

signal dipilih(baru: bool)

var _pesan: Label
var _grad: GradientTexture2D

func _init() -> void:
	theme = UIKit.theme
	name = "TitleScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	resized.connect(queue_redraw)
	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tengah)

	var kol := UIKit.vbox(10)
	kol.custom_minimum_size = Vector2(300, 0)
	tengah.add_child(kol)

	var lencana := UIKit.label1("SMA NEGERI NUSANTARA", 14, Color(1, 0.95, 0.8))
	lencana.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kol.add_child(lencana)
	var judul := UIKit.label1("SIMULATOR GURU SMA", 46, Color(1.0, 0.86, 0.35))
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.02))
	judul.add_theme_constant_override("outline_size", 10)
	kol.add_child(judul)
	var sub := UIKit.label1("Mengajar  |  Membimbing  |  Menginspirasi", 15, Color(0.95, 0.95, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kol.add_child(sub)
	kol.add_child(UIKit.spacer(16))

	kol.add_child(UIKit.button("Mulai Karier Baru", func(): dipilih.emit(true), true))
	var b_muat := UIKit.button("Lanjutkan (Load)", func(): dipilih.emit(false))
	kol.add_child(b_muat)

	var ket := UIKit.label1("Jam sekolah 07.00-15.00  |  Upacara tiap Senin", 12, Color(0.85, 0.9, 1.0))
	ket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kol.add_child(ket)
	_pesan = UIKit.label("", 14, UIKit.C_DANGER)
	_pesan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kol.add_child(_pesan)

func _draw() -> void:
	# Vinyet gradien atas & bawah agar teks terbaca di atas latar 3D
	var u := get_rect().size
	if _grad == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.05, 0.10, 0.45))
		g.set_color(1, Color(0.02, 0.05, 0.10, 0.0))
		_grad = GradientTexture2D.new()
		_grad.gradient = g
		_grad.fill_from = Vector2(0, 0)
		_grad.fill_to = Vector2(0, 1)
		_grad.width = 4
		_grad.height = 256
	draw_texture_rect(_grad, Rect2(0, 0, u.x, u.y * 0.55), false)
	draw_set_transform(Vector2(0, u.y), 0.0, Vector2(1, -1))
	draw_texture_rect(_grad, Rect2(0, 0, u.x, u.y * 0.45), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func tampilkan_pesan(teks: String) -> void:
	_pesan.text = teks

# ================================================================ PEMBUATAN KARAKTER
class CharacterCreation:
	extends Control
	## Isi profil guru lalu emit selesai(nama, gender, mapel).
	signal selesai(nama: String, gender: String, mapel: String)
	signal kembali

	var _nama: LineEdit
	var _gender: OptionButton
	var _mapel: OptionButton

	func _init() -> void:
		theme = UIKit.theme
		name = "CharacterCreation"
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _ready() -> void:
		add_child(UIKit.backdrop(Color(0.03, 0.06, 0.12, 0.55)))
		var tengah := CenterContainer.new()
		tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(tengah)

		var kotak := UIKit.panel()
		kotak.custom_minimum_size = Vector2(minf(480.0, maxf(280.0, get_viewport_rect().size.x - 24.0)), 0)
		tengah.add_child(kotak)
		var kol := UIKit.vbox(10)
		kotak.add_child(kol)

		kol.add_child(UIKit.label("Buat Profil Guru", 24, UIKit.C_AMBER))
		kol.add_child(UIKit.hline())

		kol.add_child(UIKit.label("Nama lengkap"))
		_nama = LineEdit.new()
		_nama.placeholder_text = "cth: Budi Santoso, S.Pd."
		_nama.custom_minimum_size = Vector2(0, 40)
		_nama.max_length = 40
		_nama.virtual_keyboard_enabled = true
		_nama.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
		_nama.context_menu_enabled = false
		_nama.gui_input.connect(_nama_input)
		_nama.focus_entered.connect(_tampil_keyboard)
		_nama.text_submitted.connect(func(_t: String): _nama.release_focus())
		kol.add_child(_nama)

		kol.add_child(UIKit.label("Jenis kelamin"))
		_gender = OptionButton.new()
		_gender.add_item("Pria")
		_gender.add_item("Wanita")
		kol.add_child(_gender)

		kol.add_child(UIKit.label("Mata pelajaran"))
		_mapel = OptionButton.new()
		for m in Data.mapel_list:
			_mapel.add_item(str(m))
		kol.add_child(_mapel)

		kol.add_child(UIKit.spacer(6))
		kol.add_child(UIKit.button("Mulai Mengajar di SMA Nusantara!", _konfirmasi, true))
		kol.add_child(UIKit.button("Kembali", func(): kembali.emit()))

	## Ketukan pada kolom nama langsung memunculkan keyboard layar (HP/tablet).
	func _nama_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			_nama.grab_focus()
			_tampil_keyboard()

	func _tampil_keyboard() -> void:
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			var r := _nama.get_global_rect()
			DisplayServer.virtual_keyboard_show(_nama.text, r, DisplayServer.KEYBOARD_TYPE_DEFAULT, 40, _nama.caret_column, _nama.caret_column)

	func _exit_tree() -> void:
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()

	func _konfirmasi() -> void:
		var g := "pria" if _gender.selected == 0 else "wanita"
		var m := str(Data.mapel_list[_mapel.selected])
		selesai.emit(_nama.text.strip_edges(), g, m)
