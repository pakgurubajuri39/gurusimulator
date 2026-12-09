class_name HUD
extends CanvasLayer
## hud.gd — HUD: jam sekolah, fase, tujuan, energi, statistik, agenda berjalan, tombol panel.

signal panel_diminta(id: String)

var _akar: Control
var _jam: Label
var _fase: Label
var _tujuan: Label
var _energi_bar: ProgressBar
var _energi_teks: Label
var _statistik: Label
var _agenda_bar: ProgressBar
var _agenda_teks: Label
var _b_kecepatan: Button
var _tombol_jabatan: Button
var _t := 0.0

func _ready() -> void:
	layer = 10
	_akar = Control.new()
	_akar.theme = UIKit.theme
	_akar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_akar)
	_bangun_atas()
	_bangun_bawah()
	G.state_changed.connect(_segarkan)
	_segarkan()

func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.2:
		_t = 0.0
		_segarkan()

func _bangun_atas() -> void:
	var kotak := UIKit.panel(Color(UIKit.C_BG.r, UIKit.C_BG.g, UIKit.C_BG.b, 0.86), 12, true)
	kotak.set_anchors_preset(Control.PRESET_TOP_WIDE)
	kotak.offset_left = 8
	kotak.offset_right = -8
	kotak.offset_top = 6
	kotak.offset_bottom = 96
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(kotak)

	var kol := UIKit.vbox(3)
	kotak.add_child(kol)

	var baris1 := UIKit.hbox(10)
	kol.add_child(baris1)
	_jam = UIKit.label1("", 17, UIKit.C_AMBER)
	baris1.add_child(_jam)
	_fase = UIKit.label1("", 13, UIKit.C_MUTED)
	_fase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fase.clip_text = true
	baris1.add_child(_fase)
	_energi_teks = UIKit.label1("", 12, UIKit.C_TEXT)
	baris1.add_child(_energi_teks)
	_energi_bar = UIKit.bar(100, 100, UIKit.C_OK, 10)
	_energi_bar.custom_minimum_size = Vector2(90, 10)
	_energi_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baris1.add_child(_energi_bar)
	_b_kecepatan = UIKit.button("x1", _ganti_kecepatan)
	_b_kecepatan.custom_minimum_size = Vector2(46, 28)
	baris1.add_child(_b_kecepatan)

	_tujuan = UIKit.label1("", 14, UIKit.C_ACCENT)
	_tujuan.clip_text = true
	_tujuan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kol.add_child(_tujuan)

	var baris3 := UIKit.hbox(10)
	kol.add_child(baris3)
	_statistik = UIKit.label1("", 12, UIKit.C_TEXT)
	_statistik.clip_text = true
	_statistik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baris3.add_child(_statistik)

	# Progres agenda (di bawah panel atas)
	var k2 := UIKit.panel(Color(UIKit.C_BG.r, UIKit.C_BG.g, UIKit.C_BG.b, 0.8), 10, false)
	k2.name = "KotakAgenda"
	k2.set_anchors_preset(Control.PRESET_TOP_WIDE)
	k2.offset_left = 8
	k2.offset_right = -8
	k2.offset_top = 100
	k2.offset_bottom = 142
	k2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(k2)
	var kol2 := UIKit.vbox(2)
	k2.add_child(kol2)
	_agenda_teks = UIKit.label1("", 12, UIKit.C_TEXT)
	_agenda_teks.clip_text = true
	kol2.add_child(_agenda_teks)
	_agenda_bar = UIKit.bar(0, 100, UIKit.C_ACCENT, 8)
	kol2.add_child(_agenda_bar)
	k2.visible = false

func _bangun_bawah() -> void:
	var kotak := UIKit.panel(Color(UIKit.C_BG.r, UIKit.C_BG.g, UIKit.C_BG.b, 0.86), 12, true)
	kotak.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	kotak.offset_left = 8
	kotak.offset_right = -8
	kotak.offset_bottom = -6
	kotak.offset_top = -56
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(kotak)
	var bar := UIKit.hbox(6)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	kotak.add_child(bar)
	for p in [["jadwal", "Jadwal"], ["kegiatan", "Kegiatan"], ["rpp", "RPP"], ["karir", "Karier"]]:
		var id: String = p[0]
		var b := UIKit.button(str(p[1]), func(): panel_diminta.emit(id))
		b.custom_minimum_size = Vector2(70, 34)
		bar.add_child(b)
	_tombol_jabatan = UIKit.button("Tugas", _buka_tugas, true)
	_tombol_jabatan.custom_minimum_size = Vector2(70, 34)
	bar.add_child(_tombol_jabatan)
	var b_menu := UIKit.button("Menu", func(): panel_diminta.emit("settings"))
	b_menu.custom_minimum_size = Vector2(70, 34)
	bar.add_child(b_menu)

func _ganti_kecepatan() -> void:
	G.kecepatan = 2 if G.kecepatan == 1 else (4 if G.kecepatan == 2 else 1)
	_segarkan()

func _buka_tugas() -> void:
	match G.jabatan:
		"Wakasek Kurikulum", "Wakasek Kesiswaan":
			panel_diminta.emit("wakasek")
		"Kepala Sekolah":
			panel_diminta.emit("kepsek")
		_:
			panel_diminta.emit("karir")

func _segarkan() -> void:
	if _jam == null:
		return
	_jam.text = "%s %s" % [G.hari_ini(), Data.fmt_jam(G.menit)]
	_fase.text = _teks_fase()
	_energi_teks.text = "Energi %d%%" % int(G.energi)
	_energi_bar.value = G.energi
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(5)
	fill.bg_color = UIKit.C_OK if G.energi >= 50.0 else (UIKit.C_WARN if G.energi >= 25.0 else UIKit.C_DANGER)
	_energi_bar.add_theme_stylebox_override("fill", fill)
	_b_kecepatan.text = "x%d" % G.kecepatan

	var info := SchoolSim.tujuan_saat_ini()
	if info.is_empty():
		_tujuan.text = "Bebas — tidak ada jadwal mendesak. Kerjakan RPP / ikuti kegiatan."
		_tujuan.add_theme_color_override("font_color", UIKit.C_MUTED)
	else:
		_tujuan.text = "> " + str(info["teks"])
		_tujuan.add_theme_color_override("font_color", UIKit.C_DANGER if bool(info.get("mendesak", false)) else UIKit.C_ACCENT)

	var s := "%s  |  XP %d  |  Rep %d/%d/%d" % [UIKit.rupiah(G.uang), G.xp, G.rep_siswa, G.rep_guru, G.rep_pimpinan]
	if G.jabatan == "Kepala Sekolah":
		s += "  |  Akred %d" % G.akreditasi
	else:
		s += "  |  RPP %d/%d  |  JP %d/%d" % [G.rpp_selesai.size(), G.rpp_target, G.beban_jp, G.max_jp()]
		if G.target_tugas_jp() > 0:
			s += "  Tugas %.1f/%d" % [G.tugas_jp, G.target_tugas_jp()]
	_statistik.text = s
	_tombol_jabatan.text = "Tugas" if G.jabatan != "Guru" else "Promosi"

	var k2 := _akar.get_node("KotakAgenda") as Control
	if G.agenda.is_empty():
		k2.visible = false
	else:
		k2.visible = true
		var mulai := float(G.agenda["mulai"])
		var selesai := float(G.agenda["selesai"])
		_agenda_teks.text = "%s — selesai %s" % [str(G.agenda["nama"]), Data.fmt_jam(selesai)]
		_agenda_bar.max_value = 100.0
		_agenda_bar.value = clampf((G.menit - mulai) / maxf(1.0, selesai - mulai) * 100.0, 0.0, 100.0)

func _teks_fase() -> String:
	match G.fase():
		"pra": return "Sebelum bel masuk"
		"upacara": return "UPACARA BENDERA"
		"jp":
			var e := G.jadwal_sekarang()
			if e.is_empty():
				return "JP %d (jam kosong)" % G.jp
			var t := "JP %d %s" % [G.jp, str(e["kelas"])]
			if str(e.get("jenis", "")) == "praktikum":
				t += " praktikum"
			if G.zona == G.lokasi_entri(e) and G.agenda.is_empty():
				t += " | siswa %d" % G.siswa_hadir
			return t
		"istirahat": return "Istirahat"
		"ishoma": return "Ishoma"
		"admin": return "Jam administrasi"
		"pulang": return "Waktu pulang"
	return ""
