extends PanelBase
## Panel Jadwal: jam sekolah 07:00-15:00, upacara Senin, JP per hari (teori/praktikum).

func _init() -> void:
	super("Jadwal Mengajar", Vector2(760, 560))

func _rebuild() -> void:
	_clear_body()
	_row("Jabatan", G.label_jabatan())
	_row("Beban mengajar", "%d / %d JP" % [G.beban_jp, G.max_jp()], UIKit.C_AMBER)
	if G.target_tugas_jp() > 0:
		_row("Beban tugas jabatan", "%.1f / %d JP" % [G.tugas_jp, G.target_tugas_jp()], UIKit.C_AMBER)
	_row("Sekarang", "%s %s" % [G.hari_ini(), Data.fmt_jam(G.menit)], UIKit.C_MUTED)
	_info("Sekolah masuk 07:00 dan pulang 15:00. Senin 07:00-08:00 upacara bendera (wajib). Guru harus berada di ruang kelas/laboratorium saat JP; tidak hadir mengurangi XP kecuali sedang rapat atau kegiatan kedinasan.")
	_sep()
	if G.max_jp() <= 0:
		_info("Kepala Sekolah tidak memiliki jadwal mengajar. Fokus pada tugas manajerial.")
		return
	for i in range(G.HARI.size()):
		var kartu := UIKit.card(UIKit.C_PANEL2 if i != G.hari_idx else UIKit.C_ACCENT.darkened(0.7))
		var kolom := UIKit.vbox(4)
		kartu.add_child(kolom)
		kolom.add_child(UIKit.label(str(G.HARI[i]) + ("  (hari ini)" if i == G.hari_idx else ""), 16, UIKit.C_AMBER))
		if i == 0:
			kolom.add_child(UIKit.label("07:00-08:00  Upacara bendera (Lapangan)", 14, UIKit.C_ACCENT))
		var entri := G.jadwal_hari(i)
		if entri.is_empty():
			kolom.add_child(UIKit.muted("- Tidak ada KBM -"))
		for e in entri:
			var jp_e := int(e.get("jp", 1))
			var lok := "Lab" if str(e.get("jenis", "teori")) == "praktikum" else "Kelas"
			var selesai := i == G.hari_idx and G.menit >= float(Data.jp_selesai(i, jp_e))
			kolom.add_child(UIKit.label("%s  %s  %s (%s)%s" % [
				Data.label_jp(jp_e, i), str(e.get("kelas", "?")), str(e.get("mapel", G.mapel)), lok,
				"  [selesai]" if selesai else ""], 14, UIKit.C_MUTED if selesai else UIKit.C_TEXT))
		_body.add_child(kartu)
