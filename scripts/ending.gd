class_name EndingScreen
extends Control
## ending.gd — Layar ending / pencapaian: Kepala Sekolah + Akreditasi A (Unggul).

signal lanjut_bebas
signal kembali_judul

func _init() -> void:
	theme = UIKit.theme
	name = "EndingScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	add_child(UIKit.backdrop(Color(0.008, 0.024, 0.09, 0.95)))
	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tengah)

	var kol := UIKit.vbox(12)
	kol.custom_minimum_size = Vector2(560, 0)
	tengah.add_child(kol)

	var t := UIKit.label("— SEKOLAH TERAKREDITASI A (UNGGUL) —", 30, UIKit.C_AMBER)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kol.add_child(t)
	kol.add_child(UIKit.hline())
	kol.add_child(_baris("Kepala Sekolah", G.panggilan()))
	kol.add_child(_baris("Mata pelajaran asal", G.mapel))
	kol.add_child(_baris("Lama berkarier", "Semester %d • Minggu %d" % [G.semester, G.minggu]))
	kol.add_child(_baris("XP total", str(G.xp)))
	kol.add_child(_baris("Reputasi Siswa / Guru / Pimpinan", "%d / %d / %d" % [G.rep_siswa, G.rep_guru, G.rep_pimpinan]))
	kol.add_child(_baris("Akreditasi", "%d" % G.akreditasi))
	kol.add_child(_baris("Tabungan", UIKit.rupiah(G.uang)))
	kol.add_child(UIKit.spacer(10))
	kol.add_child(UIKit.button("Lanjut Bermain (Mode Tak Terbatas)", func(): lanjut_bebas.emit(), true))
	kol.add_child(UIKit.button("Kembali ke Menu Utama", func(): kembali_judul.emit()))

func _baris(k: String, v: String) -> Control:
	var hb := UIKit.hbox(10)
	var l := UIKit.label(k, 16, UIKit.C_MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	var r := UIKit.label1(v, 16, UIKit.C_TEXT)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(r)
	return hb
